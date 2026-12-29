import Foundation
import SwiftData

extension FitExchange {
    enum Choice: Hashable {
        case unresolved, existing(UUID), create, skip
    }

    struct Catalog {
        let library: [Exercise]
        private let byName: [String: [Exercise]]
        private let byID: [UUID: [Exercise]]
        private let normalized: [String: [Exercise]]
        init(_ exercises: [Exercise]) {
            let visible = exercises.filter { $0.redirectID == nil }
            library = visible
            byName = Dictionary(grouping: visible, by: \.name)
            var ids = Dictionary(grouping: visible, by: \.id)
            for exercise in exercises {
                if let target = exercise.redirectID { ids[exercise.id] = ids[target] }
                if !exercise.isUserCreated, exercise.redirectID == nil,
                   let raw = ExerciseRegistry.identifiers[exercise.name], let id = UUID(uuidString: raw), ids[id] == nil {
                    ids[id] = [exercise]
                }
            }
            byID = ids
            normalized = Dictionary(grouping: visible) { ExerciseRegistry.key($0.name) }
        }

        func candidates(_ ref: Reference) -> [Exercise] {
            if let id = ref.id, let matches = byID[id] { return matches }
            return byName[ref.name] ?? normalized[ExerciseRegistry.key(ref.name)] ?? []
        }

        func match(_ ref: Reference) -> Choice {
            let hits = candidates(ref).filter { exercise in
                if ref.id == exercise.id {
                    // v1 encoded all interval prescriptions as cardio, including mobility.
                    return ref.type == nil || ref.type == exercise.exerciseType ||
                        (!exercise.isUserCreated && exercise.tracking.category != "cardio" && exercise.tracking.duration)
                }
                if ExerciseRegistry.redirects[ref.name] == exercise.name,
                   ExerciseRegistry.originalEquipment[ref.name] == ref.equipment,
                   ExerciseRegistry.originalEquipment[exercise.name] == exercise.equipment {
                    return ref.type == nil || ref.type == exercise.exerciseType
                }
                if let type = ref.type, type != exercise.exerciseType { return false }
                if let muscle = ref.muscle, !muscle.isEmpty, FitExchange.key(muscle) != FitExchange.key(exercise.primaryMuscle) { return false }
                return ExerciseRegistry.compatibleEquipment(ref.equipment ?? "", with: exercise.equipment)
            }
            guard hits.count == 1, let hit = hits.first else { return .unresolved }
            return .existing(hit.id)
        }

        // Only suggest a single edit for sufficiently long names. The user must confirm it.
        func suggestion(_ ref: Reference) -> Exercise? {
            let name = FitExchange.key(ref.name)
            guard name.count >= 8 else { return nil }
            let hits = normalized.filter { other, _ in
                guard abs(other.count - name.count) <= 1 else { return false }
                let prefix = zip(name, other).prefix(while: { $0 == $1 }).count
                return name.dropFirst(prefix + (name.count >= other.count ? 1 : 0))
                    == other.dropFirst(prefix + (other.count >= name.count ? 1 : 0))
            }.values.flatMap { $0 }
            return hits.count == 1 ? hits.first : nil
        }

        func reference(_ exercise: Exercise, details: Bool = false) -> Reference {
            Reference(id: exercise.id, name: exercise.name, muscle: exercise.primaryMuscle,
                      equipment: exercise.equipment, type: exercise.exerciseType,
                      instructions: details ? exercise.instructions : nil, tracking: exercise.tracking, measurementUnits: exercise.tracking.units)
        }

