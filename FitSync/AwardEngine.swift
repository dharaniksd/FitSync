import Foundation

enum AwardMetric: String, Codable, Sendable {
    case totalCompletedWorkouts = "total_completed_workouts"
    case uniqueActiveDays = "unique_active_days"
    case bestWeeklyGoalStreak = "best_weekly_goal_streak"
    case comebackAfterInactivity = "comeback_after_inactivity"
    case weeklyGoalAfterInactivity = "weekly_goal_after_inactivity"
    case totalExternalLoadVolumeKg = "total_external_load_volume_kg"
    case strengthExerciseCount = "strength_exercise_count"
    case bestLoggedLoadToBodyweightRatio = "best_logged_load_to_bodyweight_ratio"
    case bestUnassistedSetReps = "best_unassisted_set_reps"
    case totalPersonalRecordImprovements = "total_personal_record_improvements"
    case bestRelativeLoadImprovement = "best_relative_load_improvement"
    case repRecordImprovements = "rep_record_improvements"
    case distinctExercisesWithImprovedRecords = "distinct_exercises_with_improved_records"
    case totalCompletedWorkingSets = "total_completed_working_sets"
    case totalCompletedWorkingReps = "total_completed_working_reps"
    case totalWorkoutDurationHours = "total_workout_duration_hours"
    case muscleGroupWorkoutCount = "muscle_group_workout_count"
    case weeksAllMajorMuscleGroups = "weeks_all_major_muscle_groups"
    case bestMuscleGoalStreak = "best_muscle_goal_streak"
    case maxSingleMuscleWorkoutCount = "max_single_muscle_workout_count"
    case completedCardioSessions = "completed_cardio_sessions"
    case bestSingleSessionDistanceKm = "best_single_session_distance_km"
    case totalActivityDistanceKm = "total_activity_distance_km"
    case totalCardioDurationHours = "total_cardio_duration_hours"
    case uniqueCompletedExercises = "unique_completed_exercises"
    case uniqueEquipmentCategories = "unique_equipment_categories"
    case equipmentWorkoutCount = "equipment_workout_count"
    case earlyWorkoutCount = "early_workout_count"
    case weekendWorkoutCount = "weekend_workout_count"
    case completedStretchingSessions = "completed_stretching_sessions"
    case bestRecoveryPlanStreak = "best_recovery_plan_streak"
    case completedPersonalizedGoals = "completed_personalized_goals"
    case completedWorkoutPrograms = "completed_workout_programs"
}

struct AwardRule: Codable, Identifiable, Sendable {
    struct Parameters: Codable, Sendable {
        let exerciseKey, muscleGroup, equipmentCategory: String?
        let beforeLocalHour: Int?
        let activityTypes: [String]?

        var key: String {
            exerciseKey ?? muscleGroup ?? equipmentCategory ?? activityTypes?.sorted().joined(separator: "+") ?? ""
        }

        func valid(for metric: AwardMetric?) -> Bool {
            let count = [exerciseKey, muscleGroup, equipmentCategory, beforeLocalHour.map(String.init),
                         activityTypes?.joined()].compactMap { $0 }.count
            switch metric {
            case .bestLoggedLoadToBodyweightRatio: return count == 1 && ["bench_press","deadlift","squat"].contains(exerciseKey ?? "")
            case .bestUnassistedSetReps: return count == 1 && ["push_up","pull_up"].contains(exerciseKey ?? "")
            case .earlyWorkoutCount: return count == 1 && beforeLocalHour == 7
            case .muscleGroupWorkoutCount: return count == 1 && ["chest","legs","arms","core","glutes","back","shoulders"].contains(muscleGroup ?? "")
            case .equipmentWorkoutCount: return count == 1 && ["bodyweight","dumbbell"].contains(equipmentCategory ?? "")
            case .bestSingleSessionDistanceKm, .totalActivityDistanceKm:
                return count == 1 && activityTypes != nil && ["running","cycling","running+walking"].contains(key)
            case nil: return true
            default: return count == 0
            }
        }
    }
    let id, name, description, category, tier, metric, `operator`, unit, assetName, artworkStatus: String
    let targetValue: Double
    let parameters: Parameters
    let xpReward: Int
    let repeatable, enabled: Bool
    var kind: AwardMetric? { AwardMetric(rawValue: metric) }
}

