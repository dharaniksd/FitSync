import SwiftData
import Foundation
let schema = Schema([LibrarySeed.self, Exercise.self, WorkoutSession.self, WorkoutPlan.self, PersonalRecord.self, WorkoutStats.self, WorkoutTemplate.self])
let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)])
let context = ModelContext(container)
let original = Exercise(name: "Pull-ups", equipment: "Bodyweight")
let target = Exercise(name: "Pull-Up", equipment: "Bodyweight")
let custom = Exercise(name: "My custom row", isUserCreated: true)
for x in [original, target, custom] { context.insert(x) }
let session = WorkoutSession(isFinished: true)
let movement = SessionExercise()
context.insert(session)
context.insert(movement)
movement.session = session
movement.exercise = original
let set = SetEntry(reps: 7, weight: 3)
context.insert(set)
set.sessionExercise = movement
let item = TemplateItem()
context.insert(item)
item.exercise = original
context.insert(PersonalRecord(exerciseId: original.id, exerciseName: original.name, maxWeight: 3, maxReps: 7))
try context.save()
try SeedData.insertIfNeeded(into: context)
try SeedData.insertIfNeeded(into: context)
let read = ModelContext(container)
let rows = try read.fetch(FetchDescriptor<Exercise>())
let history = try read.fetch(FetchDescriptor<SessionExercise>())
let records = try read.fetch(FetchDescriptor<PersonalRecord>())
let templates = try read.fetch(FetchDescriptor<TemplateItem>())
let key = ExerciseRegistry.key
print("registry", ["Pull Up", "Pull Ups", "PULL—UP", " pull_up "].allSatisfy { key($0) == "pullup" }, Set(["Pull-Up","Weighted Pull-Up","Assisted Pull-Up","Bench Press","Dumbbell Bench Press","Deadlift","RDL"].map(key)).count == 7)
print("migration", rows.first { $0.id == original.id }?.redirectID == target.id, rows.contains { $0.id == custom.id }, history.first?.exercise?.id == target.id, history.first?.sets.first?.reps == 7, records.first?.exerciseId == target.id, templates.first { $0.id == item.id }?.exercise?.id == target.id, rows.count, try read.fetchCount(FetchDescriptor<WorkoutTemplate>()))

for _ in 0..<2 {
    try BundledLibrary.install(in: read, plansOnly: false)
    try SeedData.seedPlansIfNeeded(in: read)
}
let db = ModelContext(container)
let programs = try db.fetch(FetchDescriptor<WorkoutPlan>())
let workouts = try db.fetch(FetchDescriptor<WorkoutTemplate>())
let exercises = try db.fetch(FetchDescriptor<Exercise>())
print("expansion", exercises.filter { !$0.isUserCreated && $0.redirectID == nil }.count, workouts.count, programs.count)
print("missing sessions", BundledLibrary.shared?.templates.filter { t in !workouts.contains { $0.id == t.id } }.map(\.title) ?? [])
print("plan links", programs.filter { $0.duration == .fourWeeks }.allSatisfy { $0.weeks.count == 4 && $0.weeks.allSatisfy { $0.days.count == 7 && !$0.trainingDays.isEmpty } })

