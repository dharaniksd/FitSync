import Foundation
import SwiftData
import Testing
@testable import Library

private func logged(_ exercise: Exercise, weight: Double = 30, reps: Int = 8,
                    seconds: Int = 0, meters: Int? = nil) -> WorkoutSession {
    let workout = WorkoutSession(duration: 600, isFinished: true)
    let item = SessionExercise()
    item.exercise = exercise
    let entry = SetEntry(reps: reps, weight: weight, durationSeconds: seconds)
    entry.distanceMeters = meters
    entry.isLogged = true
    entry.sessionExercise = item
    item.sets = [entry]
    workout.sessionExercises = [item]
    return workout
}

@MainActor @Test func externalLoadBoundaries() throws {
    let workout = logged(Exercise(name: "Load"))
    let entry = try #require(workout.sessionExercises.first?.sets.first)
    #expect(workout.totalVolume() == 240)
    #expect(entry.estimatedOneRepMax == 38)
    entry.reps = 1
    #expect(entry.estimatedOneRepMax == 30)
    entry.reps = 10
    #expect(entry.estimatedOneRepMax == 40)
    entry.reps = 11
    #expect(entry.estimatedOneRepMax == 0)
    entry.side = 3
    #expect(workout.totalVolume() == 660)
    entry.side = 1
    #expect(workout.totalVolume() == 330)
    #expect(abs(WeightUnit.lb.convert(WeightUnit.kg.convert(30, to: .lb), to: .kg) - 30) < 0.000001)
}

@MainActor @Test func editedRecordsAndIdentity() throws {
    let exercise = Exercise(name: "Press")
    let first = logged(exercise)
    let second = logged(Exercise(name: "Press"), weight: 40)
    let history = [first, second]
    #expect(Set(MovementResult.history(history).map { $0.exercise.id }).count == 2)
    exercise.name = "Renamed"
    let entry = try #require(first.sessionExercises.first?.sets.first)
    entry.weight = 44
    #expect(MovementResult.history([first]).first?.load == 44)
    #expect(MovementResult.history([second]).first?.load == 40)
    entry.weight = .nan
    #expect(MovementResult.history(history).count == 1)
    entry.weight = 44
    entry.setType = .warmup
    #expect(first.totalVolume() == 0)
    entry.setType = .working
    entry.isLogged = false
    #expect(first.totalVolume() == 0)
    second.isFinished = false
    #expect(MovementResult.history(history).isEmpty)
}

@MainActor @Test func assistanceAndTimedExposure() throws {
    let library = try #require(BundledLibrary.shared)
    for field in ["assistance", "hold"] {
        let key = try #require(library.tracking.first { $0.value.supports(field) }?.key)
        let exercise = Exercise(id: try #require(UUID(uuidString: key)), name: "Fixture")
        let result = try #require(MovementResult.history([logged(exercise, seconds: 20)]).first)
        #expect(result.volume == 0 && result.seconds == 0 && result.estimate == 0)
        if field == "hold" { #expect(result.hold == 20) }
        else { #expect(result.assistance[8] == 30) }
    }
}

@MainActor @Test func secondaryAndMissingGroups() throws {
    let library = try #require(BundledLibrary.shared)
    let move = try #require(library.exercises.first { !$0.secondary.isEmpty && library.tracking[$0.id.uuidString.lowercased()]?.category == "strength" })
    let exercise = Exercise(id: move.id, name: move.name, primaryMuscle: move.muscle)
    let rows = MovementResult.history([logged(exercise), logged(Exercise(name: "No group"))])
    let primary = MuscleExposure.groups(rows, includeSecondary: false)
    #expect(primary.count == 2)
    #expect(primary.values.reduce(0) { $0 + $1.primary } == 2)
    let all = MuscleExposure.groups(rows, includeSecondary: true)
    #expect(all.count > primary.count)
    #expect(all.values.reduce(0) { $0 + $1.primary } == 2)
    #expect([0, 1, 3, 4, 8, 9].map { MuscleExposure(primary: $0).intensity } == [0, 1, 1, 2, 2, 3])
}

@MainActor @Test func pairedCardio() throws {
    let bike = Exercise(name: "Bike", isUserCreated: true, exerciseType: .cardio)
    let session = logged(bike, seconds: 60, meters: 1000)
    let next = logged(bike, seconds: 240, meters: 2000)
    let missing = logged(bike, seconds: 100, meters: 0)
    session.sessionExercises += next.sessionExercises + missing.sessionExercises
    let result = try #require(MovementResult.history([session]).first)
    #expect(result.meters / 1000 == 3)
    #expect(result.seconds == 400 && result.pairedSeconds == 300)
    #expect(result.pace == 100 && result.speed == 36)
    #expect(result.volume == 0 && result.reps == 0)
    #expect(MovementResult.history([logged(bike, seconds: 0, meters: 50)]).isEmpty)
    #expect(MovementResult.history([logged(bike, seconds: 20)]).first?.pace == nil)
    #expect(MuscleExposure.groups([result], includeSecondary: true).isEmpty)
}

@MainActor @Test func calendarTransitions() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.firstWeekday = 2
    calendar.timeZone = try #require(TimeZone(identifier: "America/Halifax"))
    let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 9, hour: 12)))
    let window = ProgressPeriod(days: 2, now: now, calendar: calendar)
    #expect(now.timeIntervalSince(window.start) == 35 * 3600)
    let week = ProgressPeriod(range: -1, now: now, first: nil, from: now, through: now, calendar: calendar)
    let month = ProgressPeriod(range: -2, now: now, first: nil, from: now, through: now, calendar: calendar)
    #expect(calendar.component(.day, from: week.start) == 9)
    #expect(calendar.component(.day, from: month.start) == 1)
    let one = WorkoutSession(date: week.start.addingTimeInterval(-1), duration: 600, isFinished: true)
    let two = WorkoutSession(date: window.start, isFinished: true)
    #expect(week.finished([one]).isEmpty)
    #expect(ProgressPeriod.frequency([one, two], by: .day, calendar: calendar).first?.count == 2)
    #expect(window.preceding([one, two], calendar: calendar).isEmpty)
    two.date = window.start.addingTimeInterval(-86400)
    #expect(window.preceding([one, two], calendar: calendar).count == 1)
    #expect(window.finished([two]).isEmpty)
}

