// RunCodeSnippet in SettingsView.swift. Disposable protected files only.
import Foundation
enum SetupFailure: Error { case failed(String) }
func check(_ ok: Bool, _ name: String) throws {
    guard ok else { throw SetupFailure.failed(name) }
    print("PASS", name)
}
let dir = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
let url = dir.appendingPathComponent("setup.json")
defer { try? FileManager.default.removeItem(at: dir) }
try check(try SetupProgress.launch(existing: true, url: url) == nil, "Legacy installation bypasses setup")
let fresh = try SetupProgress.launch(existing: false, url: url)
try check(fresh?.status == .notStarted && fresh?.step == 0, "Fresh welcome before seeding")
try check(try SetupProgress.launch(existing: true, url: url) == fresh, "Seeded store keeps first-run route")
var profile = FitnessProfile()
profile.firstName = "Alex"
profile.lastName = "Taylor"
profile.appearance = .female
profile.avatar = Data([1, 2])
profile.location = .outdoor
profile.secondaryGoals = [.flexibility, .endurance]
profile.equipment = [.bands]
try check(profile.displayName == "Alex Taylor" && profile.gender == nil, "Avatar independent of gender")
var state = SetupProgress(status: .inProgress, profile: profile, unit: .lb, days: 3, weekdays: [2,4,6],
                          height: "5", inches: "10", current: "150", target: "", fat: "21.5", originalCm: 177.8)
for page in [1,2,3,4,5,6,5,4,3,2,1] {
    state.step = page
    try state.persist(to: url)
    try check(try SetupProgress.launch(existing: true, url: url) == state, "Round-trip step \(page)")
}
do {
    try state.persist(to: url.appendingPathComponent("invalid"))
    throw SetupFailure.failed("unexpected write")
} catch is CocoaError {}
try check(try SetupProgress.launch(existing: true, url: url) == state, "Failed write keeps draft")
for status in [SetupProgress.Status.skipped, .completed] {
    state.status = status
    try state.persist(to: url)
    let marker = try JSONDecoder().decode(SetupProgress.self, from: Data(contentsOf: url))
    try check(try SetupProgress.launch(existing: false, url: url) == nil && marker.profile == nil && marker.current.isEmpty, "Terminal marker clears draft \(status)")
}
var old = FitnessProfile()
old.name = "Existing"
old.heightCm = 172
let legacy = try JSONDecoder().decode(FitnessProfile.self, from: JSONEncoder().encode(old))
try check(legacy.displayName == "Existing" && legacy.appearance == nil && legacy.bodyFatPercent == nil, "Legacy optional fields")
var updated = old
updated.heightCm = 173
updated.bodyFatPercent = 21.5
updated.recordChanges(from: old, previousKg: 74, currentKg: 72, at: .now)
try check(updated.measurements?.count == 2 && updated.measurements?.first?.weightKg == 74 && updated.measurements?.first?.date == nil, "Prior measurements preserved without invented date")
let saved = updated
updated.recordChanges(from: saved, previousKg: 72, currentKg: WeightUnit.lb.convert(WeightUnit.kg.convert(72, to: .lb), to: .kg), at: .now)
try check(updated.measurements == saved.measurements, "Unit changes do not duplicate history")
updated.heightCm = nil
updated.bodyFatPercent = nil
updated.recordChanges(from: saved, previousKg: 72, currentKg: nil, at: .now)
try check(updated.measurements == saved.measurements, "Clearing optional measurements preserves history")
