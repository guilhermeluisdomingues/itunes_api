//
//  PlayerViewModel.swift
//  itunes_api_poc
//

import Foundation

@Observable
@MainActor
final class PlayerViewModel {
    var song: SongDisplayItem
    var isPlaying: Bool = false
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0
    var playlist: [SongDisplayItem]
    var currentIndex: Int
    var isRepeatEnabled: Bool = false
    var autoAdvance: Bool

    private let audioService: AudioServiceProtocol
    private let cacheService: CacheServiceProtocol

    init(
        song: SongDisplayItem,
        playlist: [SongDisplayItem],
        audioService: AudioServiceProtocol = AVPlayerAudioService.shared,
        cacheService: CacheServiceProtocol = SwiftDataCacheService.shared,
        autoAdvance: Bool = false
    ) {
        self.song = song
        self.playlist = playlist
        self.audioService = audioService
        self.cacheService = cacheService
        self.autoAdvance = autoAdvance
        self.currentIndex = playlist.firstIndex(of: song) ?? 0

        // Listen for playback end to handle repeat or auto-advance
        audioService.onPlaybackEnded = { [weak self] in
            guard let self else { return }
            if self.isRepeatEnabled {
                Task { await self.startPlayback() }
            } else if self.autoAdvance && self.canSkipForward {
                Task { await self.skipForward() }
            }
        }
    }

    func startPlayback() async {
        guard let previewURL = song.previewURL else { return }
        audioService.stop()
        await audioService.play(url: previewURL)
        isPlaying = true
        try? await cacheService.addToRecentlyPlayed(song)
    }

    func togglePlayback() async {
        if isPlaying {
            audioService.pause()
            isPlaying = false
        } else if audioService.currentTime > 0 {
            audioService.resume()
            isPlaying = true
        } else {
            await startPlayback()
        }
    }

    func seek(to time: TimeInterval) {
        let clamped = min(max(time, 0), duration)
        audioService.seek(to: clamped)
        currentTime = clamped
    }

    var canSkipForward: Bool {
        currentIndex < playlist.count - 1
    }

    var canSkipBackward: Bool {
        currentIndex > 0
    }

    func skipForward() async {
        guard canSkipForward else { return }
        audioService.stop()
        isPlaying = false

        currentIndex += 1
        song = playlist[currentIndex]

        guard let previewURL = song.previewURL else { return }
        await audioService.play(url: previewURL)
        isPlaying = true
        try? await cacheService.addToRecentlyPlayed(song)
    }

    func skipBackward() async {
        guard canSkipBackward else { return }
        audioService.stop()
        isPlaying = false

        currentIndex -= 1
        song = playlist[currentIndex]

        guard let previewURL = song.previewURL else { return }
        await audioService.play(url: previewURL)
        isPlaying = true
        try? await cacheService.addToRecentlyPlayed(song)
    }

    func syncPlaybackState() {
        isPlaying = audioService.isPlaying
        currentTime = audioService.currentTime
        duration = audioService.duration
    }

    func stopPlayback() {
        audioService.stop()
        isPlaying = false
        currentTime = 0
        duration = 0
    }
}
