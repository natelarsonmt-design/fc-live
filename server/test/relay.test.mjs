// Runs the relay in plain Node (no Cloudflare runtime needed):
//   node --test "test/*.test.mjs"          (mocked conference site)
//   LIVE=1 node --test "test/*.test.mjs"   (also fetches each real calendar once)
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

// Swap the Cloudflare-only import for a stand-in base class.
const src = readFileSync(new URL('../src/index.js', import.meta.url), 'utf8')
  .replace("import { DurableObject } from 'cloudflare:workers';",
    'class DurableObject { constructor(ctx, env) { this.ctx = ctx; this.env = env; } }');
const relay = await import('data:text/javascript,' + encodeURIComponent(src));

/** A Durable Object's storage, alarms only. */
function fakeStorage() {
  let alarm = null;
  return {
    getAlarm: async () => alarm,
    setAlarm: async (t) => { alarm = t; },
    deleteAlarm: async () => { alarm = null; },
    get alarm() { return alarm; },
  };
}

/** A fake `env.CALENDAR`: one object per conference name, like Cloudflare. */
function fakeEnv() {
  const objects = new Map();
  return {
    objects,
    CALENDAR: {
      idFromName: (n) => n,
      get: (n) => {
        if (!objects.has(n)) objects.set(n, new relay.CalendarRelay({ storage: fakeStorage() }, {}));
        const o = objects.get(n);
        return { fetch: (url) => o.fetch(new Request(url)) };
      },
    },
  };
}

function mockSite(body = '[{"id":1}]', status = 200) {
  const calls = [];
  globalThis.fetch = async (url) => {
    calls.push(String(url));
    await new Promise((r) => setTimeout(r, 20));
    return new Response(typeof body === 'function' ? body() : body, { status });
  };
  return calls;
}

const realFetch = globalThis.fetch;
const get = (env, path) => relay.default.fetch(new Request('https://relay.test' + path), env);

