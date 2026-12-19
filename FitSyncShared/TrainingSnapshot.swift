import Foundation

nonisolated struct TrainingSnapshot: Codable, Equatable {
    static let group = "group.com.fitsync.workouttracker"
    static let key = "trainingSnapshot"
    static let widgetKind = "FitSyncWeekly"

    let weekStart: Date
    let weekEnd: Date
    let days: Int
    let goal: Int
    let minutes: Int
    let workouts: Int
    var active: WorkoutStatus?
    var sentAt: Date?

    func current(at date: Date) -> Self {
        let sameWeek = date >= weekStart && date < weekEnd
        return Self(weekStart: weekStart, weekEnd: weekEnd, days: sameWeek ? days : 0,
                    goal: goal, minutes: sameWeek ? minutes : 0, workouts: sameWeek ? workouts : 0,
                    active: active.flatMap { $0.expires > date ? $0 : nil })
    }
}

nonisolated struct WorkoutStatus: Codable, Hashable {
    let id: UUID
    let start: Date
    let exercises: Int
    let sets: Int
    let volume: Double
    let unit: String
    var restEnd: Date?
    var restStart: Date?
    var expires: Date { start.addingTimeInterval(8 * 3600) }
}

#if os(iOS)
import ActivityKit

nonisolated struct FitSyncActivity: ActivityAttributes {
    typealias ContentState = WorkoutStatus
    let sessionID: UUID
}
#endif
