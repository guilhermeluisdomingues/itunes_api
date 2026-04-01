//
//  SearchResponse.swift
//  itunes_api_poc
//

import Foundation

struct SearchResponse: Codable, Equatable, Sendable {
    let resultCount: Int
    let results: [SongDTO]
}

struct SongDTO: Codable, Equatable, Sendable {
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

extension SongDTO {
    func toDisplayItem() -> SongDisplayItem {
        SongDisplayItem(
            id: String(trackId),
            trackName: trackName,
            artistName: artistName,
            albumName: collectionName,
            artworkURL: URL(string: artworkUrl100),
            previewURL: previewUrl.flatMap { URL(string: $0) },
            collectionId: collectionId
        )
    }
}