struct AwardCatalog: Codable, Sendable {
    let schemaVersion: Int
    let achievements: [AwardRule]

    struct Rank: Codable, Sendable {
        let level, minimumXP: Int
        let name: String
    }
    struct Rewards: Codable, Sendable {
        let schemaVersion: Int
        let xpByTier: [String:Int]
        let ranks: [Rank]
        func rank(_ xp: Int) -> Rank? { ranks.last { $0.minimumXP <= xp } }
        func next(_ xp: Int) -> Rank? { ranks.first { $0.minimumXP > xp } }
    }

    static func decode(_ data: Data, rewards: Data) throws -> (AwardCatalog, Rewards) {
        let catalog = try JSONDecoder().decode(Self.self, from: data)
        let config = try JSONDecoder().decode(Rewards.self, from: rewards)
        let rules = catalog.achievements
        guard catalog.schemaVersion == 1, config.schemaVersion == 1,
              rules.count >= 130, Set(rules.map(\.id)).count == rules.count,
              Set(rules.map(\.assetName)).count == rules.count,
              config.ranks.first?.minimumXP == 0,
              config.ranks.enumerated().allSatisfy({ $0.element.level == $0.offset + 1 }),
              (config.ranks.last?.minimumXP ?? 0) <= rules.filter(\.enabled).reduce(0, { $0 + $1.xpReward }),
              zip(config.ranks, config.ranks.dropFirst()).allSatisfy({ $0.minimumXP < $1.minimumXP }),
              rules.allSatisfy({ rule in
                  rule.operator == "gte" && rule.targetValue.isFinite && rule.targetValue > 0 &&
                  !rule.repeatable && rule.parameters.valid(for: rule.kind) &&
                  rule.xpReward > 0 && config.xpByTier[rule.tier] == rule.xpReward &&
                  ["ready","pending"].contains(rule.artworkStatus) &&
                  [rule.id,rule.name,rule.description,rule.assetName,rule.category,rule.unit,rule.metric].allSatisfy { !$0.isEmpty }
              }) else { throw CocoaError(.fileReadCorruptFile) }
        return (catalog,config)
    }
}

struct AwardWorkout: Codable, Equatable, Sendable {
    struct Work: Codable, Equatable, Sendable {
        let exercise: UUID
        let name, muscle, equipment: String
        let cardio: Bool
        let kg, reps, seconds: Double
        var category: String?
        var distance: Int?
        var assisted = false

        var valid: Bool {
            kg.isFinite && kg >= 0 && reps.isFinite && reps >= 0 && seconds.isFinite && seconds >= 0 &&
            (0...1_000_000).contains(distance ?? 0) && (reps > 0 || seconds > 0 || (distance ?? 0) > 0) &&
            (kg * reps).isFinite
        }
    }
    let id: UUID
    let start, end: Date
    let duration: Double
    let sets: [Work]
    var bodyMassKg: Double?
    var distancesKm: [String:Double] = [:]
    var standaloneCardio = false
    var estimatedEnd = false

    var valid: Bool {
        duration.isFinite && duration >= 0 && start.timeIntervalSinceReferenceDate.isFinite &&
        end.timeIntervalSinceReferenceDate.isFinite && end >= start &&
        (duration > 0 || sets.contains(where: \.valid))
    }
}

