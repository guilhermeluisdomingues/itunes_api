//
//  AlbumView.swift
//  itunes_api_poc
//

import SwiftUI

struct AlbumView: View {
    @State var viewModel: AlbumViewModel
    @Binding var path: NavigationPath
    @Environment(\.openPlayer) private var openPlayer

    var body: some View {
        contentView
            .navigationBarTitleDisplayMode(.inline)
            .task {
                if case .loading = viewModel.state {
                    await viewModel.loadAlbum()
                }
            }
    }

    @ViewBuilder
    private var contentView: some View {
        switch viewModel.state {
        case .loading:
            ProgressView("Loading album…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityLabel("Loading album")

        case .loaded(let album):
            albumContent(album)

        case .empty:
            emptyStateView

        case .error(let message):
            errorStateView(message: message)
        }
    }

    // MARK: - Album Content

    private func albumContent(_ album: AlbumDisplayItem) -> some View {
        List {
            // Header: artwork centered, album title, artist
            Section {
                VStack(spacing: 12) {
                    CachedAsyncImage(url: album.highResArtworkURL ?? album.artworkURL) {
                        Image(systemName: "music.note")
                            .font(.system(size: 64))
                            .foregroundStyle(.secondary)
                    }
                    .frame(width: 180, height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(radius: 4)

                    Text(album.albumName)
                        .font(.title3)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)

                    Text(album.artistName)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(album.albumName) by \(album.artistName)")
            }
            .listRowSeparator(.hidden)

            // Song list — simple rows, tap to play
            Section {
                ForEach(album.songs) { song in
                    HStack(spacing: 12) {
                        CachedAsyncImage(url: song.artworkURL) {
                            Image(systemName: "music.note")
                                .font(.body).foregroundStyle(.secondary)
                        }
                        .frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(song.trackName)
                                .font(.body).lineLimit(1)
                            Text(song.artistName)
                                .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                        }

                        Spacer()
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        openPlayer(song: song, playlist: album.songs, autoAdvance: true)
                    }
                    .listRowSeparator(.hidden)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(song.trackName) by \(song.artistName)")
                    .accessibilityHint("Plays this song")
                }
            }
        }
        .listStyle(.plain)
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "music.note.list")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("No songs available")
                .font(.title3).fontWeight(.medium)
            Text("This album has no tracks to display.")
                .font(.subheadline).foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Error State

    private func errorStateView(message: String) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
            Text("Something went wrong")
                .font(.title3).fontWeight(.medium)
            Text(message)
                .font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                Task { await viewModel.loadAlbum() }
            } label: {
                Label("Retry", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.borderedProminent)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
