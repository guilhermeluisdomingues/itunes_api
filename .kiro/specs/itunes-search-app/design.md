# Design Document: iTunes Search App

## Overview

This design describes an iOS application built with Swift 6 and SwiftUI that allows users to search the Apple iTunes Search API for songs, browse results with infinite scroll pagination, play song previews with full playback controls, and view album track listings. The app follows MVVM architecture with `@Observable` ViewModels, uses SwiftData for offline-first caching, Swift concurrency (`async/await`) for all asynchronous work, and a protocol-based network abstraction layer for testability.

The app consists of five UI surfaces:
1. **Splash Screen** — branded launch screen with loading indicator, transitions to Songs Screen
2. **Songs Screen (Home)** — search bar, paginated results list, recently played songs
3. **Player Screen** — song details, artwork, play/pause, seek, skip forward/backward
4. **Album Screen** — album metadata and track listing
5. **More Options Sheet** — contextual bottom sheet with album navigation

### Key Design Decisions

| Decision | Rationale |
|---|---|
| Liquid Glass visual style | iOS 26 design language, native glass effects on chrome elements |
| SF Symbols for all icons | Consistent with system design, no custom icon assets needed |
| Native SwiftUI components only | `List`, `.searchable`, `Slider`, `AsyncImage` — no custom reimplementations |
| `@Observable` macro over `ObservableObject` | Swift 6 / iOS 17+ best practice, finer-grained observation |
| SwiftData over Core Data | Modern persistence aligned with Swift concurrency, less boilerplate |
| Protocol-based networking | Enables mock injection for unit tests, decouples transport from business logic |
| Explicit state enum (`ScreenState`) | Eliminates ambiguous UI states, maps 1:1 to view rendering |
| `AVPlayer` for audio preview | Native framework, supports streaming of iTunes 30-second previews |
| NavigationStack-based routing | Declarative navigation, supports deep linking and back stack management |

## UX Design Guidelines

### Visual Style: Liquid Glass

All UI surfaces must adopt the iOS 26 Liquid Glass design language:
- Use `.glassEffect()` modifier on toolbars, tab bars, and navigation bars to achieve the translucent, depth-aware glass appearance
- Apply `.containerBackground` with `.ultraThinMaterial` for sheet presentations (More Options bottom sheet)
- Leverage system-provided Liquid Glass styling on `NavigationStack`, `TabView`, and `.sheet` — these adopt the glass aesthetic automatically on iOS 26+
- Avoid opaque solid-color backgrounds on chrome elements; let the glass blur and tint adapt to underlying content
- Use `.glassMaterial` for custom floating controls (e.g., the player mini-bar if added)

### Iconography: SF Symbols Only

All icons in the app must come from Apple's SF Symbols library. No custom image assets for icons.

| Context | SF Symbol Name |
|---|---|
| Play | `play.fill` |
| Pause | `pause.fill` |
| Skip Forward | `forward.fill` |
| Skip Backward | `backward.fill` |
| Search | `magnifyingglass` |
| More Options | `ellipsis.circle` |
| Album | `music.note.list` |
| Recently Played | `clock.arrow.circlepath` |
| Error / Retry | `arrow.clockwise` |
| Empty State | `music.note` |

Use `Image(systemName:)` exclusively. Apply `.symbolRenderingMode(.hierarchical)` or `.symbolRenderingMode(.palette)` where appropriate for visual depth.

### Native Components

All UI must be built with native SwiftUI components — no custom reimplementations of standard controls:

- **Lists**: Use `List` with `ForEach` for song lists, album track lists, and recently played. Use `.listStyle(.plain)` or `.listStyle(.insetGrouped)` as appropriate.
- **Search**: Use `.searchable(text:)` modifier on `NavigationStack` for the search bar — this integrates natively with pull-to-search and cancel behavior.
- **Buttons**: Use `Button` with standard label styles. Use `.buttonStyle(.bordered)` or `.buttonStyle(.borderedProminent)` for primary actions.
- **Sheets**: Use `.sheet(item:)` for the More Options bottom sheet with `presentationDetents([.medium])`.
- **Navigation**: Use `NavigationStack` with `NavigationLink(value:)` and `.navigationDestination(for:)`.
- **Progress**: Use `ProgressView()` for loading indicators.
- **Slider**: Use `Slider` for the playback timeline seek control.
- **AsyncImage**: Use `AsyncImage(url:)` for loading album artwork from URLs.
- **Pull-to-Refresh**: Use `.refreshable { }` modifier on the song list.

