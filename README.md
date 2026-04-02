# iTunes Search App

An iOS app that searches the Apple iTunes API for songs, plays previews, and browses album track listings.

## Requirements

- Xcode 26 beta or later
- iOS 26 SDK
- Swift 6

## Running

1. Open `itunes_api_poc.xcodeproj`
2. Select an iOS 26 simulator or device
3. ⌘R

## Tests

1. Select the `itunes_api_pocTests` scheme
2. ⌘U

Tests use Swift Testing (`@Test`, `#expect`) with mock implementations of all service protocols.

## Architecture

MVVM with `@Observable` ViewModels, all isolated to `@MainActor`. Feature-based folder structure.

Services use protocol abstraction — `NetworkServiceProtocol`, `CacheServiceProtocol`, `AudioServiceProtocol` — so implementations are replaceable and testable via mocks.

`AppFlow` is a navigation coordinator, not a screen. It owns the `NavigationPath` and routes between features. No ViewModel — it's infrastructure, not business logic.

## Screens

- **Splash** — preloads cached recently played songs, transitions to Songs screen
- **Songs** — search with pagination, recently played list, pull-to-refresh, custom Liquid Glass search bar
- **Player** — play/pause, seek, skip forward/backward, repeat, auto-advance (album and recently played playlists)
- **Album** — track listing with tap-to-play, high-res artwork
- **More Options** — compact bottom sheet with "View Album" action

## Key Decisions

**Swift 6 strict concurrency**: All `@Observable` classes use `@MainActor`. All value types crossing isolation boundaries conform to `Sendable`. `AVPlayerAudioService` uses `Task { @MainActor in }` for KVO and notification callbacks instead of `MainActor.assumeIsolated`.

**Singleton services**: `SwiftDataCacheService.shared` and `AVPlayerAudioService.shared` are singletons. The cache needs a shared `ModelContainer`; the audio service needs a single `AVPlayer` instance. `ITunesNetworkService` is stateless — created locally per ViewModel, no singleton needed.

**`@ModelActor` for SwiftData**: All cache operations run on a dedicated actor. Methods return `Sendable` structs (`SongDisplayItem`), never `@Model` objects, to avoid data races.

**No `SplashViewModel`**: The splash screen is simple enough that the view handles the cache fetch directly via `.task` and calls back to the app when done. No ViewModel overhead for a single async call.

**No `AppFlowViewModel`**: AppFlow is a navigation coordinator with no business logic. Adding a ViewModel would be a wrapper around `NavigationPath` with no real benefit.

**Custom search bar over `.searchable`**: iOS 26 defaults `.searchable` to the bottom of the screen. We use a custom `GlassSearchBar` component with Liquid Glass styling, placed as a list row that scrolls with content. A magnifier toolbar button appears when scrolled away.

**Image caching**: Two-tier cache (in-memory `NSCache` + disk in Caches directory). `AsyncImage` doesn't cache, so `CachedAsyncImage` loads from disk synchronously on appear for instant display. High-res artwork (600x600) for player and album header, 100x100 for list thumbnails.

**Playlist behavior**: No wrap-around — skip buttons disable at boundaries. Auto-advance (play next song automatically) is enabled for album and recently played playlists, disabled for search results.

**Offline-first**: Search results are cached by query in SwiftData. Recently played songs persist across launches. Album view falls back to cached songs on network failure.

## Project Structure

```
itunes_api_poc/
├── itunes_api_pocApp.swift
├── AppFlow.swift
├── AppRoute.swift
├── Features/
│   ├── Splash/
│   ├── Songs/
│   ├── Player/
│   ├── Album/
│   └── MoreOptions/
├── Components/
│   ├── GlassSearchBar.swift
│   ├── CachedAsyncImage.swift
│   └── MoreOptionsSheet.swift
├── Services/
│   ├── ITunesNetworkService.swift
│   ├── SwiftDataCacheService.swift
│   ├── AVPlayerAudioService.swift
│   └── CachedSong.swift
└── Shared/
    ├── SearchResponse.swift
    ├── DisplayItems.swift
    ├── ScreenState.swift
    └── NetworkError.swift

itunes_api_pocTests/
├── Mocks/
└── *ViewModelTests.swift, NetworkServiceTests.swift
```

## Future Work

**Now Playing Bar**: A persistent mini-player at the bottom of the app that keeps playback alive across navigation. The `PlayerViewModel` would be retained at the app level, and tapping the bar would re-open the full player. Familiar pattern from Apple Music and Spotify — reduces friction between browsing and listening.
