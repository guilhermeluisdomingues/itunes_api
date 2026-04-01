//
//  AlbumViewModelTests.swift
//  itunes_api_pocTests
//

import Testing
import Foundation
@testable import itunes_api_poc

@MainActor
struct AlbumViewModelTests {

    @Test func loadAlbum_setsLoadedState() async {
        let network = MockNetworkService()
        let cache = MockCacheService()

        // Lookup returns collection entity + songs
        let songs = (1...5).map { TestData.makeSongDTO(trackId: $0, trackName: "Track \($0)") }
        network.lookupResult = .success(SearchResponse(resultCount: 6, results: songs))

        let vm = AlbumViewModel(collectionId: 100, networkService: network, cacheService: cache)
        await vm.loadAlbum()

        guard case .loaded(let album) = vm.state else {
            Issue.record("Expected .loaded state")
            return
        }
        #expect(album.albumName == "Test Album")
        // First result is treated as collection entity, rest are songs
        #expect(album.songs.count == 4)
    }

    @Test func loadAlbum_networkError_fallsBackToCache() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        network.lookupResult = .failure(NetworkError.noConnection)

        let cachedSongs = TestData.makePlaylist(count: 3)
        await cache.setAlbumSongs(collectionId: 100, songs: cachedSongs)

        let vm = AlbumViewModel(collectionId: 100, networkService: network, cacheService: cache)
        await vm.loadAlbum()

        guard case .loaded(let album) = vm.state else {
            Issue.record("Expected .loaded from cache fallback")
            return
        }
        #expect(album.songs.count == 3)
    }

    @Test func loadAlbum_bothFail_setsErrorState() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        network.lookupResult = .failure(NetworkError.noConnection)
        // Cache returns empty

        let vm = AlbumViewModel(collectionId: 999, networkService: network, cacheService: cache)
        await vm.loadAlbum()

        guard case .error = vm.state else {
            Issue.record("Expected .error state")
            return
        }
    }

    @Test func loadAlbum_emptyResponse_setsEmptyState() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        network.lookupResult = .success(SearchResponse(resultCount: 0, results: []))

        let vm = AlbumViewModel(collectionId: 100, networkService: network, cacheService: cache)
        await vm.loadAlbum()

        guard case .empty = vm.state else {
            Issue.record("Expected .empty state")
            return
        }
    }
}