## Architecture

The app follows a layered MVVM architecture with clear dependency flow:

```mermaid
graph TD
    subgraph View Layer
        SplashView
        SongsView
        PlayerView
        AlbumView
        MoreOptionsSheet
    end

    subgraph ViewModel Layer
        SplashViewModel
        SongsViewModel
        PlayerViewModel
        AlbumViewModel
    end

    subgraph Service Layer
        NetworkService["NetworkService (protocol)"]
        AudioService["AudioService"]
        CacheService["CacheService (SwiftData)"]
    end

    subgraph Data Layer
        iTunesAPI["iTunes Search API"]
        SwiftDataStore["SwiftData ModelContainer"]
    end

    SplashView --> SplashViewModel
    SongsView --> SongsViewModel
    PlayerView --> PlayerViewModel
    AlbumView --> AlbumViewModel
    MoreOptionsSheet --> SongsViewModel

    SplashViewModel --> CacheService
    SongsViewModel --> NetworkService
    SongsViewModel --> CacheService
    PlayerViewModel --> AudioService
    PlayerViewModel --> CacheService
    AlbumViewModel --> NetworkService
    AlbumViewModel --> CacheService

    NetworkService --> iTunesAPI
    CacheService --> SwiftDataStore
```

### Dependency Flow

- Views depend only on their ViewModel (via `@Observable` binding)
- ViewModels depend on service protocols, never on concrete implementations
- Services encapsulate external dependencies (network, persistence, audio)
- ViewModels never import SwiftUI

### Navigation

```mermaid
graph LR
    Splash --> Songs
    Songs -->|tap song| Player
    Songs -->|long press| MoreOptions
    MoreOptions -->|view album| Album
    Album -->|tap song| Player
    Player -->|skip fwd/back| Player
```

Navigation uses `NavigationStack` with a path-based approach. A `NavigationPath` is managed at the app level, and each destination is represented by a `Hashable` route enum.

## Components and Interfaces

### Route Enum

```swift
enum AppRoute: Hashable {
    case songs
    case player(songId: String, playlist: [String]) // songId + sibling IDs for skip
    case album(collectionId: Int)
}
```

### Network Layer Protocol

```swift
protocol NetworkServiceProtocol: Sendable {
    func searchSongs(term: String, limit: Int, offset: Int) async throws -> SearchResponse
    func lookupAlbum(collectionId: Int) async throws -> SearchResponse
}
```

A concrete `ITunesNetworkService` implements this protocol using `URLSession`. All errors are surfaced as a typed `NetworkError` enum.

```swift
enum NetworkError: Error, Equatable {
    case invalidURL
    case requestFailed(statusCode: Int)
    case decodingFailed
    case noConnection
    case unknown(String)
}
```

### Cache Service

```swift
protocol CacheServiceProtocol: Sendable {
    func saveSongs(_ songs: [Song]) async throws
    func fetchCachedSongs(for query: String) async throws -> [Song]
    func fetchAlbumSongs(collectionId: Int) async throws -> [Song]
    func addToRecentlyPlayed(_ song: Song) async throws
    func fetchRecentlyPlayed() async throws -> [Song]
}
```

Implemented by `SwiftDataCacheService` backed by a `ModelContainer`.

### Audio Service

```swift
protocol AudioServiceProtocol: AnyObject {
    var isPlaying: Bool { get }
    var currentTime: TimeInterval { get }
    var duration: TimeInterval { get }
    func play(url: URL) async
    func pause()
    func seek(to time: TimeInterval)
    func stop()
}
```

Implemented by `AVPlayerAudioService` wrapping `AVPlayer`.

### ViewModels

#### SplashViewModel

```swift
@Observable
final class SplashViewModel {
    var isReady: Bool = false
    private let cacheService: CacheServiceProtocol

    func initialize() async { ... }
}
```

Checks cache readiness, sets `isReady = true` to trigger navigation.

#### SongsViewModel