        func plan(_ plan: WorkoutPlan, units: WeightUnit = .kg) -> Plan {
            let weeks = plan.weeks.sorted { $0.weekNumber < $1.weekNumber }.map { week in
                let days = week.days.sorted { $0.weekday < $1.weekday }.map { day in
                    let items = day.exercises.sorted { $0.order < $1.order }.map { entry in
                        let hits = entry.exerciseID.flatMap { byID[$0] } ?? byName[entry.exerciseName] ?? normalized[ExerciseRegistry.key(entry.exerciseName)] ?? []
                        let ref = hits.count == 1 ? hits.first.map { reference($0) } : nil
                        // Read only the target marker written by this importer. Keep other notes verbatim.
                        var notes = entry.entryNotes
                        var weight: Double?
                        let lines = notes.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
                        if let line = lines.first, line.hasPrefix("[FitSync target] ") {
                            let parts = line.split(separator: " ")
                            if parts.count == 4, let value = Double(parts[2]), value.isFinite,
                               let unit = WeightUnit(rawValue: String(parts[3])) {
                                weight = (unit.convert(value, to: units) * 1000).rounded() / 1000
                                notes = lines.count == 2 ? String(lines[1]) : ""
                            }
                        }
                        return Item(exercise: ref ?? Reference(name: entry.exerciseName), sets: entry.sets,
                                    reps: entry.reps, restSeconds: entry.restSeconds, weight: weight,
                                    notes: notes.isEmpty ? nil : notes)
                    }
                    return Day(weekday: day.weekday, label: day.label, items: day.isRestDay ? [] : items)
                }
                return Week(focus: week.focus, notes: week.weekNotes.isEmpty ? nil : week.weekNotes, days: days)
            }
            return Plan(title: plan.title, description: plan.planDescription, goal: plan.goal,
                        level: plan.expertise, duration: plan.duration, weeks: weeks)
        }

        func template(_ template: WorkoutTemplate) throws -> Template {
            Template(title: template.title, items: try template.sortedItems.map { item in
                guard let exercise = item.exercise else { throw ExchangeError("Repair the missing exercise in \(template.title).") }
                let target = item.targetSeconds.map { "\($0) sec" } ?? String(item.defaultReps)
                return Item(exercise: reference(exercise), sets: item.defaultSets,
                            reps: target + (item.perSide == true ? " each side" : ""), restSeconds: item.restSeconds)
            })
        }
    }

