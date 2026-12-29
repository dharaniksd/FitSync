import Foundation
import SwiftData

@Model
final class SessionExercise {
    var id: UUID
    var order: Int
    var plannedRestSeconds: Int?
    var tracking: ExerciseTracking { exercise?.tracking ?? .legacyStrength }
    var usesDuration: Bool { tracking.timed }

    var isSkipped: Bool = false

    var currentSet: SetEntry? {
        isSkipped ? nil : sortedSets.first { !$0.isLogged }
    }

    var completedSetCount: Int { sets.count(where: \.isLogged) }

    var isComplete: Bool {
        !sets.isEmpty && sets.allSatisfy(\.isLogged)
    }
    @Attribute var supersetGroupID: String = ""
    @Attribute var exerciseNotes: String = ""

    var session: WorkoutSession?
    var exercise: Exercise?
    @Relationship(deleteRule: .cascade) var sets: [SetEntry]

    init(
        id: UUID = UUID(),
        order: Int = 0,
        supersetGroupID: String = "",
        exerciseNotes: String = ""
    ) {
        self.id = id
        self.order = order
        self.supersetGroupID = supersetGroupID
        self.exerciseNotes = exerciseNotes
        self.sets = []
    }

    var sortedSets: [SetEntry] {
        sets.sorted { $0.setNumber < $1.setNumber }
    }

    var isInSuperset: Bool { !supersetGroupID.isEmpty }

    /// Calculates total volume (weight × reps) for this exercise
    func totalVolume() -> Double {
        guard tracking.volume else { return 0 }
        return measuredSets.reduce(0) { acc, set in
            acc + set.trainingVolume
        }
    }

    /// Returns max weight for this exercise
    func maxWeight() -> Double {
        guard tracking.volume else { return 0 }
        return measuredSets.map { Double($0.weight) }.max() ?? 0
    }

    /// Best estimated 1RM across all working sets
    func bestEstimated1RM() -> Double {
        measuredSets.filter { $0.setType == .working }
            .map { $0.estimatedOneRepMax }
            .max() ?? 0
    }

    /// Progressive overload suggestion: returns suggested weight for next session
    func suggestedNextWeight() -> Double? {
        guard tracking.volume else { return nil }
        let workingSets = measuredSets.filter { $0.setType == .working }
        guard !workingSets.isEmpty else { return nil }
        let maxW = workingSets.map { $0.weight }.max() ?? 0
        guard maxW > 0 else { return nil }
        let avgReps = workingSets.map { $0.reps }.reduce(0, +) / workingSets.count
        // If avg reps >= target (10), suggest +2.5 kg
        return avgReps >= 10 ? maxW + 2.5 : maxW
    }
}

extension SessionExercise {
    // Use the same validation as history edits and award evidence.
    var measuredSets: [SetEntry] { measuredSets(using: tracking) }

    func measuredSets(using rules: ExerciseTracking) -> [SetEntry] {
        guard rules.isValid else { return [] }
        return measuredSets(validated: rules)
    }

    fileprivate func measuredSets(validated rules: ExerciseTracking) -> [SetEntry] {
        guard exercise != nil, !isSkipped else { return [] }
        var seen = Set<UUID>()
        return sets.filter { set in
            guard set.isLogged, let type = SetType(rawValue: set.setTypeRaw), type != .warmup,
                  set.reps <= 1_000_000, set.weight <= 1_000_000,
                  set.durationSeconds <= 31_536_000 else { return false }
            let row = HistoryDraft.Row(id: set.id, number: set.setNumber, weight: set.weight,
                                       reps: set.reps, seconds: set.durationSeconds, level: set.cardioLevel,
                                       distance: set.distanceMeters, notes: "", side: set.side)
            return row.valid(for: rules) && seen.insert(set.id).inserted
        }
    }
}