@MainActor @Test func copiesPreservePrescriptions() throws {
    let original = WorkoutTemplate(title: "Routine")
    let item = TemplateItem(order: 2, defaultSets: 4, defaultReps: 0)
    item.exercise = Exercise(name: "Hold")
    item.targetSeconds = 25
    item.perSide = true
    item.restSeconds = 75
    original.items = [item]
    let copy = original.duplicate(title: "Copy")
    let row = try #require(copy.items.first)
    #expect(original.id != copy.id && item.id != row.id && row.exercise?.id == item.exercise?.id)
    #expect(row.targetSeconds == 25 && row.restSeconds == 75 && row.perSide == true)
    let plan = WorkoutPlan(title: "A", description: "", goal: .overallFitness, expertise: .beginner, duration: .sixWeeks)
    let week = PlanWeek(weekNumber: 1, focus: "Test")
    let day = PlanDay(weekday: 2, label: "Training")
    day.skippedAt = .now
    let exercise = PlanExerciseEntry(exerciseName: "Hold", sets: 4, reps: "25 sec")
    exercise.exerciseID = item.exercise?.id
    day.exercises = [exercise]
    week.days = [day, PlanDay(weekday: 3, label: "Rest", isRestDay: true)]
    plan.weeks = [week]
    let personal = plan.personalCopy()
    let training = try #require(personal.weeks.first?.trainingDays.first)
    training.weekday = 4
    #expect(day.weekday == 2 && training.id != day.id && training.skippedAt == nil)
    #expect(personal.weeks.first?.days.count == 2 && training.exercises.first?.exerciseID == exercise.exerciseID)
}

@Test func rejectUnitsAndSpreadsheetFormulas() throws {
    #expect(WorkoutDataExporter.esc("  =1+2") == "'  =1+2")
    #expect(WorkoutDataExporter.esc("é,\"") == "\"é,\"\"\"")
    let ref = FitExchange.Reference(id: UUID(), name: "Press", type: .strength, tracking: .legacyStrength, measurementUnits: ["reps": "kg"])
    var file = FitExchange(type: .exercises, units: .kg, payload: .init(exercises: [ref]))
    #expect(throws: ExchangeError.self) { try file.validate() }
    file.version = 2
    #expect(throws: ExchangeError.self) { try FitExchange.parse(file.json()) }
}

