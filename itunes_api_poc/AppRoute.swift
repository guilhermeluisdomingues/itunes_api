//
//  AppRoute.swift
//  itunes_api_poc
//

import Foundation

enum AppRoute: Hashable, Sendable {
    case songs
    case player(song: SongDisplayItem, playlist: [SongDisplayItem], autoAdvance: Bool = false)
    case album(collectionId: Int)
}
