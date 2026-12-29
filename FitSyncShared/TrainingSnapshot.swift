import Foundation
import OSLog

nonisolated enum WorkoutDiagnostics {
    static let state = Logger(subsystem: "FitSync", category: "WorkoutState")
    static let progression = Logger(subsystem: "FitSync", category: "WorkoutProgression")
    static let transport = Logger(subsystem: "FitSync", category: "WatchConnectivity")
    static let persistence = Logger(subsystem: "FitSync", category: "WorkoutPersistence")
    static let health = Logger(subsystem: "FitSync", category: "HealthKitSession")
    static let recovery = Logger(subsystem: "FitSync", category: "SyncRecovery")
    static let units = Logger(subsystem: "FitSync", category: "UnitConversion")
}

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
    var publication: Int?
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
    var start: Date
    let exercises: Int
    var sets: Int
    var volume: Double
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
        var plan: [Target]?
        var category: String?
    }

    struct Target: Codable, Equatable {
        let exercise: UUID
        let name: String
        let count: Int
        let reps: Int
        let seconds: Int?
        let rest: Int
        var fields: [String]?
        var interval: Int?
        var requiredLoad: Bool?

        func instantiate() -> Movement {
            // Preserve prescribed time while allowing a loaded hold to inherit weight.
            // An optional interval is fillable only when the template supplied no target.
            let fill = seconds != nil ? (requiredLoad == true ? 9 : 8) : (interval == 0 ? 7 : 3)
            let drafts = (0..<max(0, count)).map {
                Step(id: UUID(), number: $0 + 1, kind: "Working", weight: 0, reps: reps,
                     seconds: seconds, level: fields?.contains("level") ?? (seconds != nil) ? 5 : nil,
                     fill: fill, fields: fields, interval: interval, requiredLoad: requiredLoad)
            }
            return Movement(id: UUID(), exercise: exercise, name: name, total: count,
                            rest: rest, drafts: drafts)
        }
    }

    struct Movement: Codable, Equatable {
        let id: UUID
        let exercise: UUID?
        let name: String
        let total: Int
        let rest: Int
        var drafts: [Step]
        var group: String?
        var skipped: Bool?
        var last: Step?
    }

    var pausedStatus: WorkoutStatus?
    var movements: [Movement]?
    var category: String?
    var autoFill: Bool?
    var defaultRest: Int?
    var manualRest: Bool?
    var position: Int? {
        movements?.firstIndex { $0.id == exerciseID }.map { $0 + 1 }
    }

    mutating func select(_ movement: Movement) {
        exerciseID = movement.id
        exerciseName = movement.name
        totalSets = movement.total
        step = movement.drafts.first
        previous = movement.last
        history = nil
        hasNext = false
    }

    struct Step: Codable, Hashable, Identifiable {
        let id: UUID
        let number: Int
        let kind: String
        var weight: Double
        var reps: Int
        var seconds: Int?
        var level: Int?
        var revision: UUID?
        var distanceMeters: Int?
        var fill: Int?
        var fields: [String]?
        var interval: Int?
        var requiredLoad: Bool?
        var side: Int { ((fill ?? 0) >> 5) & 3 }
        func supports(_ field: String) -> Bool {
            fields?.contains(field) ?? (seconds == nil ? ["external", "reps"] : ["duration", "level", "distance"]).contains(field)
        }
        var hasLoad: Bool { ["external", "added", "assistance", "perHand"].contains(where: supports) }
        var carry: Bool { supports("distance") && hasLoad && !supports("reps") }

    }

    struct Recap: Codable, Equatable {
        let date: Date
        let duration: TimeInterval
        let sets: Int
        let reps: Int
        let volume: Double
    }

    var planID: UUID?
    var completedSetIDs: [UUID]?
    var completedExerciseIDs: [UUID]?
    var lastEvent: UUID?
    var endedSessionID: UUID?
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
    static let maximumBytes = 64 * 1024
    static func decodeBounded(_ data: Data) -> Self? {
        guard data.count <= maximumBytes else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }

    let id: UUID
    let created: Date
    let action: WatchAction
    var exerciseName: String?
    var supportsBackgroundDelivery: Bool {
        switch action {
        case .log, .timed, .measured, .finish: true
        default: false
        }
    }

    var loggedSet: (session: UUID, step: WatchWorkout.Step)? {
        switch action {
        case let .log(id, step, _, _, _), let .timed(id, step, _, _), let .measured(id, step, _, _, _):
            return (id, step)
        default: return nil
        }
    }

    var initial: [WatchWorkout.Movement]?
    var projected: Bool?
    var side: Int?
    var interval: Int?
    var carryMeters: Int?
    var holdWeight: Double?
    var holdUnit: String?
    var acknowledgesPublication: Bool?
    var clearDistance: Bool?
}