@MainActor @Test func syntheticHealthAndBackupReplay() throws {
    func store() throws -> ModelContainer {
        try ModelContainer(for: WorkoutSession.self, WorkoutPlan.self, AttendanceRecord.self, LibrarySeed.self,
                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }
    let source = try store()
    let context = source.mainContext
    let input = SyntheticHealth.Activity(uuid: UUID(), title: "Other", source: "synthetic", startDate: .now.addingTimeInterval(-120), endDate: .now, duration: 60)
    try SyntheticHealth.attach(input, to: nil, in: context)
    #expect(throws: ExchangeError.self) { try SyntheticHealth.attach(input, to: nil, in: context) }
    let session = try #require(context.fetch(FetchDescriptor<WorkoutSession>()).first)
    let replay = SyntheticHealth.Activity(uuid: UUID(), title: "Export", source: "synthetic", startDate: .now.addingTimeInterval(-900), endDate: .now.addingTimeInterval(-800), duration: 60, external: session.id.uuidString.lowercased())
    #expect(throws: ExchangeError.self) { try SyntheticHealth.attach(replay, to: nil, in: context) }
    context.insert(WorkoutSession())
    let url = try WorkoutDataExporter.exportJSON(context: context)
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    let data = try decoder.decode(ExportedData.self, from: Data(contentsOf: url))
    #expect(data.totalWorkouts == 1)
    let target = try store()
    #expect(try WorkoutDataExporter.restore(data, into: target) == 1)
    #expect(try WorkoutDataExporter.restore(data, into: target) == 0)
}

@MainActor @Test func syntheticHistoryTiming() {
    let exercise = Exercise(name: "Synthetic")
    let sessions = (0..<1000).map { _ in logged(exercise) }
    let clock = ContinuousClock()
    for _ in 0..<3 {
        let start = clock.now
        let rows = MovementResult.history(sessions)
        #expect(rows.count == 1000)
        print("M6 1000 sessions", start.duration(to: clock.now))
    }
}

@MainActor @Test func progressPrivacyAndConsent() throws {
    let store = try ModelContainer(for: WorkoutSession.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let session = logged(Exercise(name: "Private name", primaryMuscle: "Chest"))
    session.notes = "private-note"
    session.healthSource = "private-source"
    session.averageBPM = 133
    store.mainContext.insert(session)
    try store.mainContext.save()
    var prefs = ExchangePreferences(settings: .shared)
    prefs.summary = true
    let report = try prefs.report(context: store.mainContext, settings: .shared)
    let json = try report.json()
    for text in ["private-", "Private name", "measurements", "averageBPM", "healthSource", "limitations", session.id.uuidString] {
        #expect(!json.contains(text))
    }
    #expect(report.payload.progress?.volume == 240)
    #expect(report.payload.progress?.completedWorkouts == 1)
    #expect(report.payload.progress?.setsByMuscle?["Chest"] == 1)
    prefs.body = true
    #expect(try prefs.report(context: store.mainContext, settings: .shared).payload.progress?.measurements?.count == 1)
}

@MainActor @Test func timedSideTemplateExchange() throws {
    let store = try ModelContainer(for: WorkoutTemplate.self, WorkoutPlan.self, WorkoutSession.self,
                                   configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let library = try #require(BundledLibrary.shared)
    let key = try #require(library.tracking.first { $0.value.timed && $0.value.supports("side") }?.key)
    let exercise = Exercise(id: try #require(UUID(uuidString: key)), name: "Timed stretch")
    store.mainContext.insert(exercise)
    try store.mainContext.save()
    let template = WorkoutTemplate(title: "Stretch")
    let item = TemplateItem(order: 0, defaultSets: 2, defaultReps: 0)
    item.exercise = exercise
    item.restSeconds = 21
    item.targetSeconds = 42
    item.perSide = true
    template.items = [item]
    let catalog = FitExchange.Catalog([exercise])
    let exchange = FitExchange(type: .templates, units: .kg, payload: .init(templates: [try catalog.template(template)]))
    let parsed = try FitExchange.parse(exchange.json())
    let ref = try #require(parsed.references.first)
    #expect(ref.id == exercise.id)
    _ = try parsed.save([ref: .existing(exercise.id)], in: store)
    let restored = try #require(store.mainContext.fetch(FetchDescriptor<TemplateItem>()).first)
    #expect(restored.targetSeconds == 42 && restored.restSeconds == 21 && restored.perSide == true)
}

@MainActor @Test func healthMappingAndAuthorization() {
    #expect(WorkoutCategory.classify("Treadmill run", strength: false) == .indoorRun)
    #expect(WorkoutCategory.classify("Rowing machine", strength: false) == .rowing)
    #expect(WorkoutCategory.classify("Unmapped", strength: false) == .other)
    #expect(!SyntheticHealth.canWrite(available: false, authorized: true))
    #expect(!SyntheticHealth.canWrite(available: true, authorized: false))
    #expect(SyntheticHealth.canWrite(available: true, authorized: true))
}

@MainActor @Test func localLegacyTransferBoundaries() async throws {
    let manager = ImportManager.shared
    let base = "https://example.invalid/"
    let success = await manager.preview(from: base + "valid")
    #expect(try success.get().exercises.first?.defaultSets == 3)
    for path in ["oversize", "redirect", "unknown"] {
        let result = await manager.preview(from: base + path)
        #expect(throws: ImportManager.ImportError.self) { try result.get() }
    }
    let cancelled = Task { @MainActor in
        await manager.preview(from: base + "valid")
    }
    cancelled.cancel()
    let result = await cancelled.value
    #expect(throws: ImportManager.ImportError.self) { try result.get() }
}

@MainActor @Test func restoreFailureIsIsolated() throws {
    let store = try ModelContainer(for: WorkoutSession.self, WorkoutPlan.self, AttendanceRecord.self, LibrarySeed.self,
                                   configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let row = ExportedWorkoutSession(id: UUID(), name: "Local test", date: .now.addingTimeInterval(-600),
                                     durationSeconds: 90, notes: "", isFinished: true, exercises: [])
    let file = ExportedData(exportDate: .now, appVersion: "1", weightUnit: "kg", totalWorkouts: 1, workouts: [row])
    RestoreFault.$enabled.withValue(true) {
        #expect(throws: CocoaError.self) { try WorkoutDataExporter.restore(file, into: store) }
    }
    #expect(try ModelContext(store).fetchCount(FetchDescriptor<WorkoutSession>()) == 0)
    #expect(try ModelContext(store).fetchCount(FetchDescriptor<AttendanceRecord>()) == 0)
    #expect(try WorkoutDataExporter.restore(file, into: store) == 1)
}

@MainActor @Test func multiWeekCopyAcrossClockChange() throws {
    let plan = WorkoutPlan(title: "March", description: "", goal: .strength, expertise: .beginner, duration: .sixWeeks)
    for number in 1...2 {
        let week = PlanWeek(weekNumber: number, focus: "A")
        let day = PlanDay(weekday: 1, label: "Training")
        let prescription = PlanExerciseEntry(exerciseName: "Barbell Back Squat", sets: 3, reps: "8")
        prescription.exerciseID = ExerciseRegistry.identifiers[prescription.exerciseName].flatMap(UUID.init(uuidString:))
        day.exercises = [prescription]
        week.days = [day, PlanDay(weekday: 2, label: "Rest", isRestDay: true)]
        plan.weeks.append(week)
    }
    let copy = plan.personalCopy()
    let days = copy.weeks.sorted { $0.weekNumber < $1.weekNumber }.flatMap(\.trainingDays)
    try #require(days.count == 2)
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "America/Halifax"))
    let date = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 1, hour: 8)))
    let next = try #require(calendar.date(byAdding: .weekOfYear, value: 1, to: date))
    #expect(next.timeIntervalSince(date) == 167 * 3600)
    let session = WorkoutSession(date: date, isFinished: true)
    session.sourcePlanId = copy.id
    session.sourcePlanDayId = days[0].id
    days[1].weekday = 3
    days[1].skippedAt = next
    let progress = PlanProgress(plan: copy, sessions: [session])
    #expect(progress.total == 2 && progress.pending.isEmpty)
    #expect(progress.completion(days[0]) == date)
    #expect(PlanProgress(plan: plan, sessions: [session]).pending.count == 2)
    #expect(PlanProgress(plan: copy, sessions: []).next?.id == days[0].id)
    #expect(plan.weeks.flatMap(\.trainingDays).allSatisfy { $0.weekday == 1 })
}

@Test func exchangeByteBoundaryAndLegacyPayload() throws {
    let body = #"{"format":"FitSync","version":1,"type":"exercises","units":"kg","payload":{"exercises":[{"name":"Press","type":"strength"}]}}"#
    let full = body + String(repeating: " ", count: FitExchange.Limits.bytes - body.utf8.count)
    #expect(try FitExchange.parse(full).references.first?.name == "Press")
    #expect(throws: ExchangeError.self) { try FitExchange.parse(full + " ") }
}
