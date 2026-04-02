//
//  AlbumViewModel.swift
//  itunes_api_poc
//

import Foundation

@Observable
@MainActor
final class AlbumViewModel {
    var state: ScreenState<AlbumDisplayItem> = .loading

    private let collectionId: Int
    private let networkService: NetworkServiceProtocol
    private let cacheService: CacheServiceProtocol

    init(collectionId: Int, networkService: NetworkServiceProtocol = ITunesNetworkService(), cacheService: CacheServiceProtocol = SwiftDataCacheService.shared) {
        self.collectionId = collectionId
        self.networkService = networkService
        self.cacheService = cacheService
    }

    func loadAlbum() async {
        state = .loading

        do {
            let response = try await networkService.lookupAlbum(collectionId: collectionId)
            let albumItem = mapToAlbumDisplayItem(from: response)
            if let albumItem {
                state = .loaded(albumItem)
            } else {
                state = .empty
            }
        } catch {
            // Network failed — fall back to cache
            await loadFromCache()
        }
    }

    private func loadFromCache() async {
        do {
            let cachedSongs = try await cacheService.fetchAlbumSongs(collectionId: collectionId)
            if cachedSongs.isEmpty {
                state = .error("Unable to load album. Please check your connection and try again.")
            } else {
                let albumItem = AlbumDisplayItem(
                    albumName: cachedSongs[0].albumName,
                    artistName: cachedSongs[0].artistName,
                    artworkURL: cachedSongs[0].artworkURL,
                    songs: cachedSongs
                )
                state = .loaded(albumItem)
            }
        } catch {
            state = .error("Unable to load album. Please check your connection and try again.")
        }
    }

    private func mapToAlbumDisplayItem(from response: SearchResponse) -> AlbumDisplayItem? {
        guard let first = response.results.first else { return nil }

        // The first result from the lookup API is the collection entity.
        // Extract album-level metadata from it.
        let albumName = first.collectionName
        let artistName = first.artistName
        let artworkURL = URL(string: first.artworkUrl100)

        // Remaining results (with a valid previewUrl) are the song entities.
        let songs = response.results.dropFirst().map { $0.toDisplayItem() }

        return AlbumDisplayItem(
            albumName: albumName,
            artistName: artistName,
            artworkURL: artworkURL,
            songs: Array(songs)
        )
    }
}
