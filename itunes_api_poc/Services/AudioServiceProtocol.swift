//
//  AudioServiceProtocol.swift
//  itunes_api_poc
//

import Foundation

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
