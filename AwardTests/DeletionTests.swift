import Foundation
import SwiftData
import Testing
@testable import Library

@MainActor
@Test func deletionSurvivesRestart() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    func openStore() throws -> ModelContainer {
        let schema = Schema([
            Exercise.self, ExerciseMedia.self, SessionExercise.self, SetEntry.self,
            WorkoutSession.self, WorkoutPlan.self, PlanWeek.self, PlanDay.self, PlanExerciseEntry.self,
            WorkoutTemplate.self, TemplateItem.self, LibrarySeed.self, PersonalRecord.self, WorkoutStats.self
        ])
        let config = ModelConfiguration(schema: schema, url: folder.appendingPathComponent("library.store"), cloudKitDatabase: .none)
        return try ModelContainer(for: schema, configurations: [config])
    }

    do {
        let store = try openStore()
        let context = store.mainContext
        try SeedData.insertIfNeeded(into: context)
        try SeedData.seedPlansIfNeeded(in: context)
        let plans = try context.fetch(FetchDescriptor<WorkoutPlan>())
        let plan = try #require(plans.first { $0.title == DefaultPlansBuilder.phaseThreeTitle })
        plan.isActive = true
        let day = try #require(plan.weeks.flatMap(\.days).first)
        let template = try #require(context.fetch(FetchDescriptor<WorkoutTemplate>()).first { $0.title == "Push Day" })
        let exercise = try #require(template.items.first?.exercise)
        let history = WorkoutSession(isFinished: true)
        history.template = template
        let movement = SessionExercise()
        movement.exercise = exercise
        history.sessionExercises = [movement]
        context.insert(history)
        let active = WorkoutSession()
        active.sourcePlanId = plan.id
        active.sourcePlanDayId = day.id
        context.insert(active)
        let name = day.label
        try LibraryDeletion.template(template).perform(in: context)
        try LibraryDeletion.plan(plan).perform(in: context)
        #expect(active.displayName(planDays: []) == name)
        #expect(history.template == nil)
        #expect(history.displayName(planDays: []) == "Push Day")
        #expect(try context.fetchCount(FetchDescriptor<WorkoutPlan>()) == plans.count - 1)
    }

    let reopened = try openStore()
    let context = reopened.mainContext
    try SeedData.insertIfNeeded(into: context)
    try SeedData.seedPlansIfNeeded(in: context)
    let templates = try context.fetch(FetchDescriptor<WorkoutTemplate>())
    #expect(!templates.contains { $0.title == "Push Day" })
    #expect(templates.contains { $0.title == "Pull Day" })
    let plans = try context.fetch(FetchDescriptor<WorkoutPlan>())
    #expect(!plans.contains { $0.title == DefaultPlansBuilder.phaseThreeTitle })
    let sessions = try context.fetch(FetchDescriptor<WorkoutSession>())
    #expect(sessions.count == 2)
    #expect(sessions.first { $0.isFinished }?.sessionExercises.first?.exercise != nil)
    #expect(sessions.first { !$0.isFinished }?.sourcePlanDayId != nil)
}

@MainActor
@Test func customDeletionOnlyRemovesOwnedRecords() throws {
    let schema = Schema([WorkoutSession.self, WorkoutPlan.self, WorkoutTemplate.self])
    let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let store = try ModelContainer(for: schema, configurations: [config])
    let context = store.mainContext
    let plan = WorkoutPlan(title: "Custom", description: "", goal: .strength, expertise: .beginner, duration: .threeWeeks)
    let week = PlanWeek(weekNumber: 1, focus: "Strength")
    week.days = [PlanDay(weekday: 2, label: "Monday")]
    plan.weeks = [week]
    context.insert(plan)
    let first = WorkoutTemplate(title: "Same name")
    first.items = [TemplateItem()]
    context.insert(first)
    let second = WorkoutTemplate(title: first.title)
    context.insert(second)
    let active = WorkoutSession()
    active.template = first
    context.insert(active)
    let completed = WorkoutSession(isFinished: true)
    completed.template = second
    context.insert(completed)
    try context.save()
    try LibraryDeletion.template(first).perform(in: context)
    try LibraryDeletion.plan(plan).perform(in: context)
    let check = ModelContext(store)
    #expect(try check.fetchCount(FetchDescriptor<PlanWeek>()) == 0)
    #expect(try check.fetchCount(FetchDescriptor<PlanDay>()) == 0)
    #expect(try check.fetchCount(FetchDescriptor<TemplateItem>()) == 0)
    #expect(try check.fetchCount(FetchDescriptor<WorkoutTemplate>()) == 1)
    #expect(try WorkoutSession.unfinished(in: check)?.savedWorkoutName == "Same name")
    #expect(completed.template === second)
}

@MainActor
@Test func cancelDeleteAndRecreateLibraryItems() throws {
    let schema = Schema([WorkoutSession.self, WorkoutPlan.self, WorkoutTemplate.self])
    let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let store = try ModelContainer(for: schema, configurations: [config])
    let context = store.mainContext

    func createPair() throws -> (WorkoutPlan, WorkoutTemplate) {
        let plan = WorkoutPlan(title: "Strength", description: "", goal: .strength,
                               expertise: .beginner, duration: .threeWeeks)
        let template = WorkoutTemplate(title: "Strength")
        try LibraryWrite.save(in: context) {
            context.insert(plan)
            context.insert(template)
        }
        return (plan, template)
    }

    let (plan, template) = try createPair()
    let originalID = plan.id
    for request in [LibraryDeletion.plan(plan), .template(template)] {
        request.cancel()
        try request.perform(in: context)
    }
    #expect(!context.hasChanges)
    let check = ModelContext(store)
    #expect(try check.fetchCount(FetchDescriptor<WorkoutPlan>()) == 1)
    #expect(try check.fetchCount(FetchDescriptor<WorkoutTemplate>()) == 1)

    let (second, other) = try createPair()
    let stale = LibraryDeletion.plan(plan)
    let requests = [LibraryDeletion.plan(plan), .template(template)]
    for request in requests { try request.perform(in: context) }
    let (replacement, _) = try createPair()
    for request in requests + [stale] { try request.perform(in: context) }
    let fresh = ModelContext(store)
    let ids = try fresh.fetch(FetchDescriptor<WorkoutPlan>()).map(\.id)
    #expect(ids.count == 2)
    #expect(!ids.contains(originalID))
    #expect(ids.contains(second.id))
    #expect(ids.contains(replacement.id))
    #expect(try fresh.fetchCount(FetchDescriptor<WorkoutTemplate>()) == 2)
    #expect(other.modelContext != nil)
}

@MainActor
@Test func failedLibraryWriteRollsBack() throws {
    enum Failure: Error { case interrupted }
    let schema = Schema([WorkoutTemplate.self])
    let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let store = try ModelContainer(for: schema, configurations: [config])
    let context = store.mainContext
    let original = WorkoutTemplate(title: "Original")
    context.insert(original)
    do {
        try LibraryWrite.save(in: context) {
            context.delete(original)
            context.insert(WorkoutTemplate(title: "Partial"))
            throw Failure.interrupted
        }
        Issue.record("Expected the write to fail")
    } catch Failure.interrupted {}
    #expect(!context.hasChanges)
    #expect(try context.fetch(FetchDescriptor<WorkoutTemplate>()).map(\.title) == ["Original"])
    #expect(try ModelContext(store).fetch(FetchDescriptor<WorkoutTemplate>()).map(\.title) == ["Original"])
}