    static func family(_ title: String) -> String {
        title.replacingOccurrences(of: #" · v[0-9]+$"#, with: "", options: .regularExpression)
    }

    static func nextTitle(_ title: String, taken: inout Set<String>) -> String {
        let base = family(title)
        var candidate = title
        var version = 2
        while !taken.insert(key(candidate)).inserted {
            candidate = "\(base.prefix(150)) · v\(version)"
            version += 1
        }
        return candidate
    }

    @MainActor
    func save(_ choices: [Reference: Choice], in container: ModelContainer, allowNewVersion: Bool = false) throws -> [String] {
        try validate()
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let catalog = Catalog(try context.fetch(FetchDescriptor<Exercise>()))
        var taken = Set(try context.fetch(FetchDescriptor<WorkoutPlan>()).map { Self.key($0.title) })
        var templates = Set(try context.fetch(FetchDescriptor<WorkoutTemplate>()).map { Self.key($0.title) })
        if !allowNewVersion {
            let duplicatePlan = payload.plans?.contains { taken.contains(Self.key($0.title)) } ?? false
            let duplicateTemplate = payload.templates?.contains { templates.contains(Self.key($0.title)) } ?? false
            if duplicatePlan || duplicateTemplate { throw ExchangeError("This title exists. Confirm a new version or change the title.") }
        }
        var resolved = [Reference: Exercise]()
        var added = Set<String>()
        var saved = [String]()
        try LibraryWrite.save(in: context) {
            for ref in references {
                switch choices[ref] ?? .unresolved {
                case .unresolved: throw ExchangeError("Resolve \(ref.name) before saving.")
                case .skip: continue
                case .existing(let id):
                    let hits = catalog.library.filter { $0.id == id }
                    guard hits.count == 1, let exercise = hits.first else { throw ExchangeError("Review \(ref.name) again.") }
                    if type == .plans, catalog.library.filter({ $0.name.caseInsensitiveCompare(exercise.name) == .orderedSame }).count != 1 {
                        throw ExchangeError("The workout launcher needs a unique exercise name. Replace or skip \(exercise.name).")
                    }
                    guard ref.tracking == nil || ref.tracking == exercise.tracking,
                          ref.measurementUnits == nil || ref.measurementUnits == exercise.tracking.units else {
                        throw ExchangeError("Review tracking fields and units for \(exercise.name). They conflict with the library.")
                    }
                    resolved[ref] = exercise
                case .create:
                    guard catalog.candidates(ref).isEmpty, added.insert(ExerciseRegistry.key(ref.name)).inserted else {
                        throw ExchangeError("Duplicate exercise \(ref.name). Select an existing exercise or skip it.")
                    }
                    let exercise = Exercise(id: ref.id ?? UUID(), name: ref.name, primaryMuscle: ref.muscle ?? "",
                                            equipment: ref.equipment ?? "", instructions: ref.instructions ?? "",
                                            isUserCreated: true, exerciseType: ref.type ?? .strength)
                    guard ref.tracking == nil || ref.tracking == exercise.tracking,
                          ref.measurementUnits == nil || ref.measurementUnits == exercise.tracking.units else {
                        throw ExchangeError("Unsupported custom tracking for \(ref.name). Review the exercise type.")
                    }
                    guard !resolved.values.contains(where: { $0.id == exercise.id }) else { throw ExchangeError("Duplicate exercise ID.") }
                    context.insert(exercise)
                    resolved[ref] = exercise
                    saved.append(exercise.name)
                }
            }
            for item in items {
                guard let exercise = resolved[item.exercise] else { continue }
                let rules = exercise.tracking
                if (type == .templates && rules.timed != item.reps.contains(" sec")) ||
                    (item.weight != nil && !rules.load) ||
                    (item.reps.hasSuffix("m") && !rules.supports("distance")) ||
                    (item.reps.contains("each side") && !rules.supports("side") && !exercise.isUserCreated) {
                    throw ExchangeError("Review targets for \(exercise.name). Supported fields: \((rules.required + rules.optional).joined(separator: ", ")).")
                }
            }
            for source in payload.templates ?? [] {
                let template = WorkoutTemplate(title: Self.nextTitle(source.title, taken: &templates))
                context.insert(template)
                for item in source.items {
                    guard let exercise = resolved[item.exercise], let reps = Int(item.reps.prefix(while: { $0.isNumber })) else { continue }
                    let row = TemplateItem(order: template.items.count, defaultSets: item.sets, defaultReps: reps)
                    if item.reps.contains(" sec") {
                        row.targetSeconds = reps
                        row.defaultReps = 0
                    }
                    row.perSide = item.reps.hasSuffix(" each side")
                    row.restSeconds = item.restSeconds
                    row.exercise = exercise
                    template.items.append(row)
                }
                guard !template.items.isEmpty else { throw ExchangeError("Keep at least one exercise per template.") }
                saved.append(template.title)
            }
            for source in payload.plans ?? [] {
                let plan = WorkoutPlan(title: Self.nextTitle(source.title, taken: &taken), description: source.description,
                                       goal: source.goal, expertise: source.level, duration: source.duration)
                context.insert(plan)
                var hasTraining = false
                for index in 0..<source.duration.totalWeeks {
                    let input = source.weeks[index % source.weeks.count]
                    let week = PlanWeek(weekNumber: index + 1, focus: input.focus, notes: input.notes ?? "")
                    plan.weeks.append(week)
                    for row in input.days {
                        let day = PlanDay(weekday: row.weekday, label: row.label)
                        week.days.append(day)
                        for item in row.items {
                            guard let exercise = resolved[item.exercise], let rest = item.restSeconds else { continue }
                            let target = item.weight.map { "[FitSync target] \($0) \(units.rawValue)" }
                            let notes = [target, item.notes].compactMap { $0 }.joined(separator: "\n")
                            day.exercises.append(PlanExerciseEntry(exerciseName: exercise.name, sets: item.sets,
                                reps: item.reps.replacingOccurrences(of: "–", with: "-"), restSeconds: rest, notes: notes, order: day.exercises.count))
                            day.exercises.last?.exerciseID = exercise.id
                            hasTraining = true
                        }
                        day.isRestDay = day.exercises.isEmpty
                    }
                }
                guard hasTraining else { throw ExchangeError("Keep at least one exercise per plan.") }
                saved.append(plan.title)
            }
            guard !saved.isEmpty else { throw ExchangeError("Nothing new to save. Existing exercises were preserved.") }
        }
        return saved
    }
}
