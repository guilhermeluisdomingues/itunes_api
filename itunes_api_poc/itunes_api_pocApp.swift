//
//  itunes_api_pocApp.swift
//  itunes_api_poc
//
//  Created by Domingues, Guilherme on 3/30/26.
//

import SwiftUI

@main
struct itunes_api_pocApp: App {
    @State private var preloadedSongs: [SongDisplayItem]?

    var body: some Scene {
        WindowGroup {
            if let preloadedSongs {
                AppFlow(preloadedSongs: preloadedSongs)
            } else {
                SplashView(cacheService: SwiftDataCacheService.shared) { songs in
                    preloadedSongs = songs
                }
            }
        }
    }
}