struct AwardHistory: Equatable, Sendable {
    var workouts: [AwardWorkout] = []
    var resume: AwardRollup?
    var keepRollup = false
    var goals: [UUID:Date] = [:]
    var programs: [UUID:Date] = [:]
    var estimatedPrograms: Set<UUID> = []
    // Dated evidence supplied by integrations, never inferred from current settings.
    var weeklyTargets: [Date:Int] = [:]
    var majorGroups: [Date:Set<String>] = [:]
    var muscleTargets: [Date:[String:Int]] = [:]
    var recoveryWeeks: [Date:Bool] = [:]
}

struct AwardLedger: Codable, Sendable, Equatable {
    struct Grant: Codable, Sendable, Equatable {
        let earnedAt, detectedAt: Date
        let event: UUID?
        let version, xp: Int
        // Older grants retain their recorded date. Never display a derived end as an exact unlock.
        var estimatedDate: Bool?

        var qualificationDate: Date? { estimatedDate == true ? nil : earnedAt }
        func isRecent(at now: Date) -> Bool {
            guard let qualificationDate else { return false }
            return (0..<60).contains(now.timeIntervalSince(qualificationDate))
        }
    }
    var rollup: AwardRollup?
    var firstWeekday = 2
    var zone = TimeZone.current.identifier
    var targets: [Date:Int] = [:]
    var grants: [String:Grant] = [:]
    var values: [String:Double] = [:]
    // Missing in legacy payloads. Favorites remain independent and unlimited.
    var featured: [String]?
    var plans: [Date: TrophyPlan]?
    var recoveryResults: [Date: Bool]?

    mutating func prioritizeFeature(_ id: String) {
        guard grants[id] != nil, var pins = featured, pins.contains(id) else { return }
        pins.removeAll { $0 == id }
        featured = [id] + pins
    }

    mutating func toggleFeatured(_ id: String) {
        guard grants[id] != nil else { return }
        var selection = featured ?? []
        if selection.contains(id) {
            selection.removeAll { $0 == id }
        } else if selection.count < 5 {
            selection.append(id)
        }
        featured = selection.isEmpty ? nil : selection
    }

    var favorites: Set<String> = []
    var records: Set<String> = []
    var xp: Int { grants.values.reduce(0) { $0 + $1.xp } }
}

protocol AwardEvaluating: Sendable {
    func evaluate(_ history: AwardHistory, catalog: AwardCatalog, prior: AwardLedger, now: Date) -> AwardLedger
}

struct RecordKey: Codable, Hashable, Sendable {
    let exercise: UUID
    let equipment: String
    let context: Double
}

// Only intermediate history batches retain this cursor. Final grants commit together.
struct AwardRollup: Codable, Equatable, Sendable {
    var values = [AwardMetric:[String:Double]]()
    var seen = Set<UUID>(), exercises = Set<UUID>(), improved = Set<UUID>(), gear = Set<String>()
    var days = Set<Date>(), weeklyDays = [Date:Set<Date>]()
    var gaps = [Date:Double](), previous: Date?
    var muscles = [Date:[String:Int]]()
    var loads = [RecordKey:Double](), repetitions = [RecordKey:Double]()
    var qualified = [AwardMetric:Set<Date>]()
}

