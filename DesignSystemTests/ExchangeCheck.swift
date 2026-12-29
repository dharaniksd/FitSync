// Run with Xcode RunCodeSnippet in ExchangeViews.swift, following LibraryCheck.swift.
import SwiftData
import Foundation

@MainActor func checkExchange() throws {
    let schema = Schema([WorkoutPlan.self, Exercise.self, WorkoutTemplate.self, WorkoutSession.self,
                         PersonalRecord.self, AwardArchive.self])
    func store() throws -> ModelContainer {
        try ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    }
    let container = try store()
    let context = container.mainContext
    let bench = Exercise(name: "Bench Press", primaryMuscle: "Chest")
    context.insert(bench)
    let finished = WorkoutSession(notes: "PRIVATE", isFinished: true)
    context.insert(finished)
    let ledger = Data("XP:135".utf8)
    context.insert(AwardArchive(account: "local", payload: ledger))
    try context.save()
    let sample = #"{"format":"FitSync","version":1,"type":"plans","units":"kg","payload":{"plans":[{"title":"Foundation","description":"Practice","goal":"Strength","level":"Beginner","duration":"3 Weeks","weeks":[{"focus":"Technique","days":[{"weekday":2,"label":"Upper","items":[{"exercise":{"name":"Bench Press"},"sets":3,"reps":"8-10","restSeconds":90,"weight":22.5}]}]}]}]}}"#
    let fence = String(repeating: "\u{60}", count: 3)
    let plan = try FitExchange.parse(fence + "json\n" + sample + "\n" + fence)
    let round = try FitExchange.parse(plan.json())
    let ref = round.references[0]
    let catalog = FitExchange.Catalog([bench])
    precondition(catalog.match(.init(name: "BB Bench Press")) == .existing(bench.id))
    precondition(FitExchange.Catalog([bench, Exercise(name: bench.name)]).match(ref) == .unresolved)
    precondition(catalog.match(.init(name: "Bench Press", equipment: "Band")) == .unresolved)
    precondition(catalog.suggestion(.init(name: "Bench Pres"))?.id == bench.id)
    precondition(abs(WeightUnit.lb.convert(100, to: .kg) - 45.359237) < 0.000001)
    for invalid in ["", "{", String(repeating: "a", count: FitExchange.Limits.bytes + 1),
                    sample.replacingOccurrences(of: "version\":1", with: "version\":2"),
                    sample.replacingOccurrences(of: "8-10", with: "12-2"),
                    sample.replacingOccurrences(of: "kg", with: "stone"),
                    sample.replacingOccurrences(of: "22.5", with: "1.23456"),
                    sample.replacingOccurrences(of: "restSeconds", with: "unsupported"),
                    sample.replacingOccurrences(of: "sets", with: "missing")] {
        precondition((try? FitExchange.parse(invalid)) == nil)
    }
    let choices = [ref: catalog.match(ref)]
    let first = try round.save(choices, in: container)
    let original = try context.fetch(FetchDescriptor<WorkoutPlan>())[0]
    finished.sourcePlanId = original.id
    try context.save()
    precondition((try? round.save(choices, in: container)) == nil)
    let second = try round.save(choices, in: container, allowNewVersion: true)
    precondition(first == ["Foundation"] && second == ["Foundation · v2"])
    precondition(original.weeks.count == 3 && !original.isActive)
    let exported = try FitExchange(type: .plans, units: .kg, payload: .init(plans: [catalog.plan(original)])).json()
    precondition(!exported.contains("PRIVATE"))
    let reimport = try FitExchange.parse(exported)
    precondition(reimport.items.first?.weight == 22.5)
    let workoutContext = ModelContext(container)
    workoutContext.autosaveEnabled = false
    let workoutPlan = try workoutContext.fetch(FetchDescriptor<WorkoutPlan>())[0]
    let workout = WorkoutSession()
    workoutContext.insert(workout)
    PlannedWorkout.populate(workout, plan: workoutPlan, planDay: workoutPlan.weeks[0].days[0],
                            allExercises: try workoutContext.fetch(FetchDescriptor<Exercise>()), context: workoutContext)
    precondition(workout.sortedExercises.first?.exercise?.id == bench.id)
    precondition(workout.sortedExercises.first?.sets.count == 3 && !workout.isFinished)
    workoutContext.rollback()
    let template = FitExchange(type: .templates, units: .kg, payload: .init(templates: [
        .init(title: "Push", items: [.init(exercise: ref, sets: 2, reps: "8")])
    ]))
    _ = try FitExchange.parse(template.json()).save(choices, in: container)
    let stored = try context.fetch(FetchDescriptor<WorkoutTemplate>())[0]
    let mapped = try catalog.template(stored)
    precondition(mapped.items.first?.exercise.id == bench.id)
    let custom = FitExchange.Reference(name: "Café Press", type: .strength)
    let collection = FitExchange(type: .exercises, units: .kg, payload: .init(exercises: [custom]))
    _ = try FitExchange.parse(collection.json()).save([custom: .create], in: container)
    precondition((try? collection.save([custom: .create], in: container)) == nil)
    precondition(FitExchange.key("Cafe-Press") == FitExchange.key(custom.name))
    // Failure occurs after the plan graph has been inserted in the private context.
    precondition((try? round.save([ref: .skip], in: container)) == nil)
    let count = try context.fetchCount(FetchDescriptor<WorkoutPlan>())
    let sessions = try context.fetch(FetchDescriptor<WorkoutSession>())
    let archives = try context.fetch(FetchDescriptor<AwardArchive>())
    let records = try context.fetchCount(FetchDescriptor<PersonalRecord>())
    precondition(count == 2 && sessions.count == 1 && sessions.first?.sourcePlanId == original.id)
    precondition(archives.map(\.payload) == [ledger] && records == 0)
    var preferences = ExchangePreferences(settings: .shared)
    preferences.limitations = "PRIVATE"
    let json = try preferences.report(context: context, settings: .shared).json()
    let prompt = preferences.prompt(report: json, improve: true)
    precondition(prompt.contains("ONLY valid JSON") && !prompt.contains("PRIVATE") && !json.contains("workouts"))
    preferences.history = true
    let report = try preferences.report(context: context, settings: .shared)
    precondition(report.payload.progress?.workouts?.count == 1)
    let url = try WorkoutDataExporter.exportJSON(context: context)
    defer { try? FileManager.default.removeItem(at: url) }
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    let backup = try decoder.decode(ExportedData.self, from: Data(contentsOf: url))
    let restored = try WorkoutDataExporter.restore(backup, into: store())
    precondition(restored == 1)
    for builtIn in DefaultPlansBuilder.allDefaultPlans() {
        let exported = FitExchange(type: .plans, units: .kg, payload: .init(plans: [catalog.plan(builtIn)]))
        do { _ = try FitExchange.parse(exported.json()) }
        catch { print(builtIn.title, error.localizedDescription); throw error }
    }
    print("Exchange checks passed")
}
try checkExchange()
