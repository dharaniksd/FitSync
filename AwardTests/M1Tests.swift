import Foundation
import SwiftData
import Testing
@testable import Library

@MainActor
private struct Fixture {
    let folder = StoreTrace.folder()
    var url: URL { folder.appendingPathComponent("synthetic.store") }
    let exerciseID = UUID(), sessionID = UUID(), setID = UUID(), healthID = UUID()
    let clock = Date(timeIntervalSince1970: 1_800_000_000)
    let ledger = Data(#"{"grants":["sample"],"xp":80,"level":2}"#.utf8)

    func open(memoryOnly: Bool = false) throws -> ModelContainer {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let schema = Schema([Exercise.self, ExerciseMedia.self, SessionExercise.self, SetEntry.self,
            WorkoutSession.self, WorkoutPlan.self, PlanWeek.self, PlanDay.self, PlanExerciseEntry.self,
            WorkoutTemplate.self, TemplateItem.self, LibrarySeed.self, PersonalRecord.self, WorkoutStats.self,
            AttendanceRecord.self, WorkoutGoal.self, Achievement.self, AwardArchive.self])
        let config = memoryOnly
            ? ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            : ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        let store = try ModelContainer(for: schema, configurations: [config])
        StoreTrace.opened(store, test: Test.current?.name ?? "unknown")
        return store
    }

    func populate() throws {
        let store = try open()
        let c = store.mainContext
        try SeedData.insertIfNeeded(into: c)
        let ex = Exercise(id: exerciseID, name: "Synthetic lift", isUserCreated: true)
        ex.media = [ExerciseMedia(type: .localImage, value: "fixture.png")]
        c.insert(ex)
        let workout = WorkoutSession(id: sessionID, date: clock, notes: "original", duration: 120,
                                     isFinished: true, completedAt: .now)
        workout.healthWorkoutID = healthID
        let item = SessionExercise(order: 2)
        item.exercise = ex
        let set = SetEntry(id: setID, reps: 8, weight: 20, notes: "kept")
        set.isLogged = true
        item.sets = [set]
        workout.sessionExercises = [item]
        c.insert(workout)
        c.insert(AttendanceRecord(date: clock, isAttended: true, sessionId: sessionID.uuidString))
        c.insert(PersonalRecord(exerciseId: exerciseID, exerciseName: ex.name, maxWeight: 20, maxReps: 8))
        c.insert(AwardArchive(account: "fixture", payload: ledger))
        let paused = WorkoutSession(date: clock, duration: 25)
        paused.isPaused = true
        paused.frozenRest = 45
        c.insert(paused)
        try c.save()
    }

    func history(_ c: ModelContext) throws -> WorkoutSession {
        try #require(c.fetch(FetchDescriptor<WorkoutSession>()).first { $0.id == sessionID })
    }
}

@MainActor @Test func twoSyntheticOpens() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    try f.populate()
    var ids: Set<UUID>?
    for _ in 0..<2 {
        let store = try f.open()
        let c = store.mainContext
        try SeedData.insertIfNeeded(into: c)
        let exercises = try c.fetch(FetchDescriptor<Exercise>())
        let current = Set(exercises.map(\.id))
        #expect(current.count == exercises.count)
        if let ids { #expect(ids == current) }
        ids = current
        let row = try f.history(c)
        #expect(row.date == f.clock && row.healthWorkoutID == f.healthID)
        #expect(row.totalVolume() == 160 && row.notes == "original")
        let item = try #require(row.sortedExercises.first)
        #expect(item.order == 2 && item.exercise?.id == f.exerciseID)
        #expect(item.sets.first?.id == f.setID && item.sets.first?.notes == "kept")
        #expect(item.exercise?.media.first?.value == "fixture.png")
        #expect(try c.fetch(FetchDescriptor<AwardArchive>()).first?.payload == f.ledger)
        #expect(try c.fetch(FetchDescriptor<PersonalRecord>()).first?.exerciseId == f.exerciseID)
        #expect(try WorkoutSession.unfinished(in: c)?.frozenRest == 45)
        #expect(try c.fetchCount(FetchDescriptor<WorkoutSession>()) == 2)
    }
}

private enum Fault: Error { case interrupted }

@MainActor @Test func historyCancelFailureRetryAndReopen() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    try f.populate()
    do {
        let store = try f.open()
        let c = store.mainContext
        let row = try f.history(c)
        let original = HistoryDraft(row)
        var draft = original
        draft.notes = "edited"
        draft.movements[0].rows[0].weight = 30
        draft.movements[0].rows[0].notes = "new"
        draft.movements[0].appendSet()
        draft.movements[0].rows.removeLast()
        let exercise = try #require(row.sessionExercises.first?.exercise)
        draft.add(exercise)
        draft.movements.removeFirst()
        #expect(!c.hasChanges)
        #expect(HistoryDraft(row) == original)
    }
    do {
        let store = try f.open()
        let c = store.mainContext
        let row = try f.history(c)
        #expect(row.notes == "original" && row.totalVolume() == 160)
        let original = HistoryDraft(row)
        var draft = original
        draft.notes = "edited"
        draft.movements[0].rows[0].weight = 30
        draft.movements[0].appendSet()
        let other = try #require(try WorkoutSession.unfinished(in: c))
        other.notes = "pending"
        #expect(throws: HistoryError.self) { try draft.save(over: original, to: row, in: c) }
        #expect(other.notes == "pending" && c.hasChanges)
        try c.save()
        #expect(throws: Fault.self) {
            try draft.save(over: original, to: row, in: c) { throw Fault.interrupted }
        }
        #expect(HistoryDraft(row) == original)
        #expect(try f.history(ModelContext(store)).totalVolume() == 160)
        try draft.save(over: original, to: row, in: c)
        #expect(throws: HistoryError.self) { try draft.save(over: original, to: row, in: c) }
    }
    let reopened = try f.open()
    let check = reopened.mainContext
    let updated = try f.history(check)
    #expect(updated.notes == "edited" && updated.totalVolume() == 480)
    #expect(updated.sortedExercises.first?.sortedSets.first?.id == f.setID)
    #expect(updated.healthWorkoutID == f.healthID)
    #expect(try check.fetchCount(FetchDescriptor<SetEntry>()) == 2)
}

