import Foundation
import SwiftData

@Model
final class TemplateItem {
    var id: UUID
    var order: Int
    var defaultSets: Int
    var defaultReps: Int
    var targetSeconds: Int?
    var restSeconds: Int?
    var perSide: Bool?

    var targetLabel: String {
        if let targetSeconds { return "\(targetSeconds) sec" }
        if exercise?.tracking.supports("reps") == false { return String(localized: "Legacy target \(defaultReps) · confirm unit") }
        return perSide == true ? "\(defaultReps) each side" : "\(defaultReps) reps"
    }

    var template: WorkoutTemplate?
    var exercise: Exercise?

    init(
        id: UUID = UUID(),
        order: Int = 0,
        defaultSets: Int = 3,
        defaultReps: Int = 10
    ) {
        self.id = id
        self.order = order
        self.defaultSets = defaultSets
        self.defaultReps = defaultReps
    }
}
