import Foundation
import SwiftData

@Model
final class WorkoutSession {
    var id: UUID
    var date: Date
    var notes: String
    var duration: TimeInterval   // seconds
    var isFinished: Bool
    var currentExerciseID: UUID?
    var runningSince: Date?
    var isPaused: Bool = false
    var restDeadline: Date?
    var frozenRest: Int = 0
    var restManuallyPaused: Bool = false

    func elapsed(at now: Date) -> TimeInterval {
        duration + (runningSince.map { max(0, now.timeIntervalSince($0)) } ?? 0)
    }

    static func unfinished(in context: ModelContext) throws -> WorkoutSession? {
        var request = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { !$0.isFinished },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        request.fetchLimit = 1
        return try context.fetch(request).first
    }
    var completedAt: Date?
    @Attribute var estimatedCaloriesBurned: Double = 0.0

    // Optional for stores created before Phase 13. Only explicit pending rows are retried.
    var healthWorkoutID: UUID?
    var healthSource: String?
    var healthPending: Bool?
    var healthCategory: String?
    var measuredKcal: Double?
    var activeKcal: Double { measuredKcal ?? estimatedCaloriesBurned }
    var measuredMeters: Double?
    var averageBPM: Double?
    var lastWatchEvent: UUID?
    var savedWorkoutName: String?
    var template: WorkoutTemplate?
    /// ID of the WorkoutPlan this session was started from (nil for free workouts)
    var sourcePlanId: UUID?
    /// ID of the PlanDay this session was started from (nil for free workouts)
    var sourcePlanDayId: UUID?
    @Relationship(deleteRule: .cascade) var sessionExercises: [SessionExercise]

    /// The edit window in hours after completing a workout (48 hours).
    static let editWindowHours: Int = 48

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        notes: String = "",
        duration: TimeInterval = 0,
        isFinished: Bool = false,
        completedAt: Date? = nil
    ) {
        self.id = id
        self.date = date
        self.notes = notes
        self.duration = duration
        self.isFinished = isFinished
        self.completedAt = completedAt
        self.sessionExercises = []
    }

    /// Whether the session can still be edited (within 48 hours of completion).
    var isEditable: Bool {
        guard isFinished else { return false }
        guard let completedAt else {
            // Legacy sessions without completedAt – allow edit based on date
            let deadline = Calendar.current.date(byAdding: .hour, value: Self.editWindowHours, to: date) ?? date
            return Date() < deadline
        }
        let deadline = Calendar.current.date(byAdding: .hour, value: Self.editWindowHours, to: completedAt) ?? completedAt
        return Date() < deadline
    }

    /// Human-readable remaining edit time.
    var editTimeRemaining: String? {
        guard isEditable else { return nil }
        let reference = completedAt ?? date
        let deadline = Calendar.current.date(byAdding: .hour, value: Self.editWindowHours, to: reference) ?? reference
        let remaining = deadline.timeIntervalSince(Date())
        if remaining <= 0 { return nil }
        let hours = Int(remaining) / 3600
        let minutes = (Int(remaining) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m remaining"
        }
        return "\(minutes)m remaining"
    }

    var sortedExercises: [SessionExercise] {
        sessionExercises.sorted { $0.order < $1.order }
    }

    /// Returns human-readable duration string
    func formattedDuration() -> String {
        let h = Int(duration) / 3600
        let m = (Int(duration) % 3600) / 60
        let s = Int(duration) % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%d:%02d", m, s)
    }

    /// Calculates total volume (weight × reps) for all exercises
    func totalVolume() -> Double {
        sessionExercises.reduce(0) { total, item in
            // M1 recovery can reopen an unfinished draft before its exercise is linked.
            if !isFinished, item.exercise == nil {
                return total + item.sets.filter(\.isLogged).reduce(0) { $0 + $1.trainingVolume }
            }
            return total + item.totalVolume()
        }
    }
}

extension WorkoutSession {
    func displayName(planDays: [PlanDay]) -> String {
        if let template { return template.title }
        if let sourcePlanDayId, let day = planDays.first(where: { $0.id == sourcePlanDayId }) {
            return day.label
        }
        if let savedWorkoutName { return savedWorkoutName }
        let title = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if sourcePlanId == nil && !title.isEmpty { return title }
        return String(localized: "Quick Workout")
    }

    static func formattedDuration(_ seconds: TimeInterval) -> String {
        if seconds > 0 && seconds.rounded() < 60 {
            return Duration.seconds(max(1, seconds.rounded())).formatted(.units(allowed: [.seconds], width: .narrow))
        }
        return Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes], width: .narrow))
    }
}

