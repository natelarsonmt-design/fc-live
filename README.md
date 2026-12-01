# FC Live — Frontier Conference on Apple TV

A tvOS app for Frontier Conference sports: live games, scores, schedules,
standings, and news, pulling from fcsports.org. UI modeled on the Plex
Apple TV app (floating sidebar, hero screen, poster rows) with ESPN-style
sports behavior.

## Building (on a Mac)

Written on Windows; the Xcode project is generated on the Mac:

```bash
# one-time setup
brew install xcodegen

cd "FC Live AppleTV/FCLive"
xcodegen                 # generates FCLive.xcodeproj
open FCLive.xcodeproj    # then pick the Apple TV simulator and Run (⌘R)
```

No third-party dependencies — plain SwiftUI + AVKit, tvOS 17+.

### Without XcodeGen

Create a new tvOS App project in Xcode named `FCLive`, delete its template
source files, and drag the `Sources` folder in (check "Copy items if
needed" off, add to the FCLive target).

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
