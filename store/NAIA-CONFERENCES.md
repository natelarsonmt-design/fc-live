# NAIA conferences in HomestandLIVE

The all-NAIA edition (branch `all-naia`) offers all 20 NAIA conferences. Their
sites run on one of two platforms, and the apps read both:

- **SIDEARM** (9 conferences): the calendar JSON
  (`/services/responsive-calendar.ashx`), the standings pages
  (`/standings.aspx?path=…`) and the news RSS (`/rss.aspx`).
- **PrestoSports** (11 conferences): each sport's published iCalendar feed
  (`/sports/<code>/<season>/schedule?print=ical`, linked from every schedule
  page) and the headlines RSS (`/landing/headlines-featured?feed=rss_2.0`).
  No standings yet (see below).

The 2026-27 list comes from the NAIA's *2026-2027 Member Institutions By
Conference* (last modified 9/17/26): 20 conferences, 233 schools. Each site
was checked on 2026-12-04. Its `robots.txt` was read first, then one
homepage, one calendar request, one RSS request and one standings page per
sport, 3 seconds apart. Sites on other platforms got only their `robots.txt`
read; nothing tried to get past a refusal.

## All 20 conferences

| Conference | Site | Platform | Calendar | Standings | News | `robots.txt` on `/services/` | Members | Status |
|---|---|---|---|---|---|---|---|---|
| Frontier Conference | fcsports.org | SIDEARM | ✅ | ✅ | ✅ | Disallowed for all user agents | 12 | **Added** (store version 1) |
| American Midwest Conference | amcsportsonline.com | PrestoSports | ✅ iCal, 163 MBB | – (HTTP 500) | ✅ | Allowed; `Crawl-delay: 10` | 10 | **Added** (PrestoSports) |
| Appalachian Athletic Conference | aacsports.com | PrestoSports | ✅ iCal, 244 MBB | – (HTTP 500) | ✅ | Allowed; `Crawl-delay: 10` | 14 | **Added** (PrestoSports) |
| California Pacific Conference | calpacathletics.com | PrestoSports | ✅ iCal, 115 MBB | – (HTTP 500) | ✅ | Allowed; `Crawl-delay: 10` | 5 | **Added** (PrestoSports) |
| Cascade Collegiate Conference | cascadeconference.org | SIDEARM | ✅ | ✅ | ✅ | Disallowed for all user agents | 13 | **Added** |
| Chicagoland Collegiate Athletic Conference | ccacsports.com | PrestoSports | ✅ iCal, 200 MBB | – (HTTP 500) | ✅ | Allowed; `Crawl-delay: 10` | 11 | **Added** (PrestoSports) |
| Continental Athletic Conference (independents) | continentalathletics.com | PrestoSports | ✅ iCal, 295 MBB | – (HTTP 500) | ✅ | Allowed; `Crawl-delay: 10` | 14 | **Added** (PrestoSports) |
| Crossroads League | crossroadsleague.com | PrestoSports | ✅ iCal, 197 MBB | – (HTTP 500) | ✅ | Allowed; `Crawl-delay: 10` | 10 | **Added** (PrestoSports) |
| Great Plains Athletic Conference | gpacsports.com | PrestoSports | ✅ iCal, 209 MBB | – (HTTP 500) | ✅ | Allowed; `Crawl-delay: 10` | 12 | **Added** (PrestoSports) |
| Great Southwest Athletic Conference | gsacsports.org | SIDEARM | ✅ 154 rows | ✅ 7 sports | ✅ | Disallowed for all user agents | 11 | **Added** |
| HBCU Athletic Conference | hbcuac.org | PrestoSports | ✅ iCal, 293 MBB | – (HTTP 500) | ✅ | Allowed; `Crawl-delay: 10` | 16 | **Added** (PrestoSports) |
| Heart of America Athletic Conference | heartofamericaconference.com | PrestoSports | ✅ iCal, 281 MBB | – (HTTP 500) | ✅ | Allowed; `Crawl-delay: 10` | 16 | **Added** (PrestoSports) |
| Kansas Collegiate Athletic Conference | kcacsports.com | SIDEARM | ✅ 206 rows | ✅ 8 sports | ✅ | Disallowed for all user agents | 14 | **Added** |
| Mid-South Conference | mid-southconference.org | SIDEARM | ✅ 176 rows | ✅ 8 sports | ✅ | Disallowed for all user agents | 7 | **Added** |
| Red River Athletic Conference | redriverconference.com | PrestoSports | ✅ iCal, 196 MBB | – (HTTP 500) | ✅ | Allowed; `Crawl-delay: 10` | 11 | **Added** (PrestoSports) |
| River States Conference | riverstatesconference.com | SIDEARM | ✅ 152 rows | ✅ 7 sports | ✅ | Disallowed for all user agents | 10 | **Added** |
| Sooner Athletic Conference | soonerathletic.org | SIDEARM | ✅ 158 rows | ✅ 8 sports | ✅ | Disallowed for all user agents | 12 | **Added** |
| Southern States Athletic Conference | ssacsports.com | SIDEARM | ✅ 220 rows | ✅ 7 sports | ✅ | Disallowed for all user agents | 15 | **Added** |
| The Sun Conference | thesunconference.com | SIDEARM | ✅ 164 rows | ✅ 9 sports | ✅ | Disallowed for all user agents | 10 | **Added** |
| Wolverine-Hoosier Athletic Conference | whac.net | PrestoSports | ✅ iCal, 193 MBB | – (HTTP 500) | ✅ | Allowed; `Crawl-delay: 10` | 10 | **Added** (PrestoSports) |