```swift
@Observable
final class SongsViewModel {
    var state: ScreenState<[SongDisplayItem]> = .loading
    var searchText: String = ""
    var recentlyPlayed: [SongDisplayItem] = []
    var isLoadingMore: Bool = false
    var selectedSongForOptions: SongDisplayItem? = nil

    private let networkService: NetworkServiceProtocol
    private let cacheService: CacheServiceProtocol
    private var currentOffset: Int = 0
    private var hasMorePages: Bool = true
    private let pageSize: Int = 20

    func search() async { ... }
    func loadNextPage() async { ... }
    func refresh() async { ... }
    func loadRecentlyPlayed() async { ... }
}
```

#### PlayerViewModel

```swift
@Observable
final class PlayerViewModel {
    var song: SongDisplayItem
    var isPlaying: Bool = false
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0
    var playlist: [SongDisplayItem]
    var currentIndex: Int

    private let audioService: AudioServiceProtocol
    private let cacheService: CacheServiceProtocol

    func togglePlayback() async { ... }
    func seek(to time: TimeInterval) { ... }
    func skipForward() async { ... }
    func skipBackward() async { ... }
}
```

#### AlbumViewModel

```swift
@Observable
final class AlbumViewModel {
    var state: ScreenState<AlbumDisplayItem> = .loading
    private let collectionId: Int
    private let networkService: NetworkServiceProtocol
    private let cacheService: CacheServiceProtocol

    func loadAlbum() async { ... }
}
```

### Screen State Enum

```swift
enum ScreenState<T> {
    case loading
    case loaded(T)
    case empty
    case error(String)
}
```

Used by all ViewModels to represent the current state of their screen. Views switch on this enum to render the appropriate UI.

### Display Items

ViewModels expose display-oriented structs rather than raw data models:

```swift
struct SongDisplayItem: Identifiable, Hashable {
    let id: String
    let trackName: String
    let artistName: String
    let albumName: String
    let artworkURL: URL?
    let previewURL: URL?
    let collectionId: Int
}

struct AlbumDisplayItem {
    let albumName: String
    let artistName: String
    let artworkURL: URL?
    let songs: [SongDisplayItem]
}
```

## Data Models

### API Response Models (Codable)

```swift
struct SearchResponse: Codable, Equatable {
    let resultCount: Int
    let results: [SongDTO]
}

struct SongDTO: Codable, Equatable {
    let trackId: Int
    let trackName: String
    let artistName: String
    let collectionName: String
    let artworkUrl100: String
    let previewUrl: String?
    let collectionId: Int
    let trackTimeMillis: Int?
    let trackNumber: Int?
    let releaseDate: String?
}
```

`SongDTO` maps directly to the iTunes API JSON response fields. The `Codable` conformance enables round-trip serialization testing.

### SwiftData Persistent Models

```swift
@Model
final class CachedSong {
    @Attribute(.unique) var trackId: Int
    var trackName: String
    var artistName: String
    var collectionName: String
    var artworkUrl: String
    var previewUrl: String?
    var collectionId: Int
    var trackTimeMillis: Int?
    var trackNumber: Int?
    var releaseDate: String?
    var searchQuery: String?
    var lastPlayedAt: Date?
    var cachedAt: Date

    init(from dto: SongDTO, query: String? = nil) { ... }
}
```

`CachedSong` is the SwiftData `@Model` used for persistence. It mirrors `SongDTO` fields and adds:
- `searchQuery` -- associates the song with the search term that returned it
- `lastPlayedAt` -- non-nil when the song has been played, used for recently played ordering
- `cachedAt` -- timestamp for cache freshness

### Data Flow

```mermaid
sequenceDiagram
    participant View
    participant ViewModel
    participant NetworkService
    participant CacheService
    participant iTunesAPI
    participant SwiftData

    View->>ViewModel: search("taylor swift")
    ViewModel->>CacheService: fetchCachedSongs(for: "taylor swift")
    CacheService->>SwiftData: query
    SwiftData-->>CacheService: [CachedSong]
    CacheService-->>ViewModel: [Song] (if available)
    ViewModel-->>View: state = .loaded(cachedResults)
    ViewModel->>NetworkService: searchSongs(term:limit:offset:)
    NetworkService->>iTunesAPI: GET /search?term=...
    iTunesAPI-->>NetworkService: JSON
    NetworkService-->>ViewModel: SearchResponse
    ViewModel->>CacheService: saveSongs(freshResults)
    CacheService->>SwiftData: insert/update
    ViewModel-->>View: state = .loaded(freshResults)
```

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system -- essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

