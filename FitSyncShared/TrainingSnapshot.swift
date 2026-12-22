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
    #if os(iOS) || os(watchOS)
    var companion: WatchWorkout?
    #endif

    func current(at date: Date) -> Self {
        let sameWeek = date >= weekStart && date < weekEnd
        var result = self
        if !sameWeek {
            result = Self(weekStart: weekStart, weekEnd: weekEnd, days: 0,
                          goal: goal, minutes: 0, workouts: 0, active: active)
            result.sentAt = sentAt
            #if os(iOS) || os(watchOS)
            result.companion = companion
            #endif
        }
        if let active, active.expires <= date {
            result.active = nil
            #if os(iOS) || os(watchOS)
            if companion?.sessionID != nil { result.companion = nil }
            #endif
        }
        return result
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

#if os(iOS) || os(watchOS)
// Only the paired Watch receives this extension. Widgets keep the aggregate snapshot.
nonisolated struct WatchWorkout: Codable, Equatable {
    struct Choice: Codable, Equatable, Identifiable {
        let id: UUID
        let title: String
    }

    struct Step: Codable, Hashable, Identifiable {
        let id: UUID
        let number: Int
        let kind: String
        let weight: Double
        let reps: Int
        let seconds: Int?
        var level: Int?
        var revision: UUID?
        var distanceMeters: Int?
    }

    struct Recap: Codable, Equatable {
        let date: Date
        let duration: TimeInterval
        let sets: Int
        let reps: Int
        let volume: Double
    }

    var choices: [Choice] = []
    var recap: Recap?
    var sessionID: UUID?
    var exerciseID: UUID?
    var exerciseName: String?
    var step: Step?
    var totalSets: Int?
    var completedExercises: Int?
    var repetitions: Int?
    var previous: Step?
    var history: Step?
    var startedAt: Date?
    var elapsed: Double?
    var haptics: Bool?
    var miles: Bool?
    var alertID: UUID?
    var alertText: String?
    var hasNext = false
    var paused = false
    var frozenRest = 0
    var increment: Double = 2.5
    var unit = "kg"
}

nonisolated struct WatchMetrics: Codable {
    let date: Date
    let pulse: Double?
    let average: Double?
    let kcal: Double?
    let meters: Double?
}

nonisolated struct WatchRequest: Codable {
    let id: UUID
    let created: Date
    let action: WatchAction
}

nonisolated enum WatchAction: Codable, Equatable {
    case start(template: UUID, workout: UUID)
    case log(session: UUID, original: WatchWorkout.Step, weight: Double, reps: Int, unit: String)
    case pause(session: UUID, running: Date)
    case resume(session: UUID, elapsed: Double)
    case finish(session: UUID, running: Date, count: Int)
    case move(session: UUID, exercise: UUID, direction: Int)
    case adjust(session: UUID, deadline: Date, seconds: Int)
    case undo(session: UUID, original: WatchWorkout.Step, unit: String)
    case measured(session: UUID, original: WatchWorkout.Step, seconds: Int, level: Int, meters: Int)
    case timed(session: UUID, original: WatchWorkout.Step, seconds: Int, level: Int)
    case next(session: UUID, exercise: UUID)
    case skipRest(session: UUID, deadline: Date)
}
#endif
