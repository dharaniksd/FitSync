// Run with Xcode RunCodeSnippet in ActiveSessionView.swift. All writes go to a disposable database.
import SwiftData
import Foundation

enum CheckFailure: Error { case missingSession, failed(String) }
func check(_ result: Bool, _ name: String) throws {
    guard result else { throw CheckFailure.failed(name) }
    print("PASS", name)
}

let folder = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: folder) }
@MainActor func openWorkoutStore() throws -> ModelContainer {
    let schema = Schema([WorkoutSession.self, AttendanceRecord.self, WorkoutGoal.self, WorkoutPlan.self, AwardArchive.self])
    let config = ModelConfiguration(schema: schema, url: folder.appendingPathComponent("workout.store"), cloudKitDatabase: .none)
    return try ModelContainer(for: schema, configurations: [config])
}

let start = Date.now.addingTimeInterval(-600)
let en = Locale(identifier: "en_US")
let fr = Locale(identifier: "fr_CA")
try check(SetInput.weight("12,5", locale: fr) == 12.5 && SetInput.weight("12.5", locale: en) == 12.5, "Localized decimal weight")
try check(SetInput.weight("", locale: en) == 0 && SetInput.weight("-1", locale: en) == nil && SetInput.weight("nan", locale: en) == nil, "Bodyweight and invalid weight")
try check(SetInput.reps("0") == nil && SetInput.reps("1.5") == nil && SetInput.reps("12") == 12, "Whole positive reps")
try check(SetInput.duration("2:30") == 150 && SetInput.duration("2") == 120 && SetInput.duration("1:70") == nil && SetInput.duration("0:00") == nil, "Cardio input")
let id = UUID()
let exerciseID = UUID()
do {
    let container = try openWorkoutStore()
    let context = container.mainContext
    let exercise = Exercise(id: exerciseID, name: "Bench Press", primaryMuscle: "Chest", equipment: "Barbell")
    let old = WorkoutSession(date: start.addingTimeInterval(-86400), isFinished: true)
    let prior = SessionExercise()
    prior.exercise = exercise
    let baseline = SetEntry(reps: 8, weight: 35)
    baseline.isLogged = true
    prior.sets = [baseline]
    old.sessionExercises = [prior]
    context.insert(old)
    let session = WorkoutSession(id: id, date: start)
    let movement = SessionExercise()
    movement.exercise = exercise
    let logged = SetEntry(setNumber: 2, reps: 8, weight: 40)
    logged.isLogged = true
    movement.sets = [SetEntry(setNumber: 1, setType: .warmup), logged, SetEntry(setNumber: 3, reps: 8, weight: 40)]
    session.sessionExercises = [movement, SessionExercise(order: 1)]
    session.currentExerciseID = movement.id
    context.insert(session)
    try check(SetInput.previous(for: logged, in: movement.sortedSets, history: prior.sortedSets)?.id == baseline.id, "Previous working set ignores warm-up")
    WorkoutLog.resume(session, at: start)
    WorkoutLog.rest(session, duration: 90, paused: false, at: start)
    try context.save()
    try check(try WorkoutSession.unfinished(in: context)?.id == id, "Start and unfinished lookup")
}
do {
    let container = try openWorkoutStore()
    let context = container.mainContext
    guard let session = try WorkoutSession.unfinished(in: context) else { throw CheckFailure.missingSession }
    let now = start.addingTimeInterval(30)
    WorkoutLog.resume(session, at: now)
    try check(session.id == id && session.elapsed(at: now) == 30 && session.currentExerciseID == session.sortedExercises.first?.id, "Reopen running session without restarting clock")
    try check(WorkoutLog.remaining(session, at: now) == 60 && WorkoutLog.remaining(session, at: start.addingTimeInterval(100)) == 0, "Deadline catch-up after suspension")
    WorkoutLog.pause(session, at: now)
    try context.save()
}
do {
    let container = try openWorkoutStore()
    let context = container.mainContext
    guard let session = try WorkoutSession.unfinished(in: context) else { throw CheckFailure.missingSession }
    let later = start.addingTimeInterval(180)
    try check(session.isPaused && session.elapsed(at: later) == 30 && session.frozenRest == 60, "Paused clock and frozen rest survive interruption")
    WorkoutLog.resume(session, at: later)
    WorkoutLog.rest(session, duration: session.frozenRest, paused: false, at: later)
    try check(WorkoutLog.remaining(session, at: later.addingTimeInterval(10)) == 50, "Resumed rest")
    WorkoutLog.rest(session, duration: 50, paused: true, at: later)
    try check(session.restManuallyPaused && WorkoutLog.remaining(session, at: later.addingTimeInterval(30)) == 50, "Manual rest pause")
    let end = later.addingTimeInterval(40)
    WorkoutLog.rest(session, duration: 0, paused: false, at: end)
    WorkoutLog.pause(session, at: end)
    try WorkoutLog.finish(session, at: end, in: context)
    try WorkoutLog.finish(session, at: end, in: context)
    try check(session.duration == 70 && session.totalVolume() == 320 && session.sessionExercises.count == 1 && session.sessionExercises.first?.sets.count == 1, "Finish retains logged sets and excludes paused time")
    try check(try context.fetchCount(FetchDescriptor<AttendanceRecord>()) == 1, "One attendance record")
    let snapshot = try await AwardRepository().update(container, target: nil, firstDay: 2, favorite: nil, weights: [])
    try check(snapshot.ledger.records.contains("\(id)/\(exerciseID)/load") && !snapshot.ledger.records.contains("\(id)/\(exerciseID)/reps"), "Comparable weight record from existing evaluator")
    let discarded = WorkoutSession()
    context.insert(discarded)
    try context.save()
    try WorkoutLog.discard(discarded, in: context)
}
do {
    let container = try openWorkoutStore()
    let context = container.mainContext
    try check(try WorkoutSession.unfinished(in: context) == nil, "Cancellation survives restart")
    try check(try context.fetchCount(FetchDescriptor<WorkoutSession>()) == 2, "Completed history survives cancellation")
}
