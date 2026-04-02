//
//  PlayerView.swift
//  itunes_api_poc
//

import SwiftUI
import Combine

struct PlayerView: View {
    @State var viewModel: PlayerViewModel
    @Environment(\.openAlbum) private var openAlbum
    @State private var showMoreOptions: Bool = false

    private let timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            artworkView

            Spacer()

            // Song info + repeat
            VStack(alignment: .leading, spacing: 6) {
                Text(viewModel.song.trackName)
                    .font(.title2)
                    .fontWeight(.bold)
                    .lineLimit(1)

                HStack {
                    Text(viewModel.song.artistName)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    Spacer()

                    Button {
                        viewModel.isRepeatEnabled.toggle()
                    } label: {
                        Image("ic-play-on-repeat")
                            .renderingMode(.template)
                            .foregroundStyle(viewModel.isRepeatEnabled ? .yellow : .secondary)
                    }
                    .accessibilityLabel(viewModel.isRepeatEnabled ? "Repeat one" : "Repeat off")
                }
            }
            .padding(.horizontal, 24)

            // Timeline
            timelineView
                .padding(.horizontal, 24)
                .padding(.top, 4)

            Spacer().frame(height: 24)

            // Playback controls
            playbackControls

            Spacer().frame(height: 48)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle(viewModel.song.albumName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showMoreOptions = true
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                }
                .accessibilityLabel("More options")
            }
        }
        .sheet(isPresented: $showMoreOptions) {
            MoreOptionsSheet(song: viewModel.song) { collectionId in
                showMoreOptions = false
                openAlbum(collectionId: collectionId)
            }
        }
        .onReceive(timer) { _ in
            viewModel.syncPlaybackState()
        }
        .task {
            await viewModel.startPlayback()
        }
        .onDisappear {
            viewModel.stopPlayback()
        }
    }

    // MARK: - Artwork

    private var artworkView: some View {
        CachedAsyncImage(url: viewModel.song.highResArtworkURL ?? viewModel.song.artworkURL) {
            Image(systemName: "music.note")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)
        }
        .frame(width: 280, height: 280)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(radius: 8)
        .accessibilityLabel("Album artwork for \(viewModel.song.albumName)")
    }

    // MARK: - Timeline

    private var timelineView: some View {
        VStack(spacing: 4) {
            Slider(
                value: $viewModel.currentTime,
                in: 0...max(viewModel.duration, 1)
            ) {
                Text("Playback position")
            } onEditingChanged: { editing in
                if !editing {
                    viewModel.seek(to: viewModel.currentTime)
                }
            }
            .accessibilityLabel("Playback position")
            .accessibilityValue("\(formattedTime(viewModel.currentTime)) of \(formattedTime(viewModel.duration))")

            HStack {
                Text(formattedTime(viewModel.currentTime))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()

                Spacer()

                Text("-\(formattedTime(max(viewModel.duration - viewModel.currentTime, 0)))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }

    // MARK: - Playback Controls

    private var playbackControls: some View {
        HStack(spacing: 36) {
            Button {
                Task { await viewModel.skipBackward() }
            } label: {
                Image(systemName: "backward.fill")
                    .font(.title2)
            }
            .buttonStyle(.plain)
            .disabled(!viewModel.canSkipBackward)
            .opacity(viewModel.canSkipBackward ? 1 : 0.3)
            .accessibilityLabel("Skip backward")
            .accessibilityHint("Plays the previous song")

            Button {
                Task { await viewModel.togglePlayback() }
            } label: {
                Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 36))
                    .frame(width: 64, height: 64)
                    .background(
                        Circle()
                            .stroke(.secondary.opacity(0.5), lineWidth: 2)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(viewModel.isPlaying ? "Pause" : "Play")
            .accessibilityHint(viewModel.isPlaying ? "Pauses playback" : "Plays the current song")

            Button {
                Task { await viewModel.skipForward() }
            } label: {
                Image(systemName: "forward.fill")
                    .font(.title2)
            }
            .buttonStyle(.plain)
            .disabled(!viewModel.canSkipForward)
            .opacity(viewModel.canSkipForward ? 1 : 0.3)
            .accessibilityLabel("Skip forward")
            .accessibilityHint("Plays the next song")
        }
    }

    // MARK: - Helpers

    private func formattedTime(_ time: TimeInterval) -> String {
        let totalSeconds = Int(max(time, 0))
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}
