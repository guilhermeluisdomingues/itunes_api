//
//  NetworkError.swift
//  itunes_api_poc
//

import Foundation

enum NetworkError: Error, Equatable {
    case invalidURL
    case requestFailed(statusCode: Int)
    case decodingFailed
    case noConnection
    case unknown(String)
}
