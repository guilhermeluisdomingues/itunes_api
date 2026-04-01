//
//  CacheServiceProtocol.swift
//  itunes_api_poc
//

import Foundation

protocol CacheServiceProtocol: Sendable {
    func saveSongs(_ songs: [SongDTO], for query: String) async throws
    func fetchCachedSongs(for query: String) async throws -> [SongDisplayItem]
    func fetchAlbumSongs(collectionId: Int) async throws -> [SongDisplayItem]
    func addToRecentlyPlayed(_ song: SongDisplayItem) async throws
    func fetchRecentlyPlayed() async throws -> [SongDisplayItem]
}