@MainActor @Test func exerciseReferencesAndDeletion() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    let store = try f.open()
    let c = store.mainContext
    var retained = Set<UUID>()
    for kind in ["completed", "active", "template", "plan", "legacy", "record", "stats", "media", "alias"] {
        let ex = Exercise(name: kind, isUserCreated: true)
        c.insert(ex)
        retained.insert(ex.id)
        switch kind {
        case "completed", "active":
            let session = WorkoutSession(isFinished: kind == "completed")
            let item = SessionExercise()
            item.exercise = ex
            session.sessionExercises = [item]
            c.insert(session)
        case "template":
            let template = WorkoutTemplate(title: "Test")
            let item = TemplateItem()
            item.exercise = ex
            template.items = [item]
            c.insert(template)
        case "plan", "legacy":
            let entry = PlanExerciseEntry(exerciseName: ex.name, sets: 1, reps: "5")
            if kind == "plan" { entry.exerciseID = ex.id }
            c.insert(entry)
        case "record":
            c.insert(PersonalRecord(exerciseId: ex.id, exerciseName: kind, maxWeight: 5, maxReps: 3))
        case "stats":
            c.insert(WorkoutStats(exerciseId: ex.id, exerciseName: kind, totalVolume: 10,
                                  maxWeightInSession: 5, totalSets: 1, totalReps: 2))
        case "media": ex.media = [ExerciseMedia(type: .localImage, value: "shared.png")]
        default:
            let alias = Exercise(name: "old")
            alias.redirectID = ex.id
            c.insert(alias)
        }
        try c.save()
        #expect(throws: ExerciseRegistry.RemovalError.referenced) {
            try ExerciseRegistry.removeCustom(ex, in: c)
        }
    }
    let unused = Exercise(name: "Unused", isUserCreated: true)
    let id = unused.id
    c.insert(unused)
    try c.save()
    #expect(throws: Fault.self) { try ExerciseRegistry.removeCustom(unused, in: c) { throw Fault.interrupted } }
    #expect(unused.modelContext != nil)
    try ExerciseRegistry.removeCustom(unused, in: c)
    let reopened = try f.open()
    let check = reopened.mainContext
    let all = try check.fetch(FetchDescriptor<Exercise>())
    #expect(retained.isSubset(of: Set(all.map(\.id))))
    #expect(!all.contains { $0.id == id })
    #expect(try check.fetch(FetchDescriptor<SessionExercise>()).compactMap { $0.exercise }.count == 2)
    #expect(try check.fetch(FetchDescriptor<TemplateItem>()).first?.exercise != nil)
    #expect(try check.fetch(FetchDescriptor<PlanExerciseEntry>()).allSatisfy { ExerciseRegistry.resolve($0, in: all) != nil })
    #expect(try check.fetch(FetchDescriptor<ExerciseMedia>()).first?.value == "shared.png")
}

@MainActor @Test func interruptedBackupAndRetry() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    let backup = StoreBackup(store: f.url)
    try backup.prepare()
    try f.populate()
    let bytes = try Data(contentsOf: f.url)
    let root = f.folder.appendingPathComponent("FitSyncBackups")
    let latest = root.appendingPathComponent("Latest/synthetic.store")
    let pending = root.appendingPathComponent("Pending/synthetic.store")
    try backup.prepare()
    try backup.prepare() // next launch after interruption before rotation
    #expect(try Data(contentsOf: pending) == bytes)
    backup.commit()
    #expect(try Data(contentsOf: latest) == bytes)
    #expect(throws: CocoaError.self) {
        try backup.prepare { _, _ in throw CocoaError(.fileWriteOutOfSpace) }
    }
    #expect(try Data(contentsOf: latest) == bytes)
    #expect(try Data(contentsOf: f.url) == bytes)
    try backup.prepare()
    try Data("truncated".utf8).write(to: pending)
    #expect(throws: CocoaError.self) { try backup.prepare() }
    #expect(try Data(contentsOf: latest) == bytes)
    try Data("bad".utf8).write(to: f.url)
    #expect(throws: CocoaError.self) { try backup.prepare() }
    #expect(try Data(contentsOf: latest) == bytes)
    try FileManager.default.removeItem(at: f.url)
    #expect(throws: CocoaError.self) { try backup.prepare() }
}

@MainActor @Test func missingDatabaseWithOrphanJournal() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    try FileManager.default.createDirectory(at: f.folder, withIntermediateDirectories: true)
    let journal = URL(fileURLWithPath: f.url.path + "-wal")
    try Data([1, 2, 3]).write(to: journal)
    #expect(throws: CocoaError.self) { try StoreBackup(store: f.url).prepare() }
    #expect(try Data(contentsOf: journal) == Data([1, 2, 3]))
}

