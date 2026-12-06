// カレンさんの Cloud Functions
//
// lineLogin: LINE ログインの中継。
//   1. アプリが LINE の認可画面へ移動し、戻ってきたときの code を送ってくる
//   2. code を LINE の ID トークンに交換し、LINE のサーバーで検証する
//   3. LINE のユーザー ID から Firebase のカスタムトークンを作って返す
//   チャネルシークレットはアプリに置けないので、ここ（サーバー側）で扱う。

const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {defineSecret, defineString} = require("firebase-functions/params");
const logger = require("firebase-functions/logger");
const {initializeApp} = require("firebase-admin/app");
const {getAuth} = require("firebase-admin/auth");

initializeApp();

// functions/.env で設定する（公開してよい値）
const LINE_CHANNEL_ID = defineString("LINE_CHANNEL_ID");
// LINE ログインから戻ってくる URL。カンマ区切りで複数指定できる。
const LINE_REDIRECT_URIS = defineString("LINE_REDIRECT_URIS");
// Secret Manager に保存する（firebase functions:secrets:set LINE_CHANNEL_SECRET）
const LINE_CHANNEL_SECRET = defineSecret("LINE_CHANNEL_SECRET");

const {exchangeCode, verifyIdToken, firebaseUidFor, isAllowedRedirect} =
  require("./line");

exports.lineLogin = onCall(
    {region: "asia-northeast1", secrets: [LINE_CHANNEL_SECRET]},
    async (request) => {
      const {code, redirectUri, nonce} = request.data || {};
      for (const [name, value] of Object.entries({code, redirectUri, nonce})) {
        if (typeof value !== "string" || value.length === 0 ||
            value.length > 2048) {
          throw new HttpsError("invalid-argument", `${name} が正しくありません`);
        }
      }
      if (!isAllowedRedirect(redirectUri, LINE_REDIRECT_URIS.value())) {
        throw new HttpsError("invalid-argument", "redirectUri が許可されていません");
      }

      const channelId = LINE_CHANNEL_ID.value();
      let profile;
      try {
        const idToken = await exchangeCode({
          code,
          redirectUri,
          channelId,
          channelSecret: LINE_CHANNEL_SECRET.value(),
        });
        profile = await verifyIdToken({idToken, channelId, nonce});
      } catch (e) {
        logger.warn("LINE ログインの検証に失敗", {message: e.message});
        throw new HttpsError("unauthenticated", "LINE ログインを確認できませんでした");
      }

      const uid = firebaseUidFor(profile.sub);
      const auth = getAuth();
      const userProps = {
        displayName: profile.name || "LINE ユーザー",
        ...(profile.picture ? {photoURL: profile.picture} : {}),
      };
      try {
        await auth.updateUser(uid, userProps);
      } catch (e) {
        if (e.code !== "auth/user-not-found") throw e;
        await auth.createUser({uid, ...userProps});
      }

      const token = await auth.createCustomToken(uid, {provider: "line"});
      return {token};
    },
);

const {getFirestore} = require("firebase-admin/firestore");
const {deleteAccount} = require("./account");

// アカウント削除（アプリの設定画面から呼ぶ）。本人のアカウントだけを削除できる。
exports.deleteAccount = onCall({region: "asia-northeast1"}, async (request) => {
  const uid = request.auth && request.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "ログインが必要です");
  try {
    await deleteAccount({db: getFirestore(), auth: getAuth(), uid});
  } catch (e) {
    logger.error("アカウント削除に失敗", {uid, message: e.message});
    throw new HttpsError("internal", "削除できませんでした。時間をおいてもう一度お試しください。");
  }
  return {ok: true};
});

// 写真・PDF の予定表を AI（Claude）で読み取る。
// Anthropic の API キーは Secret Manager に保存する（firebase functions:secrets:set ANTHROPIC_API_KEY）
const ANTHROPIC_API_KEY = defineSecret("ANTHROPIC_API_KEY");
// 普通の読み取りと「正確に読む」で使うモデル（functions/.env で変えられる）
const AI_MODEL = defineString("AI_MODEL", {default: "claude-haiku-5-5"});
const AI_MODEL_PRECISE =
  defineString("AI_MODEL_PRECISE", {default: "claude-opus-5-5"});
