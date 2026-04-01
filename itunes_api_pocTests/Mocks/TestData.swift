//
//  TestData.swift
//  itunes_api_pocTests
//

import Foundation
@testable import itunes_api_poc

enum TestData {
    static func makeSongDTO(
        trackId: Int = 1,
        trackName: String = "Test Song",
        artistName: String = "Test Artist",
        collectionName: String = "Test Album",
        artworkUrl100: String = "https://example.com/art100.jpg",
        previewUrl: String? = "https://example.com/preview.m4a",
        collectionId: Int = 100,
        trackTimeMillis: Int? = 30000,
        trackNumber: Int? = 1,
        releaseDate: String? = "2024-01-01T00:00:00Z"
    ) -> SongDTO {
        SongDTO(
            trackId: trackId,
            trackName: trackName,
            artistName: artistName,
            collectionName: collectionName,
            artworkUrl100: artworkUrl100,
            previewUrl: previewUrl,
            collectionId: collectionId,
            trackTimeMillis: trackTimeMillis,
            trackNumber: trackNumber,
            releaseDate: releaseDate
        )
    }

    static func makeSongDisplayItem(
        id: String = "1",
        trackName: String = "Test Song",
        artistName: String = "Test Artist",
        albumName: String = "Test Album",
        artworkURL: URL? = URL(string: "https://example.com/art100.jpg"),
        previewURL: URL? = URL(string: "https://example.com/preview.m4a"),
        collectionId: Int = 100
    ) -> SongDisplayItem {
        SongDisplayItem(
            id: id,
            trackName: trackName,
            artistName: artistName,
            albumName: albumName,
            artworkURL: artworkURL,
            previewURL: previewURL,
            collectionId: collectionId
        )
    }

    static func makeSearchResponse(count: Int = 5) -> SearchResponse {
        let songs = (1...count).map { i in
            makeSongDTO(trackId: i, trackName: "Song \(i)", artistName: "Artist \(i)")
        }
        return SearchResponse(resultCount: count, results: songs)
    }

    static func makePlaylist(count: Int = 5) -> [SongDisplayItem] {
        (1...count).map { i in
            makeSongDisplayItem(id: "\(i)", trackName: "Song \(i)", artistName: "Artist \(i)")
        }
    }
}
