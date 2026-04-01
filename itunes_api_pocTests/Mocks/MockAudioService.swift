//
//  MockAudioService.swift
//  itunes_api_pocTests
//

import Foundation
@testable import itunes_api_poc

@MainActor
final class MockAudioService: AudioServiceProtocol {
    var isPlaying: Bool = false
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 30
    var onPlaybackEnded: (() -> Void)?

    var playCallCount = 0
    var lastPlayedURL: URL?
    var pauseCallCount = 0
    var resumeCallCount = 0
    var stopCallCount = 0
    var seekTime: TimeInterval?

    func play(url: URL) async {
        playCallCount += 1
        lastPlayedURL = url
        isPlaying = true
        currentTime = 0
    }

    func resume() {
        resumeCallCount += 1
        isPlaying = true
    }

    func pause() {
        pauseCallCount += 1
        isPlaying = false
    }

    func seek(to time: TimeInterval) {
        seekTime = time
        currentTime = time
    }

    func stop() {
        stopCallCount += 1
        isPlaying = false
        currentTime = 0
        duration = 0
    }

    func simulatePlaybackEnd() {
        isPlaying = false
        currentTime = 0
        onPlaybackEnded?()
    }
}
