//
//  SplashView.swift
//  itunes_api_poc
//

import SwiftUI

struct SplashView: View {
    let cacheService: CacheServiceProtocol
    let onComplete: ([SongDisplayItem]) -> Void

    var body: some View {
        Image("MusicNote")
            .frame(width: 64, height: 64)
            .accessibilityHidden(true)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                LinearGradient(
                    colors: [Color.splashBlue.opacity(0.4), .black],
                    startPoint: .topTrailing,
                    endPoint: .bottomLeading
                )
            }
            .ignoresSafeArea()
            .task {
                let songs = (try? await cacheService.fetchRecentlyPlayed()) ?? []
                onComplete(songs)
            }
    }
}
