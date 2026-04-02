//
//  MockCacheService.swift
//  itunes_api_pocTests
//

import Foundation
@testable import itunes_api_poc

@MainActor
final class MockCacheService: CacheServiceProtocol, @unchecked Sendable {
    var savedSongs: [SongDTO] = []
    var cachedSongs: [String: [SongDisplayItem]] = [:]
    var albumSongs: [Int: [SongDisplayItem]] = [:]
    var recentlyPlayed: [SongDisplayItem] = []

    func saveSongs(_ songs: [SongDTO], for query: String) async throws {
        savedSongs.append(contentsOf: songs)
        cachedSongs[query] = songs.map { $0.toDisplayItem() }
    }

    func fetchCachedSongs(for query: String) async throws -> [SongDisplayItem] {
        cachedSongs[query] ?? []
    }

    func fetchAlbumSongs(collectionId: Int) async throws -> [SongDisplayItem] {
        albumSongs[collectionId] ?? []
    }

    func addToRecentlyPlayed(_ song: SongDisplayItem) async throws {
        recentlyPlayed.removeAll { $0.id == song.id }
        recentlyPlayed.insert(song, at: 0)
    }

    func fetchRecentlyPlayed() async throws -> [SongDisplayItem] {
        recentlyPlayed
    }

    // Test helpers
    func setAlbumSongs(collectionId: Int, songs: [SongDisplayItem]) {
        albumSongs[collectionId] = songs
    }
}
