//
//  SplashViewModel.swift
//  itunes_api_poc
//

import Foundation

@Observable
@MainActor
final class SplashViewModel {
    var isReady: Bool = false

    private let cacheService: CacheServiceProtocol
    private let songsViewModel: SongsViewModel

    init(cacheService: CacheServiceProtocol, songsViewModel: SongsViewModel) {
        self.cacheService = cacheService
        self.songsViewModel = songsViewModel
    }

    func initialize() async {
        // Preload recently played into SongsViewModel before showing the screen
        await songsViewModel.loadRecentlyPlayed()
        isReady = true
    }
}
