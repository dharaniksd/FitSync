import Foundation
import SwiftData
import Testing
@testable import Library

@MainActor @Test func historyScalingAndInvalidation() throws {
    let exercises = (0..<3).map { Exercise(name: "Fixture \($0)") }
    let clock = ContinuousClock()
    for size in [100, 1000, 5000] {
        let sessions = (0..<size).map { day in
            let session = WorkoutSession(duration: 600, isFinished: true)
            session.date = Date(timeIntervalSinceReferenceDate: Double(day * 86400))
            session.sessionExercises = exercises.map { exercise in
                let item = SessionExercise()
                item.exercise = exercise
                item.sets = (0..<2).map { _ in
                    let entry = SetEntry(reps: 8, weight: 30)
                    entry.isLogged = true
                    entry.sessionExercise = item
                    return entry
                }
                return item
            }
            return session
        }
        for _ in 1...3 {
            let start = clock.now
            let rows = MovementResult.history(sessions)
            print("M7 history", size, start.duration(to: clock.now))
            #expect(rows.count == size * 3)
            #expect(rows.allSatisfy { $0.volume == 480 })
        }
        let entry = try #require(sessions.last?.sessionExercises.first?.sets.first)
        entry.weight = 40
        let recent = Array(sessions.suffix(30))
        #expect(MovementResult.history(recent).contains { $0.volume == 560 })
        #expect(MovementResult.history(Array(recent.dropLast())).count == 87)
    }
}

@Test func backupVersionAndDuplicates() throws {
    let row = ExportedWorkoutSession(id: UUID(), name: "Synthetic", date: .now,
                                     durationSeconds: 90, notes: "", isFinished: true, exercises: [])
    var file = ExportedData(exportDate: .now, appVersion: "1", weightUnit: "kg", totalWorkouts: 1, workouts: [row])
    try file.validateHeader()
    file.schemaVersion = 2
    #expect(throws: CocoaError.self) { try file.validateHeader() }
    let duplicate = ExportedData(schemaVersion: 1, exportDate: .now, appVersion: "1", weightUnit: "kg",
                                 totalWorkouts: 2, workouts: [row, row])
    #expect(throws: CocoaError.self) { try duplicate.validateHeader() }
}

@Test func temporaryErasureIsScoped() throws {
    let manager = FileManager.default
    let folder = manager.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try manager.createDirectory(at: folder, withIntermediateDirectories: false)
    defer { try? manager.removeItem(at: folder) }
    let stem = "FitSync_Export_2026-12-28_123456"
    for name in [stem + ".json", stem + ".csv", stem + ".pdf", "keep.json"] {
        try Data().write(to: folder.appendingPathComponent(name))
    }
    try WorkoutDataExporter.clearTemporaryExports(in: folder)
    try WorkoutDataExporter.clearTemporaryExports(in: folder)
    #expect(try manager.contentsOfDirectory(atPath: folder.path).sorted() == [stem + ".pdf", "keep.json"])
}

@Test func diagnosticHistoryOnlyContainsCodes() async {
    let logger = AppLogger()
    await logger.log(.imageUnavailable, level: .warning)
    await logger.log(.exerciseAdded)
    let messages = await logger.getLogHistory().map(\.message)
    #expect(messages == ["imageUnavailable", "exerciseAdded"])
    await logger.clearHistory()
    #expect(await logger.getLogHistory().isEmpty)
}

@MainActor @Test func trackingChangesBetweenHistoryReads() throws {
    let exercise = Exercise(name: "Synthetic", isUserCreated: true)
    let session = WorkoutSession(isFinished: true)
    let movement = SessionExercise()
    movement.exercise = exercise
    let set = SetEntry(reps: 8, weight: 30)
    set.isLogged = true
    movement.sets = [set]
    session.sessionExercises = [movement]
    #expect(MovementResult.history([session]).first?.volume == 240)
    exercise.exerciseType = .cardio
    #expect(MovementResult.history([session]).isEmpty)
    set.durationSeconds = 60
    let updated = try #require(MovementResult.history([session]).first)
    #expect(updated.volume == 0 && updated.seconds == 60)
}
