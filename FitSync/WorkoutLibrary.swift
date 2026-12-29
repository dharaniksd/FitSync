import Foundation
import SwiftData
import SwiftUI

struct BundledLibrary: Decodable {
    struct Movement: Decodable, Identifiable {
        let id: UUID
        let name, muscle, family, unit, impact, cue: String
        let secondary: [String]
        let gear: [String]
        let level: Int
    }

    struct Target: Decodable {
        let id: UUID
        let sets, value, rest: Int
        let unit: String

        var label: String {
            switch unit {
            case "seconds": "\(value) sec"
            case "side": "\(value) each side"
            default: String(value)
            }
        }
    }

    struct Session: Decodable, Identifiable {
        let id: UUID
        let title, focus: String
        let level, minutes, warm, cool: Int
        let gear: [String]
        let high: Bool
        let items: [Target]

        var notes: String {
            "\(focus) · \(minutes) min · \(gear.isEmpty ? "Bodyweight" : gear.joined(separator: ", ")) · \(high ? "High" : "Low") impact. Warm up for \(warm) min with easy practice of the first movement. \(BundledLibrary.effort(level)) Finish with \(cool) min of slower movement and easy breathing. Stop for pain, dizziness or unusual breathlessness. Pending professional review."
        }
    }

    struct Program: Decodable, Identifiable {
        let id: UUID
        let title, goal, nextTitle: String
        let maintenance: Bool

        func matchesGoal(_ selected: FitnessGoal) -> Bool {
            selected == fitnessGoal || (selected == .maintainFitness && maintenance)
        }
        let level, minutes: Int
        let gear: [String]
        let high: Bool
        let days: [Int]
        let templates: [UUID]

        var expertise: ExpertiseLevel { level == 1 ? .beginner : level == 2 ? .intermediate : .advanced }
        var fitnessGoal: FitnessGoal {
            switch goal {
            case "Muscle": .muscleGain
            case "Strength": .strength
            case "Mobility": .flexibility
            case "Weight": .weightLoss
            case "Sport": .athleticPerformance
            case "Endurance": .endurance
            default: .overallFitness
            }
        }

        var summary: String {
            let prerequisite = level == 1 ? "Start with comfortable ranges." : "Practise only familiar lifts and drills. Learn technical lifts with a coach."
            return "\(expertise.rawValue) · \(fitnessGoal.rawValue) · \(days.count) days/week · up to \(minutes) min · \(high ? "High" : "Low") impact · \(gear.isEmpty ? "Bodyweight" : gear.joined(separator: ", ")). \(prerequisite) \(BundledLibrary.effort(level)) Finish all scheduled sessions at a sustainable effort. Then consider \(nextTitle) if compatible. Stop for pain, dizziness or unusual breathlessness. Pending professional review."
        }
    }

    static func effort(_ level: Int) -> String {
        level == 1 ? "Keep effort at 4–5/10 and leave at least three reps in reserve." : "Work at 6–7/10 with two or more reps in reserve. Stop explosive work when speed drops."
    }

    let tracking: [String: ExerciseTracking]
    let version: Int
    let exercises: [Movement]
    let templates: [Session]
    let plans: [Program]

    static let shared = try? load()
    static let maintenanceIDs = Set((shared?.plans ?? []).filter(\.maintenance).map(\.id))

    static func matchesGoal(_ selected: FitnessGoal?, for plan: WorkoutPlan) -> Bool {
        guard let selected else { return true }
        return plan.goal == selected ||
            (selected == .maintainFitness && plan.isDefaultPlan && maintenanceIDs.contains(plan.id))
    }

    static let movements = Dictionary(uniqueKeysWithValues: (shared?.exercises ?? []).map { ($0.id, $0) })
    static let sessions = Dictionary(uniqueKeysWithValues: (shared?.templates ?? []).map { ($0.id, $0) })

