import Foundation
import SwiftData

// MARK: - Exercise Type

enum ExerciseType: String, CaseIterable, Codable {
    case strength = "strength"
    case cardio   = "cardio"

    var displayName: String {
        switch self {
        case .strength: return "Strength"
        case .cardio:   return "Cardio"
        }
    }

    var systemImage: String {
        switch self {
        case .strength: return "dumbbell.fill"
        case .cardio:   return "heart.fill"
        }
    }
}

@Model
final class Exercise {
    var id: UUID
    var name: String
    var primaryMuscle: String
    var equipment: String
    var instructions: String
    var isUserCreated: Bool
    var createdAt: Date
    @Attribute var exerciseTypeRaw: String = "strength"

    @Relationship(deleteRule: .cascade) var media: [ExerciseMedia]

    var exerciseType: ExerciseType {
        get { ExerciseType(rawValue: exerciseTypeRaw) ?? .strength }
        set { exerciseTypeRaw = newValue.rawValue }
    }

    var isCardio: Bool { exerciseType == .cardio }

    init(
        id: UUID = UUID(),
        name: String,
        primaryMuscle: String = "",
        equipment: String = "",
        instructions: String = "",
        isUserCreated: Bool = false,
        createdAt: Date = Date(),
        exerciseType: ExerciseType = .strength
    ) {
        self.id = id
        self.name = name.trimmingCharacters(in: .whitespaces)
        self.primaryMuscle = primaryMuscle.trimmingCharacters(in: .whitespaces)
        self.equipment = equipment.trimmingCharacters(in: .whitespaces)
        self.instructions = instructions.trimmingCharacters(in: .whitespaces)
        self.isUserCreated = isUserCreated
        self.createdAt = createdAt
        self.exerciseTypeRaw = exerciseType.rawValue
        self.media = []
    }

    /// Validates that the exercise has required fields
    func isValid() -> Bool {
        !name.isEmpty
    }

    /// Returns validation errors if any
    func validationErrors() -> [String] {
        var errors: [String] = []
        if name.isEmpty {
            errors.append("Exercise name is required")
        }
        return errors
    }

    /// Returns the best image media for thumbnails.
    /// Prefers GIF images (animated), then other images, sorted by order.
    var bestThumbnailMedia: ExerciseMedia? {
        let imageMedia = media
            .filter { $0.type == .remoteImage || $0.type == .localImage }
            .sorted { $0.order < $1.order }

        // Prefer a GIF for animated thumbnails
        if let gif = imageMedia.first(where: { $0.value.lowercased().hasSuffix(".gif") }) {
            return gif
        }
        // Fall back to any image media
        return imageMedia.first
    }
}

extension Exercise {
    // Match the bundled filenames without changing saved media or its order.
    var demonstrationURLs: [URL] {
        let normalizedName = name.lowercased().filter { $0.isLetter || $0.isNumber }
        // Today's workouts use both names for the same treadmill demonstration.
        let key = normalizedName == "inclinetreadmillwalking" ? "inclinetreadmill" : normalizedName
        return ["male", "female"].compactMap { variant in
            Bundle.main.url(forResource: "\(key)-\(variant)", withExtension: "gif", subdirectory: "ExerciseGIFs")
        }
    }
}
