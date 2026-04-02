//
//  AVPlayerAudioService.swift
//  itunes_api_poc
//

import AVFoundation
import Observation

@MainActor
protocol AudioServiceProtocol: AnyObject {
    var isPlaying: Bool { get }
    var currentTime: TimeInterval { get }
    var duration: TimeInterval { get }
    var onPlaybackEnded: (() -> Void)? { get set }
    func play(url: URL) async
    func resume()
    func pause()
    func seek(to time: TimeInterval)
    func stop()
}

@Observable
@MainActor
final class AVPlayerAudioService: AudioServiceProtocol {

    static let shared = AVPlayerAudioService()

    private(set) var isPlaying: Bool = false
    private(set) var currentTime: TimeInterval = 0
    private(set) var duration: TimeInterval = 0
    var onPlaybackEnded: (() -> Void)?

    private let player = AVPlayer()
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var statusObservation: NSKeyValueObservation?

    private init() {
        setupPeriodicTimeObserver()
    }

    // MARK: - AudioServiceProtocol

    func play(url: URL) async {
        stop()

        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)

        observeItemStatus(item)
        observePlaybackEnd()

        player.play()
        isPlaying = true
    }

    func pause() {
        player.pause()
        isPlaying = false
    }

    func resume() {
        player.play()
        isPlaying = true
    }

    func seek(to time: TimeInterval) {
        let cmTime = CMTime(seconds: time, preferredTimescale: 600)
        player.seek(to: cmTime, toleranceBefore: .zero, toleranceAfter: .zero)
        currentTime = time
    }

    func stop() {
        player.pause()
        player.seek(to: .zero)
        isPlaying = false
        currentTime = 0
        duration = 0
        clearItemObservers()
    }

    // MARK: - Observers

    private func setupPeriodicTimeObserver() {
        let interval = CMTime(seconds: 0.25, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: interval,
            queue: .main
        ) { [weak self] cmTime in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let seconds = cmTime.seconds
                if seconds.isFinite {
                    self.currentTime = seconds
                }
            }
        }
    }

    private func observeItemStatus(_ item: AVPlayerItem) {
        statusObservation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if item.status == .readyToPlay {
                    let seconds = item.duration.seconds
                    if seconds.isFinite {
                        self.duration = seconds
                    }
                }
            }
        }
    }

    private func observePlaybackEnd() {
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: player.currentItem,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isPlaying = false
                self.seek(to: 0)
                self.onPlaybackEnded?()
            }
        }
    }

    private func clearItemObservers() {
        statusObservation?.invalidate()
        statusObservation = nil

        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
    }
}
