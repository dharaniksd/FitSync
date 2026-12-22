import Foundation
import SwiftData

@Model
final class SessionExercise {
    var id: UUID
    var order: Int
    var plannedRestSeconds: Int?
    var usesDuration: Bool {
        exercise?.isCardio == true || sets.contains { ($0.durationSeconds > 0 || $0.distanceMeters != nil) && $0.reps == 0 }
    }

    var isSkipped: Bool = false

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
        sets.reduce(0) { acc, set in
            acc + (Double(set.weight) * Double(set.reps))
        }
    }

    /// Returns max weight for this exercise
    func maxWeight() -> Double {
        sets.map { Double($0.weight) }.max() ?? 0
    }

    /// Best estimated 1RM across all working sets
    func bestEstimated1RM() -> Double {
        sets.filter { $0.setType == .working }
            .map { $0.estimatedOneRepMax }
            .max() ?? 0
    }

    /// Progressive overload suggestion: returns suggested weight for next session
    func suggestedNextWeight() -> Double? {
        let workingSets = sets.filter { $0.setType == .working }
        guard !workingSets.isEmpty else { return nil }
        let maxW = workingSets.map { $0.weight }.max() ?? 0
        guard maxW > 0 else { return nil }
        let avgReps = workingSets.map { $0.reps }.reduce(0, +) / workingSets.count
        // If avg reps >= target (10), suggest +2.5 kg
        return avgReps >= 10 ? maxW + 2.5 : maxW
    }
}
