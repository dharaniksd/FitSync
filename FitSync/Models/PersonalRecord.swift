import Foundation
import SwiftData

/// Tracks personal records (PRs) for each exercise
@Model
final class PersonalRecord {
    var id: UUID
    var exerciseId: UUID
    var exerciseName: String
    var maxWeight: Double
    var maxReps: Int
    var achievedDate: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        exerciseId: UUID,
        exerciseName: String,
        maxWeight: Double,
        maxReps: Int,
        achievedDate: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.exerciseId = exerciseId
        self.exerciseName = exerciseName
        self.maxWeight = maxWeight
        self.maxReps = maxReps
        self.achievedDate = achievedDate
        self.updatedAt = updatedAt
    }

    /// Formatted max weight display
    func maxWeightFormatted() -> String {
        let unit = UserSettings.shared.weightUnit
        let value = WeightUnit.kg.convert(maxWeight, to: unit)
        return "\\(value.formatted(.number.precision(.fractionLength(0...2)))) \\(unit.rawValue)"
    }

    /// Formatted stats display
    func statsFormatted() -> String {
        "\(maxWeightFormatted()) × \(maxReps) reps"
    }
}

/// Tracks workout statistics for analytics
@Model
final class WorkoutStats {
    var id: UUID
    var sessionId: UUID?
    var exerciseId: UUID?
    var exerciseName: String
    var totalVolume: Double
    var maxWeightInSession: Double
    var totalSets: Int
    var totalReps: Int
    var recordedDate: Date

    init(
        id: UUID = UUID(),
        sessionId: UUID? = nil,
        exerciseId: UUID? = nil,
        exerciseName: String,
        totalVolume: Double,
        maxWeightInSession: Double,
        totalSets: Int,
        totalReps: Int,
        recordedDate: Date = Date()
    ) {
        self.id = id
        self.sessionId = sessionId
        self.exerciseId = exerciseId
        self.exerciseName = exerciseName
        self.totalVolume = totalVolume
        self.maxWeightInSession = maxWeightInSession
        self.totalSets = totalSets
        self.totalReps = totalReps
        self.recordedDate = recordedDate
    }

    /// Formatted volume display
    func volumeFormatted() -> String {
        let unit = UserSettings.shared.weightUnit
        let value = WeightUnit.kg.convert(totalVolume, to: unit)
        return "\\(value.formatted(.number.precision(.fractionLength(0...2)))) \\(unit.rawValue)"
    }

    /// Average reps per set
    var avgRepsPerSet: Double {
        totalSets > 0 ? Double(totalReps) / Double(totalSets) : 0
    }
}
