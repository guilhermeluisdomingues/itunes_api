//
//  ITunesNetworkService.swift
//  itunes_api_poc
//

import Foundation

protocol NetworkServiceProtocol: Sendable {
    func searchSongs(term: String, limit: Int, offset: Int) async throws -> SearchResponse
    func lookupAlbum(collectionId: Int) async throws -> SearchResponse
}

struct ITunesNetworkService: NetworkServiceProtocol {

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - NetworkServiceProtocol

    func searchSongs(term: String, limit: Int, offset: Int) async throws -> SearchResponse {
        guard var components = URLComponents(string: "https://itunes.apple.com/search") else {
            throw NetworkError.invalidURL
        }

        components.queryItems = [
            URLQueryItem(name: "term", value: term),
            URLQueryItem(name: "media", value: "music"),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "offset", value: String(offset))
        ]

        guard let url = components.url else {
            throw NetworkError.invalidURL
        }

        return try await performRequest(url: url)
    }

    func lookupAlbum(collectionId: Int) async throws -> SearchResponse {
        guard var components = URLComponents(string: "https://itunes.apple.com/lookup") else {
            throw NetworkError.invalidURL
        }

        components.queryItems = [
            URLQueryItem(name: "id", value: String(collectionId)),
            URLQueryItem(name: "entity", value: "song")
        ]

        guard let url = components.url else {
            throw NetworkError.invalidURL
        }

        return try await performRequest(url: url)
    }


    // MARK: - Private

    private func performRequest(url: URL) async throws -> SearchResponse {
        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(from: url)
        } catch let error as URLError {
            if error.code == .notConnectedToInternet ||
               error.code == .networkConnectionLost ||
               error.code == .dataNotAllowed {
                throw NetworkError.noConnection
            }
            throw NetworkError.unknown(error.localizedDescription)
        } catch {
            throw NetworkError.unknown(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.unknown("Invalid response type")
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.requestFailed(statusCode: httpResponse.statusCode)
        }

        do {
            return try JSONDecoder().decode(SearchResponse.self, from: data)
        } catch {
            throw NetworkError.decodingFailed
        }
    }
}
