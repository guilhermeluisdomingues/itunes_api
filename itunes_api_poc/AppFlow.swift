//
//  AppFlow.swift
//  itunes_api_poc
//

import SwiftUI
import SwiftData

struct AppFlow: View {

    @State private var path = NavigationPath()
    @State private var songsViewModel: SongsViewModel

    init(preloadedSongs: [SongDisplayItem]) {
        let songsVM = SongsViewModel()
        songsVM.recentlyPlayed = preloadedSongs
        self._songsViewModel = State(initialValue: songsVM)
    }

    var body: some View {
        NavigationStack(path: $path) {
            SongsView(viewModel: songsViewModel, path: $path)
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .songs:
                        SongsView(viewModel: songsViewModel, path: $path)

                    case .player(let song, let playlist, let autoAdvance):
                        PlayerView(viewModel: PlayerViewModel(
                            song: song,
                            playlist: playlist,
                            autoAdvance: autoAdvance
                        ))

                    case .album(let collectionId):
                        AlbumView(
                            viewModel: AlbumViewModel(collectionId: collectionId),
                            path: $path
                        )
                    }
                }
        }
        .environment(\.openPlayer, OpenPlayerAction { song, playlist, autoAdvance in
            path.append(AppRoute.player(song: song, playlist: playlist, autoAdvance: autoAdvance))
        })
        .environment(\.openAlbum, OpenAlbumAction { collectionId in
            path.append(AppRoute.album(collectionId: collectionId))
        })
        .modelContainer(SwiftDataCacheService.modelContainer)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Environment key for opening the player

struct OpenPlayerAction {
    let action: (SongDisplayItem, [SongDisplayItem], Bool) -> Void

    func callAsFunction(song: SongDisplayItem, playlist: [SongDisplayItem], autoAdvance: Bool = false) {
        action(song, playlist, autoAdvance)
    }
}

struct OpenPlayerKey: EnvironmentKey {
    static let defaultValue = OpenPlayerAction { _, _, _ in }
}

// MARK: - Environment key for opening album

struct OpenAlbumAction {
    let action: (Int) -> Void

    func callAsFunction(collectionId: Int) {
        action(collectionId)
    }
}

struct OpenAlbumKey: EnvironmentKey {
    static let defaultValue = OpenAlbumAction { _ in }
}

extension EnvironmentValues {
    var openPlayer: OpenPlayerAction {
        get { self[OpenPlayerKey.self] }
        set { self[OpenPlayerKey.self] = newValue }
    }

    var openAlbum: OpenAlbumAction {
        get { self[OpenAlbumKey.self] }
        set { self[OpenAlbumKey.self] = newValue }
    }
}