struct AwardEngine: AwardEvaluating {
    func evaluate(_ history: AwardHistory, catalog: AwardCatalog, prior: AwardLedger, now: Date) -> AwardLedger {
        var ledger = prior
        let resumed = history.resume ?? AwardRollup()
        ledger.rollup = nil
        if history.resume == nil {
            ledger.values = [:]
            ledger.records = []
        }
        var cal = Calendar(identifier: .iso8601)
        cal.firstWeekday = ledger.firstWeekday
        cal.timeZone = TimeZone(identifier: ledger.zone) ?? .gmt
        func week(_ date: Date) -> Date { cal.dateInterval(of: .weekOfYear, for: date)?.start ?? date }
        let rules = catalog.achievements.filter { $0.enabled && $0.kind != nil }
        let registry = Dictionary(grouping: rules, by: { $0.metric + ":" + $0.parameters.key })
        var values = resumed.values
        var changed = Set<AwardMetric>()
        func add(_ kind: AwardMetric, _ amount: Double = 1, key: String = "") {
            values[kind, default: [:]][key, default: 0] += amount
            changed.insert(kind)
        }
        func best(_ kind: AwardMetric, _ amount: Double, key: String = "") {
            if let old = values[kind]?[key], old >= amount { return }
            values[kind, default: [:]][key] = amount
            changed.insert(kind)
        }
        // Unsupported metrics stay nil until their specific evidence arrives.
        for rule in rules where history.resume == nil {
            guard let kind = rule.kind else { continue }
            switch kind {
            case .bestLoggedLoadToBodyweightRatio, .totalActivityDistanceKm, .bestSingleSessionDistanceKm,
                 .bestMuscleGoalStreak, .weeksAllMajorMuscleGroups, .bestRecoveryPlanStreak,
                 .bestWeeklyGoalStreak, .weeklyGoalAfterInactivity: continue
            default: ledger.values[rule.id] = 0
            }
        }
        func capture(_ date: Date, _ source: UUID?, estimated: Bool = false) {
            for kind in changed {
                for (key,current) in values[kind] ?? [:] {
                    for rule in registry[kind.rawValue + ":" + key] ?? [] {
                        ledger.values[rule.id] = current
                        if current >= rule.targetValue && ledger.grants[rule.id] == nil {
                            ledger.grants[rule.id] = .init(earnedAt: date, detectedAt: now, event: source,
                                                          version: catalog.schemaVersion, xp: rule.xpReward,
                                                          estimatedDate: estimated ? true : nil)
                        }
                    }
                }
            }
            changed.removeAll(keepingCapacity: true)
        }
        var seen = resumed.seen, exercises = resumed.exercises, improved = resumed.improved, gear = resumed.gear
        var days = resumed.days, weeklyDays = resumed.weeklyDays
        var gaps = resumed.gaps, previous = resumed.previous
        var muscles = resumed.muscles, loads = resumed.loads, repetitions = resumed.repetitions
        var qualified = resumed.qualified
        func qualify(_ kind: AwardMetric, _ monday: Date) {
            guard qualified[kind,default: []].insert(monday).inserted else { return }
            var count = 1, cursor = monday
            while let last = cal.date(byAdding: .weekOfYear, value: -1, to: cursor),
                  qualified[kind]?.contains(last) == true {
                count += 1
                cursor = last
            }
            best(kind,Double(count))
        }
        let targets = prior.targets.sorted { $0.key < $1.key }
        let explicit = history.weeklyTargets.sorted { $0.key < $1.key }
        if !targets.isEmpty || explicit.contains(where: { $0.value > 0 }) {
            add(.bestWeeklyGoalStreak,0)
            add(.weeklyGoalAfterInactivity,0)
        }
        for workout in history.workouts.sorted(by: { ($0.end,$0.id.uuidString) < ($1.end,$1.id.uuidString) })
        where workout.valid && seen.insert(workout.id).inserted {
            let day = cal.startOfDay(for: workout.start), monday = week(day)
            add(.totalCompletedWorkouts)
            if workout.duration.isFinite && workout.duration > 0 { add(.totalWorkoutDurationHours, workout.duration / 3600) }
            if cal.component(.hour, from: workout.start) < 7 { add(.earlyWorkoutCount) }
            if [1,7].contains(cal.component(.weekday, from: day)) { add(.weekendWorkoutCount) }
            if days.insert(day).inserted {
                add(.uniqueActiveDays)
                weeklyDays[monday,default: []].insert(day)
                if let previous {
                    let gap = Double((cal.dateComponents([.day], from: previous, to: day).day ?? 1) - 1)
                    gaps[monday] = max(gaps[monday] ?? 0,gap)
                    best(.comebackAfterInactivity,gap)
                }
                previous = day
            }
            let documented = explicit.last(where: { $0.key <= workout.end })?.value ?? 0
            let goal = documented > 0 ? documented : targets.last(where: { $0.key <= workout.end })?.value ?? 0
            if goal > 0,
               (weeklyDays[monday]?.count ?? 0) >= goal {
                qualify(.bestWeeklyGoalStreak,monday)
                best(.weeklyGoalAfterInactivity,gaps[monday] ?? 0)
            }
            for (mode,km) in workout.distancesKm where km.isFinite && km > 0 {
                add(.totalActivityDistanceKm,km,key: mode)
                best(.bestSingleSessionDistanceKm,km,key: mode)
                if ["running","walking"].contains(mode) { best(.bestSingleSessionDistanceKm,km,key: "running+walking") }
            }
            var groups = Set<String>(), used = Set<String>(), strength = Set<UUID>()
            var cardio = workout.standaloneCardio, stretching = false
            if cardio && workout.duration.isFinite && workout.duration > 0 {
                add(.totalCardioDurationHours, workout.duration / 3600)
            }
            var sessionLoads = [RecordKey:Double](), sessionReps = [RecordKey:Double]()
            for item in workout.sets where item.valid {
                exercises.insert(item.exercise)
                add(.totalCompletedWorkingSets)
                if let equipment = Self.equipment[item.equipment] { used.insert(equipment) }
                if let group = Self.group[item.muscle] { groups.insert(group) }
                if ["stretch", "mobility"].contains(item.category ?? "") || ["stretching","mobility"].contains(item.name) { stretching = true; continue }
                if item.cardio {
                    cardio = true
                    add(.totalCardioDurationHours,max(0,item.seconds) / 3600)
                    continue
                }
                if let category = item.category, category != "strength" { continue }
                strength.insert(item.exercise)
                guard item.reps > 0 else { continue }
                add(.totalCompletedWorkingReps,item.reps)
                guard !item.assisted, !item.name.contains("assisted"), !item.equipment.contains("assisted") else { continue }
                let kg = item.equipment == "bodyweight" ? 0 : item.kg
                add(.totalExternalLoadVolumeKg,kg * item.reps)
                if let move = Self.moves[item.name] {
                    best(.bestUnassistedSetReps,item.reps,key: move)
                    if item.equipment == "barbell", let mass = workout.bodyMassKg, mass.isFinite, mass > 0, kg > 0 {
                        best(.bestLoggedLoadToBodyweightRatio,kg / mass,key: move)
                    }
                }
                let loadKey = RecordKey(exercise: item.exercise,equipment: item.equipment,context: item.reps)
                let repKey = RecordKey(exercise: item.exercise,equipment: item.equipment,context: kg)
                if kg > 0 { sessionLoads[loadKey] = max(kg,sessionLoads[loadKey] ?? 0) }
                sessionReps[repKey] = max(item.reps,sessionReps[repKey] ?? 0)
            }
            func record(_ key: RecordKey, _ type: String) {
                let id = "\(workout.id)/\(key.exercise)/\(type)"
                if ledger.records.insert(id).inserted {
                    add(.totalPersonalRecordImprovements)
                    if type == "reps" { add(.repRecordImprovements) }
                    improved.insert(key.exercise)
                }
            }
            for (key,load) in sessionLoads {
                if let old = loads[key], load > old {
                    record(key,"load")
                    best(.bestRelativeLoadImprovement,(load - old) / old)
                }
                loads[key] = max(load,loads[key] ?? 0)
            }
            for (key,reps) in sessionReps {
                if let old = repetitions[key], reps > old { record(key,"reps") }
                repetitions[key] = max(reps,repetitions[key] ?? 0)
            }
            if stretching { add(.completedStretchingSessions) }
            if cardio { add(.completedCardioSessions) }
            add(.strengthExerciseCount,Double(strength.count))
            best(.distinctExercisesWithImprovedRecords,Double(improved.count))
            best(.uniqueCompletedExercises,Double(exercises.count))
            gear.formUnion(used)
            best(.uniqueEquipmentCategories,Double(gear.count))
            for key in used { add(.equipmentWorkoutCount,key: key) }
            for key in groups {
                muscles[monday,default: [:]][key,default: 0] += 1
                add(.muscleGroupWorkoutCount,key: key)
                best(.maxSingleMuscleWorkoutCount,values[.muscleGroupWorkoutCount]?[key] ?? 0)
            }
            let trained = muscles[monday] ?? [:]
            if let required = history.majorGroups[monday], !required.isEmpty {
                add(.weeksAllMajorMuscleGroups,0)
                if required.isSubset(of: trained.keys) && qualified[.weeksAllMajorMuscleGroups,default: []].insert(monday).inserted {
                    add(.weeksAllMajorMuscleGroups)
                }
            }
            if let goals = history.muscleTargets[monday], !goals.isEmpty {
                add(.bestMuscleGoalStreak,0)
                if goals.allSatisfy({ $0.value > 0 && trained[$0.key,default: 0] >= $0.value }) { qualify(.bestMuscleGoalStreak,monday) }
            }
            capture(workout.end,workout.id,estimated: workout.estimatedEnd)
        }
        if history.keepRollup {
            ledger.rollup = AwardRollup(values: values, seen: seen, exercises: exercises, improved: improved,
                                        gear: gear, days: days, weeklyDays: weeklyDays, gaps: gaps, previous: previous,
                                        muscles: muscles, loads: loads, repetitions: repetitions, qualified: qualified)
            return ledger
        }
        for (date,met) in history.recoveryWeeks.sorted(by: { $0.key < $1.key }) {
            add(.bestRecoveryPlanStreak,0)
            if met { qualify(.bestRecoveryPlanStreak,week(date)) }
            capture(date,nil)
        }
        for (metric,events) in [(AwardMetric.completedPersonalizedGoals,history.goals),(.completedWorkoutPrograms,history.programs)] {
            for (id,date) in events.sorted(by: { ($0.value,$0.key.uuidString) < ($1.value,$1.key.uuidString) }) {
                add(metric)
                capture(date, id, estimated: metric == .completedWorkoutPrograms && history.estimatedPrograms.contains(id))
            }
        }
        capture(now,nil)
        return ledger
    }

