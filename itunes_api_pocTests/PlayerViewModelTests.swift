//
//  PlayerViewModelTests.swift
//  itunes_api_pocTests
//

import Testing
import Foundation
@testable import itunes_api_poc

@MainActor
struct PlayerViewModelTests {

    // MARK: - Playback

    @Test func startPlayback_playsAndAddsToRecentlyPlayed() async {
        let audio = MockAudioService()
        let cache = MockCacheService()
        let song = TestData.makeSongDisplayItem()
        let vm = PlayerViewModel(song: song, playlist: [song], audioService: audio, cacheService: cache)

        await vm.startPlayback()

        #expect(audio.playCallCount == 1)
        #expect(vm.isPlaying == true)
        let recent = await cache.recentlyPlayed
        #expect(recent.count == 1)
    }

    @Test func togglePlayback_pausesWhenPlaying() async {
        let audio = MockAudioService()
        let cache = MockCacheService()
        let song = TestData.makeSongDisplayItem()
        let vm = PlayerViewModel(song: song, playlist: [song], audioService: audio, cacheService: cache)

        await vm.startPlayback()
        #expect(vm.isPlaying == true)

        await vm.togglePlayback()
        #expect(vm.isPlaying == false)
        #expect(audio.pauseCallCount == 1)
    }

    @Test func togglePlayback_resumesWhenPausedWithProgress() async {
        let audio = MockAudioService()
        let cache = MockCacheService()
        let song = TestData.makeSongDisplayItem()
        let vm = PlayerViewModel(song: song, playlist: [song], audioService: audio, cacheService: cache)

        await vm.startPlayback()
        audio.currentTime = 15 // Simulate progress
        await vm.togglePlayback() // Pause
        await vm.togglePlayback() // Resume

        #expect(audio.resumeCallCount == 1)
        #expect(vm.isPlaying == true)
    }

    // MARK: - Seek

    @Test func seek_clampsToValidRange() async {
        let audio = MockAudioService()
        let cache = MockCacheService()
        let song = TestData.makeSongDisplayItem()
        let vm = PlayerViewModel(song: song, playlist: [song], audioService: audio, cacheService: cache)
        vm.duration = 30

        vm.seek(to: -5)
        #expect(vm.currentTime == 0)

        vm.seek(to: 50)
        #expect(vm.currentTime == 30)

        vm.seek(to: 15)
        #expect(vm.currentTime == 15)
    }

    // MARK: - Skip

    @Test func skipForward_advancesToNextSong() async {
        let audio = MockAudioService()
        let cache = MockCacheService()
        let playlist = TestData.makePlaylist(count: 3)
        let vm = PlayerViewModel(song: playlist[0], playlist: playlist, audioService: audio, cacheService: cache)

        await vm.skipForward()

        #expect(vm.currentIndex == 1)
        #expect(vm.song.id == "2")
        #expect(audio.playCallCount == 1)
    }

    @Test func skipBackward_goesToPreviousSong() async {
        let audio = MockAudioService()
        let cache = MockCacheService()
        let playlist = TestData.makePlaylist(count: 3)
        let vm = PlayerViewModel(song: playlist[1], playlist: playlist, audioService: audio, cacheService: cache)

        await vm.skipBackward()

        #expect(vm.currentIndex == 0)
        #expect(vm.song.id == "1")
    }

    @Test func canSkipForward_falseAtEnd() async {
        let audio = MockAudioService()
        let cache = MockCacheService()
        let playlist = TestData.makePlaylist(count: 3)
        let vm = PlayerViewModel(song: playlist[2], playlist: playlist, audioService: audio, cacheService: cache)

        #expect(vm.canSkipForward == false)
        #expect(vm.canSkipBackward == true)
    }

    @Test func canSkipBackward_falseAtStart() async {
        let audio = MockAudioService()
        let cache = MockCacheService()
        let playlist = TestData.makePlaylist(count: 3)
        let vm = PlayerViewModel(song: playlist[0], playlist: playlist, audioService: audio, cacheService: cache)

        #expect(vm.canSkipBackward == false)
        #expect(vm.canSkipForward == true)
    }

    // MARK: - Repeat

    @Test func repeat_replaysOnEnd() async {
        let audio = MockAudioService()
        let cache = MockCacheService()
        let song = TestData.makeSongDisplayItem()
        let vm = PlayerViewModel(song: song, playlist: [song], audioService: audio, cacheService: cache)

        vm.isRepeatEnabled = true
        audio.simulatePlaybackEnd()

        // Give the Task time to execute
        try? await Task.sleep(for: .milliseconds(100))

        // Should have replayed (play called from onPlaybackEnded)
        #expect(audio.playCallCount >= 1)
    }

    // MARK: - Auto-advance

    @Test func autoAdvance_skipsToNextOnEnd() async {
        let audio = MockAudioService()
        let cache = MockCacheService()
        let playlist = TestData.makePlaylist(count: 3)
        let vm = PlayerViewModel(
            song: playlist[0], playlist: playlist,
            audioService: audio, cacheService: cache,
            autoAdvance: true
        )

        audio.simulatePlaybackEnd()
        try? await Task.sleep(for: .milliseconds(100))

        #expect(vm.currentIndex == 1)
    }

    @Test func autoAdvance_doesNotSkipAtEnd() async {
        let audio = MockAudioService()
        let cache = MockCacheService()
        let playlist = TestData.makePlaylist(count: 2)
        let vm = PlayerViewModel(
            song: playlist[1], playlist: playlist,
            audioService: audio, cacheService: cache,
            autoAdvance: true
        )

        audio.simulatePlaybackEnd()
        try? await Task.sleep(for: .milliseconds(100))

        #expect(vm.currentIndex == 1) // Should stay at last
    }

    // MARK: - Stop

    @Test func stopPlayback_resetsState() async {
        let audio = MockAudioService()
        let cache = MockCacheService()
        let song = TestData.makeSongDisplayItem()
        let vm = PlayerViewModel(song: song, playlist: [song], audioService: audio, cacheService: cache)

        await vm.startPlayback()
        vm.stopPlayback()

        #expect(vm.isPlaying == false)
        #expect(vm.currentTime == 0)
        #expect(vm.duration == 0)
        #expect(audio.stopCallCount == 2) // Once in startPlayback, once in stopPlayback
    }
}