    private static func load() throws -> BundledLibrary {
        guard let url = Bundle.main.url(forResource: "WorkoutLibrary", withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
        let data = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
        let ids = data.exercises.map(\.id) + data.templates.map(\.id) + data.plans.map(\.id)
        let canonical = Set(data.exercises.map { $0.id.uuidString.lowercased() } + ExerciseRegistry.identifiers.values.map { $0.lowercased() })
        guard data.version == 2, Set(ids).count == ids.count, Set(data.tracking.keys) == canonical,
              data.tracking.values.allSatisfy(\.isValid) else { throw CocoaError(.fileReadCorruptFile) }
        return data
    }

    @MainActor
    static func install(in main: ModelContext, plansOnly: Bool) throws {
        let marker = plansOnly ? "programs.v2" : "sessions.v2"
        let context = ModelContext(main.container)
        context.autosaveEnabled = false
        guard try !LibrarySeed.contains(marker, in: context) else { return }
        guard let library = shared else { throw CocoaError(.fileReadCorruptFile) }
        // Retry only previously blocked rows. A user may have deleted a successful import.
        let prefix = marker + ".pending."
        let pending = try context.fetch(FetchDescriptor<LibrarySeed>()).filter { $0.key.hasPrefix(prefix) }
        let retry = Set(pending.map { String($0.key.dropFirst(prefix.count).prefix(36)) })
        var blocked: [String] = []
        func include(_ id: UUID) -> Bool { retry.isEmpty || retry.contains(id.uuidString) }
        func deferRow(_ id: UUID, _ title: String) {
            blocked.append(prefix + id.uuidString + "." + title)
        }
        let existing = try context.fetch(FetchDescriptor<Exercise>())
        var lookup: [UUID: Exercise] = [:]
        for row in existing where !row.isUserCreated && row.redirectID == nil {
            lookup[row.id] = row
            if let raw = ExerciseRegistry.identifiers[row.name], let id = UUID(uuidString: raw) { lookup[id] = row }
        }
        if !plansOnly {
            let occupied = Set(existing.map { ExerciseRegistry.key($0.name) })
            for move in library.exercises where lookup[move.id] == nil && include(move.id) {
                guard !occupied.contains(ExerciseRegistry.key(move.name)), !existing.contains(where: { $0.id == move.id }) else {
                    deferRow(move.id, move.name)
                    continue
                }
                let tips = move.unit == "seconds" ? "Breathe steadily. Shorten the interval if control fades." : "Exhale through effort. Reduce resistance or range before technique deteriorates."
                let row = Exercise(id: move.id, name: move.name, primaryMuscle: move.muscle,
                                   equipment: move.gear.joined(separator: " + "), instructions: move.cue + " " + tips,
                                   exerciseType: library.tracking[move.id.uuidString.lowercased()]?.category == "cardio" ? .cardio : .strength)
                context.insert(row)
                lookup[move.id] = row
            }
            let saved = try context.fetch(FetchDescriptor<WorkoutTemplate>())
            for session in library.templates where include(session.id) {
                if saved.contains(where: { $0.id == session.id }) { continue }
                guard !saved.contains(where: { $0.title.localizedCaseInsensitiveCompare(session.title) == .orderedSame }),
                      session.items.allSatisfy({ lookup[$0.id] != nil }) else {
                    deferRow(session.id, session.title)
                    continue
                }
                let template = WorkoutTemplate(id: session.id, title: session.title, notes: session.notes)
                context.insert(template)
                for (index, target) in session.items.enumerated() {
                    let item = TemplateItem(order: index, defaultSets: target.sets, defaultReps: target.unit == "seconds" ? 0 : target.value)
                    item.targetSeconds = target.unit == "seconds" ? target.value : nil
                    item.perSide = target.unit == "side"
                    item.restSeconds = target.rest
                    item.exercise = lookup[target.id]
                    item.template = template
                    context.insert(item)
                }
            }
        } else {
            let saved = try context.fetch(FetchDescriptor<WorkoutPlan>())
            let available = Set(try context.fetch(FetchDescriptor<WorkoutTemplate>()).map(\.id))
            for program in library.plans where include(program.id) {
                if saved.contains(where: { $0.id == program.id }) { continue }
                guard !saved.contains(where: { $0.title.localizedCaseInsensitiveCompare(program.title) == .orderedSame }),
                      Set(program.templates).isSubset(of: available),
                      program.templates.allSatisfy({ sessions[$0]?.items.allSatisfy { lookup[$0.id] != nil } == true }) else {
                    deferRow(program.id, program.title)
                    continue
                }
                context.insert(try makePlan(program, lookup: lookup))
            }
        }
        for receipt in pending where !blocked.contains(receipt.key) { context.delete(receipt) }
        for key in blocked where !pending.contains(where: { $0.key == key }) {
            context.insert(LibrarySeed(key))
        }
        if blocked.isEmpty { context.insert(LibrarySeed(marker)) }
        try context.save()
    }

    @MainActor
    static func makePlan(_ program: Program, lookup: [UUID: Exercise]) throws -> WorkoutPlan {
        let plan = WorkoutPlan(title: program.title, description: program.summary, goal: program.fitnessGoal,
                               expertise: program.expertise, duration: .fourWeeks, isDefaultPlan: true)
        plan.id = program.id
        let phases = ["Learn the movements at easy effort.", "If recovered, add one controlled rep or 5% more time.",
                      "If technique is steady, add a little resistance or time, never both. Keep jumps unchanged.",
                      "Reduce effort and consolidate technique. Drop a set if fatigued."]
        for (index, focus) in phases.enumerated() {
            let week = PlanWeek(weekNumber: index + 1, focus: focus, notes: "Rest on open days. Repeat or reduce a week if recovery is incomplete.")
            for weekday in 1...7 {
                guard let offset = program.days.firstIndex(of: weekday) else {
                    week.days.append(PlanDay(weekday: weekday, label: "Recovery", isRestDay: true))
                    continue
                }
                guard let session = sessions[program.templates[offset]] else { throw CocoaError(.fileReadCorruptFile) }
                let day = PlanDay(weekday: weekday, label: session.title)
                day.libraryTemplateID = session.id
                for (order, target) in session.items.enumerated() {
                    guard let move = lookup[target.id] else { throw CocoaError(.fileReadCorruptFile) }
                    let entry = PlanExerciseEntry(exerciseName: move.name, sets: target.sets, reps: target.label,
                                                  restSeconds: target.rest, notes: order == 0 ? session.notes : "", order: order + 1)
                    entry.exerciseID = move.id
                    day.exercises.append(entry)
                }
                week.days.append(day)
            }
            plan.weeks.append(week)
        }
        return plan
    }
}

struct LibraryPreferences {
    var equipment: Set<String>
    var avoid: Set<String> = []
    var lowImpact = false
    var seated = false
    var upright = false
    var minutes: Int
    var days = 3
    var goal: FitnessGoal
    var level: ExpertiseLevel
    var location: String