test('builds the same calendar URL the apps use', () => {
  const url = relay.calendarURL(relay.CONFERENCES.frontier, new Date('2026-12-03T18:00:00Z'));
  assert.equal(url, 'https://fcsports.org/services/responsive-calendar.ashx?start=2026-11-19&end=2026-12-31%2023%3A59%3A59&sport_id=0&school_id=0');
  assert.match(relay.calendarURL(relay.CONFERENCES.cascade), /^https:\/\/cascadeconference\.org\//);
});

test('many requests at once cause one fetch per conference', async () => {
  const calls = mockSite();
  const env = fakeEnv();
  const all = await Promise.all([...Array(25)].map((_, i) => get(env, i % 2 ? '/calendar/frontier' : '/calendar/cascade')));
  assert.ok(all.every((r) => r.status === 200));
  assert.equal(await all[0].text(), '[{"id":1}]');
  assert.equal(calls.length, 2);
  assert.equal(calls.filter((u) => u.includes('fcsports.org')).length, 1);
  // Within the minute: served from memory.
  await get(env, '/calendar/frontier');
  assert.equal(calls.length, 2);
});

test('refetches once the copy is a minute old', async () => {
  const calls = mockSite();
  const env = fakeEnv();
  await get(env, '/calendar/frontier');
  const realNow = Date.now;
  Date.now = () => realNow() + relay.FRESH_MS + 1;
  try {
    await get(env, '/calendar/frontier');
    await get(env, '/calendar/frontier');
  } finally {
    Date.now = realNow;
  }
  assert.equal(calls.length, 2);
});

test('serves the last good copy when the site fails', async () => {
  let ok = true;
  const env = fakeEnv();
  globalThis.fetch = async () => (ok ? new Response('[{"id":7}]') : new Response('<html>down</html>', { status: 503 }));
  await get(env, '/calendar/cascade');
  ok = false;
  const realNow = Date.now;
  Date.now = () => realNow() + 2 * relay.FRESH_MS;
  try {
    const res = await get(env, '/calendar/cascade');
    assert.equal(res.status, 200);
    assert.equal(await res.text(), '[{"id":7}]');
  } finally {
    Date.now = realNow;
  }
});

test('rejects an HTML error page and reports 502 with nothing cached', async () => {
  mockSite('<html>maintenance</html>');
  const res = await get(fakeEnv(), '/calendar/frontier');
  assert.equal(res.status, 502);
});

test('only relays known conferences', async () => {
  const calls = mockSite();
  const env = fakeEnv();
  assert.equal((await get(env, '/calendar/acme')).status, 404);
  assert.equal((await get(env, '/calendar/constructor')).status, 404);
  assert.equal((await get(env, '/services/anything')).status, 404);
  assert.equal((await relay.default.fetch(new Request('https://relay.test/calendar/frontier', { method: 'POST' }), env)).status, 405);
  assert.equal((await get(env, '/')).status, 200);
  assert.equal(calls.length, 0);
});

/** PrestoSports codes for the apps' sport names (PrestoCalendar.code). */
const PRESTO_CODES = {
  football: 'fball', mensBasketball: 'mbkb', womensBasketball: 'wbkb', volleyball: 'wvball',
  mensSoccer: 'msoc', womensSoccer: 'wsoc', baseball: 'bsb', softball: 'sball',
};
const swiftCase = (kt) => kt.toLowerCase().replace(/_([a-z])/g, (_, c) => c.toUpperCase()); // MENS_SOCCER → mensSoccer

test('relays exactly the conferences the apps offer: host, time zone, platform, sports', () => {
  const files = ['Shared/Conference.swift', 'android/app/src/main/java/com/homestandlive/app/model/Conference.kt'];
  for (const file of files) {
    const app = readFileSync(new URL('../../' + file, import.meta.url), 'utf8');
    const blocks = app.split(/(?:static let|val) [a-z]+ = Conference\(/).slice(1);
    const confs = {};
    for (const b of blocks) {
      const [, id] = b.match(/\bid\s*[:=]\s*"([a-z]+)"/);
      const [, host] = b.match(/\bhost\s*[:=]\s*"([^"]+)"/);
      const [, timeZone] = b.match(/(?:TimeZone\(identifier: |ZoneId\.of\()"([^"]+)"/);
      confs[id] = { host, timeZone };
      if (/platform\s*[:=]\s*(\.presto|FeedPlatform\.PRESTO)/.test(b)) {
        const list = b.match(/prestoSports\s*[:=]\s*(?:\[|listOf\()([^\])]*)/)[1];
        const sports = [...list.matchAll(/(?:\.|Sport\.)([A-Za-z_]+)/g)].map(([, s]) => PRESTO_CODES[s.includes('_') || s === s.toUpperCase() ? swiftCase(s) : s]);
        Object.assign(confs[id], { platform: 'presto', sports });
      }
    }
    assert.deepEqual(confs, relay.CONFERENCES, file);
  }
  assert.equal(Object.keys(relay.CONFERENCES).length, 20);
  assert.equal(Object.values(relay.CONFERENCES).filter((c) => c.platform === 'presto').length, 11);
});

test('serves every conference id and nothing else', async () => {
  const calls = mockSite();
  const env = fakeEnv();
  for (const [id, conf] of Object.entries(relay.CONFERENCES)) {
    // PrestoSports conferences start reading by alarm and say so meanwhile.
    assert.equal((await get(env, '/calendar/' + id)).status, conf.platform === 'presto' ? 503 : 200, id);
  }
  assert.equal(calls.length, Object.values(relay.CONFERENCES).filter((c) => c.platform !== 'presto').length);
  assert.ok(calls.some((u) => u.startsWith('https://thesunconference.com/services/responsive-calendar.ashx?')));
  assert.equal((await get(env, '/calendar/naia')).status, 404);
});

// ---- PrestoSports ----

test('builds the PrestoSports feed URL for the season', () => {
  const whac = relay.CONFERENCES.whac;
  assert.equal(relay.prestoURL(whac, 'mbkb', new Date('2026-12-04T15:00:00Z')),
    'https://whac.net/sports/mbkb/2026-27/schedule?print=ical');
  assert.equal(relay.prestoURL(whac, 'bsb', new Date('2027-03-01T15:00:00Z')),
    'https://whac.net/sports/bsb/2026-27/schedule?print=ical');
  assert.equal(relay.season('America/Detroit', new Date('2027-07-01T12:00:00Z')), '2027-28');
});

/** Runs a PrestoSports conference's alarms on a fake clock until it stops. */
async function walk(env, id, start, { maxSteps = 50 } = {}) {
  const realNow = Date.now;
  let now = start;
  Date.now = () => now;
  try {
    const obj = env.objects.get(id);
    for (let i = 0; i < maxSteps && obj.ctx.storage.alarm != null; i++) {
      now = Math.max(now, obj.ctx.storage.alarm);
      await obj.ctx.storage.deleteAlarm();
      await obj.alarm();
    }
    return now;
  } finally {
    Date.now = realNow;
  }
}

function mockPresto({ missing = [] } = {}) {
  const calls = [];
  globalThis.fetch = async (url) => {
    calls.push({ url: String(url), at: Date.now() });
    const code = String(url).match(/\/sports\/([a-z]+)\//)[1];
    if (missing.includes(code)) return new Response('Not found', { status: 404 });
    return new Response('BEGIN:VCALENDAR\r\nX-WR-CALNAME:' + code + '\r\nEND:VCALENDAR\r\n', {
      headers: { 'content-type': 'text/calendar' },
    });
  };
  return calls;
}

test('PrestoSports: reads one feed at a time, 10.5 s apart, then serves them all', async () => {
  const calls = mockPresto({ missing: ['bsb', 'sball'] });
  const env = fakeEnv();
  const t0 = Date.now();
  const first = await get(env, '/calendar/gpac');
  assert.equal(first.status, 503);
  assert.equal(calls.length, 0); // the request itself reads nothing

  const sports = relay.CONFERENCES.gpac.sports;
  const end = await walk(env, 'gpac', t0, { maxSteps: sports.length }); // the first pass
  assert.equal(calls.length, sports.length);
  assert.deepEqual(calls.map((c) => c.url.match(/\/sports\/([a-z]+)\//)[1]), sports);
  for (let i = 1; i < calls.length; i++) {
    assert.ok(calls[i].at - calls[i - 1].at >= relay.CRAWL_DELAY_MS, 'crawl delay between requests');
  }
  assert.ok(calls.every((c) => c.url.startsWith('https://gpacsports.com/sports/') && c.url.endsWith('/schedule?print=ical')));

  const realNow = Date.now;
  Date.now = () => end + 1000;
  try {
    const res = await get(env, '/calendar/gpac');
    assert.equal(res.status, 200);
    assert.match(res.headers.get('content-type'), /^text\/calendar/);
    const body = await res.text();
    assert.equal(body.match(/BEGIN:VCALENDAR/g).length, sports.length - 2); // no baseball/softball season yet
    assert.ok(body.includes('X-WR-CALNAME:mbkb') && !body.includes('X-WR-CALNAME:bsb'));
  } finally {
    Date.now = realNow;
  }
});

test('PrestoSports: rereads feeds while people ask, stops when they stop', async () => {
  const calls = mockPresto();
  const env = fakeEnv();
  const t0 = Date.now();
  await get(env, '/calendar/whac');
  await walk(env, 'whac', t0, { maxSteps: 200 });
  const n = relay.CONFERENCES.whac.sports.length;
  // Nobody asked again: after the first pass it keeps each feed fresh until
  // the idle window closes, then stops for good.
  assert.ok(calls.length >= n, 'first pass');
  const last = calls[calls.length - 1].at;
  assert.ok(last - t0 <= relay.PRESTO_IDLE_MS + relay.CRAWL_DELAY_MS, 'stops after the idle window');
  assert.equal(env.objects.get('whac').ctx.storage.alarm, null);
  // Each feed is read at most once per PRESTO_FRESH_MS.
  for (const code of relay.CONFERENCES.whac.sports) {
    const at = calls.filter((c) => c.url.includes('/sports/' + code + '/')).map((c) => c.at);
    for (let i = 1; i < at.length; i++) assert.ok(at[i] - at[i - 1] >= relay.PRESTO_FRESH_MS, code);
  }
});

test('PrestoSports: a failed feed keeps its last copy and is retried after a minute', async () => {
  let fail = false;
  const calls = [];
  globalThis.fetch = async (url) => {
    calls.push({ url: String(url), at: Date.now() });
    if (fail && String(url).includes('/mbkb/')) return new Response('<html>500 Servlet Exception</html>', { status: 500 });
    return new Response('BEGIN:VCALENDAR\r\nX-WR-CALNAME:' + String(url).match(/\/sports\/([a-z]+)\//)[1] + '\r\nEND:VCALENDAR\r\n');
  };
  const env = fakeEnv();
  const t0 = Date.now();
  await get(env, '/calendar/hbcuac');
  const obj = env.objects.get('hbcuac');
  const realNow = Date.now;
  let now = await walk(env, 'hbcuac', t0, { maxSteps: relay.CONFERENCES.hbcuac.sports.length });
  fail = true;
  Date.now = () => now;
  try {
    now += relay.PRESTO_FRESH_MS + 1;
    obj.lastAsked = now;
    await obj.readNextFeed(); // the stalest feed is mbkb, read first
    const kept = obj.feeds.get('mbkb');
    assert.equal(kept.retry, true);
    assert.ok(kept.body.includes('X-WR-CALNAME:mbkb'), 'keeps the last good copy');
    assert.equal(obj.dueAt('mbkb'), kept.at + relay.PRESTO_RETRY_MS);
    const res = await get(env, '/calendar/hbcuac');
    assert.equal(res.status, 200);
    assert.ok((await res.text()).includes('X-WR-CALNAME:mbkb'));
  } finally {
    Date.now = realNow;
  }
});

test('live: each conference calendar comes through', { skip: !process.env.LIVE }, async () => {
  globalThis.fetch = realFetch;
  const env = fakeEnv();
  // SIDEARM only: a PrestoSports walk takes 10.5 s per sport by design.
  for (const id of Object.keys(relay.CONFERENCES).filter((c) => relay.CONFERENCES[c].platform !== 'presto')) {
    const res = await get(env, '/calendar/' + id);
    assert.equal(res.status, 200, id);
    const rows = JSON.parse(await res.text());
    assert.ok(Array.isArray(rows) && rows.length > 0, id + ' rows');
    console.log(id + ': ' + rows.length + ' rows, fetched ' + res.headers.get('x-fetched-at'));
  }
});
