import Testing
import Foundation
@testable import Awards

private let root = URL(fileURLWithPath: ProcessInfo.processInfo.environment["GYM_RESOURCES"] ?? "FitSync")
private func load() throws -> (AwardCatalog,AwardCatalog.Rewards) {
    try AwardCatalog.decode(Data(contentsOf: root.appendingPathComponent("achievements.json")),
                            rewards: Data(contentsOf: root.appendingPathComponent("xp_ranks.json")))
}
private let start = Date(timeIntervalSince1970: 1_710_000_000)
private func session(_ index: Int, sets: [AwardWorkout.Work] = []) -> AwardWorkout {
    let date = start.addingTimeInterval(Double(index) * 86400)
    return AwardWorkout(id: UUID(), start: date, end: date, duration: 3600, sets: sets)
}
private func run(_ history: AwardHistory, _ prior: AwardLedger = AwardLedger()) throws -> AwardLedger {
    AwardEngine().evaluate(history,catalog: try load().0,prior: prior,now: start)
}
private func value(_ state: AwardLedger, _ metric: AwardMetric, key: String = "") throws -> Double? {
    let rule = try #require(load().0.achievements.first { $0.kind == metric && $0.parameters.key == key })
    return state.values[rule.id]
}

@Test func catalogAndRanks() throws {
    let (catalog,rewards) = try load()
    let all = catalog.achievements
    #expect(all.count == 130)
    #expect(all.allSatisfy { $0.kind != nil })
    #expect(all.reduce(0) { $0 + $1.xpReward } == 40250)
    let art = all.filter { FileManager.default.fileExists(atPath: root.appendingPathComponent("Assets.xcassets/\($0.assetName).imageset/\($0.assetName).png").path) }
    #expect(art.count == all.count)
    #expect(art.allSatisfy { $0.artworkStatus == "ready" })
    #expect(rewards.rank(249)?.level == 1)
    #expect(rewards.rank(250)?.level == 2)
    #expect(rewards.rank(40250)?.level == 100)
    #expect(rewards.ranks.count == 100)
    #expect(rewards.next(20000) == nil)
    for rank in rewards.ranks {
        #expect(rewards.rank(rank.minimumXP)?.level == rank.level)
        #expect(rewards.rank(rank.minimumXP - 1)?.level ?? 0 == rank.level - 1)
    }
    #expect(rewards.next(100000) == nil)
}

@Test func backfill() throws {
    let empty = try run(.init())
    #expect(empty.xp == 0)
    let workouts = (0...50).map { session($0) }
    let first = try run(.init(workouts: Array(workouts.prefix(24)) + [workouts[0]]))
    #expect(first.grants["workout_0025"] == nil)
    let result = try run(.init(workouts: workouts.reversed()),first)
    #expect(result.grants["workout_0025"]?.earnedAt == workouts[24].end)
    #expect(result.grants["workout_0050"]?.event == workouts[49].id)
    let saved = try JSONDecoder().decode(AwardLedger.self,from: JSONEncoder().encode(result))
    let replay = try run(.init(workouts: workouts),saved)
    #expect(result == replay)
    let edited = try run(.init(),replay)
    #expect(edited.xp == result.xp)
    #expect(edited.values["workout_0001"] == 0)
}

@Test func comparableRecords() throws {
    let id = UUID()
    func set(_ kg: Double, _ reps: Double) -> AwardWorkout.Work {
        .init(exercise: id,name: "bench press",muscle: "chest",equipment: "barbell",cardio: false,kg: kg,reps: reps,seconds: 0)
    }
    let first = session(0,sets: [set(50,5),set(55,5)])
    let second = session(0,sets: [set(55,5)])
    let third = session(2,sets: [set(60,5),set(65,5),set(55,6)])
    let result = try run(.init(workouts: [first,second,third]))
    #expect(try value(result,.uniqueActiveDays) == 2)
    #expect(try value(result,.totalPersonalRecordImprovements) == 2)
    #expect(try value(result,.repRecordImprovements) == 1)
    #expect(try value(result,.bestLoggedLoadToBodyweightRatio,key: "bench_press") == nil)
    #expect(try value(result,.totalExternalLoadVolumeKg) == 1755)
}