Members are the NAIA's 2026-27 counts. SIDEARM calendar rows are for 20 Nov –
1 Jan; PrestoSports counts are men's basketball events for the whole season.
The Mid-States Football Association (mid-statesfootball.org, football only)
is not on the NAIA's list and also runs on PrestoSports.

**SIDEARM `robots.txt`**: all 9 SIDEARM sites serve the same stock file. Its
`User-agent: *` section disallows `/services/` (and `/images/`, `/documents/`,
`/admin/`, …), so the calendar service is off limits to crawlers without
permission. It has no `Crawl-delay` for generic clients; the only delays (2–30 s)
are for named bots. Standings pages and `rss.aspx` are allowed.

**PrestoSports `robots.txt`** ("Managed by PrestoSports"): `Crawl-delay: 10`
for every user agent. Nothing the apps read is disallowed (only `/admin/`,
`/action/`, `/reports/` and the like are). An earlier note here said these
sites answer 403 to automated requests; on 2026-12-04 they answered normally
(HTTP 200) to the relay's own user agent. Their checks used one request per
site at a time, 10.5 s apart: the homepage, six iCalendar feeds, the
headlines RSS and a few standings pages.

**PrestoSports standings**: every standings page tried
(`/sports/<code>/<season>/standings`) and the box score pages answered HTTP 500
("Servlet Exception") that day, as did one conference homepage, while the
iCalendar feeds and RSS worked. So the 11 PrestoSports conferences have no
standings tab yet; once those pages answer, a PrestoSports standings parser
can be added the same way.

## What the apps show for each added conference

The conferences come from one table, `tools/naia/data.mjs`. Run
`node tools/naia/generate.mjs` to write it into the apps and the relay.

