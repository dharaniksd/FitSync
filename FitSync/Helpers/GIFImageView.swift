import SwiftUI
import UIKit

// MARK: - GIF Image View (UIViewRepresentable)
/// Loads and plays an animated GIF from a URL with caching support.
/// Uses UIImageView which natively supports animated image sequences.

struct GIFImageView: UIViewRepresentable {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    let url: URL
    var canvasColor: UIColor = .secondarySystemFill
    var contentMode: UIView.ContentMode = .scaleAspectFill
    var isThumbnail = false

    func makeUIView(context: Context) -> UIImageView {
        let imageView = UIImageView()
        imageView.contentMode = contentMode
        imageView.clipsToBounds = true
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return imageView
    }

    func updateUIView(_ imageView: UIImageView, context: Context) {
        imageView.backgroundColor = canvasColor
        // A scene or motion change can switch the same URL between still and animated.
        let thumbnail = isThumbnail || reduceMotion || phase != .active
        if context.coordinator.currentURL == url, context.coordinator.still == thumbnail { return }
        context.coordinator.task?.cancel()
        context.coordinator.still = thumbnail
        context.coordinator.currentURL = url
        imageView.image = UIImage(systemName: "photo")
        imageView.tintColor = .secondaryLabel

        context.coordinator.task = Task {
            do {
                let remote: Data?
                if url.isFileURL {
                    remote = nil
                } else {
                    guard url.scheme?.lowercased() == "https", url.host != nil else { return }
                    remote = try await URLSession.cachedImageSession.data(from: url).0
                }
                try Task.checkCancellation()
                let decoder = Task.detached(priority: .userInitiated) {
                    let data = try remote ?? Data(contentsOf: url)
                    try Task.checkCancellation()
                    return UIImage.animatedGIF(from: data, thumbnail: thumbnail)
                }
                let animatedImage = try await withTaskCancellationHandler {
                    try await decoder.value
                } onCancel: {
                    decoder.cancel()
                }
                await MainActor.run {
                    guard !Task.isCancelled, context.coordinator.currentURL == url else { return }
                    imageView.image = animatedImage ?? UIImage(systemName: "photo")
                }
            } catch {
                // Keep the placeholder if a remote resource is unavailable.
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    static func dismantleUIView(_ view: UIImageView, coordinator: Coordinator) {
        coordinator.task?.cancel()
        coordinator.currentURL = nil
        view.image = nil
    }

    final class Coordinator {
        var still = false
        var task: Task<Void, Never>?
        var currentURL: URL?
    }
}

// MARK: - UIImage GIF Extension

extension UIImage {
    /// Creates an animated UIImage from GIF data.
    /// Falls back to a static UIImage if decoding as GIF fails.
    nonisolated static func animatedGIF(from data: Data, thumbnail: Bool = false) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return UIImage(data: data)
        }

        let count = CGImageSourceGetCount(source)

        // If only 1 frame, return a static image
        if count <= 1 {
            return UIImage(data: data)
        }

        var images: [UIImage] = []
        var totalDuration: Double = 0

        for i in 0..<count {
            guard !Task.isCancelled else { return nil }
            // Limit decoded frame memory for the 48-point list rows.
            let frame = thumbnail
                ? CGImageSourceCreateThumbnailAtIndex(source, i, [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceThumbnailMaxPixelSize: 144
                ] as CFDictionary)
                : CGImageSourceCreateImageAtIndex(source, i, nil)
            guard let cgImage = frame else { continue }
            if thumbnail { return UIImage(cgImage: cgImage) }
            images.append(UIImage(cgImage: cgImage))
            totalDuration += frameDuration(at: i, source: source)
        }

        // Ensure a minimum duration so animation is visible
        if totalDuration < 0.1 {
            totalDuration = Double(count) * 0.1
        }

        return UIImage.animatedImage(with: images, duration: totalDuration)
    }

    private nonisolated static func frameDuration(at index: Int, source: CGImageSource) -> Double {
        let defaultDuration = 0.1

        guard let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any],
              let gifProperties = properties[kCGImagePropertyGIFDictionary] as? [CFString: Any] else {
            return defaultDuration
        }

        // Try unclamped delay time first, then clamped
        if let delay = gifProperties[kCGImagePropertyGIFUnclampedDelayTime] as? Double, delay > 0 {
            return delay
        }
        if let delay = gifProperties[kCGImagePropertyGIFDelayTime] as? Double, delay > 0 {
            return delay
        }

        return defaultDuration
    }
}

// MARK: - SwiftUI Convenience Wrapper

/// A SwiftUI view that displays an animated GIF from a bundled or remote URL.
/// Shows a loading indicator while downloading, and a placeholder on failure.
struct AnimatedGIFView: View {
    let url: URL
    var contentMode: UIView.ContentMode = .scaleAspectFill
    var isThumbnail = false

    var body: some View {
        GIFImageView(url: url, contentMode: contentMode, isThumbnail: isThumbnail)
    }
}

// MARK: - URL GIF Detection Helper

extension URL {
    var isGIF: Bool {
        pathExtension.lowercased() == "gif"
    }
}

extension String {
    var isGIFURL: Bool {
        lowercased().hasSuffix(".gif")
    }
}
