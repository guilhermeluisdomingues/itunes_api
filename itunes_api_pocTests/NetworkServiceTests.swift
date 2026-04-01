//
//  NetworkServiceTests.swift
//  itunes_api_pocTests
//

import Testing
import Foundation
@testable import itunes_api_poc

struct NetworkServiceTests {

    // MARK: - JSON Decoding

    @Test func decodeSongDTO_roundTrip() throws {
        let original = TestData.makeSongDTO()
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SongDTO.self, from: data)

        #expect(decoded == original)
    }

    @Test func decodeSearchResponse_roundTrip() throws {
        let original = TestData.makeSearchResponse(count: 3)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(SearchResponse.self, from: data)

        #expect(decoded == original)
        #expect(decoded.results.count == 3)
    }

    @Test func decodeSongDTO_withNilOptionals() throws {
        let dto = TestData.makeSongDTO(previewUrl: nil, trackTimeMillis: nil, trackNumber: nil, releaseDate: nil)
        let data = try JSONEncoder().encode(dto)
        let decoded = try JSONDecoder().decode(SongDTO.self, from: data)

        #expect(decoded.previewUrl == nil)
        #expect(decoded.trackTimeMillis == nil)
        #expect(decoded.trackNumber == nil)
        #expect(decoded.releaseDate == nil)
    }

    // MARK: - DTO to DisplayItem mapping

    @Test func songDTO_toDisplayItem_preservesFields() {
        let dto = TestData.makeSongDTO(
            trackId: 42,
            trackName: "My Song",
            artistName: "My Artist",
            collectionName: "My Album",
            artworkUrl100: "https://example.com/art.jpg",
            previewUrl: "https://example.com/preview.m4a",
            collectionId: 200
        )

        let item = dto.toDisplayItem()

        #expect(item.id == "42")
        #expect(item.trackName == "My Song")
        #expect(item.artistName == "My Artist")
        #expect(item.albumName == "My Album")
        #expect(item.artworkURL?.absoluteString == "https://example.com/art.jpg")
        #expect(item.previewURL?.absoluteString == "https://example.com/preview.m4a")
        #expect(item.collectionId == 200)
    }

    @Test func songDTO_toDisplayItem_nilPreviewUrl() {
        let dto = TestData.makeSongDTO(previewUrl: nil)
        let item = dto.toDisplayItem()

        #expect(item.previewURL == nil)
    }

    // MARK: - High-res artwork URL

    @Test func highResArtworkURL_replaces100With600() {
        let item = TestData.makeSongDisplayItem(
            artworkURL: URL(string: "https://example.com/image/100x100bb.jpg")
        )

        #expect(item.highResArtworkURL?.absoluteString == "https://example.com/image/600x600bb.jpg")
    }

    @Test func highResArtworkURL_nilWhenNoArtwork() {
        let item = TestData.makeSongDisplayItem(artworkURL: nil)
        #expect(item.highResArtworkURL == nil)
    }

    // MARK: - NetworkError

    @Test func networkError_equatable() {
        #expect(NetworkError.invalidURL == NetworkError.invalidURL)
        #expect(NetworkError.requestFailed(statusCode: 404) == NetworkError.requestFailed(statusCode: 404))
        #expect(NetworkError.requestFailed(statusCode: 404) != NetworkError.requestFailed(statusCode: 500))
        #expect(NetworkError.noConnection == NetworkError.noConnection)
    }
}