nonisolated struct WatchReceipt: Codable {
    let event: UUID
    let publication: Int
    let sentAt: Date
}

nonisolated enum WatchAction: Codable, Equatable {
    case start(template: UUID, workout: UUID)
    case log(session: UUID, original: WatchWorkout.Step, weight: Double, reps: Int, unit: String)
    case pause(session: UUID, running: Date)
    case resume(session: UUID, elapsed: Double)
    case cancelEmpty(session: UUID)
    case finish(session: UUID, running: Date, count: Int)
    case move(session: UUID, exercise: UUID, direction: Int)
    case adjust(session: UUID, deadline: Date, seconds: Int)
    case undo(session: UUID, original: WatchWorkout.Step, unit: String)
    case measured(session: UUID, original: WatchWorkout.Step, seconds: Int, level: Int, meters: Int)
    case timed(session: UUID, original: WatchWorkout.Step, seconds: Int, level: Int)
    case next(session: UUID, exercise: UUID)
    case rest(session: UUID, previous: Date?, frozen: Int, seconds: Int, pause: Bool)
    case skipRest(session: UUID, deadline: Date)
}
#endif

#if os(watchOS) || os(iOS)
extension TrainingSnapshot {
    // Apply only actions whose outcome can be reconstructed from the paired snapshot.
    mutating func project(_ request: WatchRequest) -> Bool {
        guard var detail = companion else { return false }
        let now = request.created
        if case let .start(template, id) = request.action, let rows = request.initial,
           let first = rows.first(where: { !$0.drafts.isEmpty }), detail.sessionID == nil {
            detail.lastEvent = nil
            detail.endedSessionID = nil
            detail.completedSetIDs = []
            detail.completedExerciseIDs = []
            detail.recap = nil
            detail.movements = rows
            detail.category = detail.choices.first { $0.id == template }?.category
            detail.choices = []
            detail.sessionID = id
            detail.startedAt = now
            detail.elapsed = 0
            detail.select(first)
            active = WorkoutStatus(id: id, start: now, exercises: rows.count, sets: 0, volume: 0, unit: detail.unit)
            companion = detail
            return true
        }
        guard var rows = detail.movements, let id = detail.sessionID, var status = active ?? detail.pausedStatus,
              status.id == id else { return false }
        switch request.action {
        case let .pause(key, running):
            guard key == id, running == detail.startedAt else { return false }
            detail.elapsed = (detail.elapsed ?? 0) + max(0, now.timeIntervalSince(running))
            detail.startedAt = nil
            detail.paused = true
            if let end = status.restEnd { detail.frozenRest = max(0, Int(ceil(end.timeIntervalSince(now)))) }
            status.restEnd = nil
        case let .resume(key, elapsed):
            guard key == id, detail.paused, elapsed == detail.elapsed else { return false }
            detail.pausedStatus = nil
            detail.paused = false
            detail.startedAt = now
            status.start = now.addingTimeInterval(-elapsed)
            if detail.frozenRest > 0 && detail.manualRest != true {
                status.restEnd = now.addingTimeInterval(Double(detail.frozenRest))
                status.restStart = now
                detail.frozenRest = 0
            }
        case let .rest(key, previous, frozen, seconds, pause):
            guard key == id, !detail.paused, previous == status.restEnd, frozen == detail.frozenRest,
                  (0...86400).contains(seconds) else { return false }
            detail.manualRest = pause && seconds > 0
            detail.frozenRest = pause ? seconds : 0
            status.restEnd = pause || seconds == 0 ? nil : now.addingTimeInterval(Double(seconds))
            status.restStart = status.restEnd == nil ? nil : now
        case let .adjust(key, end, delta):
            guard key == id, end > now, [-15, 15].contains(delta), status.restEnd == end else { return false }
            let adjusted = end.addingTimeInterval(Double(delta))
            status.restEnd = adjusted > now ? adjusted : nil
        case let .skipRest(key, end):
            guard key == id, end > now, status.restEnd == end else { return false }
            status.restEnd = nil
        case let .cancelEmpty(key):
            guard key == id, status.sets == 0 else { return false }
            active = nil
            companion = WatchWorkout(endedSessionID: id, unit: detail.unit)
            return true
        case let .finish(key, running, count):
            guard key == id, detail.startedAt == running, count == status.sets, count > 0 else { return false }
            active = nil
            companion = WatchWorkout(endedSessionID: id, recap: .init(date: now, duration: now.timeIntervalSince(status.start),
                sets: count, reps: detail.repetitions ?? 0, volume: status.volume), unit: detail.unit)
            return true
        default:
            guard !detail.paused, let index = rows.firstIndex(where: { $0.id == detail.exerciseID }) else { return false }
            var row = rows[index]
            var destination = index
            if case let .move(key, exercise, direction) = request.action {
                guard key == id, exercise == row.id else { return false }
                destination += direction < 0 ? -1 : 1
                guard rows.indices.contains(destination) else { return false }
                if direction == 0 { rows[index].skipped = true }
                rows[destination].skipped = false
                status.restEnd = nil
            } else {
                guard var done = row.drafts.first else { return false }
                switch request.action {
                case let .log(key, original, weight, reps, unit):
                    guard key == id, original == done, unit == detail.unit, (0...Int(Int32.max)).contains(reps), reps > 0 || (done.carry && (request.carryMeters ?? 0) > 0) else { return false }
                    guard weight.isFinite, weight >= 0, weight <= Double(Int32.max),
                          done.requiredLoad != true || weight > 0 else { return false }
                    done.weight = weight
                    done.reps = reps
                    if done.carry { done.distanceMeters = request.carryMeters }
                    if done.supports("duration") { done.interval = request.interval ?? done.interval }
                    let total = (request.side ?? done.side) == 3 ? reps * 2 : reps
                    if done.hasLoad && !done.supports("assistance") && !done.carry { status.volume += weight * Double(total) }
                    detail.repetitions = (detail.repetitions ?? 0) + total
                case let .timed(key, original, seconds, level), let .measured(key, original, seconds, level, _):
                    guard key == id, original == done, seconds > 0 else { return false }
                    guard seconds <= 86400, (1...10).contains(level) else { return false }
                    if request.clearDistance == true && done.supports("distance") { done.distanceMeters = nil }
                    done.seconds = seconds
                    if done.supports("level") { done.level = level }
                    if let load = request.holdWeight, done.hasLoad { done.weight = load }
                    if case let .measured(_, _, _, _, meters) = request.action {
                        guard done.supports("distance"), (1...1000000).contains(meters) else { return false }
                        done.distanceMeters = meters
                    }
                default: return false
                }
                detail.completedSetIDs = (detail.completedSetIDs ?? []) + [done.id]
                if row.drafts.count == 1 {
                    detail.completedExerciseIDs = (detail.completedExerciseIDs ?? []) + [row.id]
                }
                status.sets += 1
                if done.supports("side"), let side = request.side, (0...3).contains(side) {
                    done.fill = ((done.fill ?? 0) & ~96) | (side << 5)
                }
                row.last = done
                row.drafts.removeFirst()
                if var next = row.drafts.first, next.kind == done.kind, detail.autoFill != false {
                    let mask = next.fill ?? 0
                    if mask & 15 != 0 && (next.side == 0 || next.side == done.side) {
                        if next.supports("side") && next.side == 0 { next.fill = mask | (done.side << 5) }
                        if next.hasLoad && mask & 1 != 0 { next.weight = done.weight }
                        if next.supports("reps") && mask & 2 != 0 { next.reps = done.reps }
                        if mask & 4 != 0 { next.seconds = done.seconds; next.interval = done.interval }
                        if next.supports("level") && mask & 8 != 0 { next.level = done.level }
                        if next.supports("distance") && mask & 16 == 0 && next.distanceMeters == nil { next.distanceMeters = done.distanceMeters }
                    }
                    row.drafts[0] = next
                }
                rows[index] = row
                let pending = rows.indices.filter { !rows[$0].drafts.isEmpty && rows[$0].skipped != true }
                let group = pending.filter { $0 != index && row.group != nil && rows[$0].group == row.group }
                let pool = group.isEmpty ? pending : group
                if row.drafts.isEmpty || !group.isEmpty {
                    destination = pool.first { $0 > index } ?? pool.first ?? index
                }
                if row.drafts.isEmpty { detail.completedExercises = (detail.completedExercises ?? 0) + 1 }
                status.restStart = now
                status.restEnd = row.rest > 0 && !pending.isEmpty ? now.addingTimeInterval(Double(row.rest)) : nil
            }
            detail.frozenRest = 0
            detail.manualRest = false
            detail.movements = rows
            detail.select(rows[destination])
        }
        if detail.paused { detail.pausedStatus = status }
        active = status
        companion = detail
        return true
    }
}
#endif

