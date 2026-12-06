// App Store のサブスク（有料版）を確かめる。
//
// アプリから届いた「取引 ID」を、Apple の App Store Server API に直接問い合わせて確かめる。
// アプリから届いた中身はそのまま信じない（作り話で有料にされないように）。
// Apple から https で直接受け取った答えだけを使う。
//
// 記録:
// - entitlements/{uid}          … { premiumUntil, originalTransactionId, productId, environment, checkedAt }
// - appStoreSubs/{元の取引 ID}  … { uid }（1 つの購入を何人もで使い回せないように、いまの持ち主を覚える）

const crypto = require("node:crypto");

const BUNDLE_ID = "com.karensan.app";
const PRODUCT_IDS = ["karensan_premium_monthly"];
const HOSTS = {
  Production: "https://api.storekit.itunes.apple.com",
  Sandbox: "https://api.storekit-sandbox.itunes.apple.com",
};
// 期限が切れたあと、Apple に確かめ直すのは 1 時間に 1 回まで
const RECHECK_MS = 60 * 60 * 1000;

function b64url(buf) {
  return Buffer.from(buf).toString("base64")
      .replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_");
}

/** App Store Server API 用の鍵（JWT、ES256、有効 20 分）。 */
function makeJwt({keyId, issuerId, privateKey, bundleId = BUNDLE_ID, now = Date.now()}) {
  const header = {alg: "ES256", kid: keyId, typ: "JWT"};
  const iat = Math.floor(now / 1000);
  const payload = {iss: issuerId, iat, exp: iat + 20 * 60,
    aud: "appstoreconnect-v1", bid: bundleId};
  const input = `${b64url(JSON.stringify(header))}.${b64url(JSON.stringify(payload))}`;
  const sig = crypto.sign("sha256", Buffer.from(input), {
    key: privateKey,
    dsaEncoding: "ieee-p1363",
  });
  return `${input}.${b64url(sig)}`;
}

/** JWS の中身を読む（Apple から直接受け取ったものにだけ使う）。 */
function decodeJws(jws) {
  const part = String(jws || "").split(".")[1];
  if (!part) return null;
  try {
    return JSON.parse(Buffer.from(part, "base64").toString("utf8"));
  } catch (_) {
    return null;
  }
}

/** 正しい取引 ID か（数字だけ）。 */
function isTransactionId(s) {
  return typeof s === "string" && /^[0-9]{1,30}$/.test(s);
}

/**
 * Apple にサブスクの状態を聞く。本番 → テスト（TestFlight・サンドボックス）の順に探す。
 * 見つからなければ null。
 */
async function fetchSubscription({fetchFn, jwt, transactionId}) {
  for (const [environment, host] of Object.entries(HOSTS)) {
    const res = await fetchFn(
        `${host}/inApps/v1/subscriptions/${encodeURIComponent(transactionId)}`,
        {headers: {Authorization: `Bearer ${jwt}`}});
    if (res.status === 404) continue; // この環境には無い
    const body = await res.json().catch(() => ({}));
    if (!res.ok) {
      const err = new Error(`App Store ${res.status}: ${JSON.stringify(body).slice(0, 300)}`);
      err.status = res.status;
      throw err;
    }
    return {environment, body};
  }
  return null;
}

/** Apple の答えから、有料版の期限などを取り出す。合わないものは null。 */
function entitlementFrom({environment, body}, {now = Date.now()} = {}) {
  if (!body || body.bundleId !== BUNDLE_ID) return null;
  let best = null;
  for (const group of body.data || []) {
    for (const t of group.lastTransactions || []) {
      const tx = decodeJws(t.signedTransactionInfo);
      if (!tx || tx.bundleId !== BUNDLE_ID || !PRODUCT_IDS.includes(tx.productId)) continue;
      const renewal = decodeJws(t.signedRenewalInfo) || {};
      let until = Number(tx.expiresDate) || 0;
      // 支払いがうまくいかないときの猶予期間も使える
      if (Number(renewal.gracePeriodExpiresDate) > until) {
        until = Number(renewal.gracePeriodExpiresDate);
      }
      // 返金・取り消しは、すぐに終わり
      if (tx.revocationDate || t.status === 5) until = Math.min(until, now);
      const e = {
        premiumUntil: until,
        originalTransactionId: String(tx.originalTransactionId),
        productId: tx.productId,
        environment,
      };
      if (!best || e.premiumUntil > best.premiumUntil) best = e;
    }
  }
  return best;
}