@Test func datedEvidence() throws {
    var prior = AwardLedger()
    prior.zone = "America/Halifax"
    var history = AwardHistory(workouts: [session(0),session(7),session(14),session(50)])
    history.weeklyTargets = [start:1,start.addingTimeInterval(8*86400):2]
    history.workouts[0].distancesKm = ["cycling":52,"walking":4,"running":2]
    let result = try run(history,prior)
    #expect(try value(result,.bestWeeklyGoalStreak) == 2)
    #expect(try value(result,.comebackAfterInactivity) == 35)
    #expect(try value(result,.bestSingleSessionDistanceKm,key: "running") == 2)
    #expect(try value(result,.bestSingleSessionDistanceKm,key: "running+walking") == 4)
    #expect(try value(result,.bestRecoveryPlanStreak) == nil)
}

@Test func personalizedWeeksAndAssistance() throws {
    var calendar = Calendar(identifier: .iso8601)
    calendar.timeZone = .gmt
    var prior = AwardLedger()
    prior.zone = "GMT"
    var history = AwardHistory()
    let id = UUID()
    for n in 0..<4 {
        var workout = session(7*n,sets: [
            .init(exercise: id,name: "bench press",muscle: "chest",equipment: "barbell",cardio: false,kg: 80,reps: 5,seconds: 0),
            .init(exercise: UUID(),name: "assisted pull-up",muscle: "back",equipment: "assisted pull-up machine",cardio: false,kg: 40,reps: 10,seconds: 0),
            .init(exercise: UUID(),name: "running",muscle: "unknown",equipment: "unknown",cardio: true,kg: 0,reps: 0,seconds: 900)
        ])
        workout.bodyMassKg = 80
        history.workouts.append(workout)
        let week = try #require(calendar.dateInterval(of: .weekOfYear,for: workout.start)?.start)
        history.recoveryWeeks[week] = true
        history.majorGroups[week] = ["chest","back"]
        history.muscleTargets[week] = ["back":1]
    }
    let result = try run(history,prior)
    #expect(try value(result,.totalExternalLoadVolumeKg) == 1600)
    #expect(try value(result,.bestLoggedLoadToBodyweightRatio,key: "bench_press") == 1)
    #expect(try value(result,.bestUnassistedSetReps,key: "pull_up") == 0)
    #expect(try value(result,.totalCardioDurationHours) == 1)
    #expect(try value(result,.uniqueEquipmentCategories) == 2)
    #expect(try value(result,.weeksAllMajorMuscleGroups) == 4)
    #expect(try value(result,.bestRecoveryPlanStreak) == 4)
    #expect(try value(result,.bestMuscleGoalStreak) == 4)
}

@Test func invalidAndUnknownRules() throws {
    let data = try String(contentsOf: root.appendingPathComponent("achievements.json"), encoding: .utf8)
    let rewards = try Data(contentsOf: root.appendingPathComponent("xp_ranks.json"))
    let bad = data.replacingOccurrences(of: "workout_0005",with: "workout_0001")
    #expect(throws: CocoaError.self) { try AwardCatalog.decode(Data(bad.utf8),rewards: rewards) }
    let future = data.replacingOccurrences(of: "total_completed_workouts",with: "future_metric")
    let catalog = try AwardCatalog.decode(Data(future.utf8),rewards: rewards).0
    let result = AwardEngine().evaluate(.init(workouts:[session(0)]),catalog: catalog,prior: .init(),now: start)
    #expect(result.values["workout_0001"] == nil)
    #expect(result.grants["workout_0001"] == nil)
}

@Test func delayedDistanceAndRestart() throws {
    var first = session(0)
    first.distancesKm = ["running": 0.999]
    let later = session(2)
    let initial = try run(.init(workouts: [later, first, later]))
    #expect(initial.grants["cardio_distance_001000m"] == nil)
    first.distancesKm = ["running": 1]
    let history = AwardHistory(workouts: [later, first, first])
    let saved = try run(history, initial)
    #expect(saved.grants["cardio_distance_001000m"]?.earnedAt == first.end)
    let restored = try JSONDecoder().decode(AwardLedger.self, from: JSONEncoder().encode(saved))
    #expect(try run(history, restored) == saved)
    #expect(AwardEngine.distanceMode("Walking Lunge") == nil)
    #expect(AwardEngine.distanceMode("Treadmill Run") == "running")
}

