# Calendar relay

A Cloudflare Worker between the apps and the conference sites. Every app asks
the relay for `/calendar/<conference>`; the relay asks the conference site
(`/services/responsive-calendar.ashx`) **at most once a minute per conference**,
and only while someone is using the app. If the site is down it keeps serving
the last good copy for up to 30 minutes.

The apps fall back to asking the conference site directly if the relay doesn't
answer (`FCSportsAPI.relay` in Shared/DataService.swift, `FCSportsAPI.RELAY` in
android/.../data/Api.kt). Both are `nil`/`null` until the relay is deployed.

## Test

    node --test "test/*.test.mjs"          # mocked site
    LIVE=1 node --test "test/*.test.mjs"   # also fetches each real calendar once

(`wrangler dev` crashes on this Windows PC; the Node tests cover the logic.)

## Deploy (Cloudflare free plan)

    npm install
    npx wrangler login     # opens Cloudflare in the browser; you sign in
    npx wrangler deploy    # prints https://homestand-feeds.<you>.workers.dev

Live at **https://homestand-feeds.homestand-feeds.workers.dev** (set in
`Shared/DataService.swift` `FCSportsAPI.relay` and Android's `Api.kt`
`FCSportsAPI.RELAY`). Redeploying keeps the same URL.

On Windows PowerShell, type `npx.cmd` instead of `npx` (the default
script policy blocks `npx.ps1`).

## Add a conference

Add it to `CONFERENCES` in src/index.js (host + time zone), same id as the apps.
PrestoSports conferences also list `platform: 'presto'` and their sport codes;
the relay reads their iCalendar feeds one at a time by alarm (10.5 s apart, as
their `robots.txt` asks) and serves them together as `text/calendar`.
The NAIA conferences between `BEGIN NAIA` and `END NAIA` are generated: edit
`tools/naia/data.mjs` and run `node tools/naia/generate.mjs`, which updates
the apps too. A test checks that the relay and both apps list the same
conferences.
