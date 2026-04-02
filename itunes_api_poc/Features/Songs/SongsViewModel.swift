//
//  SongsViewModel.swift
//  itunes_api_poc
//

import Foundation

@Observable
@MainActor
final class SongsViewModel {
    var state: ScreenState<[SongDisplayItem]> = .empty
    var searchText: String = ""
    var recentlyPlayed: [SongDisplayItem] = []
    var isLoadingMore: Bool = false
    var selectedSongForOptions: SongDisplayItem? = nil
    var isSearchBarVisible: Bool = true
    var hasSearched: Bool = false

    private let networkService: NetworkServiceProtocol
    private let cacheService: CacheServiceProtocol
    private(set) var currentOffset: Int = 0
    private(set) var hasMorePages: Bool = true
    private let pageSize: Int = 20

    init(networkService: NetworkServiceProtocol = ITunesNetworkService(), cacheService: CacheServiceProtocol = SwiftDataCacheService.shared) {
        self.networkService = networkService
        self.cacheService = cacheService
    }

    func search() async {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmed.isEmpty else {
            hasSearched = false
            await loadRecentlyPlayed()
            state = .empty
            return
        }

        hasSearched = true
        currentOffset = 0
        hasMorePages = true
        state = .loading

        // Try cache first
        do {
            let cached = try await cacheService.fetchCachedSongs(for: trimmed)
            if !cached.isEmpty {
                state = .loaded(cached)
            }
        } catch {
            // Cache miss is fine, continue to network
        }

        // Fetch from network
        do {
            let response = try await networkService.searchSongs(
                term: trimmed,
                limit: pageSize,
                offset: currentOffset
            )

            let items = response.results.map { $0.toDisplayItem() }

            if !response.results.isEmpty {
                try? await cacheService.saveSongs(response.results, for: trimmed)
            }

            if items.isEmpty {
                state = .empty
            } else {
                state = .loaded(items)
            }

            hasMorePages = response.resultCount >= pageSize
        } catch {
            // Only show error if we don't already have cached results
            if case .loaded = state {
                // Keep cached results visible
            } else {
                state = .error(mapError(error))
            }
        }
    }

    func loadNextPage() async {
        guard hasMorePages, !isLoadingMore else { return }

        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        isLoadingMore = true
        currentOffset += pageSize

        do {
            let response = try await networkService.searchSongs(
                term: trimmed,
                limit: pageSize,
                offset: currentOffset
            )

            let newItems = response.results.map { $0.toDisplayItem() }

            if case .loaded(let existing) = state {
                state = .loaded(existing + newItems)
            } else {
                state = .loaded(newItems)
            }

            hasMorePages = response.resultCount >= pageSize
        } catch {
            // On pagination error, revert offset and keep existing results
            currentOffset -= pageSize
        }

        isLoadingMore = false
    }

    func refresh() async {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmed.isEmpty else {
            await loadRecentlyPlayed()
            return
        }

        currentOffset = 0
        hasMorePages = true

        // Keep existing results visible during refresh — no .loading state
        do {
            async let minimumDelay: () = Task.sleep(for: .milliseconds(600))
            async let networkFetch = networkService.searchSongs(
                term: trimmed,
                limit: pageSize,
                offset: currentOffset
            )

            let response = try await networkFetch
            _ = try? await minimumDelay

            let items = response.results.map { $0.toDisplayItem() }

            if !response.results.isEmpty {
                try? await cacheService.saveSongs(response.results, for: trimmed)
            }

            if items.isEmpty {
                state = .empty
            } else {
                state = .loaded(items)
            }

            hasMorePages = response.resultCount >= pageSize
        } catch {
            // Keep existing results on refresh error, per requirement 12.3
            if case .loaded = state {
                // Retain current results
            } else {
                state = .error(mapError(error))
            }
        }
    }

    func loadRecentlyPlayed() async {
        do {
            recentlyPlayed = try await cacheService.fetchRecentlyPlayed()
        } catch {
            recentlyPlayed = []
        }
    }

    private func mapError(_ error: Error) -> String {
        if let networkError = error as? NetworkError {
            switch networkError {
            case .invalidURL:
                return "The request URL was invalid. Please try a different search."
            case .requestFailed(let statusCode):
                return "The server returned an error (status \(statusCode)). Please try again."
            case .decodingFailed:
                return "Unable to read the server response. Please try again."
            case .noConnection:
                return "No internet connection. Please check your network and try again."
            case .unknown(let message):
                return "An unexpected error occurred: \(message)"
            }
        }
        return "An unexpected error occurred. Please try again."
    }
}
