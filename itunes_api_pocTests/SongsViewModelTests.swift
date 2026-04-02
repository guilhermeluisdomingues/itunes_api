//
//  SongsViewModelTests.swift
//  itunes_api_pocTests
//

import Testing
import Foundation
@testable import itunes_api_poc

@MainActor
struct SongsViewModelTests {

    // MARK: - Search

    @Test func searchWithResults_setsLoadedState() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        network.searchResult = .success(TestData.makeSearchResponse(count: 3))

        let vm = SongsViewModel(networkService: network, cacheService: cache)
        vm.searchText = "test"
        await vm.search()

        guard case .loaded(let songs) = vm.state else {
            Issue.record("Expected .loaded state")
            return
        }
        #expect(songs.count == 3)
        #expect(network.lastSearchTerm == "test")
        #expect(network.lastSearchOffset == 0)
    }

    @Test func searchWithEmptyQuery_loadsRecentlyPlayed() async {
        let network = MockNetworkService()
        let cache = MockCacheService()

        let vm = SongsViewModel(networkService: network, cacheService: cache)
        vm.searchText = ""
        await vm.search()

        guard case .empty = vm.state else {
            Issue.record("Expected .empty state for empty query")
            return
        }
        #expect(network.searchCallCount == 0)
    }

    @Test func searchWithNetworkError_setsErrorState() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        network.searchResult = .failure(NetworkError.noConnection)

        let vm = SongsViewModel(networkService: network, cacheService: cache)
        vm.searchText = "test"
        await vm.search()

        guard case .error(let message) = vm.state else {
            Issue.record("Expected .error state")
            return
        }
        #expect(message.contains("internet"))
    }

    @Test func searchWithNoResults_setsEmptyState() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        network.searchResult = .success(SearchResponse(resultCount: 0, results: []))

        let vm = SongsViewModel(networkService: network, cacheService: cache)
        vm.searchText = "nonexistent"
        await vm.search()

        guard case .empty = vm.state else {
            Issue.record("Expected .empty state")
            return
        }
    }

    @Test func search_setsHasSearchedFlag() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        network.searchResult = .success(TestData.makeSearchResponse(count: 3))

        let vm = SongsViewModel(networkService: network, cacheService: cache)
        #expect(vm.hasSearched == false)

        vm.searchText = "test"
        await vm.search()
        #expect(vm.hasSearched == true)

        // Clearing search resets the flag
        vm.searchText = ""
        await vm.search()
        #expect(vm.hasSearched == false)
    }

    // MARK: - Pagination

    @Test func loadNextPage_incrementsOffset() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        network.searchResult = .success(TestData.makeSearchResponse(count: 20))

        let vm = SongsViewModel(networkService: network, cacheService: cache)
        vm.searchText = "test"
        await vm.search()

        // First page loaded, offset should be 0
        #expect(vm.currentOffset == 0)

        await vm.loadNextPage()
        #expect(vm.currentOffset == 20)
        #expect(network.lastSearchOffset == 20)
    }

    @Test func loadNextPage_stopsWhenNoMorePages() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        // Return fewer than pageSize → no more pages
        network.searchResult = .success(TestData.makeSearchResponse(count: 5))

        let vm = SongsViewModel(networkService: network, cacheService: cache)
        vm.searchText = "test"
        await vm.search()

        #expect(vm.hasMorePages == false)

        let offsetBefore = vm.currentOffset
        await vm.loadNextPage()
        #expect(vm.currentOffset == offsetBefore) // Should not change
    }

    // MARK: - Refresh

    @Test func refresh_resetsOffsetAndFetches() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        network.searchResult = .success(TestData.makeSearchResponse(count: 20))

        let vm = SongsViewModel(networkService: network, cacheService: cache)
        vm.searchText = "test"
        await vm.search()
        await vm.loadNextPage()
        #expect(vm.currentOffset == 20)

        await vm.refresh()
        #expect(vm.currentOffset == 0)
    }

    // MARK: - Error mapping

    @Test func errorMapping_coversAllNetworkErrors() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        let vm = SongsViewModel(networkService: network, cacheService: cache)
        vm.searchText = "test"

        let errors: [NetworkError] = [
            .invalidURL, .requestFailed(statusCode: 500),
            .decodingFailed, .noConnection, .unknown("oops")
        ]

        for error in errors {
            network.searchResult = .failure(error)
            await vm.search()
            guard case .error(let msg) = vm.state else {
                Issue.record("Expected .error for \(error)")
                continue
            }
            #expect(!msg.isEmpty)
        }
    }
}
