//
//  itunes_api_pocApp.swift
//  itunes_api_poc
//
//  Created by Domingues, Guilherme on 3/30/26.
//

import SwiftUI
import SwiftData

@main
struct itunes_api_pocApp: App {
    @State private var preloadedSongs: [SongDisplayItem]?

    private let modelContainer: ModelContainer
    private let cacheService: SwiftDataCacheService

    init() {
        let container: ModelContainer
        do {
            container = try ModelContainer(for: CachedSong.self)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
        self.modelContainer = container
        self.cacheService = SwiftDataCacheService(modelContainer: container)
    }

    var body: some Scene {
        WindowGroup {
            if let preloadedSongs {
                AppFlow(
                    modelContainer: modelContainer,
                    preloadedSongs: preloadedSongs
                )
            } else {
                SplashView(cacheService: cacheService) { songs in
                    preloadedSongs = songs
                }
            }
        }
    }
}
