//
//  NetworkServiceProtocol.swift
//  itunes_api_poc
//

import Foundation

protocol NetworkServiceProtocol: Sendable {
    func searchSongs(term: String, limit: Int, offset: Int) async throws -> SearchResponse
    func lookupAlbum(collectionId: Int) async throws -> SearchResponse
}