/**
 * 購入をこの人（uid）のものにする。前の持ち主がいれば、そちらは終わりにする
 * （「購入を復元」で別のアカウントに移したとき）。
 */
async function saveEntitlement({db, uid, entitlement, now = Date.now(), toTimestamp}) {
  const {originalTransactionId: otid} = entitlement;
  const subRef = db.collection("appStoreSubs").doc(otid);
  const sub = await subRef.get();
  const prev = sub.exists ? sub.data().uid : null;
  if (prev && prev !== uid) {
    await db.collection("entitlements").doc(prev).set({
      premiumUntil: toTimestamp(now),
      movedTo: uid,
      checkedAt: now,
    }, {merge: true});
  }
  await subRef.set({uid, updatedAt: now}, {merge: true});
  await db.collection("entitlements").doc(uid).set({
    premiumUntil: toTimestamp(entitlement.premiumUntil),
    originalTransactionId: otid,
    productId: entitlement.productId,
    environment: entitlement.environment,
    checkedAt: now,
    movedTo: null,
  }, {merge: true});
}

/** アプリから届いた取引 ID を確かめて、有料版の期限を記録する。期限（ミリ秒）を返す。 */
async function linkPurchase({db, fetchFn, jwt, uid, transactionId, now = Date.now(),
  toTimestamp}) {
  const found = await fetchSubscription({fetchFn, jwt, transactionId});
  const entitlement = found && entitlementFrom(found, {now});
  if (!entitlement) return null;
  await saveEntitlement({db, uid, entitlement, now, toTimestamp});
  return entitlement.premiumUntil;
}

/**
 * 期限が切れていたら、Apple に確かめ直す（自動更新されているかもしれないため）。
 * 確かめたら新しい期限（ミリ秒）を、確かめなかったら null を返す。
 */
async function recheck({db, fetchFn, makeJwtFn, uid, data, now = Date.now(), toTimestamp}) {
  if (!data || !data.originalTransactionId || data.movedTo) return null;
  if (typeof data.checkedAt === "number" && now - data.checkedAt < RECHECK_MS) return null;
  const found = await fetchSubscription({fetchFn, jwt: makeJwtFn(),
    transactionId: data.originalTransactionId});
  const entitlement = found && entitlementFrom(found, {now});
  if (!entitlement) {
    await db.collection("entitlements").doc(uid).set({checkedAt: now}, {merge: true});
    return null;
  }
  await db.collection("entitlements").doc(uid).set({
    premiumUntil: toTimestamp(entitlement.premiumUntil),
    environment: entitlement.environment,
    checkedAt: now,
  }, {merge: true});
  return entitlement.premiumUntil;
}

/**
 * Apple からのお知らせ（更新・解約・返金など）。中身は信じずに、
 * 元の取引 ID だけを取り出して、Apple に確かめ直す。
 */
function originalTransactionIdOf(signedPayload) {
  const p = decodeJws(signedPayload);
  const tx = p && p.data && decodeJws(p.data.signedTransactionInfo);
  const id = tx && String(tx.originalTransactionId || "");
  return isTransactionId(id) ? id : null;
}

module.exports = {
  BUNDLE_ID,
  PRODUCT_IDS,
  RECHECK_MS,
  makeJwt,
  decodeJws,
  isTransactionId,
  fetchSubscription,
  entitlementFrom,
  saveEntitlement,
  linkPurchase,
  recheck,
  originalTransactionIdOf,
};
