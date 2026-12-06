// 推しの投稿がある日に「点」を付けるための記録（有料版の機能）。
//
// X の API は読んだ投稿 1 件ごとにお金がかかるので、
// - 1 日 1 回、前の日の投稿を「最大 5 件」だけ聞く（あったかどうかが分かれば十分）
// - 同じ推しを何人が登録していても、X に聞くのは推し 1 人につき 1 回（結果を全員で使う）
// - 有料版の人の、★（点を付ける）の推しだけ。1 人 3 人まで
//
// 記録: oshiPosts/{ユーザー名の小文字} … { handle, xid, days: { "YYYY-MM-DD": 件数(最大5) }, checked }
// 日付は日本時間で区切る。

const API = "https://api.x.com/2";
const DAY_MS = 24 * 60 * 60 * 1000;
const JST_MS = 9 * 60 * 60 * 1000;
const MAX_STARS = 3;
const BACKFILL_DAYS = 7; // 初めて調べる推しは、過去 7 日分までさかのぼる
const PER_DAY = 5; // X の API で指定できるいちばん小さい件数

/** 日本時間の日付（YYYY-MM-DD）。 */
function jstDayKey(ms) {
  return new Date(ms + JST_MS).toISOString().slice(0, 10);
}

/** 日本時間のその日の始まりと終わり（ISO 形式、UTC）。 */
function jstDayRange(key) {
  const start = Date.parse(`${key}T00:00:00Z`) - JST_MS;
  return {
    start: new Date(start).toISOString(),
    end: new Date(start + DAY_MS).toISOString(),
  };
}

function addDays(key, n) {
  return new Date(Date.parse(`${key}T00:00:00Z`) + n * DAY_MS)
      .toISOString().slice(0, 10);
}

/**
 * 調べる日の一覧。前回調べた日の次の日から、昨日まで（最大 BACKFILL_DAYS 日）。
 * [includeToday] なら今日（途中まで）も入れる（★を付けた直後に見せるため）。
 */
function daysToCheck(lastChecked, todayKey, {includeToday = false} = {}) {
  const last = includeToday ? todayKey : addDays(todayKey, -1);
  let from = addDays(todayKey, -BACKFILL_DAYS);
  if (lastChecked && lastChecked >= from) from = addDays(lastChecked, 1);
  const days = [];
  for (let d = from; d <= last; d = addDays(d, 1)) days.push(d);
  // 今日は、すでに調べていてもまた調べる（その後の投稿があるかもしれないため）
  if (includeToday && !days.includes(todayKey)) days.push(todayKey);
  return days;
}

/** 正しい X のユーザー名か。 */
function isHandle(s) {
  return typeof s === "string" && /^[A-Za-z0-9_]{1,15}$/.test(s);
}

/** ユーザーの設定から、★の付いた推しのユーザー名（最大 3 人）。 */
function starredHandles(userData) {
  const list = Array.isArray(userData && userData.oshi) ? userData.oshi : [];
  return list
      .filter((o) => o && o.dot === true && isHandle(o.handle))
      .map((o) => o.handle.toLowerCase())
      .slice(0, MAX_STARS);
}

async function xGet(fetchFn, token, path) {
  const res = await fetchFn(`${API}${path}`, {
    headers: {Authorization: `Bearer ${token}`},
  });
  const body = await res.json().catch(() => ({}));
  if (!res.ok) {
    const err = new Error(`X API ${res.status}: ${JSON.stringify(body).slice(0, 300)}`);
    err.status = res.status;
    throw err;
  }
  return body;
}

/** ユーザー名から X のユーザー ID を調べる（見つからなければ null）。 */
async function lookupUserId(fetchFn, token, handle) {
  const body = await xGet(fetchFn, token,
      `/users/by/username/${encodeURIComponent(handle)}`);
  return (body.data && body.data.id) || null;
}

/** その日（日本時間）の投稿数。最大 PER_DAY 件まで。 */
async function countPostsOn(fetchFn, token, xid, key) {
  const {start, end} = jstDayRange(key);
  const q = new URLSearchParams({
    start_time: start,
    end_time: end,
    max_results: String(PER_DAY),
  });
  const body = await xGet(fetchFn, token,
      `/users/${encodeURIComponent(xid)}/tweets?${q}`);
  const n = (body.meta && body.meta.result_count) ||
    (Array.isArray(body.data) ? body.data.length : 0);
  return Math.min(n, PER_DAY);
}

/**
 * 推し 1 人分を調べて記録する。調べた日数を返す。
 * 今日の分は、その日のうちは何度か調べ直すことがあるので checked には入れない。
 */
async function updateHandle({db, fetchFn, token, handle, now = Date.now(),
  includeToday = false}) {
  const key = handle.toLowerCase();
  const ref = db.collection("oshiPosts").doc(key);
  const snap = await ref.get();
  const data = snap.exists ? snap.data() : {};
  const todayKey = jstDayKey(now);
  // 今日の分の調べ直しは 1 時間に 1 回まで（何度も押されてもお金がかからないように）
  const recent = includeToday && typeof data.refreshedAt === "number" &&
    now - data.refreshedAt < 60 * 60 * 1000;
  const days = daysToCheck(data.checked, todayKey, {includeToday})
      .filter((d) => !(recent && d === todayKey));
  if (days.length === 0) return 0;

  let xid = data.xid;
  if (!xid) {
    xid = await lookupUserId(fetchFn, token, key);
    if (!xid) {
      await ref.set({handle: key, error: "not-found", checked: addDays(todayKey, -1)},
          {merge: true});
      return 0;
    }
  }
  const counts = {};
  for (const d of days) counts[d] = await countPostsOn(fetchFn, token, xid, d);
  const yesterday = addDays(todayKey, -1);
  const done = days.filter((d) => d <= yesterday);
  await ref.set({
    handle: key,
    xid,
    days: counts,
    ...(done.length ? {checked: done[done.length - 1]} : {}),
    ...(days.includes(todayKey) ? {refreshedAt: now} : {}),
    error: null,
  }, {merge: true});
  return days.length;
}

/**
 * 毎日の処理：有料版の人の★の推しを集め、1 人ずつ調べる。
 * [maxHandles] は使いすぎを防ぐための上限。
 */
async function runDaily({db, fetchFn, token, planOf, now = Date.now(),
  maxHandles = 100, log = () => {}}) {
  const users = await db.collection("users").where("oshiDotOn", "==", true).get();
  const handles = new Set();
  for (const doc of users.docs) {
    const list = starredHandles(doc.data());
    if (list.length === 0) continue;
    if (await planOf(doc.id) !== "premium") continue;
    for (const h of list) handles.add(h);
  }
  let checked = 0;
  let skipped = 0;
  for (const h of handles) {
    if (checked >= maxHandles) {
      skipped++;
      continue;
    }
    try {
      await updateHandle({db, fetchFn, token, handle: h, now});
    } catch (e) {
      log("推しの投稿を調べられませんでした", {handle: h, message: e.message});
    }
    checked++;
  }
  return {handles: handles.size, checked, skipped};
}

module.exports = {
  MAX_STARS,
  jstDayKey,
  jstDayRange,
  addDays,
  daysToCheck,
  isHandle,
  starredHandles,
  lookupUserId,
  countPostsOn,
  updateHandle,
  runDaily,
};