    static let moves = ["pull-up":"pull_up","pull-ups":"pull_up","push-up":"push_up","push-ups":"push_up",
                        "bench press":"bench_press","barbell back squat":"squat","deadlift":"deadlift"]
    static let group = ["chest":"chest","back":"back","traps":"back","shoulders":"shoulders","biceps":"arms",
                        "triceps":"arms","arms":"arms","legs":"legs","quads":"legs","quadriceps":"legs",
                        "hamstrings":"legs","calves":"legs","quads/glutes":"legs","core":"core","core/cardio":"core",
                        "abs":"core","glutes":"glutes"]
    static let equipment = ["bodyweight":"bodyweight","pull-up bar":"bodyweight","dumbbell":"dumbbell",
                            "dumbbells":"dumbbell","barbell":"barbell","ez bar":"barbell","machine":"machine",
                            "cable machine":"cable","cable":"cable","kettlebell":"kettlebell","cardio machine":"cardio",
                            "bicycle":"bicycle","pec deck machine":"machine","hack squat machine":"machine",
                            "assisted dip machine":"machine","assisted pull-up machine":"machine","sled":"sled",
                            "jump rope":"rope","ropes":"rope","agility ladder":"ladder"]
}

extension AwardEngine {
    // Resolve only unambiguous activities from the canonical library.
    static func distanceMode(_ name: String) -> String? {
        switch name.lowercased() {
        case "walking", "walk", "indoor walk", "outdoor walk", "brisk walking", "treadmill walk", "incline treadmill walk": "walking"
        case "running", "indoor run", "outdoor run", "jogging", "trail running", "hill running", "treadmill run", "sprinting": "running"
        case "cycling", "indoor cycling", "outdoor cycling", "cycling (outdoor)", "cycling (cardio)", "stationary bike", "spin cycling", "recumbent cycling": "cycling"
        default: nil
        }
    }
}