/// One canonical movement per finished session. Never persist derived records.
struct MovementResult: Identifiable {
    let id: UUID
    let date: Date
    let exercise: Exercise
    var count = 0
    var reps = 0
    var maxReps = 0
    var load = 0.0
    var volume = 0.0
    var bestSet = 0.0
    var estimate = 0.0
    var seconds = 0.0
    var meters = 0.0
    var pairedSeconds = 0.0
    var hold = 0
    var assistance = [Int: Double]()

    var pace: Double? { pairedSeconds > 0 && meters > 0 ? pairedSeconds * 1000 / meters : nil }
    var speed: Double? { pace.map { 3600 / $0 } }

    static func history(_ sessions: [WorkoutSession]) -> [Self] {
        var output = [Self]()
        // Reuse rules only within this synchronous read. Edits are visible on the next call.
        var profiles = [ObjectIdentifier: (exercise: Exercise, rules: ExerciseTracking)]()
        for session in sessions where session.isFinished {
            var rows = [UUID: Self]()
            var seen = Set<UUID>()
            for item in session.sessionExercises {
                guard let exercise = item.exercise else { continue }
                let key = ObjectIdentifier(exercise)
                let rules: ExerciseTracking
                if let profile = profiles[key] {
                    rules = profile.rules
                } else {
                    rules = exercise.tracking
                    guard rules.isValid else { continue }
                    profiles[key] = (exercise, rules)
                }
                var row = rows[exercise.id] ?? Self(id: session.id, date: session.date, exercise: exercise)
                for set in item.measuredSets(validated: rules) where seen.insert(set.id).inserted {
                    row.count += 1
                    let repetitions = rules.supports("reps") ? set.recordedRepetitions : 0
                    if rules.supports("reps") {
                        row.reps += repetitions
                        row.maxReps = max(row.maxReps, repetitions)
                    }
                    if rules.volume {
                        row.load = max(row.load, set.weight)
                        let volume = set.weight * Double(repetitions)
                        row.volume += volume
                        row.bestSet = max(row.bestSet, volume)
                        row.estimate = max(row.estimate, set.estimatedOneRepMax(using: rules))
                    }
                    if rules.supports("assistance"), set.weight > 0 {
                        row.assistance[repetitions] = min(row.assistance[repetitions] ?? .infinity, set.weight)
                    }
                    if rules.supports("hold") { row.hold = max(row.hold, set.durationSeconds) }
                    if rules.category == "cardio", rules.duration, set.durationSeconds > 0 {
                        row.seconds += Double(set.durationSeconds)
                        if rules.supports("distance"), let distance = set.distanceMeters, distance > 0 {
                            row.meters += Double(distance)
                            row.pairedSeconds += Double(set.durationSeconds)
                        }
                    }
                }
                if row.count > 0 { rows[exercise.id] = row }
            }
            output.append(contentsOf: rows.values)
        }
        return output.sorted { $0.date < $1.date }
    }
}

struct MuscleExposure {
    var primary = 0
    var secondary = 0
    var sessions = [UUID: Date]()
    var count: Int { primary + secondary }
    var intensity: Int { count == 0 ? 0 : count < 4 ? 1 : count < 9 ? 2 : 3 }

    static func groups(_ rows: [MovementResult], includeSecondary: Bool) -> [String: Self] {
        var result = [String: Self]()
        for row in rows where !row.exercise.isCardio {
            let name = row.exercise.primaryMuscle.trimmingCharacters(in: .whitespacesAndNewlines)
            let primary = name.isEmpty ? String(localized: "Other") : name
            result[primary, default: Self()].primary += row.count
            result[primary, default: Self()].sessions[row.id] = row.date
            if includeSecondary, !row.exercise.isUserCreated {
                for group in Set(BundledLibrary.movements[row.exercise.id]?.secondary ?? [])
                    where !group.isEmpty && group.caseInsensitiveCompare(primary) != .orderedSame {
                    result[group, default: Self()].secondary += row.count
                    result[group, default: Self()].sessions[row.id] = row.date
                }
            }
        }
        return result
    }
}
