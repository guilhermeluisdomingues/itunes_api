---
inclusion: auto
---

# SwiftData Cache Guidelines

When implementing or reviewing SwiftData-based caching in this project, follow these patterns strictly. SwiftData has specific concurrency constraints that differ from Core Data and require careful handling in Swift 6.

## Core Principles

- SwiftData `@Model` objects are NOT `Sendable` and MUST NOT cross actor boundaries.
- `ModelContainer` IS `Sendable` and can be safely passed between actors.
- `ModelContext` is NOT `Sendable` — each actor must create its own context.
- Use `@ModelActor` for all background data operations. It automatically creates a `ModelContext` bound to the actor's executor.

## @ModelActor Pattern

The `@ModelActor` macro is the correct way to perform SwiftData operations off the main thread:

```swift
@ModelActor
actor DataService {
    func fetchItems() throws -> [ItemDTO] {
        let descriptor = FetchDescriptor<Item>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        let models = try modelContext.fetch(descriptor)
        return models.map { ItemDTO(from: $0) } // Convert to Sendable type before returning
    }
}
```

Key rules:
- `@ModelActor` provides `modelContainer` and `modelContext` automatically.
- Initialize with `init(modelContainer:)` — pass the container, not a context.
- The actor creates its own `ModelContext` internally.

## CRITICAL: Never Return @Model Objects

`@Model` classes are bound to the actor where they were created. Returning them from a `@ModelActor` causes data races.

DO:
```swift
// Return Sendable value types (structs, primitives, PersistentIdentifier)
func fetchSongs() throws -> [SongDisplayItem] {
    let models = try modelContext.fetch(descriptor)
    return models.map { $0.toDisplayItem() } // Struct is Sendable
}
```

DO NOT:
```swift
// Never return @Model objects from a ModelActor
func fetchSongs() throws -> [CachedSong] { // CachedSong is @Model — NOT Sendable
    return try modelContext.fetch(descriptor)
}
```

If you need to reference a specific model later, return its `PersistentIdentifier`:
```swift
func fetchIdentifiers() throws -> [PersistentIdentifier] {
    return try modelContext.fetchIdentifiers(descriptor)
}
```

## FetchDescriptor and Predicates

- `FetchDescriptor` is not `Sendable`. Create it inside the actor method, not outside.
- `#Predicate` captures values — ensure captured values are `Sendable` (use `let` bindings for variables):

```swift
func fetch(for query: String) throws -> [SongDisplayItem] {
    let predicate = #Predicate<CachedSong> { $0.searchQuery == query }
    let descriptor = FetchDescriptor<CachedSong>(predicate: predicate)
    let results = try modelContext.fetch(descriptor)
    return results.map { $0.toDisplayItem() }
}
```

## ModelContainer Setup

Create the `ModelContainer` once at the app level and pass it to all actors:

```swift
let container = try ModelContainer(for: CachedSong.self)
let cacheService = SwiftDataCacheService(modelContainer: container)
```

For SwiftUI, attach it to the view hierarchy:
```swift
.modelContainer(container)
```

## @Model Design for Caching

When designing `@Model` classes for caching:

- Use `@Attribute(.unique)` for natural keys (e.g., `trackId`) to enable upsert behavior.
- Add metadata fields: `cachedAt` (timestamp), `searchQuery` (association), `lastPlayedAt` (ordering).
- Keep `@Model` classes simple — no computed properties that depend on external state.
- Add conversion methods to Sendable DTOs: `func toDisplayItem() -> SongDisplayItem`.
- Add initializers from API DTOs: `init(from dto: SongDTO)`.

## Offline-First Pattern

The cache-first, network-second pattern:

1. Check cache first — return cached data immediately if available.
2. Fetch from network in parallel or after cache miss.
3. Save network results to cache.
4. Update UI with fresh data.

```swift
// In ViewModel
func search() async {
    // 1. Try cache
    let cached = try? await cacheService.fetchCachedSongs(for: query)
    if let cached, !cached.isEmpty {
        state = .loaded(cached)
    }
    
    // 2. Fetch from network
    let response = try await networkService.searchSongs(term: query, ...)
    
    // 3. Save to cache
    try? await cacheService.saveSongs(response.results, for: query)
    
    // 4. Update UI
    state = .loaded(response.results.map { $0.toDisplayItem() })
}
```

## Save Operations

- Always call `modelContext.save()` explicitly after mutations.
- For upsert: fetch by unique key first, update if exists, insert if not.
- Batch inserts: iterate and insert, then save once at the end.

```swift
func saveSongs(_ songs: [SongDTO], for query: String) throws {
    for dto in songs {
        let trackId = dto.trackId
        let predicate = #Predicate<CachedSong> { $0.trackId == trackId }
        let existing = try modelContext.fetch(FetchDescriptor(predicate: predicate))
        
        if let cached = existing.first {
            // Update existing
            cached.trackName = dto.trackName
            cached.cachedAt = Date()
        } else {
            // Insert new
            modelContext.insert(CachedSong(from: dto, query: query))
        }
    }
    try modelContext.save()
}
```

## Testing SwiftData

For unit tests, use in-memory containers:

```swift
let config = ModelConfiguration(isStoredInMemoryOnly: true)
let container = try ModelContainer(for: CachedSong.self, configurations: config)
let service = SwiftDataCacheService(modelContainer: container)
```

Alternatively, use a mock actor that conforms to `CacheServiceProtocol` without SwiftData:

```swift
actor MockCacheService: CacheServiceProtocol {
    var recentlyPlayed: [SongDisplayItem] = []
    // ... simple in-memory storage
}
```

## Common Mistakes

- Returning `@Model` objects from `@ModelActor` — causes data races.
- Creating `ModelContext` on the main thread and using it in a background actor.
- Not calling `modelContext.save()` after mutations.
- Using `@unchecked Sendable` on `@Model` classes — this hides real concurrency bugs.
- Passing `FetchDescriptor` across actor boundaries — create it locally instead.
- Forgetting `@Attribute(.unique)` on natural keys — leads to duplicate entries.

## Review Checklist

Before committing SwiftData code:
1. All `@ModelActor` methods return `Sendable` types (structs, primitives, `PersistentIdentifier`), never `@Model` objects.
2. `ModelContainer` is created once and shared; `ModelContext` is per-actor.
3. `FetchDescriptor` and `#Predicate` are created inside actor methods.
4. `modelContext.save()` is called after all mutations.
5. `@Attribute(.unique)` is used for natural keys.
6. Tests use in-memory containers or mock actors.
