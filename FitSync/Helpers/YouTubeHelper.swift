import Foundation

enum YouTubeHelper {
    /// Extracts the YouTube video ID from a variety of URL formats, or returns the string
    /// as-is if it looks like a raw video ID (no slashes or dots).
    static func extractVideoId(from input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        // If the input doesn't look like a URL, treat it as a raw video ID.
        if !trimmed.contains("youtube") && !trimmed.contains("youtu.be") && !trimmed.contains(".") {
            return trimmed
        }

        guard let url = URL(string: trimmed) else { return nil }

        // youtu.be/<videoId>
        if let host = url.host, host.contains("youtu.be") {
            let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            if !path.isEmpty { return path }
        }

        // youtube.com/watch?v=<videoId>
        if let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let v = components.queryItems?.first(where: { $0.name == "v" })?.value,
           !v.isEmpty {
            return v
        }

        // youtube.com/embed/<videoId>  or  youtube.com/shorts/<videoId>
        let pathComponents = url.pathComponents.filter { $0 != "/" }
        if let idx = pathComponents.firstIndex(where: { $0 == "embed" || $0 == "shorts" }),
           pathComponents.indices.contains(idx + 1) {
            return pathComponents[idx + 1]
        }

        // Last path component as fallback
        let last = url.lastPathComponent
        if !last.isEmpty && !last.contains(".") { return last }

        return nil
    }

    /// Returns the standard YouTube watch URL for a given video ID.
    static func watchURL(for videoId: String) -> URL? {
        URL(string: "https://www.youtube.com/watch?v=\(videoId)")
    }
}