@MainActor @Test func interruptedWorkoutFinishRetryAndDiscard() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    let pendingID = UUID(), watchEvent = UUID()
    let id: UUID
    do {
        let store = try f.open()
        let c = store.mainContext
        let start = try WorkoutLog.start(in: c) { row in
            row.notes = "Quick"
            let item = SessionExercise()
            let logged = SetEntry(id: f.setID, reps: 4, weight: 20, notes: "logged")
            logged.isLogged = true
            item.sets = [logged, SetEntry(id: pendingID, setNumber: 2)]
            row.sessionExercises = [item]
        }
        id = start.session.id
        let duplicate = try WorkoutLog.start(in: c) { _ in Issue.record("Repeated start") }
        #expect(duplicate.existing && duplicate.session.id == id)
        WorkoutLog.resume(start.session, at: f.clock)
        WorkoutLog.rest(start.session, duration: 90, paused: false, at: f.clock)
        try c.save()
    }
    do {
        let store = try f.open()
        let c = store.mainContext
        let row = try #require(try WorkoutSession.unfinished(in: c))
        #expect(row.id == id && row.totalVolume() == 80)
        #expect(row.currentExerciseID == row.sessionExercises.first?.id)
        let recovered = try #require(row.sessionExercises.first)
        #expect(recovered.currentSet?.id == pendingID)
        #expect(recovered.sortedSets.first?.id == f.setID)
        #expect(recovered.sortedSets.first?.reps == 4 && recovered.sortedSets.first?.weight == 20)
        #expect(row.elapsed(at: f.clock.addingTimeInterval(-20)) == 0)
        #expect(WorkoutLog.remaining(row, at: f.clock.addingTimeInterval(30)) == 60)
        WorkoutLog.pause(row, at: f.clock.addingTimeInterval(30))
        try c.save()
    }
    do {
        let store = try f.open()
        let c = store.mainContext
        let row = try #require(try WorkoutSession.unfinished(in: c))
        #expect(row.isPaused && row.frozenRest == 60)
        WorkoutLog.resume(row, at: f.clock.addingTimeInterval(100))
        let end = f.clock.addingTimeInterval(130)
        #expect(throws: Fault.self) {
            try WorkoutLog.finish(row, at: end, in: c) { throw Fault.interrupted }
        }
        let fresh = ModelContext(store)
        let restored = try #require(try WorkoutSession.unfinished(in: fresh))
        #expect(restored.totalVolume() == 80 && restored.sessionExercises.first?.sets.count == 2)
        #expect(try fresh.fetchCount(FetchDescriptor<AttendanceRecord>()) == 0)
        try WorkoutLog.finish(row, at: end, in: c, watchEvent: watchEvent)
        try WorkoutLog.finish(row, at: end, in: c, watchEvent: watchEvent)
    }
    do {
        let store = try f.open()
        let c = store.mainContext
        #expect(try WorkoutSession.unfinished(in: c) == nil)
        let completed = try #require(try c.fetch(FetchDescriptor<WorkoutSession>()).first)
        #expect(completed.lastWatchEvent == watchEvent)
        try WorkoutLog.finish(completed, at: f.clock.addingTimeInterval(180), in: c, watchEvent: watchEvent)
        #expect(completed.completedAt == f.clock.addingTimeInterval(130))
        #expect(try c.fetchCount(FetchDescriptor<WorkoutSession>()) == 1)
        #expect(completed.duration == 60 && completed.id == id && completed.runningSince == nil)
        #expect(completed.restDeadline == nil && completed.frozenRest == 0)
        #expect(completed.sessionExercises.first?.sets.count == 1)
        #expect(try c.fetchCount(FetchDescriptor<AttendanceRecord>()) == 1)
        let empty = try WorkoutLog.start(in: c) { _ in }
        try WorkoutLog.discard(empty.session, in: c)
    }
    let reopened = try f.open()
    #expect(try WorkoutSession.unfinished(in: reopened.mainContext) == nil)
    #expect(try reopened.mainContext.fetchCount(FetchDescriptor<WorkoutSession>()) == 1)
}

@MainActor @Test func templateAndPlanStarts() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    let store = try f.open()
    let c = store.mainContext
    let ex = Exercise(name: "Synthetic")
    c.insert(ex)
    let template = WorkoutTemplate(title: "Fixture")
    let item = TemplateItem(defaultSets: 2)
    item.exercise = ex
    template.items = [item]
    c.insert(template)
    let plan = WorkoutPlan(title: "Plan", description: "", goal: .strength, expertise: .beginner, duration: .threeWeeks)
    let day = PlanDay(weekday: 2, label: "Day")
    let entry = PlanExerciseEntry(exerciseName: ex.name, sets: 3, reps: "8")
    entry.exerciseID = ex.id
    day.exercises = [entry]
    let week = PlanWeek(weekNumber: 1, focus: "Test")
    week.days = [day]
    plan.weeks = [week]
    c.insert(plan)
    // These population paths assign the child link and rely on SwiftData's inferred inverse.
    let entities = store.schema.entities
    let sessionSchema = try #require(entities.first { $0.name == "WorkoutSession" })
    let movementSchema = try #require(entities.first { $0.name == "SessionExercise" })
    #expect(sessionSchema.relationshipsByName["sessionExercises"]?.inverseName == "session")
    #expect(movementSchema.relationshipsByName["session"]?.inverseName == "sessionExercises")
    #expect(movementSchema.relationshipsByName["sets"]?.inverseName == "sessionExercise")
    StoreTrace.event("template expected exercise=\(ex.id) sets=2")
    let first = try WorkoutLog.start(in: c) {
        TemplateWorkout.populate($0, from: template, in: c)
        StoreTrace.event("template before save movements=\($0.sessionExercises.count) sets=\($0.sessionExercises.map { $0.sets.count })")
    }
    #expect(first.session.template?.id == template.id && first.session.sessionExercises.first?.sets.count == 2)
    StoreTrace.inspect(c, "template saved")
    if StoreTrace.root != nil {
        StoreTrace.inspect(ModelContext(store), "template fresh")
        // Preserve the first bad graph instead of discarding its parent after a failed expectation.
        guard first.session.template?.id == template.id,
              first.session.sessionExercises.first?.sets.count == 2 else { return }
    }
    try WorkoutLog.discard(first.session, in: c)
    let next = try WorkoutLog.start(in: c) {
        PlannedWorkout.populate($0, plan: plan, planDay: day, allExercises: [ex], context: c)
        StoreTrace.event("plan before save movements=\($0.sessionExercises.count) expectedSets=3")
    }
    let reopened = try f.open()
    let restored = try #require(try WorkoutSession.unfinished(in: reopened.mainContext))
    #expect(restored.id == next.session.id && restored.sourcePlanDayId == day.id)
    #expect(restored.sessionExercises.first?.sets.count == 3)
    StoreTrace.inspect(c, "plan saved")
    StoreTrace.inspect(reopened.mainContext, "plan reopened")
}

