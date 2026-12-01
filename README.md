# FC Live — Frontier Conference on Apple TV

A tvOS app for Frontier Conference sports: live games, scores, schedules,
standings, and news, pulling from fcsports.org. UI modeled on the Plex
Apple TV app (floating sidebar, hero screen, poster rows) with ESPN-style
sports behavior.

## Building (on any Mac — including a cloud Mac)

`FCLive.xcodeproj` is committed, so no tooling is needed:

```bash
git clone https://github.com/natelarsonmt-design/fc-live.git
open fc-live/FCLive.xcodeproj    # pick an Apple TV simulator and Run (⌘R)
```

If the Apple TV simulator is missing, install it via Xcode ▸ Settings ▸
Platforms (tvOS) — on a managed cloud Mac (MacinCloud), ask their support
to add the tvOS platform if the download needs admin rights.

No third-party dependencies — plain SwiftUI + AVKit, tvOS 17+.

### Regenerating the project

The project file is generated from `project.yml`. After adding or removing
source files, regenerate and commit it:

```bash
brew install xcodegen   # one-time
xcodegen                # rewrites FCLive.xcodeproj
```

(CI also exports a fresh `FCLive-xcodeproj` artifact on every push.)

## Structure

```
Sources/
  FCLiveApp.swift        app entry + root scene
  Theme.swift            colors, gradients, FC branding
  Models.swift           School, Sport, Game, NewsItem, StandingRow
  SampleData.swift       offline demo data (real FC schools & matchups)
  DataService.swift      fcsports.org fetching (news RSS, schedule) + fallback
  FavoritesStore.swift   My Teams persistence
  Views/
    RootView.swift       sidebar + content split
    SidebarView.swift    Plex-style floating sidebar
    HomeView.swift       For You · hero + Live Now / Upcoming / Replays rows
    GameCards.swift      game poster cards, score chips, live badges
    ScoresView.swift     scoreboard by day
    StandingsView.swift  conference standings per sport
    NewsView.swift       top stories from fcsports.org
    GameDetailView.swift matchup page: stats, watch actions
    PlayerView.swift     native HLS playback + YouTube app handoff
    SettingsView.swift   My Teams, playback, about
    SearchView.swift     find teams and games
```

## Data sources

- Schedule/scores: fcsports.org composite calendar (per-sport paths like
  `calendar.aspx?path=mbball`), which also exposes RSS/ICS/text exports.
- Live stats: PrestoSports boxscore XML links attached to each game
  (naiastats.prestosports.com) and SIDEARM stats pages.
- News: fcsports.org story pages / RSS archives.
- Video: each game's Video link — usually a school YouTube stream. The app
  opens those in the YouTube app on Apple TV; direct HLS URLs play natively.

The app ships with `SampleData.swift` so every screen renders with no
network; `DataService` swaps in live data where the feeds are reachable.