    init(profile: FitnessProfile?) {
        equipment = Set(profile?.equipment.map(\.rawValue) ?? [])
        minutes = profile?.sessionMinutes ?? 45
        goal = profile?.goal ?? .overallFitness
        level = profile?.experience ?? .beginner
        location = profile?.location?.rawValue ?? "Mixed"
    }

    static let legacyNames = Dictionary(uniqueKeysWithValues: ExerciseRegistry.identifiers.compactMap { name, raw in
        UUID(uuidString: raw).map { ($0, name) }
    })

    func reasons(_ plan: BundledLibrary.Program) -> Set<String> {
        var blocked = Set(plan.gear).subtracting(equipment)
        if lowImpact && plan.high { blocked.insert("impact") }
        if plan.level > (level == .advanced ? 3 : level == .intermediate ? 2 : 1) { blocked.insert("experience") }
        let sessions = plan.templates.compactMap { BundledLibrary.sessions[$0] }
        if seated && !sessions.allSatisfy({ $0.focus == "Seated" }) { blocked.insert("seated movements") }
        if upright && !sessions.allSatisfy({ Self.uprightTitles.contains($0.title) }) { blocked.insert("standing movements") }
        if !avoid.isEmpty {
            for item in sessions.flatMap(\.items) {
                let name = BundledLibrary.movements[item.id]?.name ?? Self.legacyNames[item.id] ?? ""
                if avoid.contains(ExerciseRegistry.key(name)) { blocked.insert(name) }
            }
        }
        let outside = sessions.contains { $0.items.contains { item in
            ["Walking", "Brisk Walking", "Running", "Jogging", "Hill Running"].contains(BundledLibrary.movements[item.id]?.name ?? Self.legacyNames[item.id])
        } }
        if location == "Outdoor" && (!outside || !plan.gear.isEmpty) { blocked.insert("outdoor location") }
        if location == "Home" && (outside || plan.gear.contains("Machines") || plan.gear.contains("Cables")) { blocked.insert("home location") }
        if location == "Gym" && outside { blocked.insert("gym location") }
        return blocked
    }

