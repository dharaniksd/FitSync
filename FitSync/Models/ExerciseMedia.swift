import Foundation
import SwiftData

enum MediaType: String, Codable {
    case localImage
    case remoteImage
    case youtubeVideo
}

@Model
final class ExerciseMedia {
    var id: UUID
    var type: MediaType
    /// For localImage: relative file name inside Documents/FitSyncMedia/
    /// For remoteImage: URL string
    /// For youtubeVideo: videoId string (e.g. "dQw4w9WgXcQ")
    var value: String
    var order: Int

    var exercise: Exercise?

    init(
        id: UUID = UUID(),
        type: MediaType,
        value: String,
        order: Int = 0
    ) {
        self.id = id
        self.type = type
        self.value = value
        self.order = order
    }
}
