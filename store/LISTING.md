# HomestandLIVE — store listings, version 1.0 (Frontier Conference)

Everything to paste into **App Store Connect** (Apple) and the **Google Play
Console**, plus the questionnaire answers. Store version 1 is the Frontier
Conference only; the all-NAIA version comes next as an update.

## Before you submit (both stores)

1. **Written permission from the Frontier Conference.** Both stores ask
   whether you have the rights to the content the app shows (Apple guideline
   5.2, Google's intellectual-property policy), and fcsports.org's
   robots.txt asks automated tools not to use its `/services/` feeds, which
   the app reads. Ask the conference office for written OK to show its
   schedules, scores, stats, standings and news (and to use its name). Keep
   the email: Apple may ask for it.
2. **support@homestandlive.com must receive mail.** It is on the website and
   in both listings, and reviewers may write to it. Set up email forwarding
   at Porkbun (Domain → Email Forwarding) to an inbox you read.
3. **Developer accounts** (yours to buy): Apple Developer Program $99/year
   (developer.apple.com/programs), Google Play Console $25 once
   (play.google.com/console). Google verifies your identity, which can take
   a few days.
4. **Google's 14-day test rule.** A new *personal* Play developer account
   must run a closed test with at least 12 testers opted in for 14 days in a
   row before it can apply to publish. Line up 12 people with Android phones
   (Gmail addresses) early. Apple has no such rule.

## Shared details

| | |
|---|---|
| App name | HomestandLIVE |
| Name under the icon | Homestand Live |
| Category | Sports |
| Price | Free. No in-app purchases, no ads, no accounts |
| Support URL | https://homestandlive.com/support.html |
| Marketing / website | https://homestandlive.com |
| Privacy policy | https://homestandlive.com/privacy.html |
| Contact email | support@homestandlive.com |
| Bundle / package ID | com.homestandlive.app (both stores) |
| Version | 1.0 (Apple build 1, Android versionCode 1) |

### Description (both stores; Google's limit is 4,000 characters, Apple's 4,000)

> Small-college sports, wherever you watch.
>
> HomestandLIVE puts the Frontier Conference in your pocket: live games,
> live scores and stats, schedules, standings and news for every member
> school, in one app.
>
> WATCH, THEN SEND IT TO THE TV
> Start a game on your phone, then AirPlay it (iPhone) or cast it (Android)
> to the big screen. The live score and stats stay on your phone.
>
> LIVE SCORES AND STATS
> Scores update during the game, with the clock, period and team stats.
> Football, basketball, volleyball, baseball and softball, plus golf, cross
> country and track meets.
>
> EVERYTHING ELSE
> • Home leads with the biggest game, including NAIA playoffs
> • Scores for every sport, day by day
> • Standings for every sport the conference posts
> • Conference news
> • Star your teams in My Teams and they come first everywhere
>
> No accounts, no ads, no tracking. Your teams stay on your device.
>
> More NAIA conferences are coming next.
>
> HomestandLIVE is an independent app and is not affiliated with or endorsed
> by the Frontier Conference or its member schools. Games are broadcast by
> the schools and their partners.

(If the conference grants permission and wants different wording for the
last paragraph, change it to match.)

## Apple App Store (App Store Connect)

| Field | Text | Limit |
|---|---|---|
| Subtitle | `Frontier Conference sports` | 26 / 30 |
| Promotional text | `Live Frontier Conference games, scores, stats and standings. Watch on your iPhone, then AirPlay the game to your TV.` | 116 / 170 |
| Keywords | `NAIA,college,small college,basketball,football,volleyball,scores,live stats,standings,AirPlay` | 93 / 100 |
| Copyright | `2026 HomestandLIVE` | |
| Age rating | Answer **None / No** to every question → **4+** | |
| App Privacy | **Data Not Collected** | |
| Encryption | Already declared in the app (no non-exempt encryption) | |
| Content rights | "Contains third-party content": **Yes**. "Has the necessary rights": answer **Yes only once the Frontier Conference has given permission** | |
| Devices | iPhone only for 1.0 | |

**Screenshots** (required): 6.9-inch iPhone, 1320 × 2868 portrait, 3 to 10
of them. On the MacinCloud Mac: run the app on the **iPhone 16 Pro Max**
simulator (or newest Pro Max), then press **⌘S** in Simulator to save each
screen to the Desktop. Suggested set: Home (with a live game), a game page
with live stats, the AirPlay menu open on a game, Scores, Standings, My Teams.

**App Review notes** (paste into "Notes"):

> No sign-in is needed; every feature is open. HomestandLIVE shows public
> Frontier Conference (NAIA) athletics information: schedules, live scores
> and stats, standings and news, read from the conference's and schools'
> athletics websites and SIDEARM Stats. Games play from the schools'
> broadcasts or YouTube's official player, and can be AirPlayed to a TV.
> If no games are live while you review, open Scores to see recent results
> and upcoming games. Contact: support@homestandlive.com

**Uploading the build:** needs a Mac with Xcode and your Apple Developer
account signed in to Xcode (Xcode → Settings → Accounts). Open
FCLive.xcodeproj, choose the **HomestandLive** scheme and **Any iOS Device**,
set your Team under Signing & Capabilities, then **Product → Archive** →
**Distribute App** → **App Store Connect**.

## Google Play (Play Console)

| Field | Text | Limit |
|---|---|---|
| App name | `HomestandLIVE` | 13 / 30 |
| Short description | `Frontier Conference games, live scores, stats and standings. Cast to your TV.` | 77 / 80 |
| App or game | App | |
| Free or paid | Free | |
| Ads | **No**, the app contains no ads | |
| App access | All functionality is available without special access | |
| Content rating (IARC) | Category "All other app types"; answer **No** to everything → **Everyone / PEGI 3** | |
| Target audience | **13–15, 16–17 and 18+** (choosing under 13 brings in the Families program rules) | |
| News app | **No** (sports scores app; news is a small part) | |
| Data safety | **No data collected, no data shared.** Data is encrypted in transit: **Yes** | |
| Government / financial / health app | No | |

**Graphics:**
- App icon 512 × 512: `android/store/play-icon-512.png`
- Feature graphic 1024 × 500: `android/store/feature-graphic.png`
- Phone screenshots, 2 to 8, 9:16: `android/store/screenshots/`

**Uploading the build:** GitHub builds the bundle on every Android change
(artifact **HomestandLive-android-release-aab**). It must be signed with
your *upload key* before it goes to the Play Console. Create that key once
when your Play account is ready (keep it and its password safe; Google can
reset a lost upload key, but it takes days), then turn on **Play App
Signing**, which Google offers on the first upload. Then upload the signed
`.aab` to the **Closed testing** track for the 14-day test.
