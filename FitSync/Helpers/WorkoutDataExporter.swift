import Foundation
import SwiftData

// MARK: - Codable Export Models

struct ExportedSetEntry: Codable {
    var isLogged: Bool?
    var setTypeRaw: String?
    var rpe: Double?
    var distanceMeters: Int?
    var durationSeconds: Int?
    var cardioLevel: Int?
    let setNumber: Int
    let weight: Double
    let reps: Int
    let notes: String
    let completedAt: Date
}

struct ExportedSessionExercise: Codable {
    var isSkipped: Bool?
    var supersetGroupID: String?
    var exerciseNotes: String?
    var exerciseID: UUID?
    var isCardio: Bool?
    let exerciseName: String
    let primaryMuscle: String
    let equipment: String
    let order: Int
    let sets: [ExportedSetEntry]
}

struct ExportedWorkoutSession: Codable {
    var id: UUID?
    var completedAt: Date?
    var healthWorkoutID: UUID?
    var healthSource: String?
    var healthCategory: String?
    var measuredKcal: Double?
    var measuredMeters: Double?
    var averageBPM: Double?
    var estimatedCaloriesBurned: Double?
    var sourcePlanId: UUID?
    var sourcePlanDayId: UUID?
    let name: String
    let date: Date
    let durationSeconds: TimeInterval
    let notes: String
    let isFinished: Bool
    let exercises: [ExportedSessionExercise]
}

struct ExportedPlanDay: Codable {
    let planID: UUID
    let title: String
    let isDefault: Bool
    let week: Int
    let weekday: Int
    let label: String
    let dayID: UUID
    let completed: Date?
    let skipped: Date?
}

struct ExportedData: Codable {
    var planDays: [ExportedPlanDay]?
    let exportDate: Date
    let appVersion: String
    let weightUnit: String
    let totalWorkouts: Int
    let workouts: [ExportedWorkoutSession]
}

// MARK: - Exporter

enum ExportFormat {
    case json, csv
}

final class WorkoutDataExporter {

    // MARK: JSON

    static func exportJSON(context: ModelContext) throws -> URL {
        let data = try buildExportData(context: context)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let jsonData = try encoder.encode(data)
        let url = tempFileURL(extension: "json")
        try jsonData.write(to: url)
        return url
    }

    // MARK: CSV

