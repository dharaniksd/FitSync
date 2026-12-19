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
    #expect(art.count == 19)
    #expect(art.allSatisfy { $0.artworkStatus == "ready" })
    #expect(all.filter { $0.artworkStatus == "pending" }.count == 111)
    #expect(rewards.rank(249)?.level == 1)
    #expect(rewards.rank(250)?.level == 2)
    #expect(rewards.rank(40250)?.level == 8)
    #expect(rewards.rank(50000)?.level == 9)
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
