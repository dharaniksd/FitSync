import Foundation
import SwiftData
import Testing
@testable import Library

private func awardContainer() throws -> ModelContainer {
    let schema = Schema([WorkoutSession.self, WorkoutPlan.self, WorkoutGoal.self, AwardArchive.self, Exercise.self])
    return try ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
}

private func refresh(_ actor: AwardRepository, _ container: ModelContainer) async throws -> AwardSnapshot {
    try await actor.update(container, target: nil, firstDay: 2, favorite: nil, weights: [])
}

@MainActor @Test func concurrentAwardReplayAndRestart() async throws {
    let container = try awardContainer()
    let context = container.mainContext
    let repository = AwardRepository()
    _ = try await refresh(repository, container)
    let end = Date.now.addingTimeInterval(-5)
    let id = UUID()
    for _ in 0..<2 {
        context.insert(WorkoutSession(id: id, date: end.addingTimeInterval(-900), duration: 900,
                                      isFinished: true, completedAt: end))
    }
    try context.save()
    async let first = refresh(repository, container)
    async let second = refresh(repository, container)
    let results = try await [first, second]
    #expect(results.flatMap(\.newIDs).filter { $0 == "workout_0001" }.count == 1)
    #expect(results[0].ledger == results[1].ledger)
    let reload = try await refresh(AwardRepository(), container)
    #expect(reload.newIDs.isEmpty)
    #expect(reload.ledger.values["workout_0001"] == 1)
    #expect(reload.ledger.xp == results[0].ledger.xp)
    #expect(try context.fetchCount(FetchDescriptor<WorkoutSession>()) == 2)
    #expect(try context.fetchCount(FetchDescriptor<AwardArchive>()) == 1)
    for session in try context.fetch(FetchDescriptor<WorkoutSession>()) { context.delete(session) }
    try context.save()
    let deleted = try await refresh(repository, container)
    #expect(deleted.ledger.values["workout_0001"] == 0)
    #expect(deleted.ledger.grants == reload.ledger.grants)
}

@MainActor @Test func excludeDraftInvalidAndFutureAwards() async throws {
    let container = try awardContainer()
    let context = container.mainContext
    let now = Date.now
    context.insert(WorkoutSession(date: now, duration: 100, isFinished: false))
    context.insert(WorkoutSession(date: now, duration: 0, isFinished: true))
    context.insert(WorkoutSession(date: now, duration: 600, isFinished: true, completedAt: now.addingTimeInterval(600)))
    let session = WorkoutSession(date: now.addingTimeInterval(-60), duration: 60, isFinished: true, completedAt: now)
    let movement = SessionExercise()
    movement.exercise = Exercise(name: "Bench Press", equipment: "Barbell")
    let row = SetEntry(reps: 8, weight: 0)
    row.isLogged = true
    movement.sets = [row]
    session.sessionExercises = [movement]
    context.insert(session)
    try context.save()
    let repository = AwardRepository()
    let invalid = try await refresh(repository, container)
    #expect(invalid.ledger.grants.isEmpty)
    row.weight = 40
    try context.save()
    let edited = try await refresh(repository, container)
    #expect(edited.ledger.values["workout_0001"] == 1)
    #expect(edited.ledger.grants["workout_0001"]?.event == session.id)
}

@MainActor @Test func unreadableArchiveRemainsUntouched() async throws {
    let container = try awardContainer()
    let context = container.mainContext
    let original = Data("interrupted".utf8)
    context.insert(AwardArchive(account: "local", payload: original))
    try context.save()
    do {
        _ = try await refresh(AwardRepository(), container)
        Issue.record("Unreadable archive must fail closed")
    } catch is DecodingError {}
    let archives = try ModelContext(container).fetch(FetchDescriptor<AwardArchive>())
    #expect(archives.map(\.payload) == [original])
}

@MainActor @Test func linkedHealthImportCountsOnceWithoutHealthAccess() async throws {
    let container = try awardContainer()
    let context = container.mainContext
    let end = Date.now.addingTimeInterval(-86400)
    let healthID = UUID()
    for _ in 0..<2 {
        let row = WorkoutSession(date: end.addingTimeInterval(-600), duration: 600, isFinished: true, completedAt: end)
        row.healthWorkoutID = healthID
        row.healthCategory = "Outdoor run"
        row.measuredMeters = 1000
        context.insert(row)
    }
    try context.save()
    let result = try await refresh(AwardRepository(), container)
    #expect(result.historical)
    #expect(result.ledger.values["workout_0001"] == 1)
    #expect(result.ledger.grants["cardio_distance_001000m"]?.qualificationDate == end)
    #expect(try context.fetchCount(FetchDescriptor<WorkoutSession>()) == 2)
}