extension AwardLedger {
    func recommendations(in catalog: AwardCatalog, preferredCategory: String? = nil) -> [AwardRule] {
        let allowed: Set<AwardMetric> = [
            .totalCompletedWorkouts, .uniqueActiveDays, .uniqueCompletedExercises,
            .uniqueEquipmentCategories, .completedStretchingSessions, .equipmentWorkoutCount,
            .totalPersonalRecordImprovements, .distinctExercisesWithImprovedRecords,
            .completedCardioSessions, .totalWorkoutDurationHours
        ]
        var candidates: [(rule: AwardRule, score: Double)] = []
        for rule in catalog.achievements {
            guard rule.enabled, grants[rule.id] == nil, let kind = rule.kind, allowed.contains(kind),
                  let current = values[rule.id], current.isFinite, current > 0, current < rule.targetValue else { continue }
            let remaining = rule.targetValue - current
            let progress = current / rule.targetValue
            guard progress >= 0.5 || remaining <= 5 else { continue }
            let score = progress + 0.15 / (1 + remaining) + (rule.category == preferredCategory ? 0.08 : 0)
            candidates.append((rule, score))
        }
        candidates.sort { $0.score == $1.score ? $0.rule.id < $1.rule.id : $0.score > $1.score }
        var categories = Set<String>()
        return Array(candidates.map(\.rule).filter { categories.insert($0.category).inserted }.prefix(5))
    }
}

