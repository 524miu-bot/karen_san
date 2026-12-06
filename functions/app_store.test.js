const test = require("node:test");
const assert = require("node:assert");
const crypto = require("node:crypto");
const as = require("./app_store");

const NOW = Date.parse("2026-11-25T01:00:00Z");
const DAY = 24 * 60 * 60 * 1000;

function b64url(o) {
  return Buffer.from(JSON.stringify(o)).toString("base64url");
}
// Apple の署名付きの形（署名の中身はテストでは使わない）
const jws = (o) => `${b64url({alg: "ES256"})}.${b64url(o)}.sig`;

function appleBody({expires = NOW + 30 * DAY, product = "karensan_premium_monthly",
  bundle = "com.karensan.app", status = 1, revoked, grace} = {}) {
  return {
    bundleId: bundle,
    data: [{lastTransactions: [{
      status,
      originalTransactionId: "1000",
      signedTransactionInfo: jws({bundleId: bundle, productId: product,
        originalTransactionId: "1000", expiresDate: expires,
        ...(revoked ? {revocationDate: revoked} : {})}),
      signedRenewalInfo: jws(grace ? {gracePeriodExpiresDate: grace} : {}),
    }]}],
  };
}

function fakeApple({sandbox = false, body = appleBody()} = {}) {
  const calls = [];
  const fetchFn = async (url, opts) => {
    calls.push(url);
    assert.match(opts.headers.Authorization, /^Bearer /);
    const isSandbox = url.includes("sandbox");
    if (isSandbox !== sandbox) return {ok: false, status: 404, json: async () => ({})};
    return {ok: true, status: 200, json: async () => body};
  };
  return {fetchFn, calls};
}

function fakeDb() {
  const store = {};
  return {
    store,
    collection: (c) => ({
      doc: (id) => ({
        get: async () => ({exists: `${c}/${id}` in store, data: () => store[`${c}/${id}`]}),
        set: async (v, opt) => {
          const k = `${c}/${id}`;
          store[k] = {...(opt && opt.merge ? store[k] : {}), ...v};
        },
      }),
    }),
  };
}

const toTimestamp = (ms) => ({ms});

test("Apple 用の鍵（JWT）を作れて、公開鍵で確かめられる", () => {
  const {privateKey, publicKey} = crypto.generateKeyPairSync("ec", {namedCurve: "P-256"});
  const pem = privateKey.export({type: "pkcs8", format: "pem"});
  const jwt = as.makeJwt({keyId: "K", issuerId: "I", privateKey: pem, now: NOW});
  const [h, p, s] = jwt.split(".");
  assert.deepEqual(JSON.parse(Buffer.from(h, "base64url")), {alg: "ES256", kid: "K", typ: "JWT"});
  const payload = JSON.parse(Buffer.from(p, "base64url"));
  assert.equal(payload.aud, "appstoreconnect-v1");
  assert.equal(payload.bid, "com.karensan.app");
  assert.equal(payload.exp - payload.iat, 1200);
  assert.ok(crypto.verify("sha256", Buffer.from(`${h}.${p}`),
      {key: publicKey, dsaEncoding: "ieee-p1363"}, Buffer.from(s, "base64url")));
});

test("取引 ID は数字だけ", () => {
  assert.ok(as.isTransactionId("2000000123456789"));
  assert.ok(!as.isTransactionId("abc"));
  assert.ok(!as.isTransactionId("../x"));
  assert.ok(!as.isTransactionId(123));
});

test("期限・猶予期間・返金を読み取る", () => {
  const e = as.entitlementFrom({environment: "Production", body: appleBody()}, {now: NOW});
  assert.equal(e.premiumUntil, NOW + 30 * DAY);
  assert.equal(e.originalTransactionId, "1000");
  const g = as.entitlementFrom({environment: "Production",
    body: appleBody({expires: NOW - DAY, grace: NOW + 3 * DAY})}, {now: NOW});
  assert.equal(g.premiumUntil, NOW + 3 * DAY);
  const r = as.entitlementFrom({environment: "Production",
    body: appleBody({revoked: NOW - DAY})}, {now: NOW});
  assert.equal(r.premiumUntil, NOW);
});

test("ほかのアプリや、知らない商品は使えない", () => {
  assert.equal(as.entitlementFrom({environment: "Production",
    body: appleBody({bundle: "com.other.app"})}), null);
  assert.equal(as.entitlementFrom({environment: "Production",
    body: appleBody({product: "something_else"})}), null);
});

test("TestFlight の購入は、本番で見つからなければテスト用で探す", async () => {
  const a = fakeApple({sandbox: true});
  const found = await as.fetchSubscription({fetchFn: a.fetchFn, jwt: "J", transactionId: "1"});
  assert.equal(found.environment, "Sandbox");
  assert.equal(a.calls.length, 2);
  const none = fakeApple({sandbox: true});
  none.fetchFn = async () => ({ok: false, status: 404, json: async () => ({})});
  assert.equal(await as.fetchSubscription({fetchFn: none.fetchFn, jwt: "J",
    transactionId: "1"}), null);
});

test("購入を記録する。別のアカウントで復元したら、前の人は終わりにする", async () => {
  const db = fakeDb();
  const a = fakeApple();
  const until = await as.linkPurchase({db, fetchFn: a.fetchFn, jwt: "J", uid: "mama",
    transactionId: "1000", now: NOW, toTimestamp});
  assert.equal(until, NOW + 30 * DAY);
  assert.equal(db.store["entitlements/mama"].premiumUntil.ms, NOW + 30 * DAY);
  assert.equal(db.store["appStoreSubs/1000"].uid, "mama");

  await as.linkPurchase({db, fetchFn: a.fetchFn, jwt: "J", uid: "papa",
    transactionId: "1000", now: NOW, toTimestamp});
  assert.equal(db.store["entitlements/mama"].premiumUntil.ms, NOW);
  assert.equal(db.store["entitlements/mama"].movedTo, "papa");
  assert.equal(db.store["entitlements/papa"].premiumUntil.ms, NOW + 30 * DAY);
});

test("期限切れのあとの確かめ直しは 1 時間に 1 回まで、更新されていれば延びる", async () => {
  const db = fakeDb();
  const a = fakeApple({body: appleBody({expires: NOW + 30 * DAY})});
  const data = {originalTransactionId: "1000", checkedAt: NOW - 10 * 60 * 1000};
  const args = {db, fetchFn: a.fetchFn, makeJwtFn: () => "J", uid: "mama", toTimestamp};
  assert.equal(await as.recheck({...args, data, now: NOW}), null);
  assert.equal(a.calls.length, 0);
  const later = await as.recheck({...args, data, now: NOW + 2 * 60 * 60 * 1000});
  assert.equal(later, NOW + 30 * DAY);
  // ほかのアカウントに移した購入は確かめない
  assert.equal(await as.recheck({...args, data: {...data, movedTo: "papa", checkedAt: 0},
    now: NOW}), null);
});

test("Apple からのお知らせから、元の取引 ID だけを取り出す", () => {
  const payload = jws({notificationType: "DID_RENEW",
    data: {signedTransactionInfo: jws({originalTransactionId: "1000"})}});
  assert.equal(as.originalTransactionIdOf(payload), "1000");
  assert.equal(as.originalTransactionIdOf("garbage"), null);
  assert.equal(as.originalTransactionIdOf(jws({data: {signedTransactionInfo:
    jws({originalTransactionId: "../x"})}})), null);
});
