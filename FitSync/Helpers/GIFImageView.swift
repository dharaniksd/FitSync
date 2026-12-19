import SwiftUI
import UIKit

// MARK: - GIF Image View (UIViewRepresentable)
/// Loads and plays an animated GIF from a URL with caching support.
/// Uses UIImageView which natively supports animated image sequences.

struct GIFImageView: UIViewRepresentable {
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
        // Avoid reloading if the same URL is already displayed
        if context.coordinator.currentURL == url { return }
        context.coordinator.currentURL = url
        imageView.image = nil

        let thumbnail = isThumbnail
        Task {
            do {
                let animatedImage: UIImage?
                if url.isFileURL {
                    animatedImage = try await Task.detached(priority: .userInitiated) {
                        let data = try Data(contentsOf: url)
                        return UIImage.animatedGIF(from: data, thumbnail: thumbnail)
                    }.value
                } else {
                    let (data, _) = try await URLSession.cachedImageSession.data(from: url)
                    animatedImage = UIImage.animatedGIF(from: data)
                }
                await MainActor.run {
                    guard context.coordinator.currentURL == url else { return }
                    imageView.image = animatedImage
                }
            } catch {
                // Silently fail – placeholder background is already visible
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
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
            // Limit decoded frame memory for the 48-point list rows.
            let frame = thumbnail
                ? CGImageSourceCreateThumbnailAtIndex(source, i, [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceThumbnailMaxPixelSize: 144
                ] as CFDictionary)
                : CGImageSourceCreateImageAtIndex(source, i, nil)
            guard let cgImage = frame else { continue }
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
