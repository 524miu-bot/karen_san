const test = require("node:test");
const assert = require("node:assert");
const {jstDayKey, jstDayRange, daysToCheck, starredHandles, updateHandle,
  runDaily} = require("./oshi_dots");

// 2026-11-25 10:00（日本時間）
const NOW = Date.parse("2026-11-25T01:00:00Z");

test("日本時間で日付を区切る", () => {
  assert.equal(jstDayKey(Date.parse("2026-11-24T15:30:00Z")), "2026-11-25");
  assert.equal(jstDayKey(Date.parse("2026-11-24T14:59:00Z")), "2026-11-24");
  assert.deepEqual(jstDayRange("2026-11-25"), {
    start: "2026-11-24T15:00:00.000Z",
    end: "2026-11-25T15:00:00.000Z",
  });
});

test("調べる日：初めては 7 日前から昨日まで、2 回目からは前回の次の日から", () => {
  const first = daysToCheck(undefined, "2026-11-25");
  assert.equal(first[0], "2026-11-18");
  assert.equal(first[first.length - 1], "2026-11-24");
  assert.equal(first.length, 7);
  assert.deepEqual(daysToCheck("2026-11-23", "2026-11-25"), ["2026-11-24"]);
  assert.deepEqual(daysToCheck("2026-11-24", "2026-11-25"), []);
  // 長く止まっていても 7 日分まで
  assert.equal(daysToCheck("2026-01-01", "2026-11-25").length, 7);
  // ★を付けた直後は今日も
  assert.deepEqual(daysToCheck("2026-11-24", "2026-11-25", {includeToday: true}),
      ["2026-11-25"]);
});

test("★の推しは 3 人まで、正しいユーザー名だけ、小文字にそろえる", () => {
  const list = starredHandles({oshi: [
    {handle: "NoBrock", dot: true},
    {handle: "a", dot: false},
    {handle: "bad name", dot: true},
    {handle: "b", dot: true},
    {handle: "c", dot: true},
    {handle: "d", dot: true},
  ]});
  assert.deepEqual(list, ["nobrock", "b", "c"]);
  assert.deepEqual(starredHandles({}), []);
});

function fakeDb(users = {}) {
  const store = {};
  return {
    store,
    collection: (name) => ({
      doc: (id) => ({
        get: async () => ({exists: id in store, data: () => store[id]}),
        set: async (v, opt) => {
          const old = opt && opt.merge ? store[id] || {} : {};
          const next = {...old, ...v};
          if (old.days && v.days) next.days = {...old.days, ...v.days};
          store[id] = next;
        },
      }),
      where: () => ({
        get: async () => ({
          docs: Object.entries(users).map(([id, d]) => ({id, data: () => d})),
        }),
      }),
    }),
  };
}

function fakeX({counts = {}, missing = []} = {}) {
  const calls = [];
  const fetchFn = async (url, opts) => {
    calls.push(url);
    assert.equal(opts.headers.Authorization, "Bearer T");
    const u = new URL(url);
    const by = u.pathname.match(/\/users\/by\/username\/(.+)$/);
    if (by) {
      if (missing.includes(by[1])) return {ok: true, json: async () => ({})};
      return {ok: true, json: async () => ({data: {id: `id_${by[1]}`}})};
    }
    assert.equal(u.searchParams.get("max_results"), "5");
    const day = jstDayKey(Date.parse(u.searchParams.get("start_time")) + 1);
    const n = counts[day] || 0;
    return {ok: true, json: async () => ({meta: {result_count: n}})};
  };
  return {fetchFn, calls};
}

test("推し 1 人分を調べて、日ごとの件数を記録する", async () => {
  const db = fakeDb();
  const x = fakeX({counts: {"2026-11-20": 3, "2026-11-24": 5}});
  const n = await updateHandle({db, fetchFn: x.fetchFn, token: "T",
    handle: "NoBrock", now: NOW});
  assert.equal(n, 7);
  const rec = db.store.nobrock;
  assert.equal(rec.xid, "id_nobrock");
  assert.equal(rec.checked, "2026-11-24");
  assert.equal(rec.days["2026-11-20"], 3);
  assert.equal(rec.days["2026-11-24"], 5);
  assert.equal(rec.days["2026-11-21"], 0);

  // 同じ日にもう一度：もう調べない（お金がかからない）
  const before = x.calls.length;
  assert.equal(await updateHandle({db, fetchFn: x.fetchFn, token: "T",
    handle: "nobrock", now: NOW}), 0);
  assert.equal(x.calls.length, before);
});

test("★の直後の今日の調べ直しは 1 時間に 1 回まで", async () => {
  const db = fakeDb();
  const x = fakeX({counts: {"2026-11-25": 1}});
  await updateHandle({db, fetchFn: x.fetchFn, token: "T", handle: "a",
    now: NOW, includeToday: true});
  assert.equal(db.store.a.days["2026-11-25"], 1);
  assert.equal(db.store.a.checked, "2026-11-24"); // 今日は「調べ終わり」にしない
  const before = x.calls.length;
  await updateHandle({db, fetchFn: x.fetchFn, token: "T", handle: "a",
    now: NOW + 10 * 60 * 1000, includeToday: true});
  assert.equal(x.calls.length, before);
  await updateHandle({db, fetchFn: x.fetchFn, token: "T", handle: "a",
    now: NOW + 61 * 60 * 1000, includeToday: true});
  assert.equal(x.calls.length, before + 1);
});

test("見つからないユーザーは記録して、次の日まで調べない", async () => {
  const db = fakeDb();
  const x = fakeX({missing: ["ghost"]});
  await updateHandle({db, fetchFn: x.fetchFn, token: "T", handle: "ghost", now: NOW});
  assert.equal(db.store.ghost.error, "not-found");
  assert.equal(x.calls.length, 1);
});

test("毎日の処理：有料版の人の★だけ、同じ推しは 1 回だけ調べる", async () => {
  const db = fakeDb({
    papa: {oshiDotOn: true, oshi: [{handle: "nobrock", dot: true},
      {handle: "ryoheisuziri006", dot: true}]},
    mama: {oshiDotOn: true, oshi: [{handle: "NoBrock", dot: true}]},
    free: {oshiDotOn: true, oshi: [{handle: "someone", dot: true}]},
  });
  const x = fakeX();
  const planOf = async (uid) => (uid === "free" ? "free" : "premium");
  const r = await runDaily({db, fetchFn: x.fetchFn, token: "T", planOf, now: NOW});
  assert.deepEqual(r, {handles: 2, checked: 2, skipped: 0});
  assert.ok(db.store.nobrock && db.store.ryoheisuziri006);
  assert.equal(db.store.someone, undefined);
  // ユーザー ID を 2 回 + 7 日分 × 2 人
  assert.equal(x.calls.length, 2 + 14);
});

test("使いすぎ防止の上限を超えた推しは、その日は調べない", async () => {
  const db = fakeDb({
    papa: {oshiDotOn: true, oshi: [{handle: "a", dot: true}, {handle: "b", dot: true}]},
  });
  const x = fakeX();
  const r = await runDaily({db, fetchFn: x.fetchFn, token: "T",
    planOf: async () => "premium", now: NOW, maxHandles: 1});
  assert.deepEqual(r, {handles: 2, checked: 1, skipped: 1});
});