@Test func legacyShowcase() throws {
    let history = AwardHistory(workouts: (0..<50).map { session($0) })
    let before = try run(history)
    let bytes = try JSONEncoder().encode(before)
    var ledger = try JSONDecoder().decode(AwardLedger.self, from: bytes)
    #expect(ledger.featured == nil)
    ledger.toggleFeatured("locked")
    #expect(ledger.featured == nil)
    for id in ledger.grants.keys.sorted() { ledger.toggleFeatured(id) }
    #expect(ledger.featured?.count == 5)
    let reopened = try JSONDecoder().decode(AwardLedger.self, from: JSONEncoder().encode(ledger))
    #expect(reopened == ledger)
    #expect(reopened.grants == before.grants)
    #expect(reopened.xp == before.xp)
}

@Test func relevantMilestones() throws {
    let catalog = try load().0
    var ledger = AwardLedger()
    #expect(ledger.recommendations(in: catalog).isEmpty)
    ledger.values = ["workout_0005": 4, "workout_0010": 6, "active_days_0007": 5,
                     "strength_bench_press_050pct": 0.49, "workout_0100": 1]
    #expect(ledger.recommendations(in: catalog).map(\.id) == ["workout_0005", "active_days_0007"])
    ledger.grants["workout_0005"] = .init(earnedAt: start, detectedAt: start, event: nil, version: 1, xp: 50)
    #expect(ledger.recommendations(in: catalog).first?.id == "active_days_0007")
}

@Test func scheduledEvidenceStartsNextWeek() throws {
    var ledger = AwardLedger()
    ledger.zone = "America/Halifax"
    let plan = TrophyPlan(muscles: ["chest": 1], recovery: "Rest on Friday")
    ledger.apply(.schedule(plan), now: start)
    let calendar = ledger.awardCalendar
    let week = try #require(calendar.dateInterval(of: .weekOfYear, for: start))
    #expect(ledger.plan(for: week.start) == nil)
    ledger.apply(.confirm(week: week.end, followed: true), now: start)
    #expect(ledger.recoveryResults == nil)
    var history = AwardHistory()
    let exercise = UUID()
    for index in 0..<4 {
        let date = try #require(calendar.date(byAdding: .weekOfYear, value: index, to: week.end))
        let end = try #require(calendar.dateInterval(of: .weekOfYear, for: date)?.end)
        ledger.apply(.confirm(week: date, followed: true), now: end)
        let set = AwardWorkout.Work(exercise: exercise, name: "bench press", muscle: "chest",
                                    equipment: "barbell", cardio: false, kg: 10, reps: 5, seconds: 0)
        history.workouts.append(.init(id: UUID(), start: date, end: date.addingTimeInterval(600), duration: 600, sets: [set]))
    }
    ledger.addPlanEvidence(to: &history)
    let now = try #require(calendar.date(byAdding: .weekOfYear, value: 4, to: week.end))
    let state = AwardEngine().evaluate(history, catalog: try load().0, prior: ledger, now: now)
    #expect(state.grants["recovery_goal_4"]?.earnedAt == now.addingTimeInterval(-1))
    #expect(state.grants["muscle_balance_4"] != nil)
    #expect(state.grants["muscle_full_body_week"] != nil)
    #expect(try JSONDecoder().decode(AwardLedger.self, from: JSONEncoder().encode(state)) == state)
}

@Test func topLevelReachableFromWorkoutEvidence() throws {
    // Synthetic lifetime replay without Health permissions, recovery or weekly targets.
    let strength = AwardWorkout.Work(exercise: UUID(), name: "bench press", muscle: "chest",
                                    equipment: "barbell", cardio: false, kg: 50, reps: 10, seconds: 0)
    let cardio = AwardWorkout.Work(exercise: UUID(), name: "running", muscle: "legs",
                                  equipment: "bodyweight", cardio: true, kg: 0, reps: 0, seconds: 1800)
    let sets = Array(repeating: strength, count: 6) + [cardio]
    let workouts = (0..<2000).map { index in
        var workout = session(index * 3, sets: sets)
        workout.distancesKm = ["running": 5]
        return workout
    }
    let (catalog, rewards) = try load()
    let result = AwardEngine().evaluate(.init(workouts: workouts), catalog: catalog, prior: .init(), now: .distantFuture)
    #expect(rewards.rank(result.xp)?.level == 100)
}

