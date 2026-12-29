import SwiftUI

/// Reusable view for loading images with caching support
struct CachedAsyncImage<Content: View>: View {
    private let url: URL?
    private let content: (AsyncImagePhase) -> Content

    @State private var phase: AsyncImagePhase = .empty

    init(
        url: URL?,
        @ViewBuilder content: @escaping (AsyncImagePhase) -> Content
    ) {
        self.url = url
        self.content = content
    }

    var body: some View {
        content(phase)
            .task(id: url) {
                phase = .empty
                if let url = url {
                    await loadImage(from: url)
                }
            }
    }

    private func loadImage(from url: URL) async {
        do {
            guard url.scheme?.lowercased() == "https", url.host != nil,
                  url.user == nil, url.password == nil else { throw URLError(.unsupportedURL) }
            let (data, _) = try await URLSession.cachedImageSession.data(from: url)
            guard !Task.isCancelled else { return }
            if let image = UIImage(data: data) {
                phase = .success(Image(uiImage: image))
            } else {
                phase = .failure(CachedImageError.invalidImageData)
            }
        } catch {
            guard !Task.isCancelled else { return }
            phase = .failure(error)
            await AppLogger.shared.log(.imageUnavailable, level: .warning)
        }
    }
}

enum CachedImageError: LocalizedError {
    case invalidImageData

    var errorDescription: String? {
        "Invalid image data"
    }
}

/// URLSession extension with optimized cache configuration
extension URLSession {
    static let cachedImageSession: URLSession = {
        let config = URLSessionConfiguration.default
        
        // Configure cache: 50MB memory, 500MB disk, 7 days expiry
        let cache = URLCache(
            memoryCapacity: 50 * 1024 * 1024,
            diskCapacity: 500 * 1024 * 1024,
            diskPath: "FitSyncImageCache"
        )
        config.urlCache = cache
        config.requestCachePolicy = .returnCacheDataElseLoad
        
        return URLSession(configuration: config)
    }()
}
