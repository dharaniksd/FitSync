// RunCodeSnippet in FitSyncWatchApp.swift. No WCSession connection required.
import Foundation
enum ReceiverFailure: Error { case failed(String) }
func verify(_ ok: Bool, _ label: String) throws {
    guard ok else { throw ReceiverFailure.failed(label) }
    print("PASS", label)
}
let receiver = TrainingReceiver()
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
