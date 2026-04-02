//
//  SongsView.swift
//  itunes_api_poc
//

import SwiftUI

struct SongsView: View {
    @State var viewModel: SongsViewModel
    @Binding var path: NavigationPath
    @Environment(\.openPlayer) private var openPlayer
    @Environment(\.openAlbum) private var openAlbum
    @State private var isSearchBarVisible: Bool = true
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        ScrollViewReader { scrollProxy in
            List {
                // Liquid Glass search bar as first row
                Section {
                    searchField
                }
                .id("searchBar")
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .listRowSeparator(.hidden)

                // Main content
                contentSection
            }
            .listStyle(.plain)
            .scrollDismissesKeyboard(.interactively)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y > 50
            } action: { _, scrolledPastSearch in
                isSearchBarVisible = !scrolledPastSearch
            }
            .navigationTitle("Songs")
            .toolbar {
                if !isSearchBarVisible {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            withAnimation {
                                scrollProxy.scrollTo("searchBar", anchor: .top)
                            }
                            isSearchFocused = true
                        } label: {
                            Image(systemName: "magnifyingglass")
                        }
                        .accessibilityLabel("Search")
                    }
                }
            }
        .refreshable {
            await viewModel.refresh()
        }
        .sheet(item: $viewModel.selectedSongForOptions) { song in
            MoreOptionsSheet(song: song) { collectionId in
                viewModel.selectedSongForOptions = nil
                openAlbum(collectionId: collectionId)
            }
        }
        .task {
            if viewModel.recentlyPlayed.isEmpty {
                await viewModel.loadRecentlyPlayed()
            }
            if viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               case .loading = viewModel.state {
                viewModel.state = .empty
            }
        }
        .onAppear {
            // Silently refresh recently played (e.g. after playing a song)
            Task {
                await viewModel.loadRecentlyPlayed()
            }
        }
        .onChange(of: viewModel.searchText) { oldValue, newValue in
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty && !oldValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                // Search was cleared — reload recently played
                Task {
                    viewModel.hasSearched = false
                    await viewModel.loadRecentlyPlayed()
                    viewModel.state = .empty
                }
            }
        }
        } // ScrollViewReader
    }

    // MARK: - Liquid Glass Search Field

    private var searchField: some View {
        GlassSearchBar(text: $viewModel.searchText, placeholder: "Search", isFocused: $isSearchFocused) {
            Task { await viewModel.search() }
        }
    }

    // MARK: - Content Section

    @ViewBuilder
    private var contentSection: some View {
        switch viewModel.state {
        case .loading:
            Section {
                ProgressView("Searching…")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                    .accessibilityLabel("Loading songs")
            }
            .listRowSeparator(.hidden)

        case .loaded(let songs):
            songsSection(songs)

        case .empty:
            if viewModel.hasSearched {
                Section {
                    emptyStateView
                }
                .listRowSeparator(.hidden)
            } else if !viewModel.recentlyPlayed.isEmpty {
                recentlyPlayedSection
            } else {
                Section {
                    emptyStateView
                }
                .listRowSeparator(.hidden)
            }

        case .error(let message):
            Section {
                errorStateView(message: message)
            }
            .listRowSeparator(.hidden)
        }
    }

    // MARK: - Songs Section

    private func songsSection(_ songs: [SongDisplayItem]) -> some View {
        Section {
            ForEach(songs) { song in
                songRow(song)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 0, leading: 24, bottom: 0, trailing: 16))
                    .onAppear {
                        triggerPaginationIfNeeded(song: song, in: songs)
                    }
            }

            if viewModel.isLoadingMore {
                ProgressView("Loading more…")
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel("Loading more songs")
            }
        }
    }

    // MARK: - Song Row

    private func songRow(_ song: SongDisplayItem, autoAdvance: Bool = false) -> some View {
        HStack(spacing: 16) {
            Button {
                openPlayer(song: song, playlist: currentPlaylist, autoAdvance: autoAdvance)
            } label: {
                HStack(spacing: 16) {
                    CachedAsyncImage(url: song.artworkURL) {
                        Image(systemName: "music.note")
                            .font(.title2).foregroundStyle(.secondary)
                    }
                    .frame(width: 52, height: 52)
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
            }
            .buttonStyle(.plain)

            Button {
                viewModel.selectedSongForOptions = song
            } label: {
                Image(systemName: "ellipsis")
                    .font(.body).foregroundStyle(.secondary)
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("More options for \(song.trackName)")
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(song.trackName) by \(song.artistName)")
    }

    // MARK: - Recently Played Section

    private var recentlyPlayedSection: some View {
        Section {
            ForEach(viewModel.recentlyPlayed) { song in
                songRow(song, autoAdvance: true)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 0, leading: 24, bottom: 0, trailing: 16))
            }
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        let hasSearched = viewModel.hasSearched

        return VStack(spacing: 16) {
            Image(systemName: hasSearched ? "magnifyingglass" : "music.note.list")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            Text(hasSearched ? "No results found" : "Search for songs")
                .font(.title3).fontWeight(.medium)

            Text(hasSearched ? "Try a different search term." : "Use the search bar to find songs and start listening.")
                .font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 32)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(hasSearched ? "No results found. Try a different search term." : "Search for songs to get started.")
    }

    // MARK: - Error State

    private func errorStateView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
                .accessibilityHidden(true)

            Text("Something went wrong")
                .font(.title3).fontWeight(.medium)

            Text(message)
                .font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Task { await viewModel.search() }
            } label: {
                Label("Retry", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("Retry search")
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Pagination

    private func triggerPaginationIfNeeded(song: SongDisplayItem, in songs: [SongDisplayItem]) {
        guard songs.count >= 3 else { return }
        let thresholdIndex = songs.index(songs.endIndex, offsetBy: -3)
        if songs[thresholdIndex].id == song.id {
            Task { await viewModel.loadNextPage() }
        }
    }

    // MARK: - Helpers

    private var currentPlaylist: [SongDisplayItem] {
        if case .loaded(let songs) = viewModel.state {
            return songs
        }
        return viewModel.recentlyPlayed
    }
}
