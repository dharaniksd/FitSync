import Foundation

enum YouTubeHelper {
    private static func validID(_ value: String) -> Bool {
        value.utf8.count == 11 && value.utf8.allSatisfy {
            (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || $0 == 45 || $0 == 95
        }
    }

    static func extractVideoId(from input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if validID(trimmed) { return trimmed }
        let source = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let url = URLComponents(string: source),
              let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme),
              url.user == nil, url.password == nil, url.port == nil,
              let host = url.host?.lowercased() else { return nil }
        let path = url.path.split(separator: "/").map(String.init)
        let candidate: String?
        if ["youtu.be", "www.youtu.be"].contains(host), path.count == 1 {
            candidate = path.first
        } else if ["youtube.com", "www.youtube.com", "m.youtube.com", "music.youtube.com"].contains(host),
                  path == ["watch"] {
            candidate = url.queryItems?.first { $0.name == "v" }?.value
        } else if ["youtube.com", "www.youtube.com", "m.youtube.com", "www.youtube-nocookie.com"].contains(host),
                  path.count == 2, ["embed", "shorts", "live"].contains(path[0]) {
            candidate = path.last
        } else {
            return nil
        }
        guard let candidate, validID(candidate) else { return nil }
        return candidate
    }

    static func watchURL(for videoId: String) -> URL? {
        guard validID(videoId) else { return nil }
        return URL(string: "https://www.youtube.com/watch?v=\(videoId)")
    }
}