    static func exportCSV(context: ModelContext) throws -> URL {
        let descriptor = FetchDescriptor<WorkoutSession>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        let sessions = try context.fetch(descriptor)

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm"

        var csv = "Date,Workout,Exercise,Muscle,Equipment,Set,Weight,Reps,Notes,Duration (min),Set seconds,Set metres\n"

        for session in sessions {
            let exercises = session.sortedExercises
            let durationMin = Int(session.duration / 60)

            if exercises.isEmpty {
                csv += "\(dateFormatter.string(from: session.date)),\(esc(session.notes)),,,,,,,,\(durationMin),,\n"
                continue
            }

            for exercise in exercises {
                let sets = exercise.sortedSets
                if sets.isEmpty {
                    csv += "\(dateFormatter.string(from: session.date)),\(esc(session.notes)),\(esc(exercise.exercise?.name ?? "")),\(esc(exercise.exercise?.primaryMuscle ?? "")),\(esc(exercise.exercise?.equipment ?? "")),,,,, \(durationMin),,\n"
                } else {
                    for set in sets {
                        csv += "\(dateFormatter.string(from: session.date)),\(esc(session.notes)),\(esc(exercise.exercise?.name ?? "")),\(esc(exercise.exercise?.primaryMuscle ?? "")),\(esc(exercise.exercise?.equipment ?? "")),\(set.setNumber),\(set.weight),\(set.reps),\(esc(set.notes)),\(durationMin),\(set.durationSeconds),\(set.distanceMeters.map(String.init) ?? "")\n"
                    }
                }
            }
        }

        let url = tempFileURL(extension: "csv")
        try csv.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    // MARK: Helpers

    private static func buildExportData(context: ModelContext) throws -> ExportedData {
        let descriptor = FetchDescriptor<WorkoutSession>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        let sessions = try context.fetch(descriptor)

        let workouts: [ExportedWorkoutSession] = sessions.map { session in
            let exercises: [ExportedSessionExercise] = session.sortedExercises.map { se in
                let sets: [ExportedSetEntry] = se.sortedSets.map { s in
                    ExportedSetEntry(
                        isLogged: s.isLogged,
                        setTypeRaw: s.setTypeRaw,
                        rpe: s.rpe,
                        distanceMeters: s.distanceMeters,
                        durationSeconds: s.durationSeconds,
                        cardioLevel: s.cardioLevel,
                        setNumber: s.setNumber,
                        weight: s.weight,
                        reps: s.reps,
                        notes: s.notes,
                        completedAt: s.completedAt
                    )
                }
                return ExportedSessionExercise(
                    isSkipped: se.isSkipped,
                    supersetGroupID: se.supersetGroupID,
                    exerciseNotes: se.exerciseNotes,
                    exerciseID: se.exercise?.id,
                    isCardio: se.exercise?.isCardio,
                    exerciseName: se.exercise?.name ?? "Unknown",
                    primaryMuscle: se.exercise?.primaryMuscle ?? "",
                    equipment: se.exercise?.equipment ?? "",
                    order: se.order,
                    sets: sets
                )
            }

            return ExportedWorkoutSession(
                id: session.id,
                completedAt: session.completedAt,
                healthWorkoutID: session.healthWorkoutID,
                healthSource: session.healthSource,
                healthCategory: session.healthCategory,
                measuredKcal: session.measuredKcal,
                measuredMeters: session.measuredMeters,
                averageBPM: session.averageBPM,
                estimatedCaloriesBurned: session.estimatedCaloriesBurned,
                sourcePlanId: session.sourcePlanId,
                sourcePlanDayId: session.sourcePlanDayId,
                name: session.template?.title ?? session.savedWorkoutName ?? "Untitled",
                date: session.date,
                durationSeconds: session.duration,
                notes: session.notes,
                isFinished: session.isFinished,
                exercises: exercises
            )
        }

        let settings = UserSettings.shared
        let linked = Set(sessions.compactMap(\.sourcePlanDayId))
        var planDays: [ExportedPlanDay] = []
        for plan in try context.fetch(FetchDescriptor<WorkoutPlan>()) {
            for week in plan.weeks {
                for day in week.days where linked.contains(day.id) || day.manuallyCompletedAt != nil || day.skippedAt != nil {
                    planDays.append(ExportedPlanDay(
                        planID: plan.id, title: plan.title, isDefault: plan.isDefaultPlan,
                        week: week.weekNumber, weekday: day.weekday, label: day.label,
                        dayID: day.id, completed: day.manuallyCompletedAt, skipped: day.skippedAt
                    ))
                }
            }
        }
        return ExportedData(
            planDays: planDays,
            exportDate: Date(),
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0",
            weightUnit: settings.weightUnit.rawValue,
            totalWorkouts: workouts.count,
            workouts: workouts
        )
    }

    private static func tempFileURL(extension ext: String) -> URL {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let name = "FitSync_Export_\(formatter.string(from: Date())).\(ext)"
        return FileManager.default.temporaryDirectory.appendingPathComponent(name)
    }

    private static func esc(_ string: String) -> String {
        if string.contains(",") || string.contains("\"") || string.contains("\n") {
            return "\"\(string.replacingOccurrences(of: "\"", with: "\"\""))\""
        }
        return string
    }
}