// The sheet owns only values. No live SwiftData relationship is touched before Save.
struct HistoryDraft: Equatable {
    struct Row: Identifiable, Equatable {
        let id: UUID
        var number: Int
        var weight: Double
        var reps: Int
        var seconds: Int
        var level: Int
        var distance: Int?
        var notes: String
        var side = 0

        func valid(for rules: ExerciseTracking) -> Bool {
            guard weight.isFinite, weight >= 0, reps >= 0, seconds >= 0,
                  (!rules.supports("distance") || (0...1000000).contains(distance ?? 0)),
                  (!rules.supports("level") || (1...10).contains(level)) else { return false }
            if rules.required.contains("distance") && (distance ?? 0) == 0 { return false }
            if rules.requiresLoad && weight <= 0 { return false }
            return rules.timed ? seconds > 0 : !rules.supports("reps") || reps > 0
        }
    }

    struct Movement: Identifiable, Equatable {
        let id: UUID
        let exerciseID: UUID?
        let name: String
        let timed: Bool
        var rows: [Row]
        var tracking: ExerciseTracking = .legacyStrength

        mutating func appendSet() {
            let last = rows.last
            rows.append(Row(id: UUID(), number: (last?.number ?? 0) + 1,
                            weight: tracking.load ? last?.weight ?? 0 : 0,
                            reps: tracking.supports("reps") ? last?.reps ?? 10 : 0,
                            seconds: tracking.duration ? last?.seconds ?? 0 : 0,
                            level: tracking.supports("level") ? last?.level ?? 5 : 5,
                            distance: tracking.supports("distance") ? last?.distance : nil,
                            notes: "", side: tracking.supports("side") ? last?.side ?? 0 : 0))
        }
    }

    let id: UUID
    var notes: String
    var movements: [Movement]
    var volume: Double {
        movements.filter { $0.tracking.volume }.flatMap(\.rows).reduce(0) { $0 + $1.weight * Double($1.reps) * ($1.side == 3 ? 2 : 1) }
    }

    init(_ session: WorkoutSession) {
        id = session.id
        notes = session.notes
        movements = session.sortedExercises.map { item in
            Movement(id: item.id, exerciseID: item.exercise?.id, name: item.exercise?.name ?? "",
                     timed: item.usesDuration, rows: item.sortedSets.map {
                Row(id: $0.id, number: $0.setNumber, weight: $0.weight, reps: $0.reps,
                    seconds: $0.durationSeconds, level: $0.cardioLevel, distance: $0.distanceMeters, notes: $0.notes, side: $0.side)
            }, tracking: item.tracking)
        }
    }

    mutating func add(_ exercise: Exercise) {
        var item = Movement(id: UUID(), exerciseID: exercise.id, name: exercise.name,
                            timed: exercise.tracking.timed, rows: [], tracking: exercise.tracking)
        item.appendSet()
        movements.append(item)
    }

    @MainActor
    func save(over original: Self, to session: WorkoutSession, in context: ModelContext,
              beforeSave: () throws -> Void = {}) throws {
        guard session.modelContext === context, session.isEditable, id == original.id,
              Self(session) == original, !context.hasChanges else { throw HistoryError.changed }
        guard self != original else { return }
        let rows = movements.flatMap(\.rows)
        guard volume.isFinite, Set(movements.map(\.id)).count == movements.count,
              Set(rows.map(\.id)).count == rows.count,
              original.movements.isEmpty || !movements.isEmpty,
              movements.allSatisfy({ item in
                  !item.rows.isEmpty && item.rows.allSatisfy { row in
                      let prior = original.movements.first { $0.id == item.id }?.rows.first { $0.id == row.id }
                      return row == prior || row.valid(for: item.tracking)
                  }
              }) else { throw HistoryError.invalid }

        let existing = session.sessionExercises
        let library = try context.fetch(FetchDescriptor<Exercise>())
        try LibraryWrite.save(in: context) {
            session.notes = notes
            var updated: [SessionExercise] = []
            var nextOrder = (existing.map(\.order).max() ?? -1) + 1
            for movement in movements {
                let item: SessionExercise
                if let saved = existing.first(where: { $0.id == movement.id }) {
                    item = saved
                } else {
                    guard let exercise = library.first(where: { $0.id == movement.exerciseID && $0.redirectID == nil })
                    else { throw HistoryError.changed }
                    item = SessionExercise(id: movement.id, order: nextOrder)
                    nextOrder += 1
                    item.exercise = exercise
                    context.insert(item)
                }
                let oldSets = item.sets
                var sets: [SetEntry] = []
                for row in movement.rows {
                    let entry: SetEntry
                    if let saved = oldSets.first(where: { $0.id == row.id }) {
                        entry = saved
                    } else {
                        entry = SetEntry(id: row.id, completedAt: session.completedAt ?? session.date)
                        entry.isLogged = true
                        context.insert(entry)
                    }
                    entry.setNumber = row.number
                    entry.weight = row.weight
                    entry.reps = row.reps
                    entry.durationSeconds = row.seconds
                    entry.distanceMeters = row.distance
                    entry.cardioLevel = row.level
                    if row.side != entry.side { entry.side = row.side }
                    entry.notes = row.notes
                    sets.append(entry)
                }
                item.sets = sets
                for entry in oldSets where !sets.contains(where: { $0 === entry }) { context.delete(entry) }
                updated.append(item)
            }
            session.sessionExercises = updated
            for item in existing where !updated.contains(where: { $0 === item }) { context.delete(item) }
            if movements != original.movements {
                session.estimatedCaloriesBurned = CalorieBurnCalculator.totalCalories(for: session)
            }
            try beforeSave()
        }
    }
}