### Property 1: Search URL construction

*For any* non-empty search query string, constructing the iTunes API search URL should produce a URL containing the URL-encoded term, `media=music`, and `entity=song` as query parameters. Similarly, for any valid collection ID, constructing the lookup URL should include the correct `id` parameter.

**Validates: Requirements 2.2, 8.1**

### Property 2: API results to display items mapping

*For any* valid `SearchResponse` containing an array of `SongDTO` objects, mapping them to `SongDisplayItem` values should preserve the track name, artist name, album name, artwork URL, preview URL, and collection ID for every song in the response.

**Validates: Requirements 2.3, 6.2, 7.2, 8.2, 12.2**

### Property 3: Error state transition

*For any* network error returned by the `NetworkServiceProtocol`, the ViewModel state should transition to `.error` with a non-empty descriptive message string. The error message should be derived from the typed `NetworkError` case.

**Validates: Requirements 2.4, 9.5, 13.3**

### Property 4: Pagination offset calculation

*For any* search query and page size `n`, the first request should use `offset=0` and `limit=n`. For any subsequent page load at current offset `k`, the next request should use `offset=k+n`. A refresh should reset the offset to `0`.

**Validates: Requirements 3.1, 3.2, 12.1**

### Property 5: Pagination termination

*For any* search response where `resultCount` is less than the page size, the ViewModel should set `hasMorePages` to `false` and no further page requests should be issued.

**Validates: Requirements 3.4**

### Property 6: Cache round-trip

*For any* array of valid `SongDTO` objects, saving them to the cache and then fetching them back should return song data with equivalent values for all stored fields: title, artist name, album name, artwork URL, preview URL, and collection ID. This applies to both search-cached songs and recently played songs.

**Validates: Requirements 4.1, 4.4, 5.3**

### Property 7: Recently played addition

*For any* song that is played, after the play action completes, the recently played list should contain that song with a non-nil `lastPlayedAt` timestamp. The timestamp should be less than or equal to the current time and greater than or equal to the time the play action was initiated.

**Validates: Requirements 5.1**

### Property 8: Recently played sort order

*For any* set of recently played songs with distinct timestamps, fetching the recently played list should return them in descending order by `lastPlayedAt` (most recent first). Formally: for all consecutive pairs `(songs[i], songs[i+1])` in the result, `songs[i].lastPlayedAt >= songs[i+1].lastPlayedAt`.

**Validates: Requirements 5.2**

### Property 9: Play/pause toggle

*For any* valid song with a preview URL, calling `togglePlayback()` when `isPlaying` is `false` should result in `isPlaying` becoming `true`, and calling `togglePlayback()` when `isPlaying` is `true` should result in `isPlaying` becoming `false`. The toggle is an involution: toggling twice returns to the original state.

**Validates: Requirements 6.3**

### Property 10: Timeline bounds invariant

*For any* playback state, `currentTime` should satisfy `0 <= currentTime <= duration`. After seeking to any position `t` where `0 <= t <= duration`, `currentTime` should equal `t`.

**Validates: Requirements 6.4, 6.6**

### Property 11: Skip navigation

*For any* playlist of length `n > 1` and current index `i`, `skipForward()` should set the current index to `(i + 1) % n` and `skipBackward()` should set the current index to `(i - 1 + n) % n`. The current song should update to `playlist[newIndex]`.

**Validates: Requirements 6.5**

### Property 12: JSON decoding round-trip

*For any* valid `SearchResponse` object (containing a `resultCount` and array of `SongDTO` objects), encoding to JSON and then decoding back should produce an equivalent `SearchResponse`. That is: `decode(encode(response)) == response`.

**Validates: Requirements 11.3, 15.5**

### Property 13: Graceful handling of malformed JSON

*For any* JSON payload that is missing required fields or contains unexpected field types, decoding into `SearchResponse` or `SongDTO` should either return a valid partial result or throw a typed `DecodingError` -- it should never cause a runtime crash.

