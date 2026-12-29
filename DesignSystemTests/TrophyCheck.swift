// RunCodeSnippet in AwardViews.swift. No HealthKit queries or production writes.
import SwiftData
import Foundation
enum TrophyFailure: Error { case failed(String) }
func check(_ ok: Bool, _ name: String) throws {
    guard ok else { throw TrophyFailure.failed(name) }
    print("PASS", name)
}
try check(!AwardArt.motionAllowed(interactive: true, celebrate: true, reduced: true), "Reduce Motion suppresses tilt and unlock motion")
try check(!AwardArt.motionAllowed(interactive: false, celebrate: false, reduced: false) && AwardArt.motionAllowed(interactive: false, celebrate: true, reduced: false), "Static grid and enabled celebration")
let folder = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: folder) }
@MainActor func openStore() throws -> ModelContainer {
    let schema = Schema([WorkoutSession.self, WorkoutGoal.self, WorkoutPlan.self, AttendanceRecord.self, AwardArchive.self])
    let config = ModelConfiguration(schema: schema, url: folder.appendingPathComponent("awards.store"), cloudKitDatabase: .none)
    return try ModelContainer(for: schema, configurations: [config])
}
let saved: AwardLedger
do {
    let store = try openStore()
    let center = AwardCenter()
    await center.refresh(store)
    try check(center.pending.isEmpty && center.pulse == 0, "Empty store has no unlock")
    let now = Date.now
    let workout = WorkoutSession(date: now.addingTimeInterval(-900), duration: 900, isFinished: true, completedAt: now)
    store.mainContext.insert(workout)
    try store.mainContext.save()
    await center.refresh(store)
    guard let state = center.snapshot, let grant = state.ledger.grants["workout_0001"] else { throw TrophyFailure.failed("first grant") }
    try check(center.pulse == 1 && !center.historical && center.pending.contains("workout_0001"), "New unlock event")
    try check(grant.earnedAt == now && grant.xp == 50, "Catalog XP and completion date")
    let all = TrophyFilter.all.rules(in: state, category: nil)
    let sections = [TrophyFilter.earned, .locked].flatMap { $0.rules(in: state, category: nil) }
    try check(all.count == 130 && sections.count == all.count && Set(sections.map(\.id)) == Set(all.map(\.id)), "Status filters partition all trophies")
    try check(TrophyFilter.tracking.rules(in: state, category: nil).allSatisfy { (state.ledger.values[$0.id] ?? 0) > 0 }, "In progress excludes zero")
    let categories = Set(all.map(\.category))
    try check(categories.count == 14 && categories.allSatisfy { name in TrophyFilter.all.rules(in: state, category: name).allSatisfy { $0.category == name } }, "All categories")
    try check(TrophyFilter.earned.rules(in: state, category: nil).count == state.ledger.grants.count, "Earned count matches ledger")
    try check(state.rewards.rank(state.ledger.xp) != nil && state.rewards.next(state.ledger.xp)?.minimumXP ?? 0 > state.ledger.xp, "Level and next threshold")
    let locked = TrophyFilter.locked.rules(in: state, category: nil)
    try check(locked.count + state.timeline.count == 130, "Locked and earned partition")
    try check(TrophySort.name.apply(all, tier: "bronze", query: "First Step").map(\.id) == ["workout_0001"], "Search and tier")
    try check(!state.showcase.isEmpty && state.showcase.count <= 5, "Automatic showcase")
    let options = TrophyShareOptions()
    try check(!options.name && !options.level && !options.workouts && !options.goal && !options.date, "Private share defaults")
    await center.refresh(store, feature: "workout_0005")
    try check(center.snapshot?.ledger.featured == nil, "Locked pin rejected")
    await center.refresh(store, feature: "workout_0001")
    try check(center.snapshot?.showcase.map(\.id) == ["workout_0001"], "Custom showcase")
    let pending = center.pending
    await center.refresh(store)
    try check(center.pulse == 1 && center.pending == pending && center.snapshot?.newIDs.isEmpty == true, "No duplicate unlock on refresh")
    await center.refresh(store, favorite: "workout_0001")
    guard let updated = center.snapshot else { throw TrophyFailure.failed("favorite") }
    try check(TrophyFilter.favorites.rules(in: updated, category: nil).map(\.id) == ["workout_0001"] && updated.ledger.grants == state.ledger.grants, "Favorite does not alter grants")
    saved = updated.ledger
    let ready = all.filter { $0.artworkStatus == "ready" }
    var good = 0
    var maxThumbnailBytes = 0
    for rule in ready {
        if let image = await TrophyImages.load(rule.assetName, pixels: 160), let cg = image.cgImage, cg.width <= 160 && cg.height <= 160 {
            good += 1
            maxThumbnailBytes = max(maxThumbnailBytes, cg.bytesPerRow * cg.height)
        }
    }
    print("Largest decoded 160px thumbnail in bytes", maxThumbnailBytes)
    try check(good == all.count && all.count == 130, "All 130 catalog thumbnails resolve")
}
do {
    let store = try openStore()
    let center = AwardCenter()
    await center.refresh(store)
    try check(center.pending.isEmpty && center.pulse == 0, "No replay on reopen")
    try check(center.snapshot?.ledger.grants == saved.grants && center.snapshot?.ledger.xp == saved.xp && center.snapshot?.ledger.favorites == saved.favorites && center.snapshot?.ledger.featured == saved.featured, "Reopened dates, XP and favorites")
    let workouts = try store.mainContext.fetch(FetchDescriptor<WorkoutSession>())
    for item in workouts { store.mainContext.delete(item) }
    try store.mainContext.save()
    await center.refresh(store)
    try check(center.snapshot?.ledger.grants == saved.grants && center.snapshot?.ledger.xp == saved.xp, "Lifetime grants survive isolated history deletion")
}

do {
    let store = try openStore()
    let date = Date.now.addingTimeInterval(-86400)
    let workout = ExportedWorkoutSession(id: UUID(), completedAt: date.addingTimeInterval(600),
        healthWorkoutID: UUID(), measuredMeters: 1000, name: "Outdoor run", date: date,
        durationSeconds: 600, notes: "", isFinished: true, exercises: [])
    let backup = ExportedData(exportDate: .now, appVersion: "1", weightUnit: "kg", totalWorkouts: 1, workouts: [workout])
    try check(try WorkoutDataExporter.restore(backup, into: store) == 1, "Restore historical Health workout")
    try check(try WorkoutDataExporter.restore(backup, into: store) == 0, "Repeated import ignored")
    let snapshot = try await AwardRepository().update(store, target: nil, firstDay: 2, favorite: nil, weights: [])
    let grant = snapshot.ledger.grants["cardio_distance_001000m"]
    try check(grant?.earnedAt == workout.completedAt && (grant?.detectedAt ?? .distantPast) > date.addingTimeInterval(600),
              "Imported distance qualifies before first award")
    try check(snapshot.ledger.grants["cardio_first"] != nil && snapshot.ledger.values["workout_0001"] == 1,
              "Standalone cardio counted once")
}
