// RunCodeSnippet in GoalsAndAchievementsView.swift. Use only disposable files and settings.
import SwiftData
import Foundation

enum ProfileFailure: Error { case failed(String) }
func verify(_ ok: Bool, _ name: String) throws {
    guard ok else { throw ProfileFailure.failed(name) }
    print("PASS", name)
}

let folder = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
let suite = UUID().uuidString
guard let defaults = UserDefaults(suiteName: suite) else { throw ProfileFailure.failed("suite") }
defer {
    defaults.removePersistentDomain(forName: suite)
    try? FileManager.default.removeItem(at: folder)
}
let en = Locale(identifier: "en_US")
let fr = Locale(identifier: "fr_CA")
try verify(ProfileInput.positive("72,5", locale: fr) == 72.5 && ProfileInput.positive("72.5", locale: en) == 72.5, "Decimal separators")
try verify(["", "-2", "0", "inf", "2.3.4"].allSatisfy { ProfileInput.positive($0, locale: en) == nil }, "Invalid numbers")
try verify(ProfileInput.positive("  0072,50 ", locale: fr) == 72.5, "Trim and normalize")
try verify(ProfileInput.positive("٧٢٫٥", locale: Locale(identifier: "ar_EG")) == 72.5, "Localized digits")
let bad = [" ", "0.0", "-1", "+2", ".", "72.", "72.345", "7 2", "7a", "1e2", "NaN", "∞", "1,2.3", "²", String(repeating: "9", count: 400)]
try verify(bad.allSatisfy { ProfileInput.positive($0, locale: en) == nil }, "Malformed, incomplete and overflowing input")
try verify(ProfileInput.positive("00.00", locale: en, allowZero: true) == 0, "Zero additional inches")
try verify(ProfileInput.centimeters(feet: 5.5, inches: 0) == nil && ProfileInput.centimeters(feet: 9, inches: 0) == nil, "Invalid feet")
try verify([20.0, 300].allSatisfy { ProfileLimits.kilograms($0, unit: .kg) == $0 }, "Weight boundaries")
try verify([0, 19.99, 300.01, .infinity, .nan].allSatisfy { ProfileLimits.kilograms($0, unit: .kg) == nil }, "Weight limits")
try verify(ProfileLimits.kilograms(40, unit: .lb) == nil && ProfileLimits.kilograms(500, unit: .lb) != nil, "Imperial limits")
try verify(ProfileLimits.kilograms(44.09, unit: .lb) == 20 && ProfileLimits.kilograms(661.39, unit: .lb) == 300, "Rounded pound boundaries")
try verify(ProfileLimits.kilograms(44.08, unit: .lb) == nil && ProfileLimits.kilograms(661.40, unit: .lb) == nil, "Outside pound boundaries")
var invalid = FitnessProfile()
invalid.birthDate = DateComponents(year: 1990, month: 2, day: 30)
try verify(!invalid.validMeasurements, "Impossible birthday")
invalid.birthDate = DateComponents(year: 1990, month: 2, day: 28)
try verify(invalid.validMeasurements, "Valid birthday")
invalid.bodyFatPercent = 99
try verify(!invalid.validMeasurements, "Body fat limits")
try verify(ProfileInput.validEmail("") && ProfileInput.validEmail("a@example.org") && !ProfileInput.validEmail("a@"), "Optional email")
try verify(ProfileInput.centimeters(feet: 5, inches: 10) == 177.8 && ProfileInput.centimeters(feet: 6, inches: 12) == nil, "Height")
try verify(abs(WeightUnit.lb.convert(WeightUnit.kg.convert(73.29, to: .lb), to: .kg) - 73.29) < 0.000001, "Unit round trip")
var profile = FitnessProfile()
profile.name = "Runner"
profile.equipment = [.bench]
profile.avatar = Data([1,2])
var edited = profile
edited.heightCm = 177.8
edited.targetKg = 68.4
edited.goal = .strength
let url = folder.appendingPathComponent("FitnessProfile.json")
try JSONEncoder().encode(edited).write(to: url, options: .atomic)
let read = try JSONDecoder().decode(FitnessProfile.self, from: Data(contentsOf: url))
try verify(read == edited && read.fullName == nil && profile.heightCm == nil, "Edited profile JSON including optional fields and photo")
@MainActor func openGoals() throws -> ModelContainer {
    let schema = Schema([WorkoutGoal.self])
    return try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: folder.appendingPathComponent("goals.store"), cloudKitDatabase: .none)])
}
var draft = GoalDraft(unit: .lb, locale: en)
draft.amount = "8"
try verify(draft.error(locale: en) != nil, "Weekly limit")
draft.type = .exerciseWeight
draft.amount = "220.462"
try verify(draft.error(locale: en) != nil, "Exercise required")
draft.exercise = "Bench"
draft.title = "Milestone"
let id: UUID
do {
    let store = try openGoals()
    let item = try draft.save(editing: nil, context: store.mainContext, unit: .lb, locale: en, defaults: defaults)
    id = item.id
    try verify(abs(item.targetValue - 220.462 * 0.45359237) < 0.00001, "Create imperial goal in kg")
}
do {
    let store = try openGoals()
    let items = try store.mainContext.fetch(FetchDescriptor<WorkoutGoal>())
    guard let item = items.first else { throw ProfileFailure.failed("goal missing") }
    var edit = GoalDraft(goal: item, unit: .kg, locale: fr, defaults: defaults)
    edit.amount = "110,5"
    edit.notes = "Updated"
    edit.hasDeadline = true
    try verify(item.notes.isEmpty && item.id == id, "Draft isolation and reopen")
    try edit.save(editing: item, context: store.mainContext, unit: .kg, locale: fr, defaults: defaults)
}
do {
    let store = try openGoals()
    let items = try store.mainContext.fetch(FetchDescriptor<WorkoutGoal>())
    try verify(items.count == 1 && items.first?.id == id && items.first?.notes == "Updated" && items.first?.targetValue == 110.5 && items.first?.deadline != nil, "Edit persists without duplicate")
    draft.type = .bodyweight
    draft.amount = "40"
    try verify(draft.error(locale: en) != nil, "Bodyweight goal minimum in pounds")
    draft.amount = "150"
    let body = try draft.save(editing: nil, context: store.mainContext, unit: .lb, locale: en, defaults: defaults)
    try verify(GoalDraft.storageUnit(body, display: .kg, defaults: defaults) == .lb, "Bodyweight unit survives preference change")
}
