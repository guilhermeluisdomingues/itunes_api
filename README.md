# iTunes Search App

An iOS app built with Swift 6 and SwiftUI that lets users search the Apple iTunes Search API for songs, browse results with pagination, play song previews, and view album track listings.

## Architecture

- **MVVM** with `@Observable` ViewModels
- **SwiftData** for offline-first caching
- **Protocol-based networking** for testability
- **AVPlayer** for audio preview playback
- **Feature-based folder structure**

## Project Structure

```
itunes_api_poc/
├── itunes_api_pocApp.swift    # App entry point
├── AppFlow.swift              # Navigation, service creation, routing
├── AppRoute.swift             # Route enum
├── Features/
│   ├── Splash/                # Launch screen
│   ├── Songs/                 # Search + recently played
│   ├── Player/                # Song playback
│   ├── Album/                 # Album track listing
│   └── MoreOptions/           # Song context sheet
├── Components/
│   ├── GlassSearchBar.swift   # Liquid Glass search field
│   └── CachedAsyncImage.swift # Image caching component
├── Services/                  # Network, cache, audio protocols + implementations
└── Shared/                    # Models, DTOs, enums
```

## Future Implementations

### Now Playing Bar

A persistent mini-player bar displayed at the bottom of the app when a song is playing. When the user dismisses the full player view, playback would continue in the background and the Now Playing bar would remain visible across all screens.

**How it would work:**
- A compact bar (artwork thumbnail, song title, artist, play/pause button) anchored to the bottom edge of the app, above the safe area
- Tapping the bar would re-open the full-screen player modal
- The `PlayerViewModel` would be retained at the app level so playback state persists across navigation
- The bar would animate in/out as playback starts and stops
- It would overlay on top of all screens (Songs, Album, etc.) using a `ZStack` in `AppFlow`

**UX benefits:**
- Users can browse and search while music continues playing
- Quick access to playback controls without opening the full player
- Familiar pattern from Apple Music, Spotify, and other music apps
- Reduces friction when switching between discovery and listening
