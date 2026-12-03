// Homestand Live feed relay.
//
// The apps used to ask each conference site for its calendar directly
// (/services/responsive-calendar.ashx), every 90 seconds per phone while a
// game is live. Those sites' robots.txt asks automated clients to stay out
// of /services/, so instead every app asks this relay, and the relay asks
// the conference site at most once a minute per conference, and only while
// someone is using the app (nothing is fetched overnight with no users).
//
//   GET /calendar/frontier   → the same JSON array the conference site returns
//   GET /calendar/cascade
//   GET /                    → health check
//
// Only the conferences listed here are relayed: this is not an open proxy.

import { DurableObject } from 'cloudflare:workers';

export const CONFERENCES = {
  frontier: { host: 'fcsports.org', timeZone: 'America/Denver' },
  cascade: { host: 'cascadeconference.org', timeZone: 'America/Los_Angeles' },
};

/** Ask the conference site at most this often. */
export const FRESH_MS = 60_000;
/** If the site is down, keep serving the last good copy this long. */
export const MAX_STALE_MS = 30 * 60_000;
/** Same window as the apps: two weeks back, four weeks out. */
const BACK_DAYS = 14;
const AHEAD_DAYS = 28;
const USER_AGENT = 'HomestandLive-relay/1.0 (+https://homestandlive.com; support@homestandlive.com)';

/** yyyy-MM-dd in the conference's own time zone. */
export function dayIn(timeZone, date) {
  return new Intl.DateTimeFormat('en-CA', { timeZone, year: 'numeric', month: '2-digit', day: '2-digit' }).format(date);
}

/** The conference site's calendar URL for the window around `now`. */
export function calendarURL(conf, now = new Date()) {
  const start = dayIn(conf.timeZone, new Date(now.getTime() - BACK_DAYS * 86_400_000));
  const end = dayIn(conf.timeZone, new Date(now.getTime() + AHEAD_DAYS * 86_400_000));
  // Service quirk: school_id must be literal 0, never empty.
  return 'https://' + conf.host + '/services/responsive-calendar.ashx?start=' + start +
    '&end=' + encodeURIComponent(end + ' 23:59:59') + '&sport_id=0&school_id=0';
}

const text = (body, status, extra) =>
  new Response(body, { status, headers: { 'content-type': 'text/plain; charset=utf-8', ...extra } });

export default {
  async fetch(request, env) {
    if (request.method !== 'GET' && request.method !== 'HEAD') return text('Method not allowed', 405, { allow: 'GET, HEAD' });
    const path = new URL(request.url).pathname;
    if (path === '/') {
      return new Response(JSON.stringify({ ok: true, conferences: Object.keys(CONFERENCES) }), {
        headers: { 'content-type': 'application/json' },
      });
    }
    const m = path.match(/^\/calendar\/([a-z]+)\/?$/);
    if (!m || !Object.hasOwn(CONFERENCES, m[1])) return text('Not found', 404);
    const relay = env.CALENDAR.get(env.CALENDAR.idFromName(m[1]));
    return relay.fetch('https://relay/' + m[1]);
  },
};

/** Holds one conference's latest calendar in memory. */
export class CalendarRelay extends DurableObject {
  latest = null;   // { body, at }
  inflight = null; // the one refresh in progress, shared by every waiting request

  async fetch(request) {
    const id = new URL(request.url).pathname.slice(1);
    const conf = CONFERENCES[id];
    if (!conf) return text('Not found', 404);

    if (!this.latest || Date.now() - this.latest.at >= FRESH_MS) {
      try {
        await this.refresh(conf);
      } catch (err) {
        const age = this.latest ? Date.now() - this.latest.at : Infinity;
        if (age > MAX_STALE_MS) return text('Conference site unavailable', 502, { 'retry-after': '60' });
        console.warn(id + ': refresh failed, serving ' + Math.round(age / 1000) + ' s old copy: ' + err);
      }
    }
    return new Response(this.latest.body, {
      headers: {
        'content-type': 'application/json; charset=utf-8',
        'cache-control': 'public, max-age=30',
        'x-fetched-at': new Date(this.latest.at).toISOString(),
      },
    });
  }

  /** One fetch at a time: requests that arrive meanwhile wait for it. */
  refresh(conf) {
    if (!this.inflight) {
      this.inflight = this.load(conf).finally(() => { this.inflight = null; });
    }
    return this.inflight;
  }

  async load(conf) {
    const res = await fetch(calendarURL(conf), {
      headers: { 'user-agent': USER_AGENT, accept: 'application/json' },
      signal: AbortSignal.timeout(12_000),
    });
    if (!res.ok) throw new Error('HTTP ' + res.status);
    const body = await res.text();
    if (!body.trimStart().startsWith('[')) throw new Error('not a JSON array');
    JSON.parse(body); // reject a truncated or HTML error page
    this.latest = { body, at: Date.now() };
  }
}