@MainActor @Test(arguments: [false, true])
func localRemovalPreservesOtherHistory(linked: Bool) throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    try f.populate()
    let otherID = UUID()
    do {
        let store = try f.open()
        let c = store.mainContext
        let row = try f.history(c)
        if !linked { row.healthWorkoutID = nil }
        let other = WorkoutSession(id: otherID, date: row.date, notes: row.notes, isFinished: true)
        c.insert(other)
        c.insert(AttendanceRecord(date: row.date, isAttended: true, sessionId: otherID.uuidString))
        c.insert(WorkoutStats(sessionId: row.id, exerciseId: f.exerciseID, exerciseName: "Synthetic lift",
                              totalVolume: 160, maxWeightInSession: 20, totalSets: 1, totalReps: 8))
        try c.save()
        #expect(throws: HistoryError.exporting) { try row.removeHistory(in: c, exporting: true) }
        #expect(throws: Fault.self) {
            try row.removeHistory(in: c, exporting: false) { throw Fault.interrupted }
        }
        let fresh = ModelContext(store)
        #expect(try f.history(fresh).totalVolume() == 160)
        #expect(try fresh.fetchCount(FetchDescriptor<AttendanceRecord>()) == 2)
        #expect(try fresh.fetchCount(FetchDescriptor<WorkoutStats>()) == 1)
        try row.removeHistory(in: c, exporting: false)
        try row.removeHistory(in: c, exporting: false)
    }
    let store = try f.open()
    let c = store.mainContext
    let sessions = try c.fetch(FetchDescriptor<WorkoutSession>())
    #expect(sessions.filter(\.isFinished).map(\.id) == [otherID])
    #expect(sessions.contains { !$0.isFinished })
    #expect(try c.fetch(FetchDescriptor<AttendanceRecord>()).map(\.sessionId) == [otherID.uuidString])
    #expect(try c.fetchCount(FetchDescriptor<WorkoutStats>()) == 0)
    #expect(try c.fetchCount(FetchDescriptor<SetEntry>()) == 0)
    #expect(try c.fetchCount(FetchDescriptor<PersonalRecord>()) == 1)
    #expect(try c.fetch(FetchDescriptor<AwardArchive>()).first?.payload == f.ledger)
}

@MainActor @Test func historyStructuralChangesAndInvalidInput() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    try f.populate()
    let store = try f.open()
    let c = store.mainContext
    let row = try f.history(c)
    let original = HistoryDraft(row)
    var draft = original
    draft.movements[0].rows[0].weight = .infinity
    #expect(throws: HistoryError.invalid) { try draft.save(over: original, to: row, in: c) }
    #expect(!c.hasChanges)
    let ex = try #require(row.sessionExercises.first?.exercise)
    draft.add(ex)
    draft.movements.removeFirst()
    draft.movements[0].rows[0].reps = 5
    draft.movements[0].rows[0].weight = 12
    try draft.save(over: original, to: row, in: c)
    let next = try f.open()
    let saved = try f.history(next.mainContext)
    #expect(HistoryDraft(saved) == draft)
    #expect(saved.totalVolume() == 60)
    #expect(try next.mainContext.fetchCount(FetchDescriptor<SetEntry>()) == 1)
    #expect(try next.mainContext.fetchCount(FetchDescriptor<SessionExercise>()) == 1)
}

// Representative lightweight migration only. This is not a released app store.
private enum Earlier {
    @Model final class WorkoutSession {
        var id: UUID
        var date: Date
        var notes: String
        var duration: TimeInterval
        var isFinished: Bool
        init(id: UUID, date: Date) {
            self.id = id
            self.date = date
            notes = "Earlier fixture"
            duration = 90
            isFinished = false
        }
    }
}

@MainActor @Test func syntheticLightweightUpgrade() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    do {
        let schema = Schema([Earlier.WorkoutSession.self])
        let config = ModelConfiguration(schema: schema, url: f.url, cloudKitDatabase: .none)
        let store = try ModelContainer(for: schema, configurations: [config])
        store.mainContext.insert(Earlier.WorkoutSession(id: f.sessionID, date: f.clock))
        try store.mainContext.save()
    }
    let backup = StoreBackup(store: f.url)
    try backup.prepare()
    for _ in 0..<2 {
        let store = try f.open()
        let row = try f.history(store.mainContext)
        #expect(row.date == f.clock && row.duration == 90 && row.notes == "Earlier fixture")
        #expect(!row.isFinished && row.healthWorkoutID == nil)
        #expect(try store.mainContext.fetchCount(FetchDescriptor<WorkoutSession>()) == 1)
    }
    backup.commit()
}

@MainActor @Test func backupRotationPreservesPreviousAndJournals() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    try f.populate()
    let backup = StoreBackup(store: f.url)
    let root = f.folder.appendingPathComponent("FitSyncBackups")
    let first = try Data(contentsOf: f.url)
    try backup.prepare()
    backup.commit()
    for suffix in ["-wal", "-shm", "-journal"] {
        try Data(suffix.utf8).write(to: URL(fileURLWithPath: f.url.path + suffix))
    }
    try backup.prepare()
    backup.commit()
    #expect(try Data(contentsOf: root.appendingPathComponent("Previous/synthetic.store")) == first)
    for suffix in ["-wal", "-shm", "-journal"] {
        let copy = root.appendingPathComponent("Latest/synthetic.store" + suffix)
        #expect(try Data(contentsOf: copy) == Data(suffix.utf8))
    }
}

@MainActor @Test func linkedPlanReopensOnlyAfterLastLog() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    let store = try f.open()
    let c = store.mainContext
    let plan = WorkoutPlan(title: "Linked", description: "", goal: .strength, expertise: .beginner, duration: .threeWeeks)
    let week = PlanWeek(weekNumber: 1, focus: "Test")
    let day = PlanDay(weekday: 2, label: "Day")
    let ex = Exercise(name: "Fixture")
    c.insert(ex)
    let movement = PlanExerciseEntry(exerciseName: ex.name, sets: 1, reps: "8")
    movement.exerciseID = ex.id
    day.exercises = [movement]
    week.days = [day]
    plan.weeks = [week]
    c.insert(plan)
    let template = WorkoutTemplate(title: "Retain")
    c.insert(template)
    let logs = [WorkoutSession(isFinished: true), WorkoutSession(isFinished: true)]
    for row in logs {
        row.sourcePlanId = plan.id
        row.sourcePlanDayId = day.id
        row.template = template
        c.insert(row)
    }
    try c.save()
    try logs[0].removeHistory(in: c, exporting: false)
    let remaining = try c.fetch(FetchDescriptor<WorkoutSession>())
    #expect(PlanProgress(plan: plan, sessions: remaining).pending.isEmpty)
    try logs[1].removeHistory(in: c, exporting: false)
    let next = try f.open()
    let fresh = next.mainContext
    let saved = try #require(try fresh.fetch(FetchDescriptor<WorkoutPlan>()).first)
    let all = try fresh.fetch(FetchDescriptor<WorkoutSession>())
    #expect(all.isEmpty)
    #expect(PlanProgress(plan: saved, sessions: all).next?.id == day.id)
    #expect(try fresh.fetch(FetchDescriptor<WorkoutTemplate>()).first?.id == template.id)
}