**Validates: Requirements 11.4**

## Error Handling

### Network Errors

All network failures are captured by the `NetworkError` enum and surfaced through ViewModel state:

| Error Case | User-Facing Behavior |
|---|---|
| `noConnection` | Show offline message, fall back to cached data |
| `requestFailed(statusCode:)` | Show "Something went wrong" with retry option |
| `decodingFailed` | Show generic error with retry option |
| `invalidURL` | Should never occur in production (programming error) |
| `unknown(String)` | Show generic error with retry option |

### Cache Errors

SwiftData operations are wrapped in `do/catch`. If a cache write fails, the app continues with in-memory data and logs the error. If a cache read fails, the ViewModel treats it as an empty cache and proceeds to fetch from the network.

### Audio Errors

If `AVPlayer` fails to load a preview URL, the `AudioService` sets `isPlaying = false` and the `PlayerViewModel` transitions to an error state with a message like "Preview unavailable."

### Retry Strategy

- All error states include a retry action that re-invokes the original operation
- Pull-to-refresh on Songs Screen acts as an implicit retry
- No automatic retry or exponential backoff -- the user controls when to retry

### Graceful Degradation

- Network failure: show cached data if available, error state otherwise
- Cache failure: proceed with network-only mode
- Audio failure: show error on Player Screen, other screens unaffected
- Malformed JSON: typed decoding error, never a crash

## Testing Strategy

### Testing Framework

- Unit Tests: XCTest (built-in)
- Property-Based Tests: [SwiftCheck](https://github.com/typelift/SwiftCheck) -- a QuickCheck-style property-based testing library for Swift
- Minimum iterations: 100 per property test

### Unit Tests

Unit tests cover specific examples, edge cases, and integration points:

- SplashViewModel: `isReady` transitions to `true` after `initialize()` completes
- SongsViewModel: state transitions for search (loading to loaded), empty results, error fallback to cache, pull-to-refresh preserving state on failure
- PlayerViewModel: playback end resets timeline, skip at playlist boundaries
- AlbumViewModel: state transitions, fallback to cache on network error
- NetworkService: URL construction for specific known queries, HTTP error code mapping
- CacheService: save and fetch specific songs, recently played ordering with known timestamps
- JSON Decoding: specific malformed payloads (missing fields, wrong types, empty response)

### Property-Based Tests

Each correctness property from the design is implemented as a single property-based test using SwiftCheck. Tests use `Arbitrary` conformances to generate random inputs.

Generators needed:
- `SongDTO` generator: random valid song data with realistic field values
- `SearchResponse` generator: random result count and array of generated `SongDTO`s
- Search query generator: random non-empty strings including Unicode and special characters
- `NetworkError` generator: random error cases
- Playlist generator: random arrays of `SongDisplayItem` with random current index
- Timestamp generator: random `Date` values for recently played ordering
- Malformed JSON generator: valid JSON with randomly removed or type-swapped fields

Test tagging format -- each property test includes a comment referencing the design property:

```swift
// Feature: itunes-search-app, Property 12: JSON decoding round-trip
```

### Test Organization

```
itunes_api_pocTests/
  ViewModels/
    SplashViewModelTests.swift
    SongsViewModelTests.swift
    PlayerViewModelTests.swift
    AlbumViewModelTests.swift
  Services/
    NetworkServiceTests.swift
    CacheServiceTests.swift
  Models/
    SongDTOTests.swift
    SearchResponseTests.swift
  Properties/
    URLConstructionPropertyTests.swift
    MappingPropertyTests.swift
    PaginationPropertyTests.swift
    CacheRoundTripPropertyTests.swift
    RecentlyPlayedPropertyTests.swift
    PlayerPropertyTests.swift
    JSONRoundTripPropertyTests.swift
  Mocks/
    MockNetworkService.swift
    MockCacheService.swift
    MockAudioService.swift
```

### Mock Strategy

All service protocols have corresponding mock implementations for testing:

- `MockNetworkService`: returns preconfigured responses or throws preconfigured errors
- `MockCacheService`: in-memory dictionary-based storage
- `MockAudioService`: tracks play/pause/seek calls without actual audio playback

ViewModels are tested by injecting mocks and asserting state transitions.
