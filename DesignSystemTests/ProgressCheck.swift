// RunCodeSnippet in ProgressChartsView.swift. No writes to the app store.
import Foundation
import SwiftData
enum ProgressFailure: Error { case failed(String) }
func check(_ ok: Bool, _ label: String) throws {
    guard ok else { throw ProgressFailure.failed(label) }
    print("PASS", label)
}
var cal = Calendar(identifier: .gregorian)
guard let zone = TimeZone(identifier: "America/Halifax") else { throw ProgressFailure.failed("zone") }
cal.timeZone = zone
cal.firstWeekday = 2
func date(_ y: Int, _ m: Int, _ d: Int) throws -> Date {
    guard let value = cal.date(from: DateComponents(year: y, month: m, day: d)) else { throw ProgressFailure.failed("date") }
    return value
}
let now = try date(2026, 3, 10)
let start = try date(2026, 3, 4)
let range = ProgressPeriod(days: 7, now: now, calendar: cal)
try check(range.start == start && now.timeIntervalSince(start) == 143 * 3600, "Local midnight across spring DST")
try check(range.contains(start) && range.contains(now) && !range.contains(start.addingTimeInterval(-1)) && !range.contains(now.addingTimeInterval(1)), "Inclusive boundaries")
let store = try ModelContainer(for: WorkoutSession.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
let context = store.mainContext
let first = WorkoutSession(date: start, duration: 600, isFinished: true)
context.insert(first)
let move = Exercise(name: "Press", primaryMuscle: "Chest")
let entry = SessionExercise()
entry.exercise = move
entry.sets = [SetEntry(reps: 6, weight: 22.5), SetEntry(reps: 3, weight: 10, setType: .warmup)]
first.sessionExercises = [entry]
for item in [WorkoutSession(date: start.addingTimeInterval(900), duration: 120, isFinished: true),
             WorkoutSession(date: now, duration: 60, isFinished: true), WorkoutSession(date: now),
             WorkoutSession(date: now.addingTimeInterval(1), isFinished: true)] { context.insert(item) }
try context.save()
let reader = ModelContext(store)
let saved = try reader.fetch(FetchDescriptor<WorkoutSession>())
let rows = range.finished(saved)
try check(rows.count == 3, "Exclude unfinished and future sessions")
let totals = TrainingTotals(rows, unit: .kg)
try check(totals.minutes == 13 && totals.volume == 165, "Duration and existing volume including warmups")
try check(abs(TrainingTotals(rows, unit: .lb).volume - 363.7623) < 0.0001, "Pounds converted once")
try check(ProgressPeriod.frequency(rows, by: .day, calendar: cal).map(\.count) == [2,1], "Two sessions on one day")
let years = try [date(2025,12,31), date(2026,1,1), date(2027,1,1)].map { WorkoutSession(date: $0, isFinished: true) }
try check(ProgressPeriod.frequency(years, by: .weekOfYear, calendar: cal).map(\.count) == [2,1], "Cross-year week and distinct years")
let key = "\(first.id)/\(move.id)/load"
try check(ProgressRecord.earned(rows + rows, keys: [key]).count == 1, "Record keys deduplicated")
try check(ProgressRecord.earned(rows, keys: []).isEmpty, "No inferred records")
try check(ProgressPeriod.frequency([], by: .day).isEmpty, "Empty history")
