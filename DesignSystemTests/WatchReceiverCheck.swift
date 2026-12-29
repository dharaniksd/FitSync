// RunCodeSnippet in FitSyncWatchApp.swift. No WCSession connection required.
import Foundation
enum ReceiverFailure: Error { case failed(String) }
func verify(_ ok: Bool, _ label: String) throws {
    guard ok else { throw ReceiverFailure.failed(label) }
    print("PASS", label)
}
let file = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
defer { try? FileManager.default.removeItem(at: file) }
let receiver = TrainingReceiver(outbox: file)
let now = Date.now
let workout = WorkoutStatus(id: UUID(), start: now, exercises: 2, sets: 1, volume: 50, unit: "kg",
                            restEnd: now.addingTimeInterval(60), restStart: now)
var snapshot = TrainingSnapshot(weekStart: now, weekEnd: now.addingTimeInterval(604800), days: 2, goal: 4,
                                minutes: 30, workouts: 2, active: workout, sentAt: now)
let old = try JSONEncoder().encode(snapshot)
receiver.accept(old, cached: true)
try verify(receiver.snapshot == snapshot && receiver.receivedAt == nil, "Legacy cached snapshot while disconnected")
try verify(snapshot.current(at: now.addingTimeInterval(15)).active?.restEnd == workout.restEnd, "Rest deadline independent of connectivity")
try verify(snapshot.current(at: now.addingTimeInterval(28800)).active == nil, "Eight-hour expiry")
try verify(snapshot.current(at: snapshot.weekEnd).days == 0, "Weekly rollover")
receiver.accept(Data([0]))
try verify(receiver.syncFailed && receiver.snapshot == snapshot, "Malformed input keeps cache")
snapshot.active = nil
snapshot.sentAt = now.addingTimeInterval(120)
snapshot.companion = WatchWorkout(recap: .init(date: now, duration: 90, sets: 1, reps: 5, volume: 50))
let new = try JSONEncoder().encode(snapshot)
receiver.accept(new)
try verify(receiver.snapshot == snapshot && !receiver.syncFailed && receiver.receivedAt != nil, "Reconnection accepts completion")
receiver.accept(old)
receiver.accept(new)
try verify(receiver.snapshot == snapshot && receiver.snapshot?.active == nil, "Out-of-order and duplicate delivery")

let template = UUID()
let target = WatchWorkout.Target(exercise: UUID(), name: "Press", count: 3, reps: 10, seconds: nil, rest: 90)
snapshot.companion = WatchWorkout(choices: [.init(id: template, title: "Push", plan: [target])], haptics: false)
snapshot.sentAt = now.addingTimeInterval(121)
receiver.accept(try JSONEncoder().encode(snapshot))
let id = UUID()
receiver.send(.start(template: template, workout: id))
guard let first = receiver.snapshot?.companion?.step else { throw ReceiverFailure.failed("start") }
receiver.edit(first, weight: 42, reps: 7)
let restored = TrainingReceiver(outbox: file)
try verify(restored.edit?.weight == 42 && restored.edit?.reps == 7, "Crown draft restored")
let log = WatchAction.log(session: id, original: first, weight: 42, reps: 7, unit: "kg")
restored.send(log)
restored.send(log)
guard let deadline = restored.snapshot?.active?.restEnd else { throw ReceiverFailure.failed("deadline") }
restored.send(.adjust(session: id, deadline: deadline, seconds: 15))
let recovered = TrainingReceiver(outbox: file)
try verify(recovered.count == 3 && recovered.queued.map(\.id) == restored.queued.map(\.id), "FIFO persisted once per action")
try verify(recovered.snapshot?.active?.restEnd == deadline.addingTimeInterval(15), "Adjusted deadline recovered")
try verify(recovered.snapshot?.companion?.step?.reps == 7 && recovered.snapshot?.active?.sets == 1, "Next set and progress recovered")
snapshot.sentAt = now.addingTimeInterval(125)
recovered.accept(try JSONEncoder().encode(snapshot))
try verify(recovered.snapshot?.active?.id == id && recovered.count == 3, "Stale phone state cannot replace pending work")
