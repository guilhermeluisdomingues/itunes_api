# Implementation Plan: iTunes Search App

## Overview

Incremental implementation of an iTunes Search App using Swift 6, SwiftUI, MVVM with `@Observable`, SwiftData caching, protocol-based networking, and AVPlayer audio playback. Tasks build on each other, starting with data models and services, then ViewModels, then Views, and finally wiring everything together with navigation.

## Tasks

- [x] 1. Set up project structure, data models, and core types
  - [x] 1.1 Create the folder structure and core type files
    - Create folders: `Models/`, `Services/`, `ViewModels/`, `Views/` under `itunes_api_poc/`
    - Create `AppRoute` enum in `itunes_api_poc/Models/AppRoute.swift` with cases `songs`, `player(songId:playlist:)`, `album(collectionId:)`
    - Create `ScreenState<T>` enum in `itunes_api_poc/Models/ScreenState.swift` with cases `loading`, `loaded(T)`, `empty`, `error(String)`
    - Create `NetworkError` enum in `itunes_api_poc/Models/NetworkError.swift`
    - _Requirements: 10.1, 13.4, 9.5_

  - [x] 1.2 Create API response models and display items
    - Create `SearchResponse` and `SongDTO` Codable structs in `itunes_api_poc/Models/SearchResponse.swift`
    - Create `SongDisplayItem` and `AlbumDisplayItem` structs in `itunes_api_poc/Models/DisplayItems.swift`
    - Add mapping function from `SongDTO` to `SongDisplayItem`
    - _Requirements: 9.4, 11.1, 11.2_

  - [ ]* 1.3 Write property test for JSON decoding round-trip
    - **Property 12: JSON decoding round-trip**
    - Encode a `SearchResponse` to JSON, decode it back, and verify equivalence
    - **Validates: Requirements 11.3, 15.5**

  - [ ]* 1.4 Write property test for graceful handling of malformed JSON
    - **Property 13: Graceful handling of malformed JSON**
    - Decode malformed JSON payloads into `SearchResponse`/`SongDTO` and verify no crashes, only typed errors or partial results
    - **Validates: Requirements 11.4**

  - [x] 1.5 Create SwiftData persistent model
    - Create `CachedSong` `@Model` class in `itunes_api_poc/Models/CachedSong.swift`
    - Include all fields: `trackId`, `trackName`, `artistName`, `collectionName`, `artworkUrl`, `previewUrl`, `collectionId`, `trackTimeMillis`, `trackNumber`, `releaseDate`, `searchQuery`, `lastPlayedAt`, `cachedAt`
    - Add initializer from `SongDTO`
    - Add conversion to `SongDisplayItem`
    - _Requirements: 4.4, 5.1_

- [x] 2. Checkpoint - Ensure all models compile
  - Ensure all model files compile without errors, ask the user if questions arise.

- [x] 3. Implement service layer protocols and concrete implementations
  - [x] 3.1 Create NetworkServiceProtocol and ITunesNetworkService
    - Define `NetworkServiceProtocol` in `itunes_api_poc/Services/NetworkServiceProtocol.swift`
    - Implement `ITunesNetworkService` in `itunes_api_poc/Services/ITunesNetworkService.swift` using `URLSession`
    - Build search URL with URL-encoded `term`, `media=music`, `entity=song`, `limit`, and `offset` parameters
    - Build lookup URL with `id` parameter for album lookup
    - Decode JSON responses into `SearchResponse`
    - Map `URLSession` errors to typed `NetworkError` cases
    - _Requirements: 9.1, 9.2, 9.3, 9.4, 9.5, 2.2, 8.1_

  - [ ]* 3.2 Write property test for search URL construction
    - **Property 1: Search URL construction**
    - For any non-empty search term, verify the constructed URL contains URL-encoded term, `media=music`, and `entity=song`
    - For any valid collection ID, verify the lookup URL contains the correct `id` parameter
    - **Validates: Requirements 2.2, 8.1**

  - [x] 3.3 Create CacheServiceProtocol and SwiftDataCacheService
    - Define `CacheServiceProtocol` in `itunes_api_poc/Services/CacheServiceProtocol.swift`
    - Implement `SwiftDataCacheService` in `itunes_api_poc/Services/SwiftDataCacheService.swift`
    - Implement `saveSongs`, `fetchCachedSongs(for:)`, `fetchAlbumSongs(collectionId:)`, `addToRecentlyPlayed`, `fetchRecentlyPlayed`
    - Use SwiftData `ModelContainer` and `ModelContext` with Swift concurrency
    - _Requirements: 4.1, 4.2, 4.3, 4.4, 5.1, 5.2, 5.3_

  - [ ]* 3.4 Write property test for cache round-trip
    - **Property 6: Cache round-trip**
    - Save an array of `SongDTO` objects to cache, fetch them back, and verify all fields are equivalent
    - **Validates: Requirements 4.1, 4.4, 5.3**

  - [ ]* 3.5 Write property test for recently played sort order
    - **Property 8: Recently played sort order**
    - Add songs with distinct timestamps, fetch recently played, and verify descending order by `lastPlayedAt`
    - **Validates: Requirements 5.2**

  - [x] 3.6 Create AudioServiceProtocol and AVPlayerAudioService
    - Define `AudioServiceProtocol` in `itunes_api_poc/Services/AudioServiceProtocol.swift`
    - Implement `AVPlayerAudioService` in `itunes_api_poc/Services/AVPlayerAudioService.swift` using `AVPlayer`
    - Implement `play(url:)`, `pause()`, `seek(to:)`, `stop()`
    - Observe playback time and duration via `AVPlayer` time observation APIs
    - _Requirements: 6.3, 6.4, 6.6, 6.7_

