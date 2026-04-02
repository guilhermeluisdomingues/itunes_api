//
//  MoreOptionsSheet.swift
//  itunes_api_poc
//

import SwiftUI

struct MoreOptionsSheet: View {
    let song: SongDisplayItem
    let onViewAlbum: (Int) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            // Drag indicator
            Capsule()
                .fill(.secondary.opacity(0.4))
                .frame(width: 36, height: 5)
                .padding(.top, 8)

            // Title + subtitle
            VStack(spacing: 2) {
                Text(song.trackName)
                    .font(.headline)
                Text(song.artistName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            // View album button
            Button {
                dismiss()
                onViewAlbum(song.collectionId)
            } label: {
                HStack {
                    Image("ic-setlist")
                        .renderingMode(.template)
                    Text("View album")
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("View album for \(song.albumName)")

            Spacer()
        }
        .presentationDetents([.height(180)])
        .presentationDragIndicator(.hidden)
    }
}
