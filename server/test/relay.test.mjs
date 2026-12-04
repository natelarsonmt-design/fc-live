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

/** A fake `env.CALENDAR`: one object per conference name, like Cloudflare. */
function fakeEnv() {
  const objects = new Map();
  return {
    CALENDAR: {
      idFromName: (n) => n,
      get: (n) => {
        if (!objects.has(n)) objects.set(n, new relay.CalendarRelay({}, {}));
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

test('relays exactly the conferences the apps offer, same host and time zone', () => {
  const files = ['Shared/Conference.swift', 'android/app/src/main/java/com/homestandlive/app/model/Conference.kt'];
  for (const file of files) {
    const app = readFileSync(new URL('../../' + file, import.meta.url), 'utf8');
    const found = [...app.matchAll(/\bid\s*[:=]\s*"([a-z]+)",[\s\S]*?\bhost\s*[:=]\s*"([^"]+)",[\s\S]*?(?:TimeZone\(identifier: |ZoneId\.of\()"([^"]+)"/g)];
    const confs = Object.fromEntries(found.map(([, id, host, timeZone]) => [id, { host, timeZone }]));
    assert.deepEqual(confs, relay.CONFERENCES, file);
  }
  assert.equal(Object.keys(relay.CONFERENCES).length, 9);
});

test('serves every conference id and nothing else', async () => {
  const calls = mockSite();
  const env = fakeEnv();
  for (const id of Object.keys(relay.CONFERENCES)) {
    assert.equal((await get(env, '/calendar/' + id)).status, 200, id);
  }
  assert.equal(calls.length, Object.keys(relay.CONFERENCES).length);
  assert.ok(calls.some((u) => u.startsWith('https://thesunconference.com/services/responsive-calendar.ashx?')));
  assert.equal((await get(env, '/calendar/naia')).status, 404);
});

test('live: each conference calendar comes through', { skip: !process.env.LIVE }, async () => {
  globalThis.fetch = realFetch;
  const env = fakeEnv();
  for (const id of Object.keys(relay.CONFERENCES)) {
    const res = await get(env, '/calendar/' + id);
    assert.equal(res.status, 200, id);
    const rows = JSON.parse(await res.text());
    assert.ok(Array.isArray(rows) && rows.length > 0, id + ' rows');
    console.log(id + ': ' + rows.length + ' rows, fetched ' + res.headers.get('x-fetched-at'));
  }
});
