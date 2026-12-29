// RunCodeSnippet in WatchConnectivityManager.swift. No WCSession, HealthKit or notification side effects.
import SwiftData
import Foundation
enum BridgeFailure: Error { case failed(String) }
func verify(_ ok: Bool, _ label: String) throws {
    guard ok else { throw BridgeFailure.failed(label) }
    print("PASS", label)
}
let folder = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: folder) }
@MainActor func openStore() throws -> ModelContainer {
    let schema = Schema([WorkoutSession.self, WorkoutTemplate.self, AttendanceRecord.self, WorkoutGoal.self, WorkoutPlan.self, AwardArchive.self])
    return try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema,
        url: folder.appendingPathComponent("watch.store"), cloudKitDatabase: .none)])
}
// Keep the simulated finish and delayed delivery in the past for award eligibility.
let now = Date.now.addingTimeInterval(-10800)
let id = UUID()
let start: WatchAction
let command: WatchAction
do {
    let store = try openStore()
    let context = store.mainContext
    let template = WorkoutTemplate(title: "Routine")
    context.insert(template)
    for number in 0..<2 {
        let part = TemplateItem(order: number, defaultSets: 2, defaultReps: 10)
        part.exercise = Exercise(name: "Lift \(number)", primaryMuscle: "Chest")
        part.template = template
        context.insert(part)
    }
    try context.save()
    let idle = WatchWorkoutBridge.snapshot(session: nil, templates: [template], latest: nil)
    try verify(idle.choices.first?.id == template.id, "Template selection")
    start = .start(template: template.id, workout: id)
    guard let session = try WatchWorkoutBridge.apply(start, in: context, now: now, notify: false) else { throw BridgeFailure.failed("start") }
    try verify(session.runningSince == now && session.sortedExercises.count == 2, "Template and timer")
    try verify(try WatchWorkoutBridge.apply(start, in: context, notify: false) == nil, "Duplicate start rejected")
    let view = WatchWorkoutBridge.snapshot(session: session, templates: [], latest: nil)
    guard let step = view.step else { throw BridgeFailure.failed("no step") }
    let unit = UserSettings.shared.weightUnit
    let load = WeightUnit.kg.convert(20, to: unit)
    command = .log(session: id, original: step, weight: load, reps: 8, unit: unit.rawValue)
    try verify(try JSONDecoder().decode(WatchAction.self, from: JSONEncoder().encode(command)) == command, "Command round trip")
    let invalid = WatchAction.log(session: id, original: step, weight: -1, reps: 0, unit: unit.rawValue)
    try verify(try WatchWorkoutBridge.apply(invalid, in: context, notify: false) == nil, "Invalid values rejected")
    let first = session.sortedExercises[0].sortedSets[0]
    first.reps = 11
    try verify(try WatchWorkoutBridge.apply(command, in: context, notify: false) == nil, "Newer phone edit protected")
    first.reps = step.reps
    try verify(try WatchWorkoutBridge.apply(command, in: context, now: now, notify: false) != nil, "Set saved")
    try verify(first.isLogged && abs(first.weight - 20) < 0.00001 && first.reps == 8, "Canonical kg and reps")
    try verify(try WatchWorkoutBridge.apply(command, in: context, notify: false) == nil, "Duplicate set rejected")
    guard let end = session.restDeadline else { throw BridgeFailure.failed("no rest") }
    let skip = WatchAction.skipRest(session: id, deadline: end)
    try verify(try WatchWorkoutBridge.apply(skip, in: context, now: now, notify: false) != nil, "Rest skip")
    try verify(try WatchWorkoutBridge.apply(skip, in: context, now: now, notify: false) == nil, "Stale rest rejected")
    guard let second = WatchWorkoutBridge.snapshot(session: session, templates: [], latest: nil).step,
          let exercise = view.exerciseID else { throw BridgeFailure.failed("second set") }
    let next = WatchAction.next(session: id, exercise: exercise)
    try verify(try WatchWorkoutBridge.apply(next, in: context, notify: false) == nil, "No accidental skipping")
    let log = WatchAction.log(session: id, original: second, weight: load, reps: 6, unit: unit.rawValue)
    WorkoutLog.pause(session, at: now)
    try verify(try WatchWorkoutBridge.apply(log, in: context, notify: false) == nil, "Paused workout protected")
    WorkoutLog.resume(session, at: now)
    _ = try WatchWorkoutBridge.apply(log, in: context, now: now, notify: false)
    _ = try WatchWorkoutBridge.apply(next, in: context, notify: false)
    try verify(session.currentExerciseID != exercise && session.restDeadline == nil, "Advance without leftover rest")
}
do {
    let store = try openStore()
    let context = store.mainContext
    guard let session = try WorkoutSession.unfinished(in: context) else { throw BridgeFailure.failed("reopen") }
    try verify(session.id == id && SessionStats(session: session).setCount == 2, "Reconnection preserves logged sets")
    try verify(try WatchWorkoutBridge.apply(command, in: context, notify: false) == nil, "No replay after reopen")
    let end = now.addingTimeInterval(600)
    guard let running = session.runningSince else { throw BridgeFailure.failed("running after reconnect") }
    let finish = WatchAction.finish(session: id, running: running, count: 2)
    let offline = WatchRequest(id: UUID(), created: end, action: finish)
    let delayed = try JSONDecoder().decode(WatchRequest.self, from: JSONEncoder().encode(offline))
    try verify(try WatchWorkoutBridge.apply(finish, in: context, now: end.addingTimeInterval(7200),
                                            notify: false, request: delayed) != nil, "Delayed finish accepted")
    try verify(session.completedAt == end && session.lastWatchEvent == offline.id, "Offline completion date and event preserved")
    try verify(try WatchWorkoutBridge.apply(finish, in: context, now: end, notify: false) == nil, "Duplicate finish ignored")
    try WorkoutLog.finish(session, at: end, in: context)
    try WorkoutLog.finish(session, at: end, in: context)
    let awards = AwardRepository()
    let earned = try await awards.update(store, target: nil, firstDay: 2, favorite: nil, weights: [])
    let replay = try await AwardRepository().update(store, target: nil, firstDay: 2, favorite: nil, weights: [])
    try verify(earned.ledger.grants["workout_0001"] != nil && earned.ledger == replay.ledger && replay.newIDs.isEmpty, "Watch grants survive repository restart without replay")
    let recap = WatchWorkoutBridge.snapshot(session: nil, templates: [], latest: session).recap
    try verify(recap?.sets == 2 && recap?.reps == 14 && recap?.duration == 600, "Logged-only recap")
    try verify(try context.fetchCount(FetchDescriptor<AttendanceRecord>()) == 1, "Single attendance")
    try verify(try WatchWorkoutBridge.apply(start, in: context, notify: false) == nil, "Completed start replay rejected")
}