private enum Incompatible {
    @Model final class WorkoutSession {
        var id: UUID
        init() { id = UUID() }
    }
}

@MainActor @Test func failedUpgradePreservesSnapshot() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    let originalID: UUID
    do {
        let schema = Schema([Incompatible.WorkoutSession.self])
        let config = ModelConfiguration(schema: schema, url: f.url, cloudKitDatabase: .none)
        let old = try ModelContainer(for: schema, configurations: [config])
        let row = Incompatible.WorkoutSession()
        originalID = row.id
        old.mainContext.insert(row)
        try old.mainContext.save()
    }
    let backup = StoreBackup(store: f.url)
    try backup.prepare()
    let snapshot = f.folder.appendingPathComponent("FitSyncBackups/Pending/synthetic.store")
    let original = try Data(contentsOf: snapshot)
    #expect(throws: (any Error).self) { _ = try f.open() }
    try backup.prepare()
    #expect(try Data(contentsOf: snapshot) == original)
    let schema = Schema([Incompatible.WorkoutSession.self])
    let config = ModelConfiguration(schema: schema, url: f.url, cloudKitDatabase: .none)
    let old = try ModelContainer(for: schema, configurations: [config])
    #expect(try old.mainContext.fetch(FetchDescriptor<Incompatible.WorkoutSession>()).map(\.id) == [originalID])
}

@MainActor @Test func quickStartAndRepeatedResume() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    let store = try f.open()
    let c = store.mainContext
    try SeedData.insertIfNeeded(into: c)
    let library = try c.fetch(FetchDescriptor<Exercise>())
    let ex = try #require(library.first { !$0.isCardio && $0.redirectID == nil })
    let day = PhaseThreeDay(title: "Quick", exercises: [
        .init(ex.name, ex.primaryMuscle, sets: 3, reps: 6)
    ])
    let started = try WorkoutLog.start(in: c) { row in
        row.notes = day.title
        QuickFixture(context: c).populate(row, from: day, library: library)
        StoreTrace.event("quick expected exercise=\(ex.id) sets=3 before=\(row.sessionExercises.count)")
    }
    let next = try f.open()
    let resumed = try WorkoutLog.start(in: next.mainContext) { _ in Issue.record("Unexpected second start") }
    #expect(resumed.existing && resumed.session.id == started.session.id)
    #expect(resumed.session.sessionExercises.first?.exercise?.id == ex.id)
    #expect(resumed.session.sessionExercises.first?.sets.count == 3)
    StoreTrace.inspect(c, "quick saved")
    StoreTrace.inspect(next.mainContext, "quick reopened")
    #expect(try next.mainContext.fetchCount(FetchDescriptor<Exercise>()) == library.count)
}

@MainActor @Test func expiredDraftCannotSave() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    try f.populate()
    let store = try f.open()
    let c = store.mainContext
    let row = try f.history(c)
    let original = HistoryDraft(row)
    var changed = original
    changed.notes = "expired"
    row.completedAt = Date.now.addingTimeInterval(-49 * 3600)
    try c.save()
    #expect(throws: HistoryError.changed) { try changed.save(over: original, to: row, in: c) }
    #expect(try f.history(ModelContext(store)).notes == "original")
}

@MainActor @Test func catalogueTrackingAndCompatibility() throws {
    let library = try #require(BundledLibrary.shared)
    #expect(library.tracking.count == 339)
    for profile in library.tracking.values {
        #expect(profile.isValid)
        #expect(!profile.required.isEmpty)
        #expect(Set(profile.required).isDisjoint(with: profile.optional))
        #expect(profile.units.count == profile.required.count + profile.optional.count)
        if ["mobility", "stretch"].contains(profile.category) {
            #expect(!profile.supports("level") && !profile.supports("distance"))
        }
    }
    #expect(!ExerciseTracking(category: "mobility", required: ["distance"], optional: []).isValid)
    #expect(!ExerciseTracking(category: "strength", required: ["reps"], optional: ["reps"]).isValid)
    let assisted = Exercise(name: "Assisted Pull-Up", exerciseType: .strength)
    #expect(assisted.tracking.supports("assistance"))
    #expect(!assisted.tracking.volume)
    let carry = Exercise(name: "Farmer's Walk")
    #expect(carry.tracking.required.contains("distance"))
    #expect(carry.tracking.requiresLoad)
    let custom = Exercise(name: "Plank", isUserCreated: true, exerciseType: .cardio)
    #expect(custom.tracking == .legacyCardio)
    custom.exerciseTypeRaw = "unknown"
    #expect(custom.tracking == .legacyStrength)
    #expect(Exercise(name: "Plank").tracking.supports("hold"))
    #expect(Exercise(name: "Rowing Machine").tracking.supports("level"))
    #expect(!Exercise(name: "Running").tracking.supports("level"))
    #expect(Exercise(name: "Bench Press").tracking.requiresLoad)
    #expect(!Exercise(name: "Push-ups").tracking.requiresLoad)
    #expect(SetInput.weight("12,5", locale: Locale(identifier: "fr_FR")) == 12.5)
    #expect(SetInput.duration("0:70") == nil)
    #expect(SetInput.meters("1,5", scale: 1000, locale: Locale(identifier: "de_DE")) == 1500)
    #expect(SetInput.meters("1", scale: 1609.344, locale: Locale(identifier: "en_US")) == 1609)
    #expect(SetInput.reps("-1") == nil)
    #expect(abs(WeightUnit.lb.convert(WeightUnit.kg.convert(20, to: .lb), to: .kg) - 20) < 0.0001)
}