- [x] 4. Checkpoint - Ensure all services compile and mock implementations are possible
  - Ensure all service protocols and implementations compile, ask the user if questions arise.

- [x] 5. Implement ViewModels
  - [x] 5.1 Implement SplashViewModel
    - Create `itunes_api_poc/ViewModels/SplashViewModel.swift`
    - Use `@Observable` macro, inject `CacheServiceProtocol`
    - Implement `initialize()` async method that checks cache readiness and sets `isReady = true`
    - _Requirements: 1.1, 1.2, 1.3, 10.1, 10.3_

  - [x] 5.2 Implement SongsViewModel
    - Create `itunes_api_poc/ViewModels/SongsViewModel.swift`
    - Use `@Observable` macro, inject `NetworkServiceProtocol` and `CacheServiceProtocol`
    - Implement `search()` — fetch from cache first, then network, update state
    - Implement `loadNextPage()` — increment offset, append results
    - Implement `refresh()` — reset offset, re-fetch from network
    - Implement `loadRecentlyPlayed()` — fetch from cache when no search query
    - Manage `state`, `searchText`, `recentlyPlayed`, `isLoadingMore`, `selectedSongForOptions`
    - _Requirements: 2.1, 2.3, 2.4, 2.5, 3.1, 3.2, 3.3, 3.4, 4.2, 5.2, 5.4, 12.1, 12.2, 12.3, 13.1_

  - [ ]* 5.3 Write property tests for SongsViewModel
    - **Property 3: Error state transition** — verify any `NetworkError` transitions state to `.error` with non-empty message
    - **Validates: Requirements 2.4, 9.5, 13.3**
    - **Property 4: Pagination offset calculation** — verify first request uses offset=0, subsequent uses offset=k+n, refresh resets to 0
    - **Validates: Requirements 3.1, 3.2, 12.1**
    - **Property 5: Pagination termination** — verify `hasMorePages` is false when resultCount < pageSize
    - **Validates: Requirements 3.4**
    - **Property 2: API results to display items mapping** — verify SongDTO to SongDisplayItem preserves all fields
    - **Validates: Requirements 2.3, 6.2, 7.2, 8.2, 12.2**

  - [x] 5.4 Implement PlayerViewModel
    - Create `itunes_api_poc/ViewModels/PlayerViewModel.swift`
    - Use `@Observable` macro, inject `AudioServiceProtocol` and `CacheServiceProtocol`
    - Implement `togglePlayback()` — play/pause toggle, add to recently played on play
    - Implement `seek(to:)` — delegate to audio service
    - Implement `skipForward()` / `skipBackward()` — wrap-around navigation in playlist
    - Track `isPlaying`, `currentTime`, `duration`, `playlist`, `currentIndex`
    - _Requirements: 6.2, 6.3, 6.4, 6.5, 6.6, 6.7, 5.1_

  - [ ]* 5.5 Write property tests for PlayerViewModel
    - **Property 9: Play/pause toggle** — verify togglePlayback involution: toggling twice returns to original state
    - **Validates: Requirements 6.3**
    - **Property 10: Timeline bounds invariant** — verify 0 <= currentTime <= duration after any seek
    - **Validates: Requirements 6.4, 6.6**
    - **Property 11: Skip navigation** — verify skipForward sets index to (i+1)%n and skipBackward to (i-1+n)%n
    - **Validates: Requirements 6.5**

  - [ ]* 5.6 Write property test for recently played addition
    - **Property 7: Recently played addition**
    - After playing a song, verify the recently played list contains it with a non-nil `lastPlayedAt` timestamp within the expected time range
    - **Validates: Requirements 5.1**

  - [x] 5.7 Implement AlbumViewModel
    - Create `itunes_api_poc/ViewModels/AlbumViewModel.swift`
    - Use `@Observable` macro, inject `NetworkServiceProtocol` and `CacheServiceProtocol`
    - Implement `loadAlbum()` — fetch from network, fall back to cache on error
    - Map results to `AlbumDisplayItem`
    - _Requirements: 8.1, 8.2, 8.4, 13.2_