@Test func mobilityIsNeitherCardioNorLoadedStrength() throws {
    let work = AwardWorkout.Work(exercise: UUID(), name: "adductor rock back", muscle: "adductors",
                                 equipment: "bodyweight", cardio: false, kg: 20, reps: 10, seconds: 30, category: "mobility")
    let history = AwardHistory(workouts: [session(1, sets: [work])])
    let first = try run(history)
    #expect(try value(first, .strengthExerciseCount) == 0)
    #expect(try value(first, .completedCardioSessions) == 0)
    #expect(try value(first, .totalExternalLoadVolumeKg) == 0)
    #expect(try run(history, first).xp == first.xp)
}

@Test func invalidWorkoutEvidenceDoesNotQualify() throws {
    let bad = AwardWorkout.Work(exercise: UUID(), name: "press", muscle: "chest", equipment: "barbell",
                                cardio: false, kg: 10, reps: .infinity, seconds: 0)
    let workouts = [Double.nan, -1, 0].map {
        AwardWorkout(id: UUID(), start: start, end: start, duration: $0, sets: [bad])
    }
    let result = try run(.init(workouts: workouts))
    #expect(result.grants.isEmpty)
    #expect(result.xp == 0)
}

@Test func assistanceFlagOverridesMisleadingLabel() throws {
    let set = AwardWorkout.Work(exercise: UUID(), name: "pull-up", muscle: "back", equipment: "machine",
                                cardio: false, kg: 45, reps: 12, seconds: 0, assisted: true)
    let result = try run(.init(workouts: [session(0, sets: [set])]))
    #expect(try value(result, .totalExternalLoadVolumeKg) == 0)
    #expect(try value(result, .bestUnassistedSetReps, key: "pull_up") == 0)
    #expect(result.records.isEmpty)
}

@Test func estimatedDateDoesNotTriggerLiveCelebration() throws {
    var workout = session(0)
    workout.estimatedEnd = true
    let first = try run(.init(workouts: [workout]))
    let grant = try #require(first.grants["workout_0001"])
    #expect(grant.qualificationDate == nil)
    #expect(!grant.isRecent(at: start))
    let replay = try run(.init(workouts: [workout, workout]), first)
    #expect(replay == first)
    let exact = AwardLedger.Grant(earnedAt: start, detectedAt: start, event: nil, version: 1, xp: 50)
    #expect(!exact.isRecent(at: start.addingTimeInterval(-1)))
    #expect(exact.isRecent(at: start))
    #expect(!exact.isRecent(at: start.addingTimeInterval(60)))
}

@Test func reorderPreservesGrantsAndRank() throws {
    var ledger = try run(.init(workouts: (0..<51).map { session($0) }))
    let ids = ledger.grants.keys.sorted().prefix(5)
    for id in ids { ledger.toggleFeatured(id) }
    let prior = ledger
    let last = try #require(ids.last)
    ledger.prioritizeFeature("not-earned")
    #expect(ledger == prior)
    ledger.prioritizeFeature(last)
    #expect(ledger.featured?.first == last)
    #expect(ledger.grants == prior.grants)
    #expect(ledger.xp == prior.xp)
    let reopened = try JSONDecoder().decode(AwardLedger.self, from: JSONEncoder().encode(ledger))
    #expect(reopened == ledger)
}

@Test func simultaneousTierReplayAndDeletion() throws {
    let sessions = (0..<50).map { session($0) }
    let first = try run(.init(workouts: sessions))
    let ids = ["workout_0001", "workout_0005", "workout_0010", "workout_0025", "workout_0050"]
    #expect(ids.allSatisfy { first.grants[$0] != nil })
    let repeated = try run(.init(workouts: sessions + sessions), first)
    #expect(repeated == first)
    let edited = try run(.init(workouts: [sessions[0]]), repeated)
    #expect(edited.values["workout_0050"] == 1)
    #expect(edited.grants == first.grants)
    #expect(edited.xp == first.xp)
}

@Test func datedProgramAndGoalReplay() throws {
    let id = UUID()
    var evidence = AwardHistory()
    evidence.goals[UUID()] = start
    evidence.programs[id] = start
    evidence.estimatedPrograms.insert(id)
    let first = try run(evidence)
    #expect(try value(first, .completedWorkoutPrograms) == 1)
    #expect(try value(first, .completedPersonalizedGoals) == 1)
    let rule = try #require(load().0.achievements.first { $0.kind == .completedWorkoutPrograms && $0.targetValue == 1 })
    let grant = try #require(first.grants[rule.id])
    #expect(grant.qualificationDate == nil)
    #expect(try run(evidence, first) == first)
}