nonisolated enum WorkoutMeasurement {
    // Keep the Crown relative. The storage limits are not a range of UI detents.
    struct CrownDraft {
        private(set) var position = 0.0
        private(set) var value: Double
        let minimum: Double
        let maximum: Double

        init(initial: Double, minimum: Double, maximum: Double) {
            self.minimum = minimum
            self.maximum = maximum
            value = initial.isFinite ? min(maximum, max(minimum, initial)) : minimum
        }

        mutating func rotate(to next: Double, stride: Double) {
            guard next.isFinite else { return }
            let delta = next.rounded() - position.rounded()
            position = next
            advance(delta, stride: stride)
        }

        mutating func advance(_ ticks: Double, stride: Double) {
            guard stride.isFinite, stride > 0, ticks.isFinite else { return }
            value = WorkoutMeasurement.adjusted(base: value, ticks: ticks, stride: stride,
                                                minimum: minimum, maximum: maximum)
        }
    }


    static func weight(_ value: Double, locale: Locale = .current) -> String {
        value.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...2)))
    }

    static func adjusted(base: Double, ticks: Double, stride: Double, minimum: Double, maximum: Double) -> Double {
        max(minimum, min(maximum, base + ticks.rounded() * stride))
    }

    static func clock(_ seconds: Int) -> String {
        let value = max(0, seconds)
        return value >= 3600
            ? String(format: "%d:%02d:%02d", value / 3600, value / 60 % 60, value % 60)
            : String(format: "%02d:%02d", value / 60, value % 60)
    }

    enum Distance: String, CaseIterable {
        case meters = "m", kilometers = "km", feet = "ft", miles = "mi"

        var scale: Double {
            switch self {
            case .meters: 1
            case .kilometers: 1000
            case .feet: 0.3048
            case .miles: 1609.344
            }
        }

        static func preferred(_ meters: Int, miles: Bool) -> Self {
            if miles { return meters >= 1609 ? .miles : .feet }
            return meters >= 1000 ? .kilometers : .meters
        }

        func display(_ meters: Int, locale: Locale = .current) -> String {
            let digits = scale >= 1000 ? 2...3 : 0...1
            return (Double(meters) / scale).formatted(.number.locale(locale).precision(.fractionLength(digits))) + " " + rawValue
        }
    }

    static func averages(meters: Int, seconds: Int, miles: Bool) -> (speed: Double, pace: Int)? {
        guard meters > 0, seconds > 0, seconds <= 86400, meters <= 1000000 else { return nil }
        let distance = Double(meters) / (miles ? Distance.miles.scale : Distance.kilometers.scale)
        return (distance * 3600 / Double(seconds), Int((Double(seconds) / distance).rounded()))
    }
}

/// Only the weekly counters and timer cross the widget boundary.
nonisolated struct WeeklyWidgetData: Codable {
    let weekStart: Date
    let weekEnd: Date
    var days: Int
    let goal: Int
    var minutes: Int
    var workouts: Int
    var start: Date?

    init(_ source: TrainingSnapshot) {
        weekStart = source.weekStart
        weekEnd = source.weekEnd
        days = source.days
        goal = source.goal
        minutes = source.minutes
        workouts = source.workouts
        start = source.active?.start
    }

    var expires: Date? { start?.addingTimeInterval(8 * 3600) }

    func current(at date: Date) -> Self {
        var value = self
        if !(weekStart <= date && date < weekEnd) {
            value.days = 0
            value.minutes = 0
            value.workouts = 0
        }
        if let start, let expires, date < start || date >= expires { value.start = nil }
        return value
    }
}