// 課金の仕組みができるまで、有料版として扱う人の uid（カンマ区切り。家族のテスト用）
const PREMIUM_UIDS = defineString("PREMIUM_UIDS", {default: ""});
const aiImport = require("./ai_import");

/** 有料版かどうか。entitlements/{uid} はサーバーだけが書く（アプリ内課金の確認後）。 */
async function planOf(uid) {
  const testers = PREMIUM_UIDS.value().split(",").map((s) => s.trim());
  if (testers.includes(uid)) return "premium";
  const snap = await getFirestore().collection("entitlements").doc(uid).get();
  const until = snap.exists && snap.data().premiumUntil;
  return until && until.toMillis() > Date.now() ? "premium" : "free";
}

function requireUid(request) {
  const uid = request.auth && request.auth.uid;
  if (!uid) throw new HttpsError("unauthenticated", "ログインが必要です");
  return uid;
}

// 今月の残り回数（「まとめて追加」の画面に出す）
exports.aiQuota = onCall({region: "asia-northeast1"}, async (request) => {
  const uid = requireUid(request);
  return aiImport.getQuota(getFirestore(), uid, await planOf(uid));
});

exports.readSchedule = onCall(
    {
      region: "asia-northeast1",
      secrets: [ANTHROPIC_API_KEY],
      timeoutSeconds: 300,
      memory: "512MiB",
    },
    async (request) => {
      const uid = requireUid(request);
      const {mimeType, data, today, hint, precise} = request.data || {};
      const day = /^\d{4}-\d{2}-\d{2}$/.test(today || "") ?
        today : new Date().toISOString().slice(0, 10);
      try {
        aiImport.fileBlock({mimeType, data});
      } catch (e) {
        throw new HttpsError("invalid-argument", e.message);
      }
      const db = getFirestore();
      const plan = await planOf(uid);
      const kind = precise === true ? "precise" : "normal";
      if (kind === "precise" && plan !== "premium") {
        throw new HttpsError("permission-denied",
            "「正確に読む」は有料版の機能です。");
      }
      const quota = await aiImport.takeQuota(db, uid, plan, kind);
      if (!quota) {
        throw new HttpsError("resource-exhausted", kind === "precise" ?
          "今月の「正確に読む」は使い切りました。来月またお使いください。" :
          "今月の AI 読み取りの回数を使い切りました。来月またお使いください。");
      }
      const Anthropic = require("@anthropic-ai/sdk");
      const client = new Anthropic({apiKey: ANTHROPIC_API_KEY.value()});
      const model = kind === "precise" ? AI_MODEL_PRECISE.value() : AI_MODEL.value();
      try {
        const {result, usage} = await aiImport.readSchedule({
          client,
          model,
          mimeType,
          data,
          today: day,
          hint: String(hint || "").slice(0, 1000),
        });
        logger.info("予定表を読み取り", {
          uid, plan, kind, model, count: result.events.length,
          input: usage.input_tokens, output: usage.output_tokens,
        });
        return {...result, quota};
      } catch (e) {
        logger.error("予定表の読み取りに失敗", {uid, model, message: e.message});
        await aiImport.refundQuota(db, uid, plan, kind).catch(() => {});
        throw new HttpsError("internal",
            "読み取れませんでした。写真を撮り直すか、時間をおいてお試しください。");
      }
    },
);

// 推しの投稿がある日の「点」（有料版）。X の API の鍵は Secret Manager に保存する
// （firebase functions:secrets:set X_BEARER_TOKEN）。
const X_BEARER_TOKEN = defineSecret("X_BEARER_TOKEN");
// 1 日に調べる推しの数の上限（使いすぎ防止。functions/.env で変えられる）
const OSHI_DOTS_MAX = defineString("OSHI_DOTS_MAX", {default: "100"});
const oshiDots = require("./oshi_dots");
const {onSchedule} = require("firebase-functions/v2/scheduler");