enum HistoryError: LocalizedError {
    case invalid, changed, exporting

    var errorDescription: String? {
        switch self {
        case .invalid: String(localized: "Check each exercise and set. Enter positive reps or a duration or distance, and a nonnegative weight.")
        case .changed: String(localized: "The workout changed, the edit window closed, or other changes are pending. Try again or reopen the workout.")
        case .exporting: String(localized: "An Apple Health export is in progress. Wait for it to finish and try again.")
        }
    }
}

extension WorkoutSession {
    // Local-only operation. Health exports are asynchronous and cannot join this save.
    @MainActor
    func removeHistory(in context: ModelContext, exporting: Bool,
                       beforeSave: () throws -> Void = {}) throws {
        guard modelContext === context, !isDeleted else { return }
        guard !exporting else { throw HistoryError.exporting }
        guard isFinished, !context.hasChanges else { throw HistoryError.changed }
        let target = id
        let matching = FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.id == target })
        guard try context.fetchCount(matching) == 1 else { throw HistoryError.changed }
        let link = target.uuidString
        let attendance = try context.fetch(FetchDescriptor<AttendanceRecord>(
            predicate: #Predicate { $0.sessionId == link }))
        let stats = try context.fetch(FetchDescriptor<WorkoutStats>(
            predicate: #Predicate { $0.sessionId == target }))
        try LibraryWrite.save(in: context) {
            for record in attendance { context.delete(record) }
            for stat in stats { context.delete(stat) }
            context.delete(self)
            try beforeSave()
        }
        WorkoutIntervals.clear(target)
    }
}

// Sidecar only. Historical SwiftData rows contain totals, not individual pause dates.
struct WorkoutIntervals {
    static func file(_ id: UUID) -> URL {
        URL.applicationSupportDirectory.appendingPathComponent("intervals-\(id.uuidString).json")
    }

    static func receipt(_ id: UUID) -> URL {
        file(id).appendingPathExtension("export")
    }

    static func clear(_ id: UUID) {
        try? FileManager.default.removeItem(at: file(id))
        try? FileManager.default.removeItem(at: receipt(id))
    }

    enum ExportState: Codable, Equatable {
        case saving
        case saved(UUID, String)

        func persist(_ id: UUID) throws {
            let url = WorkoutIntervals.receipt(id)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(self).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }

        static func load(_ id: UUID) throws -> Self? {
            let url = WorkoutIntervals.receipt(id)
            guard FileManager.default.fileExists(atPath: url.path) else { return nil }
            return try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
        }
    }

    static func read(_ id: UUID) -> [DateInterval] {
        guard let data = try? Data(contentsOf: file(id)) else { return [] }
        return (try? JSONDecoder().decode([DateInterval].self, from: data)) ?? []
    }

    static func record(_ session: WorkoutSession, until end: Date) {
        guard let start = session.runningSince, end > start,
              session.modelContext?.container.configurations.first?.isStoredInMemoryOnly == false else { return }
        // A rolled-back finish can retry the same segment with a later endpoint.
        var segments = read(session.id).filter { $0.end <= start }
        segments.append(DateInterval(start: start, end: end))
        let url = file(session.id)
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(segments).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func validated(_ segments: [DateInterval], start: Date, end: Date, active: Double) -> [DateInterval]? {
        guard end > start, active > 0 else { return nil }
        if segments.isEmpty, abs(end.timeIntervalSince(start) - active) < 0.01 {
            return [DateInterval(start: start, end: end)]
        }
        var cursor = start
        var total = 0.0
        for segment in segments {
            guard segment.start >= cursor, segment.end <= end, segment.duration > 0 else { return nil }
            cursor = segment.end
            total += segment.duration
        }
        return !segments.isEmpty && abs(total - active) < 0.01 ? segments : nil
    }
}