extension WorkoutDataExporter {
    @MainActor
    static func restore(_ backup: ExportedData, into container: ModelContainer) throws -> Int {
        // Isolate pending inserts so a failed restore can't save a partial workout.
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let existing = try context.fetch(FetchDescriptor<WorkoutSession>())
        var ids = Set(existing.map(\.id))
        var healthIDs = Set(existing.compactMap(\.healthWorkoutID))
        var dates = Set(existing.map { floor($0.date.timeIntervalSince1970) })
        var library = try context.fetch(FetchDescriptor<Exercise>())
        var registry = FitExchange.Catalog(library)
        var count = 0
        guard backup.totalWorkouts == backup.workouts.count else { throw CocoaError(.fileReadCorruptFile) }
        let links = try restorePlanDays(backup.planDays ?? [], context: context, sessions: existing)
        for workout in backup.workouts where workout.isFinished {
            // Older exports only have a start date with second precision.
            let timestamp = floor(workout.date.timeIntervalSince1970)
            if let id = workout.id {
                guard ids.insert(id).inserted else { continue }
            } else if dates.contains(timestamp) {
                continue
            }
            if let healthID = workout.healthWorkoutID, !healthIDs.insert(healthID).inserted { continue }
            dates.insert(timestamp)
            guard (0...31_536_000).contains(workout.durationSeconds) else { throw CocoaError(.fileReadCorruptFile) }
            let session = WorkoutSession(
                id: workout.id ?? UUID(), date: workout.date, notes: workout.notes,
                duration: workout.durationSeconds, isFinished: true,
                completedAt: workout.completedAt ?? workout.date.addingTimeInterval(workout.durationSeconds)
            )
            guard [workout.measuredMeters, workout.measuredKcal, workout.averageBPM].compactMap({ $0 })
                .allSatisfy({ $0.isFinite && (0...100_000_000).contains($0) }) else { throw CocoaError(.fileReadCorruptFile) }
            session.savedWorkoutName = workout.name
            session.healthWorkoutID = workout.healthWorkoutID
            session.healthSource = workout.healthSource
            session.healthCategory = workout.healthCategory
            session.measuredKcal = workout.measuredKcal
            session.measuredMeters = workout.measuredMeters
            session.averageBPM = workout.averageBPM
            session.estimatedCaloriesBurned = workout.estimatedCaloriesBurned ?? 0
            let link = workout.sourcePlanDayId.flatMap { links[$0] }
            session.sourcePlanId = link?.plan ?? workout.sourcePlanId
            session.sourcePlanDayId = link?.day ?? workout.sourcePlanDayId
            context.insert(session)
            for item in workout.exercises {
                let ref = FitExchange.Reference(id: item.exerciseID, name: item.exerciseName, equipment: item.equipment,
                                                type: item.isCardio.map { $0 ? .cardio : .strength })
                let exercise: Exercise
                if case let .existing(id) = registry.match(ref), let match = library.first(where: { $0.id == id }) {
                    exercise = match
                } else {
                    guard registry.candidates(ref).isEmpty else { throw ExchangeError("Review conflicting exercise \(item.exerciseName) before restoring.") }
                    exercise = Exercise(id: item.exerciseID ?? UUID(), name: item.exerciseName, primaryMuscle: item.primaryMuscle,
                                        equipment: item.equipment, isUserCreated: true,
                                        exerciseType: item.isCardio == true ? .cardio : .strength)
                    context.insert(exercise)
                    library.append(exercise)
                    registry = FitExchange.Catalog(library)
                }
                let movement = SessionExercise(order: item.order, exerciseNotes: item.exerciseNotes ?? "")
                movement.isSkipped = item.isSkipped ?? false
                movement.supersetGroupID = item.supersetGroupID ?? ""
                context.insert(movement)
                movement.session = session
                movement.exercise = exercise
                for set in item.sets {
                    guard (0...1_000_000).contains(set.reps), abs(set.weight) <= 1_000_000,
                          (0...31_536_000).contains(set.durationSeconds ?? 0) else {
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    let entry = SetEntry(setNumber: set.setNumber, reps: set.reps, weight: set.weight,
                                         notes: set.notes, completedAt: set.completedAt, rpe: set.rpe ?? 0,
                                         durationSeconds: set.durationSeconds ?? 0, cardioLevel: set.cardioLevel ?? 5)
                    guard (0...1000000).contains(set.distanceMeters ?? 0) else { throw CocoaError(.fileReadCorruptFile) }
                    entry.distanceMeters = set.distanceMeters
                    entry.isLogged = set.isLogged ?? true
                    entry.setTypeRaw = set.setTypeRaw ?? "working"
                    context.insert(entry)
                    entry.sessionExercise = movement
                }
            }
            context.insert(AttendanceRecord(date: session.date, isAttended: true,
                                            sessionId: session.id.uuidString, duration: session.duration))
            count += 1
        }
        try context.save()
        return count
    }

    // A fresh install assigns new UUIDs to the built-in programs.
    private static func restorePlanDays(
        _ entries: [ExportedPlanDay], context: ModelContext, sessions: [WorkoutSession]
    ) throws -> [UUID: (plan: UUID, day: UUID)] {
        guard !entries.isEmpty else { return [:] }
        var plans = try context.fetch(FetchDescriptor<WorkoutPlan>())
        if entries.contains(where: \.isDefault), !plans.contains(where: \.isDefaultPlan),
           try !LibrarySeed.contains("plans.v1", in: context) {
            for plan in DefaultPlansBuilder.allDefaultPlans() {
                context.insert(plan)
                plans.append(plan)
            }
        }
        var links: [UUID: (plan: UUID, day: UUID)] = [:]
        let occupied = Set(sessions.compactMap(\.sourcePlanDayId))
        for entry in entries {
            guard let plan = plans.first(where: {
                $0.id == entry.planID || (entry.isDefault && $0.isDefaultPlan && $0.title == entry.title)
            }), let week = plan.weeks.first(where: { $0.weekNumber == entry.week }),
            let day = week.days.first(where: {
                $0.id == entry.dayID || ($0.weekday == entry.weekday && $0.label == entry.label)
            }) else { continue }
            links[entry.dayID] = (plan.id, day.id)
            if !occupied.contains(day.id), day.manuallyCompletedAt == nil, day.skippedAt == nil {
                day.manuallyCompletedAt = entry.completed
                day.skippedAt = entry.completed == nil ? entry.skipped : nil
            }
        }
        return links
    }
}