@MainActor @Test func mobilityPreparationAndExchange() throws {
    let fixture = Fixture()
    defer { try? StoreTrace.finish(fixture.folder) }
    let store = try fixture.open()
    let context = store.mainContext
    let document = try Data(contentsOf: URL(fileURLWithPath: #require(ProcessInfo.processInfo.environment["FITSYNC_TRACKING"])))
    struct Movement: Decodable { let id: UUID; let name: String }
    struct Library: Decodable { let exercises: [Movement] }
    let moves = try JSONDecoder().decode(Library.self, from: document).exercises
    let rock = try #require(moves.first { $0.name == "Adductor Rock Back" })
    let exercise = Exercise(id: rock.id, name: rock.name, exerciseType: .cardio)
    context.insert(exercise)
    #expect(exercise.tracking.category == "mobility")
    #expect(exercise.tracking.required == ["reps"])
    #expect(exercise.tracking.optional == ["duration", "side"])
    #expect(!exercise.isCardio)
    let item = SessionExercise()
    item.exercise = exercise
    context.insert(item)
    let prior = SetEntry(reps: 8, weight: 30, durationSeconds: 20, cardioLevel: 9)
    prior.distanceMeters = 300
    prior.isLogged = true
    prior.side = 3
    let draft = SetEntry(setNumber: 2)
    draft.fillableFields = 15
    item.sets = [prior, draft]
    try context.save()
    SmartLogging.prepare(item, context: context)
    #expect(draft.side == 3 && draft.reps == 8 && draft.durationSeconds == 20)
    #expect(draft.distanceMeters == nil && draft.weight == 0 && draft.cardioLevel == 5)
    #expect(item.totalVolume() == 0 && item.completedSetCount == 1 && prior.totalRepetitions == 16)
    draft.reps = 12
    draft.fillableFields = (draft.fillableFields ?? 0) & ~SmartLogging.reps
    SmartLogging.prepare(item, context: context)
    #expect(draft.reps == 12 && prior.distanceMeters == 300)
    let row = HistoryDraft.Row(id: draft.id, number: 2, weight: 0, reps: 12, seconds: 0, level: 5, notes: "")
    #expect(row.valid(for: exercise.tracking))
    let catalog = FitExchange.Catalog([exercise])
    let ref = catalog.reference(exercise)
    let output = FitExchange(type: .exercises, units: .kg, payload: .init(exercises: [ref]))
    #expect(try FitExchange.parse(output.json()).references.first == ref)
    let old = FitExchange.Reference(id: rock.id, name: rock.name, type: .cardio)
    #expect(catalog.match(old) == .existing(rock.id))
    var wrong = ref
    wrong.tracking = .legacyCardio
    let invalid = FitExchange(type: .exercises, units: .kg, payload: .init(exercises: [wrong]))
    #expect(throws: ExchangeError.self) { try invalid.save([wrong: .existing(rock.id)], in: store) }
}

@Test func symmetricPlateRemainders() {
    for (target, bar, plates, expected) in [
        (102.0, 20.0, [25.0, 20, 15, 10, 5, 2.5, 1.25], 100.0),
        (225, 45, [45, 35, 25, 10, 5, 2.5], 225),
        (15, 20, [20, 10], 20)
    ] {
        let pairs = PlateCalculator.distribute(targetWeight: target, barWeight: bar, availablePlates: plates)
        #expect(bar + 2 * pairs.reduce(0.0) { $0 + $1.plate * Double($1.count) } == expected)
    }
}

@MainActor @Test func seededHoldsAreIdempotent() throws {
    let f = Fixture()
    defer { try? StoreTrace.finish(f.folder) }
    let store = try f.open()
    let context = store.mainContext
    try SeedData.insertIfNeeded(into: context)
    let holds = try context.fetch(FetchDescriptor<TemplateItem>()).filter { $0.exercise?.name == "Plank" }
    #expect(holds.compactMap(\.targetSeconds).sorted() == [30, 45])
    let hold = try #require(holds.first)
    hold.targetSeconds = 51
    try context.save()
    try SeedData.insertIfNeeded(into: context)
    #expect(hold.targetSeconds == 51)
}

@MainActor @Test func reviewedMeasurements() throws {
    let profiles = try #require(BundledLibrary.shared?.tracking)
    let expected: [(String, String, [String], [String])] = [
        ("8125c179-b151-5b68-aafe-14463590751d", "strength", ["external", "reps"], ["side"]),
        ("b3a9f8ea-667f-5149-ae99-2c8f51881e92", "strength", ["reps"], ["added"]),
        ("2ec19e07-29a7-5a1c-aa0a-75284b284cbd", "conditioning", ["duration"], []),
        ("0dea319e-a625-56c7-ab61-0a783b453c9a", "stretch", ["duration"], []),
        ("26a2cd4b-91ee-5896-ba96-f62b72edb28c", "mobility", ["duration"], []),
        ("0b29b647-327a-58a9-a632-4550c8310474", "balance", ["duration"], []),
        ("4055a9d6-e604-5ac6-b0a0-4048a4d640a6", "stretch", ["duration"], ["side"])
    ]
    for (id, category, required, optional) in expected {
        #expect(profiles[id] == ExerciseTracking(category: category, required: required, optional: optional))
    }
    let row = HistoryDraft.Row(id: UUID(), number: 1, weight: 0, reps: 0, seconds: 30, level: 5, notes: "")
    for (id, _, _, _) in expected.dropFirst(2) {
        let rules = try #require(profiles[id])
        #expect(row.valid(for: rules))
    }
}

@MainActor @Test func preparationProtectsManualAndLegacyFields() throws {
    let fixture = Fixture()
    defer { try? StoreTrace.finish(fixture.folder) }
    let store = try fixture.open()
    let context = store.mainContext
    let item = SessionExercise()
    item.exercise = Exercise(name: "Rowing Machine")
    let source = SetEntry(setNumber: 1, durationSeconds: 90, cardioLevel: 8)
    source.isLogged = true
    source.distanceMeters = 450
    let next = SetEntry(setNumber: 2, durationSeconds: 30, cardioLevel: 2)
    item.sets = [source, next]
    context.insert(item)
    try context.save()
    SmartLogging.prepare(item, context: context)
    #expect(next.fillableFields == nil && next.durationSeconds == 30 && next.cardioLevel == 2)
    next.fillableFields = SmartLogging.level | SmartLogging.distanceEdited
    SmartLogging.prepare(item, context: context)
    #expect(next.durationSeconds == 30 && next.cardioLevel == 8 && next.distanceMeters == nil)
    next.fillableFields = SmartLogging.duration
    next.cardioLevel = 3
    SmartLogging.prepare(item, context: context)
    #expect(next.durationSeconds == 90 && next.cardioLevel == 3 && next.distanceMeters == 450)
    #expect(source.isLogged && source.cardioLevel == 8)
}

@MainActor @Test func cancelledRestDoesNotResume() {
    let session = WorkoutSession()
    let now = Date(timeIntervalSinceReferenceDate: 100)
    WorkoutLog.rest(session, duration: 90, paused: false, at: now)
    WorkoutLog.pause(session, at: now.addingTimeInterval(15))
    #expect(session.restDeadline == nil && session.frozenRest == 75)
    WorkoutLog.rest(session, duration: 0, paused: false, at: now.addingTimeInterval(16))
    WorkoutLog.resume(session, at: now.addingTimeInterval(20))
    #expect(session.restDeadline == nil && !session.restManuallyPaused)
    #expect(WorkoutLog.remaining(session, at: now.addingTimeInterval(21)) == 0)
}

@Test func pausedExportIntervals() {
    let start = Date(timeIntervalSinceReferenceDate: 1000)
    let end = start.addingTimeInterval(1800)
    let first = DateInterval(start: start, duration: 600)
    let second = DateInterval(start: start.addingTimeInterval(900), duration: 900)
    let segments = [first, second]
    #expect(WorkoutIntervals.validated(segments, start: start, end: end, active: 1500) == segments)
    #expect(WorkoutIntervals.validated([second, first], start: start, end: end, active: 1500) == nil)
    #expect(WorkoutIntervals.validated([], start: start, end: end, active: 1500) == nil)
    #expect(WorkoutIntervals.validated([], start: start, end: end, active: 1800)?.count == 1)
}

@Test func exportReceiptRecovery() throws {
    let id = UUID()
    defer { WorkoutIntervals.clear(id) }
    #expect(try WorkoutIntervals.ExportState.load(id) == nil)
    try WorkoutIntervals.ExportState.saving.persist(id)
    #expect(try WorkoutIntervals.ExportState.load(id) == .saving)
    let saved = WorkoutIntervals.ExportState.saved(UUID(), "fixture")
    try saved.persist(id)
    #expect(try WorkoutIntervals.ExportState.load(id) == saved)
}

@MainActor @Test func restoreAndAwardReopen() async throws {
    let fixture = Fixture()
    defer { try? StoreTrace.finish(fixture.folder) }
    let start = Date(timeIntervalSince1970: 1_700_000_000)
    let end = start.addingTimeInterval(900)
    let set = ExportedSetEntry(isLogged: true, setNumber: 1, weight: 30, reps: 8, notes: "", completedAt: end)
    let item = ExportedSessionExercise(exerciseName: "Bench Press", primaryMuscle: "Chest",
                                       equipment: "Barbell", order: 0, sets: [set])
    let row = ExportedWorkoutSession(id: fixture.sessionID, name: "Synthetic", date: start,
                                      durationSeconds: 900, notes: "", isFinished: true, exercises: [item])
    let file = ExportedData(exportDate: end, appVersion: "1", weightUnit: "kg", totalWorkouts: 1, workouts: [row])
    let repository = AwardRepository()
    func refresh(_ store: ModelContainer) async throws -> AwardSnapshot {
        try await repository.update(store, target: nil, firstDay: 2, favorite: nil, weights: [])
    }
    let xp: Int
    do {
        let store = try fixture.open()
        try SeedData.insertIfNeeded(into: store.mainContext)
        _ = try await refresh(store)
        var invalid = file
        invalid.schemaVersion = 99
        #expect(throws: CocoaError.self) { try WorkoutDataExporter.restore(invalid, into: store) }
        #expect(try store.mainContext.fetchCount(FetchDescriptor<WorkoutSession>()) == 0)
        #expect(try WorkoutDataExporter.restore(file, into: store) == 1)
        StoreTrace.inspect(store.mainContext, "restore saved expected movements=1 volume=240")
        StoreTrace.event("award refresh begin")
        let earned = try await refresh(store)
        StoreTrace.event("award refresh complete")
        #expect(earned.ledger.values["workout_0001"] == 1)
        xp = earned.ledger.xp
    }
    let reopened = try fixture.open()
    #expect(try WorkoutDataExporter.restore(file, into: reopened) == 0)
    let history = try fixture.history(reopened.mainContext)
    StoreTrace.inspect(reopened.mainContext, "restore reopened")
    #expect(history.sessionExercises.count == 1)
    #expect(MovementResult.history([history]).first?.volume == 240)
    let replay = try await AwardRepository().update(reopened, target: nil, firstDay: 2, favorite: nil, weights: [])
    #expect(replay.ledger.xp == xp && replay.newIDs.isEmpty)
    #expect(try reopened.mainContext.fetchCount(FetchDescriptor<AwardArchive>()) == 1)
}

@MainActor @Test func cancelledAttendanceInsertAndRetry() async throws {
    let fixture = Fixture()
    defer { try? StoreTrace.finish(fixture.folder) }
    let store = try fixture.open()
    let context = store.mainContext
    let task = Task { @MainActor in
        try LibraryWrite.save(in: context) {
            context.insert(AttendanceRecord(date: fixture.clock, isAttended: true))
            // Cancel this child only, exactly between insertion and commit.
            withUnsafeCurrentTask { $0?.cancel() }
            try Task.checkCancellation()
        }
    }
    do {
        try await task.value
        Issue.record("Expected cancellation to propagate")
    } catch is CancellationError {}
    #expect(!context.hasChanges)
    #expect(try context.fetchCount(FetchDescriptor<AttendanceRecord>()) == 0)
    try LibraryWrite.save(in: context) {
        context.insert(AttendanceRecord(date: fixture.clock, isAttended: true))
    }
    let reopened = try fixture.open()
    let rows = try reopened.mainContext.fetch(FetchDescriptor<AttendanceRecord>())
    #expect(rows.count == 1 && rows.first?.date == fixture.clock)
}

// Exercise both link directions used by production starts and the original deletion fixture.
// No model, context or persistent identifier crosses a container boundary.
@MainActor @Test func relationshipLifecycleProbe() throws {
    let count = Int(ProcessInfo.processInfo.environment["FITSYNC_GRAPH_CYCLES"] ?? "1") ?? 0
    try #require((1...200).contains(count))
    for cycle in 1...count {
        for memoryOnly in [true, false] {
            let fixture = Fixture()
            defer {
                do { try StoreTrace.finish(fixture.folder) }
                catch { Issue.record("Graph fixture cleanup failed at cycle \(cycle)") }
            }
            let operation = "graph \(cycle) \(memoryOnly ? "memory" : "disk") \(fixture.folder.lastPathComponent)"
            let movementIDs = [UUID(), UUID()]
            let setIDs = [fixture.setID, UUID()]
            func verify(_ context: ModelContext, _ ids: [UUID], stage: String) throws {
                let rows = try context.fetch(FetchDescriptor<WorkoutSession>())
                let row = try #require(rows.first { $0.id == fixture.sessionID }, Comment(rawValue: operation + stage))
                let movements = row.sortedExercises
                let children = try context.fetch(FetchDescriptor<SessionExercise>())
                let sets = try context.fetch(FetchDescriptor<SetEntry>())
                let message = Comment(rawValue: "\(operation) \(stage) parent=\(movements.count) children=\(children.count) sets=\(sets.count)")
                print(message.rawValue)
                #expect(rows.count == 1 && row.date == fixture.clock, message)
                #expect(children.count == 2 && sets.count == 2, message)
                #expect(movements.map(\.id) == movementIDs, message)
                #expect(movements.compactMap { $0.exercise?.id } == ids, message)
                #expect(children.allSatisfy { $0.session?.id == fixture.sessionID }, message)
                for (index, item) in movements.prefix(2).enumerated() {
                    let set = try #require(item.sets.first, message)
                    #expect(item.sets.count == 1 && set.id == setIDs[index], message)
                    #expect(set.sessionExercise?.id == item.id && set.isLogged, message)
                    #expect(set.weight == 25 && set.reps == 8 + index, message)
                }
            }
            let ids = try autoreleasepool {
                let store = try fixture.open(memoryOnly: memoryOnly)
                let context = store.mainContext
                context.autosaveEnabled = false
                try SeedData.insertIfNeeded(into: context)
                let library = try context.fetch(FetchDescriptor<Exercise>())
                let exercises = try ["Bench Press", "Pull-Up"].map { name in
                    try #require(ExerciseRegistry.resolve(name, in: library))
                }
                let ids = exercises.map(\.id)
                let parent = WorkoutSession(id: fixture.sessionID, date: fixture.clock)
                context.insert(parent)
                for index in [1, 0] {
                    let movement = SessionExercise(id: movementIDs[index], order: index)
                    movement.exercise = exercises[index]
                    context.insert(movement)
                    let set = SetEntry(id: setIDs[index], reps: 8 + index, weight: 25)
                    set.isLogged = true
                    context.insert(set)
                    if index == 0 {
                        movement.session = parent
                        set.sessionExercise = movement
                    } else {
                        parent.sessionExercises.append(movement)
                        movement.sets = [set]
                    }
                }
                print(operation, "main actor save start", parent.sessionExercises.count, parent.sortedExercises.map { $0.sets.count })
                do { try context.save() }
                catch {
                    print(operation, "save error", (error as NSError).code)
                    throw error
                }
                #expect(!context.hasChanges)
                try verify(context, ids, stage: "save complete")
                try verify(ModelContext(store), ids, stage: "fresh context")
                return ids
            }
            if !memoryOnly {
                try autoreleasepool {
                    let reopened = try fixture.open()
                    try verify(reopened.mainContext, ids, stage: "reopen")
                    try verify(ModelContext(reopened), ids, stage: "repeat fetch")
                }
            }
            print(operation, "complete")
        }
    }
}

// Keep the reduced store alive across both complete opens. Each configuration owns its data.
@MainActor @Test func launchAndReducedRegistration() throws {
    let fixture = Fixture()
    try FileManager.default.createDirectory(at: fixture.folder, withIntermediateDirectories: true)
    defer { try? StoreTrace.finish(fixture.folder) }

    func verify(_ schema: Schema) throws {
        for (type, key, inverse) in [
            ("WorkoutSession", "sessionExercises", "session"),
            ("SessionExercise", "session", "sessionExercises"),
            ("SessionExercise", "sets", "sessionExercise"),
            ("SetEntry", "sessionExercise", "sets")
        ] {
            let entity = try #require(schema.entities.first { $0.name == type })
            #expect(entity.relationshipsByName[key]?.inverseName == inverse)
        }
    }

    func open() throws -> ModelContainer {
        let schema = launchSchema()
        try verify(schema)
        let config = ModelConfiguration(schema: schema, url: fixture.url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [config])
        StoreTrace.opened(container, test: Test.current?.name ?? "unknown")
        try verify(container.schema)
        return container
    }

    func check(_ context: ModelContext) throws {
        let sessions = try context.fetch(FetchDescriptor<WorkoutSession>())
        let movements = try context.fetch(FetchDescriptor<SessionExercise>())
        let sets = try context.fetch(FetchDescriptor<SetEntry>())
        #expect(sessions.map(\.id) == [fixture.sessionID])
        #expect(movements.count == 1)
        #expect(sets.map(\.id) == [fixture.setID])
        let movement = try #require(movements.first)
        #expect(sessions.first?.sessionExercises.map(\.id) == [movement.id])
        #expect(movement.session?.id == fixture.sessionID)
        #expect(movement.sets.map(\.id) == [fixture.setID])
        #expect(sets.first?.sessionExercise?.id == movement.id)
    }

    let reduced = try ModelContainer(for: WorkoutSession.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    try verify(reduced.schema)
    do {
        let store = try open()
        let context = ModelContext(store)
        let session = WorkoutSession(id: fixture.sessionID)
        let movement = SessionExercise()
        let set = SetEntry(id: fixture.setID)
        context.insert(session)
        context.insert(movement)
        context.insert(set)
        movement.session = session
        set.sessionExercise = movement
        try check(context)
        try context.save()
        let other = try fixture.open(memoryOnly: true)
        try verify(other.schema)
        try verify(store.schema)
        try check(ModelContext(store))
    }
    let reopened = try open()
    try check(ModelContext(reopened))
    try verify(reduced.schema)
}