- [x] 6. Checkpoint - Ensure all ViewModels compile and unit tests pass
  - Ensure all ViewModel files compile without errors, ask the user if questions arise.

- [x] 7. Implement Views
  - [x] 7.1 Implement SplashView
    - Create `itunes_api_poc/Views/SplashView.swift`
    - Display app branding and a `ProgressView` loading indicator
    - Call `splashViewModel.initialize()` on appear
    - Transition to Songs screen when `isReady` becomes true
    - Apply Liquid Glass visual style (iOS 26)
    - _Requirements: 1.1, 1.2_

  - [x] 7.2 Implement SongsView
    - Create `itunes_api_poc/Views/SongsView.swift`
    - Add `.searchable` modifier for the search bar
    - Switch on `ScreenState` to render loading, loaded, empty, and error states
    - Display song list with artwork (async image), title, artist name
    - Add pagination trigger near bottom of list calling `loadNextPage()`
    - Show loading indicator at bottom while `isLoadingMore` is true
    - Display `recentlyPlayed` section when no search query is active
    - Add `.refreshable` modifier for pull-to-refresh calling `refresh()`
    - Add long-press gesture to present More Options sheet
    - Add accessibility labels for song items and search bar
    - Support Dynamic Type for all text
    - Use SF Symbols for icons, native SwiftUI components only
    - _Requirements: 2.1, 2.3, 2.4, 2.5, 3.2, 3.3, 5.2, 5.4, 12.1, 12.2, 12.3, 13.1, 14.1, 14.2, 14.4_

  - [x] 7.3 Implement PlayerView
    - Create `itunes_api_poc/Views/PlayerView.swift`
    - Display song title, artist name, album name, album artwork
    - Add play/pause button bound to `togglePlayback()`
    - Add timeline slider bound to `currentTime` / `duration` with seek support
    - Add skip forward/backward buttons bound to `skipForward()` / `skipBackward()`
    - Add accessibility labels and hints for all playback controls
    - Support Dynamic Type for all text
    - Use SF Symbols for playback icons
    - Apply Liquid Glass visual style
    - _Requirements: 6.1, 6.2, 6.3, 6.4, 6.5, 6.6, 6.7, 14.1, 14.2, 14.3_

  - [x] 7.4 Implement AlbumView
    - Create `itunes_api_poc/Views/AlbumView.swift`
    - Switch on `ScreenState` to render loading, loaded, and error states
    - Display album name, artist name, artwork, and list of songs
    - Tap song to navigate to Player screen
    - Add accessibility labels
    - Support Dynamic Type
    - _Requirements: 8.2, 8.3, 8.4, 13.2, 14.1, 14.2_

  - [x] 7.5 Implement MoreOptionsSheet
    - Create `itunes_api_poc/Views/MoreOptionsSheet.swift`
    - Display song title, artist name, album artwork
    - Provide "View Album" option that navigates to Album screen
    - Dismiss on tap outside or swipe down (native sheet behavior)
    - _Requirements: 7.1, 7.2, 7.3, 7.4_

- [x] 8. Checkpoint - Ensure all views compile
  - Ensure all view files compile without errors, ask the user if questions arise.

- [x] 9. Wire navigation and app entry point
  - [x] 9.1 Set up NavigationStack and app routing
    - Update `itunes_api_pocApp.swift` to create `ModelContainer` for SwiftData
    - Set up `NavigationStack` with `NavigationPath`
    - Create service instances and inject into ViewModels
    - Route `AppRoute` cases to corresponding views using `.navigationDestination`
    - Start with `SplashView` as the root
    - _Requirements: 1.2, 6.1, 8.3, 9.2, 9.6, 10.1, 10.4_

  - [x] 9.2 Wire More Options sheet presentation
    - Present `MoreOptionsSheet` as a `.sheet` modifier on `SongsView`
    - Pass `selectedSongForOptions` binding to control presentation
    - Wire "View Album" action to push `album(collectionId:)` route
    - _Requirements: 7.1, 7.3_

- [x] 10. Final checkpoint - Ensure all tests pass and app compiles
  - Ensure all files compile, all tests pass, and navigation flows work end-to-end. Ask the user if questions arise.

## Notes

- Tasks marked with `*` are optional and can be skipped for faster MVP
- Each task references specific requirements for traceability
- Checkpoints ensure incremental validation
- Property tests validate universal correctness properties from the design document
- Unit tests validate specific examples and edge cases
- All code uses Swift 6, SwiftUI, `@Observable`, SwiftData, and Swift concurrency
- SF Symbols are used exclusively for icons; no third-party image assets
- Liquid Glass visual style targets iOS 26
