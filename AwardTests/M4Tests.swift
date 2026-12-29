import Foundation
import SwiftData
import Testing
@testable import Library

@MainActor @Test func combinedExerciseFilters() throws {
    let library = try #require(BundledLibrary.shared)
    let move = try #require(library.exercises.first { !$0.secondary.isEmpty })
    let exercise = Exercise(id: move.id, name: move.name, primaryMuscle: move.muscle, equipment: move.gear.joined(separator: " + "))
    let custom = Exercise(name: "Studio press", isUserCreated: true)
    let rows = [exercise, custom]
    var filter = ExerciseFilter(query: move.name.uppercased(), muscle: move.muscle, equipment: exercise.equipment,
                                secondary: move.secondary.first, category: exercise.tracking.category, level: move.level)
    #expect(rows.filter(filter.matches).map(\.id) == [move.id])
    filter.secondary = "Unknown"
    #expect(rows.filter(filter.matches).isEmpty)
    #expect(ExerciseFilter(query: "studio", custom: true).matches(custom))
    #expect(!ExerciseFilter(equipment: "Missing").matches(exercise))
}

@MainActor @Test func favoritesAndUsageOrder() {
    let first = Exercise(name: "Pull-Up")
    let second = Exercise(name: "Assisted Pull-Up")
    let retired = Exercise(name: "Pull Ups")
    retired.redirectID = first.id
    let rows = [first, second, retired]
    let favorites: Set<UUID> = [first.id, retired.id, UUID()]
    let dates = [first.id: Date.distantPast, second.id: Date.distantFuture]
    #expect(ExerciseFilter(query: "Pull Ups", favorite: true).results(rows, favorites: favorites, dates: dates).map(\.id) == [first.id])
    #expect(ExerciseFilter(recent: true).results(rows, favorites: favorites, dates: dates).map(\.id) == [second.id, first.id])
    #expect(ExerciseFilter(assisted: true).matches(second))
    #expect(!ExerciseFilter(assisted: true).matches(first))
}

@MainActor
@Test func retryBlockedLibraryInstallation() throws {
    let schema = Schema([Exercise.self, WorkoutTemplate.self, WorkoutSession.self, LibrarySeed.self, WorkoutPlan.self])
    let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    let context = container.mainContext
    let library = try #require(BundledLibrary.shared)
    for (name, raw) in ExerciseRegistry.identifiers {
        context.insert(Exercise(id: try #require(UUID(uuidString: raw)), name: name))
    }
    let target = try #require(library.templates.first)
    let conflict = WorkoutTemplate(title: target.title)
    context.insert(conflict)
    try context.save()
    try BundledLibrary.install(in: context, plansOnly: false)
    #expect(try !LibrarySeed.contains("sessions.v2", in: ModelContext(container)))
    conflict.title = "My own session"
    try context.save()
    for _ in 0..<2 { try BundledLibrary.install(in: context, plansOnly: false) }
    let read = ModelContext(container)
    #expect(try LibrarySeed.contains("sessions.v2", in: read))
    let templates = try read.fetch(FetchDescriptor<WorkoutTemplate>())
    #expect(templates.count == library.templates.count + 1)
    #expect(templates.filter { $0.id == target.id }.count == 1)
    #expect(templates.contains { $0.id == conflict.id && $0.title == "My own session" })
}

@Test func rejectConflictingExerciseImports() {
    let input = #"{"format":"FitSync","version":1,"type":"exercises","units":"kg","payload":{"exercises":[{"name":"Pull Ups","type":"strength"},{"name":"Pull-Up","type":"strength"}]}}"#
    #expect(throws: ExchangeError.self) { try FitExchange.parse(input) }
}

@MainActor @Test func preserveExplicitIdentityAcrossAliases() throws {
    let original = Exercise(name: "Pull-Up")
    let custom = Exercise(name: "Pull Ups", isUserCreated: true)
    let entry = PlanExerciseEntry(exerciseName: "Pull-Up", sets: 3, reps: "5", restSeconds: 60, notes: "", order: 1)
    entry.exerciseID = custom.id
    #expect(ExerciseRegistry.resolve(entry, in: [original, custom])?.id == custom.id)
    #expect(ExerciseRegistry.resolve(entry, in: [original]) == nil)
    #expect(custom.demonstrationURLs.isEmpty)
}
