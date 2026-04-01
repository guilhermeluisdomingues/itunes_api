//
//  MockNetworkService.swift
//  itunes_api_pocTests
//

import Foundation
@testable import itunes_api_poc

final class MockNetworkService: NetworkServiceProtocol, @unchecked Sendable {
    var searchResult: Result<SearchResponse, Error> = .success(SearchResponse(resultCount: 0, results: []))
    var lookupResult: Result<SearchResponse, Error> = .success(SearchResponse(resultCount: 0, results: []))
    var searchCallCount = 0
    var lastSearchTerm: String?
    var lastSearchLimit: Int?
    var lastSearchOffset: Int?

    func searchSongs(term: String, limit: Int, offset: Int) async throws -> SearchResponse {
        searchCallCount += 1
        lastSearchTerm = term
        lastSearchLimit = limit
        lastSearchOffset = offset
        return try searchResult.get()
    }

    func lookupAlbum(collectionId: Int) async throws -> SearchResponse {
        return try lookupResult.get()
    }
}