struct TrophyPlan: Codable, Equatable, Sendable {
    var muscles: [String: Int] = [:]
    var recovery = ""
}

enum TrophyPlanChange: Sendable {
    case schedule(TrophyPlan)
    case confirm(week: Date, followed: Bool)
}

extension AwardLedger {
    var awardCalendar: Calendar {
        var calendar = Calendar(identifier: .iso8601)
        calendar.firstWeekday = firstWeekday
        calendar.timeZone = TimeZone(identifier: zone) ?? .gmt
        return calendar
    }

    func plan(for week: Date) -> TrophyPlan? {
        plans?.filter { $0.key <= week }.max { $0.key < $1.key }?.value
    }

    mutating func apply(_ change: TrophyPlanChange, now: Date) {
        let calendar = awardCalendar
        guard let current = calendar.dateInterval(of: .weekOfYear, for: now) else { return }
        switch change {
        case .schedule(let plan):
            var versions = plans ?? [:]
            versions[current.end] = plan
            plans = versions
        case .confirm(let week, let followed):
            guard week < current.start, calendar.dateInterval(of: .weekOfYear, for: week)?.start == week,
                  let plan = plan(for: week), !plan.recovery.isEmpty else { return }
            var results = recoveryResults ?? [:]
            results[week] = followed
            recoveryResults = results
        }
    }

    func addPlanEvidence(to history: inout AwardHistory) {
        let calendar = awardCalendar
        for workout in history.workouts {
            guard let week = calendar.dateInterval(of: .weekOfYear, for: workout.start)?.start,
                  let plan = plan(for: week), !plan.muscles.isEmpty else { continue }
            history.muscleTargets[week] = plan.muscles
            history.majorGroups[week] = Set(plan.muscles.keys)
        }
        for (week, followed) in recoveryResults ?? [:] {
            // The last instant of the completed week is the earliest qualifying date.
            if let end = calendar.dateInterval(of: .weekOfYear, for: week)?.end {
                history.recoveryWeeks[end.addingTimeInterval(-1)] = followed
            }
        }
    }
}
