// Run with Xcode RunCodeSnippet in the context of ExercisesView.swift.
import SwiftData
import Foundation

let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: folder) }

@MainActor func openLibrary() throws -> ModelContainer {
    let schema = Schema([Exercise.self, WorkoutSession.self, WorkoutTemplate.self, WorkoutPlan.self])
    let configuration = ModelConfiguration(schema: schema, url: folder.appendingPathComponent("isolated.store"), cloudKitDatabase: .none)
    return try ModelContainer(for: schema, configurations: [configuration])
}

do {
    let container = try openLibrary()
    let context = container.mainContext
    let custom = Exercise(name: "Café press", primaryMuscle: "All", equipment: "Home rig", isUserCreated: true)
    let other = Exercise(name: "Cable press", primaryMuscle: "Chest", equipment: "Cable")
    let filter = ExerciseFilter(query: "  cafe   RIG ", muscle: "All", equipment: "Home rig")
    print("Combined custom search", filter.matches(custom) && !filter.matches(other))
    print("Equipment excluded", !ExerciseFilter(query: "press", equipment: "Cable").matches(custom))
    print("Muscle excluded", !ExerciseFilter(query: "press", muscle: "Chest").matches(custom))
    print("Reset", ExerciseFilter().matches(custom) && ExerciseFilter().matches(other))
    print("Unique choices", ExerciseFilter.options(["", " ", "All", "All"]) == ["All"])
    print("Validation", !AddEditExerciseView.validName(" \n ") && AddEditExerciseView.validName("Café press"))
    try LibraryWrite.save(in: context) {
        context.insert(custom)
        context.insert(other)
        let template = WorkoutTemplate(title: "Custom day")
        let item = TemplateItem(order: 0, defaultSets: 3, defaultReps: 8)
        item.exercise = custom
        template.items = [item]
        context.insert(template)
    }
}
do {
    let container = try openLibrary()
    let context = container.mainContext
    let template = try context.fetch(FetchDescriptor<WorkoutTemplate>()).first
    if let custom = template?.items.first?.exercise {
        print("Reopen relationship", custom.primaryMuscle == "All" && custom.equipment == "Home rig")
        try LibraryWrite.save(in: context) { custom.name = "Renamed press" }
    }
}
do {
    let container = try openLibrary()
    let context = container.mainContext
    let all = try context.fetch(FetchDescriptor<Exercise>())
    if let custom = all.first(where: { $0.isUserCreated }) {
        print("Reopen edit", custom.name == "Renamed press" && custom.equipment == "Home rig")
        try LibraryWrite.save(in: context) { context.delete(custom) }
    }
}
do {
    let container = try openLibrary()
    let remaining = try container.mainContext.fetch(FetchDescriptor<Exercise>())
    print("Reopen deletion", remaining.count == 1 && remaining.first?.name == "Cable press")
}
