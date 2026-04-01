//
//  DisplayItems.swift
//  itunes_api_poc
//

import Foundation

struct SongDisplayItem: Identifiable, Hashable, Sendable {
    let id: String
    let trackName: String
    let artistName: String
    let albumName: String
    let artworkURL: URL?
    let previewURL: URL?
    let collectionId: Int

    var highResArtworkURL: URL? {
        guard let urlString = artworkURL?.absoluteString else { return nil }
        return URL(string: urlString.replacingOccurrences(of: "100x100bb", with: "600x600bb"))
    }
}

struct AlbumDisplayItem: Sendable {
    let albumName: String
    let artistName: String
    let artworkURL: URL?
    let songs: [SongDisplayItem]

    var highResArtworkURL: URL? {
        guard let urlString = artworkURL?.absoluteString else { return nil }
        return URL(string: urlString.replacingOccurrences(of: "100x100bb", with: "600x600bb"))
    }
}
