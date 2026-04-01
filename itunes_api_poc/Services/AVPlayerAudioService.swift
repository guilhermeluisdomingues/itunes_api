//
//  AVPlayerAudioService.swift
//  itunes_api_poc
//

import AVFoundation
import Observation

@Observable
final class AVPlayerAudioService: AudioServiceProtocol {

    private(set) var isPlaying: Bool = false
    private(set) var currentTime: TimeInterval = 0
    private(set) var duration: TimeInterval = 0
    var onPlaybackEnded: (() -> Void)?

    private let player = AVPlayer()
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var statusObservation: NSKeyValueObservation?

    init() {
        addPeriodicTimeObserver()
    }

    deinit {
        removeObservers()
    }

    // MARK: - AudioServiceProtocol

    func play(url: URL) async {
        stop()

        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)

        observeItemDuration(item)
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
        removeItemObservers()
    }

    // MARK: - Observers

    private func addPeriodicTimeObserver() {
        let interval = CMTime(seconds: 0.25, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: interval,
            queue: .main
        ) { [weak self] cmTime in
            MainActor.assumeIsolated {
                guard let self else { return }
                let seconds = cmTime.seconds
                if seconds.isFinite {
                    self.currentTime = seconds
                }
            }
        }
    }

    private func observeItemDuration(_ item: AVPlayerItem) {
        statusObservation = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            MainActor.assumeIsolated {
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
            MainActor.assumeIsolated {
                guard let self else { return }
                self.isPlaying = false
                self.seek(to: 0)
                self.onPlaybackEnded?()
            }
        }
    }

    private func removeItemObservers() {
        statusObservation?.invalidate()
        statusObservation = nil

        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
    }

    private func removeObservers() {
        if let timeObserver {
            player.removeTimeObserver(timeObserver)
            self.timeObserver = nil
        }
        removeItemObservers()
    }
}
