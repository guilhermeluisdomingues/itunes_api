//
//  SplashViewModelTests.swift
//  itunes_api_pocTests
//

import Testing
import Foundation
@testable import itunes_api_poc

@MainActor
struct SplashViewModelTests {

    @Test func initialize_loadsRecentlyPlayedAndSetsReady() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        let songsVM = SongsViewModel(networkService: network, cacheService: cache)
        let splashVM = SplashViewModel(cacheService: cache, songsViewModel: songsVM)

        #expect(splashVM.isReady == false)

        await splashVM.initialize()

        #expect(splashVM.isReady == true)
    }

    @Test func initialize_preloadsRecentlyPlayedIntoSongsVM() async {
        let network = MockNetworkService()
        let cache = MockCacheService()
        let recentSong = TestData.makeSongDisplayItem(id: "99", trackName: "Recent Hit")
        await cache.addToRecentlyPlayed(recentSong)

        let songsVM = SongsViewModel(networkService: network, cacheService: cache)
        let splashVM = SplashViewModel(cacheService: cache, songsViewModel: songsVM)

        await splashVM.initialize()

        #expect(songsVM.recentlyPlayed.count == 1)
        #expect(songsVM.recentlyPlayed.first?.trackName == "Recent Hit")
    }
}