    private static let uprightTitles: Set<String> = [
        "First Steps", "Upright Foundations", "Wall Basics", "Posture and Legs", "Easy Rhythm", "Gentle Cardio Mix",
        "Standing Strength", "Standing Cardio", "Desk Break", "Standing Reset", "Wall Mobility", "Wake Up Mobility",
        "Supported Balance", "Supported Hip Control", "First Walk", "Steady Walk", "Brisk Finish", "Brisk Base",
        "Work Break Strength", "Work Break Balance", "Quick Upright Cardio", "Indoor Walking", "Incline Builder"
    ]

    func score(_ plan: BundledLibrary.Program) -> Int {
        let match = (plan.matchesGoal(goal) ? 60 : 0) + (plan.expertise == level ? 20 : 0)
        return match - 10 * abs(days - plan.days.count) - max(0, plan.minutes - minutes)
    }
}

struct LibraryDiscovery: View {
    @Query private var plans: [WorkoutPlan]
    @Query private var exercises: [Exercise]
    @Query(sort: \WorkoutSession.date, order: .reverse) private var history: [WorkoutSession]
    @State private var preferences = LibraryPreferences(profile: UserSettings.shared.profile)
    @State private var search = ""
    @State private var muscle = ""
    @State private var preferredActivity = ""
    @State private var collection = "Recommended for You"
    @State private var restrictSchedule = false
    @AppStorage("library.avoid") private var excluded = ""
    @AppStorage("library.lowImpact") private var lowImpact = false
    @AppStorage("library.seated") private var seated = false
    @AppStorage("library.standing") private var standing = false
    @AppStorage("library.favorites") private var favorites = ""
    @AppStorage("library.gear") private var savedGear = ""
    @AppStorage("dashboardTrainingDays") private var days = 3

    private var filter: LibraryPreferences {
        var result = preferences
        result.days = days
        result.lowImpact = lowImpact
        result.seated = seated
        result.upright = standing
        result.avoid = Set(excluded.split(separator: ",").map { ExerciseRegistry.key(String($0)) })
        return result
    }

    private var equipment: [String] {
        Set(BundledLibrary.shared?.plans.flatMap(\.gear) ?? []).sorted()
    }

