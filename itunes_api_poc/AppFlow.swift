//
//  AppFlow.swift
//  itunes_api_poc
//

import SwiftUI
import SwiftData

struct AppFlow: View {

    private let modelContainer: ModelContainer
    private let networkService: ITunesNetworkService
    private let cacheService: SwiftDataCacheService
    private let audioService: AVPlayerAudioService

    @State private var path = NavigationPath()
    @State private var splashViewModel: SplashViewModel
    @State private var songsViewModel: SongsViewModel

    init() {
        let container: ModelContainer
        do {
            container = try ModelContainer(for: CachedSong.self)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }

        self.modelContainer = container

        let network = ITunesNetworkService()
        let cache = SwiftDataCacheService(modelContainer: container)
        let audio = AVPlayerAudioService()

        self.networkService = network
        self.cacheService = cache
        self.audioService = audio

        let songsVM = SongsViewModel(networkService: network, cacheService: cache)
        self._songsViewModel = State(initialValue: songsVM)
        self._splashViewModel = State(initialValue: SplashViewModel(cacheService: cache, songsViewModel: songsVM))
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if splashViewModel.isReady {
                    SongsView(viewModel: songsViewModel, path: $path)
                } else {
                    SplashView(viewModel: splashViewModel)
                }
            }
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .songs:
                    SongsView(viewModel: songsViewModel, path: $path)

                case .player(let song, let playlist, let autoAdvance):
                    PlayerView(viewModel: PlayerViewModel(
                        song: song,
                        playlist: playlist,
                        audioService: audioService,
                        cacheService: cacheService,
                        autoAdvance: autoAdvance
                    ))

                case .album(let collectionId):
                    AlbumView(
                        viewModel: AlbumViewModel(
                            collectionId: collectionId,
                            networkService: networkService,
                            cacheService: cacheService
                        ),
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
        .modelContainer(modelContainer)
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
