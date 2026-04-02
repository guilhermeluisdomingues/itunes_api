//
//  SwiftDataCacheService.swift
//  itunes_api_poc
//

import Foundation
import SwiftData

protocol CacheServiceProtocol: Sendable {
    func saveSongs(_ songs: [SongDTO], for query: String) async throws
    func fetchCachedSongs(for query: String) async throws -> [SongDisplayItem]
    func fetchAlbumSongs(collectionId: Int) async throws -> [SongDisplayItem]
    func addToRecentlyPlayed(_ song: SongDisplayItem) async throws
    func fetchRecentlyPlayed() async throws -> [SongDisplayItem]
}

@ModelActor
actor SwiftDataCacheService: CacheServiceProtocol {

    static let shared: SwiftDataCacheService = {
        return SwiftDataCacheService(modelContainer: SwiftDataCacheService.modelContainer)
    }()

    static let modelContainer: ModelContainer = {
        do {
            return try ModelContainer(for: CachedSong.self)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }()

    func saveSongs(_ songs: [SongDTO], for query: String) async throws {
        for dto in songs {
            let trackId = dto.trackId
            let predicate = #Predicate<CachedSong> { $0.trackId == trackId }
            let descriptor = FetchDescriptor<CachedSong>(predicate: predicate)
            let existing = try modelContext.fetch(descriptor)

            if let cachedSong = existing.first {
                cachedSong.trackName = dto.trackName
                cachedSong.artistName = dto.artistName
                cachedSong.collectionName = dto.collectionName
                cachedSong.artworkUrl = dto.artworkUrl100
                cachedSong.previewUrl = dto.previewUrl
                cachedSong.collectionId = dto.collectionId
                cachedSong.trackTimeMillis = dto.trackTimeMillis
                cachedSong.trackNumber = dto.trackNumber
                cachedSong.releaseDate = dto.releaseDate
                cachedSong.searchQuery = query
                cachedSong.cachedAt = Date()
            } else {
                let cachedSong = CachedSong(from: dto, query: query)
                modelContext.insert(cachedSong)
            }
        }
        try modelContext.save()
    }

    func fetchCachedSongs(for query: String) async throws -> [SongDisplayItem] {
        let predicate = #Predicate<CachedSong> { $0.searchQuery == query }
        let descriptor = FetchDescriptor<CachedSong>(predicate: predicate)
        let results = try modelContext.fetch(descriptor)
        return results.map { $0.toDisplayItem() }
    }

    func fetchAlbumSongs(collectionId: Int) async throws -> [SongDisplayItem] {
        let predicate = #Predicate<CachedSong> { $0.collectionId == collectionId }
        let descriptor = FetchDescriptor<CachedSong>(predicate: predicate)
        let results = try modelContext.fetch(descriptor)
        return results.map { $0.toDisplayItem() }
    }

    func addToRecentlyPlayed(_ song: SongDisplayItem) async throws {
        guard let trackId = Int(song.id) else { return }
        let predicate = #Predicate<CachedSong> { $0.trackId == trackId }
        let descriptor = FetchDescriptor<CachedSong>(predicate: predicate)
        let existing = try modelContext.fetch(descriptor)

        if let cachedSong = existing.first {
            cachedSong.lastPlayedAt = Date()
        } else {
            let cachedSong = CachedSong(
                from: SongDTO(
                    trackId: trackId,
                    trackName: song.trackName,
                    artistName: song.artistName,
                    collectionName: song.albumName,
                    artworkUrl100: song.artworkURL?.absoluteString ?? "",
                    previewUrl: song.previewURL?.absoluteString,
                    collectionId: song.collectionId,
                    trackTimeMillis: nil,
                    trackNumber: nil,
                    releaseDate: nil
                )
            )
            cachedSong.lastPlayedAt = Date()
            modelContext.insert(cachedSong)
        }
        try modelContext.save()
    }

    func fetchRecentlyPlayed() async throws -> [SongDisplayItem] {
        let predicate = #Predicate<CachedSong> { $0.lastPlayedAt != nil }
        let descriptor = FetchDescriptor<CachedSong>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.lastPlayedAt, order: .reverse)]
        )
        let results = try modelContext.fetch(descriptor)
        return results.map { $0.toDisplayItem() }
    }
}
