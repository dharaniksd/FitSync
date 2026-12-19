import SwiftData
import UIKit
let schema = Schema([WorkoutSession.self, SessionExercise.self, Exercise.self, SetEntry.self, WorkoutGoal.self, WorkoutPlan.self, AwardArchive.self])
let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)])
let context = ModelContext(container)
let session = WorkoutSession(isFinished: true)
context.insert(session)
let movement = SessionExercise()
context.insert(movement)
movement.session = session
movement.exercise = Exercise(name:"Bench Press", primaryMuscle:"Chest", equipment:"Barbell")
for i in 0..<3 {
    let entry = SetEntry(reps: 5, weight: 50, setType: i == 1 ? .warmup : .working)
    entry.isLogged = i != 2
    context.insert(entry)
    entry.sessionExercise = movement
}
context.insert(WorkoutSession(isFinished: false))
try context.save()
let repo = AwardRepository()
async let parallel = repo.update(container, target: nil, firstDay: 2, favorite: nil, weights: [])
let a = try await repo.update(container, target: nil, firstDay: 2, favorite: nil, weights: [])
let second = try await parallel
print("replay",second.ledger.xp == a.ledger.xp,second.newIDs.isEmpty || a.newIDs.isEmpty)
for metric in [AwardMetric.totalCompletedWorkouts,.totalExternalLoadVolumeKg,.totalCompletedWorkingSets] {
    if let rule = a.catalog.achievements.first(where: { $0.kind == metric }) { print(metric,a.ledger.values[rule.id] ?? -1) }
}
print("awards",a.newIDs,"xp",a.ledger.xp,"art",a.catalog.achievements.filter { UIImage(named:$0.assetName) != nil }.count)
let b = try await repo.update(container, target: nil, firstDay: 2, favorite: "workout_0001", weights: [])
context.delete(session)
try context.save()
let c = try await AwardRepository().update(container, target: nil, firstDay: 2, favorite: nil, weights: [])
print("preserved",c.ledger.xp == a.ledger.xp,c.ledger.favorites,c.newIDs,c.ledger.values["workout_0001"] ?? -1)
let other = try await AwardRepository(account:"other").update(container, target:nil, firstDay:2, favorite:nil, weights:[])
print("separate",other.ledger.xp == 0, other.ledger.favorites.isEmpty)