do {
    let store = try openStore()
    let context = store.mainContext
    let template = try context.fetch(FetchDescriptor<WorkoutTemplate>()).first
    guard let template else { throw BridgeFailure.failed("missing template") }
    let idle = WatchWorkoutBridge.snapshot(session: nil, templates: [template], latest: nil)
    let identifier = UUID()
    var state = TrainingSnapshot(weekStart: now, weekEnd: now.addingTimeInterval(604800), days: 0, goal: 4,
                                 minutes: 0, workouts: 0, companion: idle)
    var queue: [WatchRequest] = []
    func enqueue(_ action: WatchAction, _ seconds: Double) throws {
        var request = WatchRequest(id: UUID(), created: now.addingTimeInterval(seconds), action: action, projected: true)
        if case .start = action { request.initial = idle.choices.first?.plan?.map { $0.instantiate() } }
        try verify(state.project(request), "Watch projection at \(seconds)")
        queue.append(request)
    }
    try enqueue(.start(template: template.id, workout: identifier), 0)
    guard let first = state.companion?.step else { throw BridgeFailure.failed("offline first") }
    try enqueue(.log(session: identifier, original: first, weight: 25, reps: 7, unit: idle.unit), 5)
    guard let deadline = state.active?.restEnd else { throw BridgeFailure.failed("offline rest") }
    try enqueue(.adjust(session: identifier, deadline: deadline, seconds: 15), 6)
    try enqueue(.pause(session: identifier, running: now), 10)
    try enqueue(.resume(session: identifier, elapsed: 10), 70)
    guard let second = state.companion?.step else { throw BridgeFailure.failed("offline second") }
    try verify(second.weight == 25 && second.reps == 7, "Watch carries previous values")
    try enqueue(.log(session: identifier, original: second, weight: 27, reps: 6, unit: idle.unit), 150)
    try verify(state.companion?.position == 2, "Automatic exercise change")
    try enqueue(.finish(session: identifier, running: now.addingTimeInterval(70), count: 2), 180)
    for request in try JSONDecoder().decode([WatchRequest].self, from: JSONEncoder().encode(queue)) {
        guard let saved = try WatchWorkoutBridge.apply(request.action, in: context, now: now.addingTimeInterval(7200),
                                                       notify: false, request: request) else {
            throw BridgeFailure.failed("replay \(request.action)")
        }
        try verify(saved.lastWatchEvent == request.id, "Durable acknowledgement")
        if saved.isFinished {
            try verify(saved.duration == 120 && SessionStats(session: saved).setCount == 2, "Offline duration and sets")
        }
    }
}

do {
    let store = try openStore()
    let context = store.mainContext
    let template = WorkoutTemplate(title: "Measured row")
    context.insert(template)
    let part = TemplateItem(defaultSets: 1, defaultReps: 0)
    part.targetSeconds = 90
    part.exercise = Exercise(name: "Rowing Machine", exerciseType: .cardio)
    part.template = template
    context.insert(part)
    try context.save()
    let identifier = UUID()
    guard let session = try WatchWorkoutBridge.apply(.start(template: template.id, workout: identifier),
        in: context, now: now, notify: false),
        let step = WatchWorkoutBridge.snapshot(session: session, templates: [], latest: nil).step else {
        throw BridgeFailure.failed("timed session")
    }
    try verify(step.seconds == 90 && step.reps == 0, "Timed template without fabricated reps")
    let measured = WatchAction.measured(session: identifier, original: step, seconds: 92, level: 4, meters: 250)
    let decoded = try JSONDecoder().decode(WatchAction.self, from: JSONEncoder().encode(measured))
    _ = try WatchWorkoutBridge.apply(decoded, in: context, now: now, notify: false)
    let row = session.sortedExercises.first?.sortedSets.first
    try verify(row?.durationSeconds == 92 && row?.distanceMeters == 250 && row?.reps == 0, "Measured set round trip")
    try verify(try WatchWorkoutBridge.apply(decoded, in: context, notify: false) == nil, "Measured replay rejected")
}