| Conference | Full members | Affiliates shown | Standings | Site quirks the apps handle |
|---|---|---|---|---|
| Great Southwest (GSAC) | 11 (Arizona Christian, Benedictine Mesa, Embry-Riddle, Hope International, La Sierra, Life Pacific, The Master's, Nevada State, Ottawa (Ariz.), Park Gilbert, Soka) | – | M/W basketball, volleyball, M/W soccer, baseball, softball | Standings menu is hidden but the pages exist; logo before each name; marks `-- xyz`, ranks `[#7]` |
| Kansas Collegiate (KCAC) | 14 | – (associates play swimming and flag football) | Football, M/W basketball, volleyball, M/W soccer, baseball, softball | Sport codes `mwres`, `wwrestling`, `mitrackfield`; full school names in the feed |
| Mid-South (MSC) | 7 | Wrestling: Brewton-Parker, Indiana Tech, Life, Lourdes, Midway, Montreat, Rio Grande, Rochester Christian | Football, M/W basketball, volleyball, M/W soccer, baseball, softball | Names like "Bethel University (Tenn.)" |
| River States (RSC) | 10 | – (affiliates play men's volleyball) | M/W basketball, volleyball, M/W soccer, baseball, softball | Codes `wbb`, `wvb` (calendar and standings); feed says "Indiana University East", standings say "IU East" |
| Sooner (SAC) | 12 | Football: Arkansas Baptist, Louisiana Christian, Ottawa (Ariz.), Texas College. Wrestling: Jarvis Christian, Missouri Baptist | Football, M/W basketball, volleyball, M/W soccer, baseball, softball | Code `wwrest`; marks `X Y`; win % between the record columns |
| Southern States (SSAC) | 15 | Wrestling: Keiser, New College of Florida, Southeastern, St. Thomas (Fla.) | M/W basketball, volleyball, M/W soccer, baseball, softball | Codes `vball`, `mwrestling`; soccer standings show points and conference record only |
| The Sun | 10 | Beach volleyball: Brenau, Loyola (La.), Mobile, Spartanburg Methodist, Truett McConnell, William Carey. Football: Thomas (Ga.) | Football, volleyball, beach volleyball, M/W basketball, M/W soccer, baseball, softball | Codes `fb`, `vball`, `beachvolleyball` |

A school in two conferences is one school in the apps (Life, Mobile, William
Carey, Loyola, Thomas, Brewton-Parker, Midway, Rio Grande, Ottawa (Ariz.),
Arizona Christian, …), so a favorite follows it everywhere.

**Not shown yet**: sports outside the apps' `Sport` list are dropped. These
are swimming (GSAC, KCAC, Sun), bowling (SSAC, Mid-South), men's volleyball
(Mid-South, River States), women's flag football, lacrosse, tennis and
esports. Adding them is a separate change to the `Sport` enum on both
platforms.

**School colors** for the new schools are their published colors,
approximate. The GSAC and Sooner feeds send real colors and override them;
the other five sites send black placeholders, which the apps now ignore.
Logos always come from the feeds.

## What the apps show for each PrestoSports conference

Schedules, scores, playoff names and venues for football (Appalachian,
Crossroads, Great Plains, Heart, Wolverine-Hoosier), men's and women's
basketball, volleyball, men's and women's soccer, baseball and softball, plus
the conference news. Not shown: standings (above), team logos and colors from
the site (the iCalendar feeds carry neither; the apps use each school's
published colors, approximate), live scores (PrestoSports Live Stats links
open in the browser), and meets (golf, cross country, track), which the feeds
list without opponents.

How the feeds are read: one VEVENT per game, `SUMMARY:(Sport) Away at Home
(away-home)` or `A vs. B` at a neutral site. Cancelled games
(`STATUS:CANCELLED`) and postponed ones without a new date are dropped;
"Exhibition" or "Scrimmage" marks an exhibition; a description naming a
championship, tournament, playoff or round marks a postseason game. A game
between two members counts as a conference game unless it is postseason.
Team names are matched through `schoolNames` in `tools/naia/data.mjs`, which
lists every spelling the feeds use ("Rochester Christian (Mich.)", "Georgia
Southern Golden Eagles", "Southern University at New Orleans (LA)", …).

The relay reads a PrestoSports conference one feed at a time, 10.5 s apart,
each feed at most every 10 minutes, and only while someone has asked in the
last 15 minutes. Until it has read them all it answers 503, and the apps read
the feeds themselves (one after another, at most every 10 minutes per phone).

## Before these conferences ship

1. **Written permission from each conference.** Every SIDEARM site's
   `robots.txt` disallows `/services/`, where the calendar lives. The
   PrestoSports sites' `robots.txt` allows the feeds the apps read, but asking
   all 11 too (same contact) is the courteous way to put their schedules in an
   app. That covers
   Frontier and Cascade (requests already under way) and the seven new ones:
   - Great Southwest Athletic Conference (gsacsports.org)
   - Kansas Collegiate Athletic Conference (kcacsports.com)
   - Mid-South Conference (mid-southconference.org)
   - River States Conference (riverstatesconference.com)
   - Sooner Athletic Conference (soonerathletic.org)
   - Southern States Athletic Conference (ssacsports.com)
   - The Sun Conference (thesunconference.com)

   Ask each for permission for the relay (at most one calendar request a
   minute, only while someone uses the app) and for the apps' standings and
   RSS reads. Use support@homestandlive.com as the contact. A conference that
   says no comes out of `tools/naia/data.mjs` and `Conferences.all`.
2. **Deploy the relay** (`server/`, `npx.cmd wrangler deploy` in PowerShell)
   so `/calendar/<id>` answers for the 18 new ids. Until then the apps
   fall back to each conference site directly.
3. **Turn the edition on**: in `Shared/Conference.swift` and
   `android/.../model/Conference.kt`, `Edition.conferences` is
   `Conferences.all` on this branch and `[Conferences.frontier]` on `main`.
4. Optional: check the approximate school colors in `tools/naia/data.mjs`.

## Found along the way

- **Cascade has 13 members in 2026-27** on the NAIA's list. Trinity Western
  and the University of British Columbia (both B.C.) are new, but the apps'
  Cascade definition still lists 11. This branch doesn't change Cascade.
- River States' spring standings (2025-26 baseball and softball) still list
  Oakland City and Shawnee State, former members. They show under the site's
  names until the 2027 tables replace them.
- naia.org and Massey Ratings both refuse automated requests (HTTP 403). The
  NAIA's PDF above was downloaded by the owner.
