//
//  SplashView.swift
//  itunes_api_poc
//

import SwiftUI

struct SplashView: View {
    @State var viewModel: SplashViewModel

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "music.note.list")
                .font(.system(size: 64))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)

            Text("iTunes Search")
                .font(.largeTitle)
                .fontWeight(.bold)

            ProgressView("Loading…")
                .controlSize(.regular)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 0))
        .task {
            await viewModel.initialize()
        }
    }
}