// 毎朝 4 時半（日本時間）に、前の日の分を調べる
exports.oshiDotsDaily = onSchedule(
    {
      schedule: "30 4 * * *",
      timeZone: "Asia/Tokyo",
      region: "asia-northeast1",
      secrets: [X_BEARER_TOKEN],
      timeoutSeconds: 540,
    },
    async () => {
      const r = await oshiDots.runDaily({
        db: getFirestore(),
        fetchFn: fetch,
        token: X_BEARER_TOKEN.value(),
        planOf,
        maxHandles: Number(OSHI_DOTS_MAX.value()) || 100,
        log: (msg, data) => logger.warn(msg, data),
      });
      logger.info("推しの投稿を調べました", r);
    },
);

// ★を付けた直後に、その推しの分だけすぐ調べる（今日の分を含む）
exports.oshiDotsRefresh = onCall(
    {region: "asia-northeast1", secrets: [X_BEARER_TOKEN]},
    async (request) => {
      const uid = requireUid(request);
      const handle = String((request.data || {}).handle || "").toLowerCase();
      if (!oshiDots.isHandle(handle)) {
        throw new HttpsError("invalid-argument", "ユーザー名が正しくありません");
      }
      if (await planOf(uid) !== "premium") {
        throw new HttpsError("permission-denied", "推しの点は有料版の機能です。");
      }
      const user = await getFirestore().collection("users").doc(uid).get();
      if (!oshiDots.starredHandles(user.data()).includes(handle)) {
        throw new HttpsError("failed-precondition", "★の付いた推しではありません");
      }
      try {
        await oshiDots.updateHandle({
          db: getFirestore(),
          fetchFn: fetch,
          token: X_BEARER_TOKEN.value(),
          handle,
          includeToday: true,
        });
      } catch (e) {
        logger.error("推しの投稿を調べられませんでした", {handle, message: e.message});
        throw new HttpsError("unavailable", "いまは調べられませんでした。明日の朝に反映されます。");
      }
      return {ok: true};
    },
);

// 有料版（App Store のサブスク）。App Store Server API の鍵は Secret Manager に保存する
// （App Store Connect の「ユーザとアクセス → 統合 → アプリ内課金」で作る鍵）:
//   firebase functions:secrets:set ASC_IAP_KEY      … .p8 ファイルの中身
//   firebase functions:secrets:set ASC_IAP_KEY_ID   … キー ID
//   firebase functions:secrets:set ASC_ISSUER_ID    … 発行者 ID
// 鍵を入れるまでは、鍵の要る関数をデプロイしない（鍵がないとデプロイ全体が止まるため）。
// 鍵を入れたら functions/.env に APP_STORE_READY=true を書いてデプロイする。
const APP_STORE_READY = process.env.APP_STORE_READY === "true";
const ASC_IAP_KEY = APP_STORE_READY ? defineSecret("ASC_IAP_KEY") : null;
const ASC_IAP_KEY_ID = APP_STORE_READY ? defineSecret("ASC_IAP_KEY_ID") : null;
const ASC_ISSUER_ID = APP_STORE_READY ? defineSecret("ASC_ISSUER_ID") : null;
const APPLE_SECRETS = APP_STORE_READY ?
  [ASC_IAP_KEY, ASC_IAP_KEY_ID, ASC_ISSUER_ID] : [];
const appStore = require("./app_store");
const {onRequest} = require("firebase-functions/v2/https");
const {Timestamp} = require("firebase-admin/firestore");
const toTimestamp = (ms) => Timestamp.fromMillis(ms);

const appleExports = {};

function appleJwt() {
  return appStore.makeJwt({
    keyId: ASC_IAP_KEY_ID.value().trim(),
    issuerId: ASC_ISSUER_ID.value().trim(),
    privateKey: ASC_IAP_KEY.value(),
  });
}