    private var controls: some View {
        DisclosureGroup("Schedule and preferences") {
            Picker("Goal", selection: $preferences.goal) {
                ForEach(FitnessGoal.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            Picker("Experience", selection: $preferences.level) {
                ForEach(ExpertiseLevel.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            Picker("Location", selection: $preferences.location) {
                ForEach(FitnessProfile.Location.allCases, id: \.self) { Text($0.rawValue).tag($0.rawValue) }
            }
            Stepper("\(days) days per week", value: $days, in: 1...7)
            Stepper("\(preferences.minutes) minutes", value: $preferences.minutes, in: 5...180, step: 5)
            Toggle("Only plans within my time and days", isOn: $restrictSchedule)
            Toggle("Low impact only", isOn: $lowImpact)
            Toggle("Seated only", isOn: $seated)
            Toggle("Standing only", isOn: $standing)
            NavigationLink("Exercises to avoid") {
                List(exercises.filter { $0.redirectID == nil }.sorted { $0.name < $1.name }) { exercise in
                    let token = ExerciseRegistry.key(exercise.name)
                    Toggle(exercise.name, isOn: Binding(get: { filter.avoid.contains(token) }, set: { enabled in
                        var keys = filter.avoid
                        if enabled { keys.insert(token) } else { keys.remove(token) }
                        excluded = keys.sorted().joined(separator: ",")
                    }))
                }.navigationTitle("Exercises to avoid")
            }
            Picker("Preferred activity", selection: $preferredActivity) {
                Text("Any").tag("")
                ForEach(Set(BundledLibrary.sessions.values.map(\.focus)).sorted(), id: \.self) { Text($0).tag($0) }
            }
            Picker("Muscle", selection: $muscle) {
                Text("Any").tag("")
                ForEach(Set(exercises.map(\.primaryMuscle)).sorted(), id: \.self) { Text($0).tag($0) }
            }
        }
    }

    private func isHomeProgram(_ plan: BundledLibrary.Program) -> Bool {
        var home = filter
        home.location = "Home"
        return home.reasons(plan).isEmpty
    }

    private func includes(_ plan: BundledLibrary.Program, recent: [UUID]) -> Bool {
        switch collection {
        case "Start Here": plan.level == 1 && !plan.high && plan.days.count == 2
        case "Beginner Friendly": plan.level == 1
        case "Home Workouts": isHomeProgram(plan)
        case "Gym Workouts": plan.gear.contains { ["Machines","Barbell","Cables","Cardio equipment"].contains($0) }
        case "Quick Workouts": plan.minutes <= 20
        case "Strength and Muscle Building": ["Strength","Muscle"].contains(plan.goal)
        case "Cardio and Endurance": plan.goal == "Endurance"
        case "Mobility and Recovery": plan.goal == "Mobility"
        case "Low-Impact Workouts": !plan.high
        case "Advanced Training": plan.level == 3
        case "Favorites": favorites.contains(plan.id.uuidString)
        case "Recently Used": recent.contains(plan.id)
        default: true
        }
    }

    var body: some View {
        let options = filter
        let recent = history.compactMap(\.sourcePlanId)
        let available = Set(plans.map(\.id))
        let candidates = (BundledLibrary.shared?.plans ?? []).filter { available.contains($0.id) }
        let ranked = candidates.filter { plan in
            if !preferredActivity.isEmpty && !plan.templates.contains(where: { BundledLibrary.sessions[$0]?.focus == preferredActivity }) { return false }
            if restrictSchedule && (plan.days.count > days || plan.minutes > options.minutes) { return false }
            guard options.reasons(plan).isEmpty, includes(plan, recent: recent) else { return false }
            let items = plan.templates.compactMap { BundledLibrary.sessions[$0] }.flatMap(\.items)
            if !muscle.isEmpty && !items.contains(where: { item in
                BundledLibrary.movements[item.id]?.muscle == muscle || exercises.contains { $0.name == LibraryPreferences.legacyNames[item.id] && $0.primaryMuscle == muscle }
            }) { return false }
            return search.isEmpty || plan.title.localizedStandardContains(search) || items.contains {
                (BundledLibrary.movements[$0.id]?.name ?? LibraryPreferences.legacyNames[$0.id] ?? "").localizedStandardContains(search)
            }
        }.sorted { a, b in
            if collection == "Recently Used" { return (recent.firstIndex(of: a.id) ?? .max) < (recent.firstIndex(of: b.id) ?? .max) }
            let first = options.score(a), second = options.score(b)
            return first == second ? a.title < b.title : first > second
        }
        List {
            Section {
                controls
                DisclosureGroup("Available equipment") {
                    ForEach(equipment, id: \.self) { name in
                        Toggle(name, isOn: Binding(get: { preferences.equipment.contains(name) }, set: { enabled in
                            if enabled { preferences.equipment.insert(name) } else { preferences.equipment.remove(name) }
                            savedGear = "|" + preferences.equipment.sorted().joined(separator: "|")
                        }))
                    }
                }
                Picker("Collection", selection: $collection) {
                    ForEach(["Recommended for You", "Start Here", "Beginner Friendly", "Home Workouts", "Gym Workouts",
                             "Quick Workouts", "Strength and Muscle Building", "Cardio and Endurance", "Mobility and Recovery",
                             "Low-Impact Workouts", "Advanced Training", "Favorites", "Recently Used"], id: \.self) { Text($0).tag($0) }
                }
            } footer: {
                Text("Four-week programs awaiting professional review. Check your equipment and select specific movements to avoid. Profile notes are not read as restrictions.")
            }
            Section {
                if ranked.isEmpty {
                    let blockers = candidates.map { options.reasons($0) }.min { $0.count < $1.count } ?? []
                    if blockers.isEmpty { Text("No compatible programs in this collection. Check your search and filters.") }
                    else { Text("No compatible programs. The closest option conflicts with \(blockers.sorted().joined(separator: ", ")).") }
                }
                ForEach(ranked) { program in
                    if let plan = plans.first(where: { $0.id == program.id }) {
                        NavigationLink { PlanDetailView(id: plan.persistentModelID) } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(plan.title).font(.headline)
                                Text("\(program.days.count) days/week · up to \(program.minutes) min · \(program.expertise.rawValue)")
                                Text(program.matchesGoal(options.goal) ? "Matches your goal and equipment" : "Fits your equipment and movement preferences")
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Recommended for You")
        .searchable(text: $search, prompt: "Plans and activities")
        .onAppear {
            if !savedGear.isEmpty { preferences.equipment = Set(savedGear.split(separator: "|").map(String.init)) }
        }
    }
}

struct LibraryFavorite: View {
    let id: UUID
    @AppStorage("library.favorites") private var favorites = ""

    var body: some View {
        let selected = favorites.contains(id.uuidString)
        Button {
            if selected { favorites = favorites.replacingOccurrences(of: id.uuidString + ",", with: "") }
            else { favorites += id.uuidString + "," }
        } label: {
            Label(selected ? "Remove from Favorites" : "Add to Favorites", systemImage: selected ? "star.fill" : "star")
        }
    }
}

extension WorkoutPlan {
    @MainActor
    func personalCopy() -> WorkoutPlan {
        let copy = WorkoutPlan(title: title + " (Personal)", description: planDescription, goal: goal, expertise: expertise, duration: duration)
        for source in weeks {
            let week = PlanWeek(weekNumber: source.weekNumber, focus: source.focus, notes: source.weekNotes)
            for original in source.days {
                let day = PlanDay(weekday: original.weekday, label: original.label, isRestDay: original.isRestDay)
                day.libraryTemplateID = original.libraryTemplateID
                for row in original.exercises {
                    let entry = PlanExerciseEntry(exerciseName: row.exerciseName, sets: row.sets, reps: row.reps,
                                                  restSeconds: row.restSeconds, notes: row.entryNotes, order: row.order)
                    entry.exerciseID = row.exerciseID
                    day.exercises.append(entry)
                }
                week.days.append(day)
            }
            copy.weeks.append(week)
        }
        return copy
    }
}

struct PersonalSchedule: View {
    @Bindable var plan: WorkoutPlan
    @Query private var library: [Exercise]
    @Query private var sessions: [WorkoutSession]

    var body: some View {
        let progress = PlanProgress(plan: plan, sessions: sessions)
        Form {
            TextField("Plan title", text: $plan.title)
            ForEach(progress.weeks) { week in
                Section("Week \(week.weekNumber)") {
                    ForEach(week.trainingDays) { day in
                        NavigationLink {
                            Form {
                                Picker("Workout day", selection: Binding(get: { day.weekday }, set: { newDay in
                                    let old = day.weekday
                                    let swap = week.days.first { $0.weekday == newDay }
                                    day.weekday = newDay
                                    swap?.weekday = old
                                })) {
                                    ForEach(1...7, id: \.self) { index in
                                        if !week.trainingDays.contains(where: { $0.weekday == index && $0.id != day.id }) {
                                            Text(Calendar.current.weekdaySymbols[index - 1]).tag(index)
                                        }
                                    }
                                }
                                ForEach(day.exercises.sorted { $0.order < $1.order }) { row in
                                    PersonalPrescription(row: row, library: library)
                                }
                            }.navigationTitle(day.label)
                        } label: {
                            Text("\(day.weekdayName) · \(day.label)")
                        }
                        .disabled(progress.completion(day) != nil || progress.activeDayID == day.id)
                    }
                }
            }
        }.navigationTitle("Customize schedule")
    }
}

private struct PersonalPrescription: View {
    @Bindable var row: PlanExerciseEntry
    let library: [Exercise]
    @State private var target = ""
    @AppStorage("library.avoid") private var avoid = ""

    var body: some View {
        Section(row.exerciseName) {
            if let current = ExerciseRegistry.resolve(row, in: library) {
                let alternatives = library.filter {
                    $0.redirectID == nil && !$0.isUserCreated && $0.id != current.id &&
                    $0.familyID == current.familyID && $0.primaryMuscle == current.primaryMuscle && $0.isCardio == current.isCardio &&
                    ($0.equipment == current.equipment || $0.equipment == "Bodyweight") &&
                    !avoid.split(separator: ",").contains(Substring(ExerciseRegistry.key($0.name))) &&
                    BundledLibrary.movements[$0.id]?.unit == BundledLibrary.movements[current.id]?.unit &&
                    BundledLibrary.movements[$0.id]?.impact == "low" &&
                    (BundledLibrary.movements[$0.id]?.level ?? 3) <= (BundledLibrary.movements[current.id]?.level ?? 1)
                }
                if !alternatives.isEmpty {
                    Menu("Replace exercise") {
                        ForEach(alternatives.sorted { $0.name < $1.name }) { option in
                            Button(option.name) {
                                row.exerciseName = option.name
                                row.exerciseID = option.id
                            }
                        }
                    }
                }
            }
            if ExerciseRegistry.resolve(row, in: library) == nil {
                Menu("Choose a movement to resolve this entry") {
                    ForEach(library.filter { $0.redirectID == nil }.sorted { $0.name < $1.name }) { option in
                        Button("\(option.name) · \(option.equipment)") {
                            row.exerciseName = option.name
                            row.exerciseID = option.id
                            row.reps = option.isCardio ? "30 sec" : "8"
                            target = row.reps
                        }
                    }
                }
            }
            Stepper("\(row.sets) sets", value: $row.sets, in: 1...100)
            TextField("Target, such as 8 or 30 sec", text: $target)
                .onAppear { target = row.reps }
            if target != row.reps {
                Button("Apply target") { row.reps = target }
                    .disabled(!FitExchange.validReps(target) || target.hasSuffix(" sec") != row.reps.hasSuffix(" sec") ||
                              target.hasSuffix(" min") != row.reps.hasSuffix(" min") || target.hasSuffix("m") != row.reps.hasSuffix("m"))
            }
            Stepper("Rest \(row.restSeconds) seconds", value: $row.restSeconds, in: 0...7200, step: 5)
        }
    }
}