enum CatalogFailure: Error { case invalid(String) }
func requireLibrary(_ condition: Bool, _ message: String) throws {
    if !condition { throw CatalogFailure.invalid(message) }
}
try requireLibrary(history.count == 1 && history.first?.sets.first?.weight == 3 && history.first?.exercise?.id == target.id, "history")
try requireLibrary(records.first?.exerciseId == target.id && templates.first { $0.id == item.id }?.exercise?.id == target.id, "redirects")
try requireLibrary(rows.contains { $0.id == custom.id && $0.isUserCreated }, "personal row")
let lookup = FitExchange.Catalog(exercises)
try requireLibrary(lookup.match(.init(id: original.id, name: "Pull-ups")) == .existing(target.id), "legacy ID")
try requireLibrary(lookup.match(.init(name: "Pull Ups", equipment: "Cable")) == .unresolved, "equipment")
try requireLibrary(lookup.match(.init(name: "Dumbbell Press")) == .unresolved, "ambiguous")
try requireLibrary(lookup.library.filter { !$0.isUserCreated }.count == 339 && workouts.count == 162 && programs.count == 87, "totals")
let newPlans = programs.filter { $0.duration == .fourWeeks }
try requireLibrary(newPlans.count == 78, "four week count")
for plan in newPlans {
    let copy = plan.personalCopy()
    try requireLibrary(copy.id != plan.id && !copy.isDefaultPlan && copy.weeks.count == 4, "personal copy")
    for week in plan.weeks {
        try requireLibrary(Set(week.days.map(\.weekday)) == Set(1...7) && (2...4).contains(week.trainingDays.count), "schedule")
        for day in week.trainingDays {
            try requireLibrary(day.libraryTemplateID != nil && day.exercises.allSatisfy { $0.exerciseID != nil }, "stable links")
        }
    }
    let output = FitExchange(type: .plans, units: .kg, payload: .init(plans: [lookup.plan(plan)]))
    let decoded = try FitExchange.parse(output.json())
    try requireLibrary(decoded.items.count == output.items.count, "plan exchange")
}
for template in workouts {
    let model = try lookup.template(template)
    let output = FitExchange(type: .templates, units: .kg, payload: .init(templates: [model]))
    let decoded = try FitExchange.parse(output.json())
    try requireLibrary(decoded.items.map(\.reps) == model.items.map(\.reps) && decoded.items.map(\.restSeconds) == model.items.map(\.restSeconds), "template exchange")
}
guard let definitions = BundledLibrary.shared else { throw CatalogFailure.invalid("resource") }
var profile = LibraryPreferences(profile: nil)
profile.seated = true
try requireLibrary(definitions.plans.allSatisfy { !profile.reasons($0).isEmpty }, "chair required")
profile.equipment.insert("Chair")
let seated = definitions.plans.filter { profile.reasons($0).isEmpty }
try requireLibrary(!seated.isEmpty && seated.allSatisfy { !$0.high && $0.level == 1 }, "seated compatibility")
profile.avoid = [key("Seated March")]
try requireLibrary(definitions.plans.filter { profile.reasons($0).isEmpty }.count < seated.count, "avoid")
profile = LibraryPreferences(profile: nil)
profile.location = "Home"
profile.lowImpact = true
let home = definitions.plans.filter { profile.reasons($0).isEmpty }
try requireLibrary(!home.isEmpty && home.allSatisfy { !$0.high && $0.level == 1 && $0.gear.isEmpty }, "beginner home")
profile.level = .advanced
profile.location = "Gym"
profile.equipment = Set(definitions.plans.flatMap(\.gear))
try requireLibrary(definitions.plans.contains { profile.reasons($0).isEmpty && $0.level == 3 }, "advanced gym")
let fresh = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)])
let clean = ModelContext(fresh)
for _ in 0..<2 {
    try SeedData.insertIfNeeded(into: clean)
    try BundledLibrary.install(in: clean, plansOnly: false)
    try SeedData.seedPlansIfNeeded(in: clean)
}
let freshCount = try clean.fetchCount(FetchDescriptor<Exercise>())
try requireLibrary(freshCount == 339, "clean install")
print("Catalog checks passed", freshCount, newPlans.count, seated.count, home.count)
let upgrade = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)])
let previous = ModelContext(upgrade)
let previousSession = WorkoutSession(isFinished: true)
previous.insert(previousSession)
let previousDate = previousSession.date
for (legacy, canonical) in ExerciseRegistry.redirects {
    let type: ExerciseType = ["Skipping Rope", "Cycling (Cardio)"].contains(legacy) ? .cardio : .strength
    let old = Exercise(name: legacy, equipment: ExerciseRegistry.originalEquipment[legacy] ?? "", exerciseType: type)
    let current = Exercise(name: canonical, equipment: ExerciseRegistry.originalEquipment[canonical] ?? "", exerciseType: type)
    previous.insert(old)
    previous.insert(current)
    let media = ExerciseMedia(type: .localImage, value: "fixture")
    media.exercise = old
    previous.insert(media)
    let movement = SessionExercise(exerciseNotes: "preserved")
    previous.insert(movement)
    movement.exercise = old
    movement.session = previousSession
    let entry = SetEntry(reps: type == .cardio ? 0 : 7, weight: 0, durationSeconds: type == .cardio ? 60 : 0)
    previous.insert(entry)
    entry.sessionExercise = movement
    let link = PlanExerciseEntry(exerciseName: legacy, sets: 1, reps: "7")
    previous.insert(link)
    previous.insert(PersonalRecord(exerciseId: old.id, exerciseName: legacy, maxWeight: 12, maxReps: 7))
}
previous.insert(LibrarySeed("exercises.v1"))
previous.insert(LibrarySeed("templates.v1"))
previous.insert(Exercise(name: "Custom row", instructions: "preserve", isUserCreated: true))
try previous.save()
for _ in 0..<2 { try SeedData.insertIfNeeded(into: previous) }
let migrated = ModelContext(upgrade)
let allRows = try migrated.fetch(FetchDescriptor<Exercise>())
let retained = allRows.filter { $0.redirectID != nil }
let migratedDays = try migrated.fetch(FetchDescriptor<PlanExerciseEntry>())
let migratedHistory = try migrated.fetch(FetchDescriptor<SessionExercise>())
let migratedPRs = try migrated.fetch(FetchDescriptor<PersonalRecord>())
let destinations = Set(retained.compactMap(\.redirectID))
try requireLibrary(retained.count == 7 && retained.allSatisfy { $0.media.first?.value == "fixture" }, "media")
try requireLibrary(migratedDays.compactMap(\.exerciseID).count == 7 && migratedPRs.allSatisfy { destinations.contains($0.exerciseId) }, "plan and records")
try requireLibrary(migratedHistory.count == 7 && migratedHistory.allSatisfy { row in
    row.session?.date == previousDate && row.exerciseNotes == "preserved" && row.exercise.map { destinations.contains($0.id) } == true
}, "migration replay")
try requireLibrary(allRows.contains { $0.isUserCreated && $0.instructions == "preserve" }, "preserve personal")
print("Seven redirects, seven plan references, seven PRs, seven media and seven historical movements preserved")

if let preset = ImportManager.shared.presets.first {
    let result = await ImportManager.shared.importPreset(preset, into: clean)
    try result.get()
    let repeated = await ImportManager.shared.importPreset(preset, into: clean)
    if case .success = repeated { throw CatalogFailure.invalid("duplicate preset") }
    let total = try clean.fetchCount(FetchDescriptor<Exercise>())
    try requireLibrary(total == 339, "preset reused catalog")
    print("Legacy preset reused existing movements and rejected duplicate import")
}

let maintenancePlans = programs.filter { BundledLibrary.matchesGoal(.maintainFitness, for: $0) }
try requireLibrary(maintenancePlans.count == 14, "Maintain Fitness results")
try requireLibrary(maintenancePlans.allSatisfy { BundledLibrary.matchesGoal($0.goal, for: $0) }, "retain primary goal")
try requireLibrary(FitnessGoal.allCases.allSatisfy { goal in
    programs.contains { BundledLibrary.matchesGoal(goal, for: $0) }
}, "each goal has a built-in plan")
print("Maintain Fitness results", maintenancePlans.count)
