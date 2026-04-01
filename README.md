# iTunes Search App

An iOS app built with Swift 6 and SwiftUI that lets users search the Apple iTunes Search API for songs, browse results with pagination, play song previews, and view album track listings.

## Requirements

- Xcode 26 beta or later
- iOS 26 SDK
- Swift 6

## Running the App

1. Open `itunes_api_poc.xcodeproj` in Xcode
2. Select an iOS 26 simulator or device
3. Build and run (⌘R)

## Running Tests

1. Open `itunes_api_poc.xcodeproj` in Xcode
2. Add a test target if not present: File → New → Target → Unit Testing Bundle (name: `itunes_api_pocTests`)
3. Add all files from the `itunes_api_pocTests/` directory to the test target
4. Run tests with ⌘U

Tests use Swift Testing framework (`@Test`, `#expect`) with mock implementations of all service protocols.

## Architecture

- **MVVM** with `@Observable` ViewModels isolated to `@MainActor`
- **SwiftData** for offline-first caching via `@ModelActor`
- **Protocol-based networking** — `NetworkServiceProtocol` abstracts API calls, replaceable without affecting other layers
- **AVPlayer** for audio preview playback
- **Feature-based folder structure**
- **Swift 6 data-race safety** — explicit `Sendable` conformances, `@MainActor` isolation, no `@unchecked Sendable` without justification

## Project Structure

```
itunes_api_poc/
├── itunes_api_pocApp.swift       # App entry point
├── AppFlow.swift                 # Navigation, service creation, routing
├── AppRoute.swift                # Route enum (Sendable, Hashable)
├── Features/
│   ├── Splash/                   # Launch screen + cache preload
│   ├── Songs/                    # Search, pagination, recently played
│   ├── Player/                   # Playback controls, timeline, repeat, auto-advance
│   ├── Album/                    # Album track listing
│   └── MoreOptions/              # Song context bottom sheet
├── Components/
│   ├── GlassSearchBar.swift      # Liquid Glass search field
│   ├── CachedAsyncImage.swift    # Two-tier image cache (memory + disk)
│   └── MoreOptionsSheet.swift    # Compact bottom sheet
├── Services/
│   ├── NetworkServiceProtocol    # Abstraction for API calls
│   ├── ITunesNetworkService      # Concrete URLSession implementation
│   ├── CacheServiceProtocol      # Abstraction for persistence
│   ├── SwiftDataCacheService     # SwiftData @ModelActor implementation
│   ├── AudioServiceProtocol      # Abstraction for playback
│   └── AVPlayerAudioService      # AVPlayer implementation
└── Shared/
    ├── SearchResponse.swift      # API response models (Codable, Sendable)
    ├── DisplayItems.swift        # View-layer display models
    ├── CachedSong.swift          # SwiftData @Model
    ├── ScreenState.swift         # Generic state enum
    └── NetworkError.swift        # Typed error enum

itunes_api_pocTests/
├── Mocks/
│   ├── MockNetworkService.swift
│   ├── MockCacheService.swift
│   ├── MockAudioService.swift
│   └── TestData.swift
├── SongsViewModelTests.swift
├── PlayerViewModelTests.swift
├── AlbumViewModelTests.swift
└── NetworkServiceTests.swift
```

## Key Features

- Song search with iTunes API and infinite scroll pagination
- Offline-first: cached results and recently played songs via SwiftData
- Song preview playback with play/pause, seek, skip forward/backward
- Repeat mode and auto-advance (album and recently played playlists)
- Album view with track listing
- High-resolution album artwork (600x600)
- Two-tier image caching (memory + disk)
- Custom Liquid Glass search bar (iOS 26)
- Pull-to-refresh
- Error/empty/loading state handling via `ScreenState<T>` enum
- Accessibility labels on all interactive elements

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
