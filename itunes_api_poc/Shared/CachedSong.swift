//
//  CachedSong.swift
//  itunes_api_poc
//

import Foundation
import SwiftData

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

    init(from dto: SongDTO, query: String? = nil) {
        self.trackId = dto.trackId
        self.trackName = dto.trackName
        self.artistName = dto.artistName
        self.collectionName = dto.collectionName
        self.artworkUrl = dto.artworkUrl100
        self.previewUrl = dto.previewUrl
        self.collectionId = dto.collectionId
        self.trackTimeMillis = dto.trackTimeMillis
        self.trackNumber = dto.trackNumber
        self.releaseDate = dto.releaseDate
        self.searchQuery = query
        self.lastPlayedAt = nil
        self.cachedAt = Date()
    }

    func toDisplayItem() -> SongDisplayItem {
        SongDisplayItem(
            id: String(trackId),
            trackName: trackName,
            artistName: artistName,
            albumName: collectionName,
            artworkURL: URL(string: artworkUrl),
            previewURL: previewUrl.flatMap { URL(string: $0) },
            collectionId: collectionId
        )
    }
}
