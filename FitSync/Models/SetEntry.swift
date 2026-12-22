import Foundation
import SwiftData

// MARK: - Set Type

enum SetType: String, CaseIterable, Codable {
    case warmup  = "warmup"
    case working = "working"
    case dropset = "dropset"
    case failure = "failure"

    var displayName: String {
        switch self {
        case .warmup:  return "Warm-up"
        case .working: return "Working"
        case .dropset: return "Drop Set"
        case .failure: return "To Failure"
        }
    }

    var shortName: String {
        switch self {
        case .warmup:  return "W"
        case .working: return "S"
        case .dropset: return "D"
        case .failure: return "F"
        }
    }

    var color: String {
        switch self {
        case .warmup:  return "orange"
        case .working: return "blue"
        case .dropset: return "purple"
        case .failure: return "red"
        }
    }
}

@Model
final class SetEntry {
    var id: UUID
    var setNumber: Int
    var reps: Int
    var weight: Double        // kg (strength)
    var notes: String
    var completedAt: Date
    // Nil marks a legacy draft whose user intent is unknown. Preserve it.
    var fillableFields: Int?
    var editToken: UUID?
    var isLogged: Bool = false
    @Attribute var setTypeRaw: String = "working"
    @Attribute var rpe: Double = 0
    // Cardio fields
    var distanceMeters: Int?
    @Attribute var durationSeconds: Int = 0   // duration in seconds
    @Attribute var cardioLevel: Int = 5       // effort level 1–10

    var sessionExercise: SessionExercise?

    var setType: SetType {
        get { SetType(rawValue: setTypeRaw) ?? .working }
        set { setTypeRaw = newValue.rawValue }
    }

    /// Epley 1RM formula: weight * (1 + reps/30)
    var estimatedOneRepMax: Double {
        guard reps > 0, weight > 0 else { return 0 }
        if reps == 1 { return weight }
        return weight * (1 + Double(reps) / 30.0)
    }

    init(
        id: UUID = UUID(),
        setNumber: Int = 1,
        reps: Int = 0,
        weight: Double = 0,
        notes: String = "",
        completedAt: Date = Date(),
        setType: SetType = .working,
        rpe: Double = 0,
        durationSeconds: Int = 0,
        cardioLevel: Int = 5
    ) {
        self.id = id
        self.setNumber = setNumber
        self.reps = reps
        self.weight = weight
        self.notes = notes
        self.completedAt = completedAt
        self.setTypeRaw = setType.rawValue
        self.rpe = rpe
        self.durationSeconds = durationSeconds
        self.cardioLevel = cardioLevel
    }
}
