// Run with Xcode RunCodeSnippet in WatchConnectivityManager.swift. No Health store writes.
import Foundation
import HealthKit
import SwiftData

@MainActor func checkHealthLogging() throws {
    func verify(_ result: Bool, _ note: String = "", line: Int = #line) throws {
        if !result { throw ExchangeError("Failed line \(line) \(note)") }
    }
    let cases: [(String, WorkoutCategory)] = [
        ("Bench Press", .strength), ("Cable Fly", .strength), ("Treadmill Walking", .indoorWalk),
        ("Outdoor Running", .outdoorRun), ("Stationary Bike", .indoorRide), ("Cycling (Outdoor)", .outdoorRide),
        ("Bent Over Row", .strength), ("Bicycle Crunch", .strength), ("Rowing Machine", .rowing),
        ("Jump Rope", .rope), ("Farmer's Walk", .functional), ("Yoga", .yoga), ("Unknown", .other)
    ]
    for (name, expected) in cases {
        try verify(WorkoutCategory.classify(name, strength: expected == .strength) == expected, name)
    }
    try verify(WorkoutCategory.indoorWalk.configuration.locationType == .indoor, "check 19")
    try verify(WorkoutCategory.outdoorRun.configuration.locationType == .outdoor, "check 20")
    let schema = Schema([WorkoutSession.self, AttendanceRecord.self, WorkoutTemplate.self])
    let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    let context = container.mainContext
    let now = Date.now
    let exercise = Exercise(name: "Bench Press")
    let active = WorkoutSession(date: now)
    context.insert(exercise)
    context.insert(active)
    let item = SessionExercise(order: 0)
    item.exercise = exercise
    item.session = active
    context.insert(item)
    active.currentExerciseID = item.id
    WorkoutLog.resume(active, at: now)
    func add(_ number: Int, _ type: SetType = .working) -> SetEntry {
        let set = SetEntry(setNumber: number, reps: 10, setType: type)
        set.sessionExercise = item
        set.fillableFields = 3
        context.insert(set)
        return set
    }
    try verify(item.currentSet == nil && item.completedSetCount == 0, "Empty exercise")
    let warmup = add(1, .warmup)
    warmup.weight = 5
    warmup.isLogged = true
    let first = add(2)
    let second = add(3)
    let third = add(4)
    try context.save()
    SmartLogging.prepare(item, context: context)
    try verify(first.weight == 0, "check 50")
    try verify(item.currentSet?.id == first.id && item.completedSetCount == 1, "Warm-up complete")
    item.isSkipped = true
    try verify(item.currentSet == nil && item.completedSetCount == 1, "Skip leaves progress unchanged")
    item.isSkipped = false
    first.weight = 50
    first.reps = 12
    warmup.completedAt = now
    first.completedAt = now.addingTimeInterval(1)
    first.isLogged = true
    SmartLogging.prepare(item, context: context)
    try verify(second.weight == 50 && second.reps == 12 && !second.isLogged, "check 55")
    try verify(item.currentSet?.id == second.id && item.completedSetCount == 2, "Advance once")
    try verify(WatchWorkoutBridge.step(item, unit: .kg)?.id == second.id, "Phone and Watch agree")
    second.fillableFields = 1
    second.reps = 8
    SmartLogging.prepare(item, context: context)
    try verify(second.reps == 8, "check 59")
    second.fillableFields = 0
    second.weight = 0
    SmartLogging.prepare(item, context: context)
    try verify(second.weight == 0, "check 63")
    let prior = WatchWorkoutBridge.snapshot(session: active, templates: [], latest: nil)
    guard let original = prior.step else { throw CocoaError(.fileReadUnknown) }
    let emptyLoad = WatchAction.log(session: active.id, original: original, weight: 0, reps: 8, unit: prior.unit)
    let rejected = try WatchWorkoutBridge.apply(emptyLoad, in: context, now: now, notify: false)
    try verify(original.requiredLoad == true && rejected == nil && !second.isLogged, "Bench Press requires load")
    let action = WatchAction.log(session: active.id, original: original, weight: 75, reps: 8, unit: prior.unit)
    let event = WatchRequest(id: UUID(), created: now.addingTimeInterval(2), action: action)
    let end = now.addingTimeInterval(10)
    let saved = try WatchWorkoutBridge.apply(action, in: context, now: end, notify: false, request: event)
    try verify(saved?.lastWatchEvent == event.id && third.reps == 8 && third.weight == second.weight && second.weight > 0, "check 70")
    let duplicate = try WatchWorkoutBridge.apply(action, in: context, now: end, notify: false)
    try verify(duplicate == nil, "check 72")
    let logged = WatchWorkoutBridge.describe(second, unit: UserSettings.shared.weightUnit)
    let undo = WatchAction.undo(session: active.id, original: logged, unit: prior.unit)
    _ = try WatchWorkoutBridge.apply(undo, in: context, now: end, notify: false)
    try verify(!second.isLogged, "check 75")
    let stale = try WatchWorkoutBridge.apply(action, in: context, now: end, notify: false)
    try verify(stale == nil, "check 77")
    _ = try WatchWorkoutBridge.apply(.pause(session: active.id, running: now), in: context, now: end, notify: false)
    try verify(active.isPaused, "check 79")
    _ = try WatchWorkoutBridge.apply(.resume(session: active.id, elapsed: active.duration), in: context, now: end, notify: false)
    try verify(!active.isPaused, "check 81")
    try verify(SessionStats(session: active).setCount == 1, "Only one working set remains after undo")
    let finish = WatchAction.finish(session: active.id, running: end, count: 1)
    _ = try WatchWorkoutBridge.apply(finish, in: context, now: end, notify: false)
    try verify(active.isFinished && HealthOptions.category(active) == .strength, "check 84")
    let replay = try WatchWorkoutBridge.apply(finish, in: context, now: end, notify: false)
    try verify(replay == nil, "check 86")
    try verify(HealthOptions.overlaps(active, start: now, end: end), "check 87")
    try verify(!HealthOptions.overlaps(active, start: end, end: end.addingTimeInterval(1)), "check 88")
    let attendance = try context.fetchCount(FetchDescriptor<AttendanceRecord>())
    try verify(attendance == 1, "check 90")
    let start = now.addingTimeInterval(-3600)
    let mirror = HealthOptions.Activity(uuid: UUID(), title: "Walk", source: "watch", startDate: start,
        endDate: start.addingTimeInterval(600), duration: 600, distance: 800)
    try HealthOptions.attach(mirror, to: nil, in: context)
    let repeated = try? HealthOptions.attach(mirror, to: nil, in: context)
    try verify(repeated == nil, "repeated Health import")
    let other = HealthOptions.Activity(uuid: UUID(), title: "Walk", source: "thirdParty", startDate: start,
        endDate: start.addingTimeInterval(590), duration: 590)
    try verify((try? HealthOptions.attach(other, to: nil, in: context)) == nil, "overlapping source")
    let rows = try context.fetch(FetchDescriptor<WorkoutSession>())
    let imported = rows.first { $0.id == mirror.uuid }
    try verify(rows.count == 2 && imported?.sessionExercises.isEmpty == true && imported?.measuredMeters == 800 && imported?.measuredKcal == nil, "no invented samples")
    let local = WorkoutSession(date: start.addingTimeInterval(-3600), duration: 300, isFinished: true, completedAt: start.addingTimeInterval(-3300))
    context.insert(local)
    try context.save()
    let external = HealthOptions.Activity(uuid: UUID(), title: "Strength", source: "watch",
        startDate: local.date, endDate: local.date.addingTimeInterval(300), duration: 300, energy: 34)
    try verify((try? HealthOptions.attach(external, to: nil, in: context)) == nil, "require link")
    try HealthOptions.attach(external, to: local, in: context)
    let count = try context.fetchCount(FetchDescriptor<WorkoutSession>())
    try verify(local.healthWorkoutID == external.uuid && local.activeKcal == 34 && count == 3, "link preserves count")
    print("PASS Health import, overlap, linking, deduplication and optional measurements")
    print("PASS mapping, indoor/outdoor, smart fields, zero load, delayed event, undo, pause/resume, finish replay, overlap and attendance")
}
do { try checkHealthLogging() } catch { print("FAIL", error) }
