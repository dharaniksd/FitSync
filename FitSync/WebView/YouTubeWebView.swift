import SwiftUI
import SafariServices

// MARK: – YouTube Thumbnail + In-App Safari Player

/// Shows a YouTube video thumbnail with a play button.
/// Tapping opens the video in an in-app Safari browser (SFSafariViewController),
/// which avoids YouTube embed errors 150/152/153 that occur in WKWebView.
struct YouTubePlayerView: View {
    let videoId: String

    @State private var showSafari = false
    @State private var thumbnailFailed = false

    private var thumbnailURL: URL? {
        // mqdefault = 320x180, hqdefault = 480x360, sddefault = 640x480
        URL(string: "https://img.youtube.com/vi/\(videoId)/hqdefault.jpg")
    }

    private var watchURL: URL? {
        YouTubeHelper.watchURL(for: videoId)
    }

    var body: some View {
        if watchURL == nil {
            Label("Video unavailable", systemImage: "video.slash")
                .foregroundStyle(.secondary)
        } else {
            playerButton
        }
    }

    private var playerButton: some View {
        Button {
            showSafari = true
        } label: {
            ZStack {
                // Thumbnail
                if let thumbnailURL, !thumbnailFailed {
                    AsyncImage(url: thumbnailURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(16/9, contentMode: .fill)
                        case .failure:
                            placeholderView
                                .onAppear { thumbnailFailed = true }
                        case .empty:
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .frame(height: 200)
                                .background(Color(.secondarySystemGroupedBackground))
                        @unknown default:
                            placeholderView
                        }
                    }
                } else {
                    placeholderView
                }

                // Play button overlay
                if !thumbnailFailed {
                    Circle()
                        .fill(.red)
                        .frame(width: 60, height: 60)
                        .overlay(
                            Image(systemName: "play.fill")
                                .font(.title2)
                                .foregroundColor(.white)
                                .offset(x: 2)
                        )
                        .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
                }
            }
        }
        .buttonStyle(.plain)
        .frame(height: 200)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color(.systemFill), lineWidth: 1)
        )
        .fullScreenCover(isPresented: $showSafari) {
            if let url = watchURL {
                SafariView(url: url)
                    .ignoresSafeArea()
            }
        }
    }

    @ViewBuilder
    private var placeholderView: some View {
        ZStack {
            Color(.secondarySystemGroupedBackground)
            VStack(spacing: 8) {
                Image(systemName: "play.rectangle.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(.secondary)
                Text("Preview unavailable. Open YouTube")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(height: 200)
    }
}

// MARK: – SFSafariViewController wrapper

struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let config = SFSafariViewController.Configuration()
        config.entersReaderIfAvailable = false
        config.barCollapsingEnabled = true

        let safari = SFSafariViewController(url: url, configuration: config)
        safari.preferredControlTintColor = .systemBlue
        safari.dismissButtonStyle = .close
        return safari
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
