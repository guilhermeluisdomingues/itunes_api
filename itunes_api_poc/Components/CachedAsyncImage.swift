//
//  CachedAsyncImage.swift
//  itunes_api_poc
//

import SwiftUI

struct CachedAsyncImage<Placeholder: View>: View {
    let url: URL?
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                placeholder()
            }
        }
        .onAppear {
            loadFromCacheSync()
        }
        .task(id: url) {
            guard image == nil else { return }
            await loadImage()
        }
        .onChange(of: url) { _, newURL in
            // Reset when URL changes (e.g. skip forward/backward)
            image = nil
            if let newURL, let cached = ImageCache.shared.getMemory(for: newURL) {
                image = cached
            } else if let newURL, let diskImage = ImageCache.shared.loadFromDisk(for: newURL) {
                ImageCache.shared.setMemory(diskImage, for: newURL)
                image = diskImage
            }
        }
    }

    private func loadFromCacheSync() {
        guard image == nil, let url else { return }
        if let cached = ImageCache.shared.getMemory(for: url) {
            image = cached
        } else if let diskImage = ImageCache.shared.loadFromDisk(for: url) {
            ImageCache.shared.setMemory(diskImage, for: url)
            image = diskImage
        }
    }

    private func loadImage() async {
        guard let url else { return }

        // Memory cache
        if let cached = ImageCache.shared.getMemory(for: url) {
            self.image = cached
            return
        }

        // Disk cache
        if let diskImage = ImageCache.shared.loadFromDisk(for: url) {
            ImageCache.shared.setMemory(diskImage, for: url)
            self.image = diskImage
            return
        }

        // Network
        do {
            let request = URLRequest(url: url)
            let (data, _) = try await URLSession.shared.data(for: request)
            if let uiImage = UIImage(data: data) {
                ImageCache.shared.setMemory(uiImage, for: url)
                ImageCache.shared.saveToDisk(data, for: url)
                self.image = uiImage
            }
        } catch {
            // Failed to load — keep showing placeholder
        }
    }
}

// MARK: - Two-tier image cache (memory + disk)
// @unchecked Sendable justification: NSCache is thread-safe internally.
// Disk I/O uses atomic writes and reads from the Caches directory.
// The singleton is immutable after init (diskCacheURL is let, memoryCache is let).

final class ImageCache: @unchecked Sendable {
    static let shared = ImageCache()

    private let memoryCache = NSCache<NSURL, UIImage>()
    private let diskCacheURL: URL

    private init() {
        memoryCache.countLimit = 200

        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        diskCacheURL = caches.appendingPathComponent("ImageCache", isDirectory: true)

        try? FileManager.default.createDirectory(at: diskCacheURL, withIntermediateDirectories: true)
    }

    // MARK: - Memory

    func getMemory(for url: URL) -> UIImage? {
        memoryCache.object(forKey: url as NSURL)
    }

    func setMemory(_ image: UIImage, for url: URL) {
        memoryCache.setObject(image, forKey: url as NSURL)
    }

    // MARK: - Disk

    func loadFromDisk(for url: URL) -> UIImage? {
        let path = diskPath(for: url)
        guard let data = try? Data(contentsOf: path) else { return nil }
        return UIImage(data: data)
    }

    func saveToDisk(_ data: Data, for url: URL) {
        let path = diskPath(for: url)
        try? data.write(to: path, options: .atomic)
    }

    private func diskPath(for url: URL) -> URL {
        let filename = url.absoluteString.data(using: .utf8)!.base64EncodedString()
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "+", with: "-")
        return diskCacheURL.appendingPathComponent(filename)
    }
}