/** 有料版の状態（有料版の画面に出す）。 */
async function premiumStatus(uid) {
  const testers = PREMIUM_UIDS.value().split(",").map((s) => s.trim());
  const snap = await getFirestore().collection("entitlements").doc(uid).get();
  const until = snap.exists && snap.data().premiumUntil;
  const untilMs = until ? until.toMillis() : null;
  return {
    plan: await planOf(uid),
    until: untilMs,
    tester: testers.includes(uid),
  };
}

exports.premiumStatus = onCall({region: "asia-northeast1"}, async (request) => {
  return premiumStatus(requireUid(request));
});

// アプリで買った（または「購入を復元」した）あとに呼ぶ。Apple に確かめてから有料版にする
appleExports.verifyPurchase = onCall(
    {region: "asia-northeast1", secrets: APPLE_SECRETS},
    async (request) => {
      const uid = requireUid(request);
      const transactionId = String((request.data || {}).transactionId || "");
      if (!appStore.isTransactionId(transactionId)) {
        throw new HttpsError("invalid-argument", "購入の記録が正しくありません");
      }
      let until;
      try {
        until = await appStore.linkPurchase({
          db: getFirestore(), fetchFn: fetch, jwt: appleJwt(), uid, transactionId,
          toTimestamp,
        });
      } catch (e) {
        logger.error("購入を確かめられませんでした", {message: e.message});
        throw new HttpsError("unavailable",
            "いまは購入を確かめられませんでした。少したってから「購入を復元」を押してください。");
      }
      if (!until) {
        throw new HttpsError("not-found", "カレンさんの有料版の購入が見つかりませんでした");
      }
      return premiumStatus(uid);
    },
);

// Apple からのお知らせ（更新・解約・返金など）。App Store Connect の
// 「App Store サーバ通知」にこの URL を入れる。中身は信じず、Apple に確かめ直す
appleExports.appStoreNotifications = onRequest(
    {region: "asia-northeast1", secrets: APPLE_SECRETS},
    async (req, res) => {
      if (req.method !== "POST") {
        res.status(405).end();
        return;
      }
      const otid = appStore.originalTransactionIdOf((req.body || {}).signedPayload);
      if (!otid) {
        res.status(400).end();
        return;
      }
      try {
        const db = getFirestore();
        const sub = await db.collection("appStoreSubs").doc(otid).get();
        const uid = sub.exists && sub.data().uid;
        if (uid) {
          const ent = await db.collection("entitlements").doc(uid).get();
          await appStore.recheck({
            db, fetchFn: fetch, makeJwtFn: appleJwt, uid,
            data: {...(ent.exists ? ent.data() : {}), originalTransactionId: otid,
              checkedAt: 0},
            toTimestamp,
          });
        }
        res.status(200).end();
      } catch (e) {
        logger.error("Apple のお知らせを処理できませんでした", {message: e.message});
        res.status(500).end(); // Apple がもう一度送ってくれる
      }
    },
);

// 毎朝 5 時（日本時間）：期限が近い・切れたばかりの人を Apple に確かめ直す
// （お知らせが届かなかったときの備え）
appleExports.appStoreDaily = onSchedule(
    {
      schedule: "0 5 * * *",
      timeZone: "Asia/Tokyo",
      region: "asia-northeast1",
      secrets: APPLE_SECRETS,
      timeoutSeconds: 300,
    },
    async () => {
      const db = getFirestore();
      const now = Date.now();
      const snap = await db.collection("entitlements")
          .where("premiumUntil", ">", toTimestamp(now - 7 * 24 * 60 * 60 * 1000))
          .where("premiumUntil", "<", toTimestamp(now + 24 * 60 * 60 * 1000))
          .get();
      let n = 0;
      for (const doc of snap.docs) {
        try {
          if (await appStore.recheck({db, fetchFn: fetch, makeJwtFn: appleJwt,
            uid: doc.id, data: doc.data(), now, toTimestamp}) !== null) n++;
        } catch (e) {
          logger.warn("有料版を確かめ直せませんでした", {uid: doc.id, message: e.message});
        }
      }
      logger.info("有料版を確かめ直しました", {candidates: snap.size, updated: n});
    },
);

if (APP_STORE_READY) Object.assign(exports, appleExports);
