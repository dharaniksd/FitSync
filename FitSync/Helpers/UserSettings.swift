import SwiftUI

// MARK: - Weight Unit

enum WeightUnit: String, CaseIterable, Identifiable, Codable {
    case kg = "kg"
    case lb = "lb"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .kg: return "Kilograms (kg)"
        case .lb: return "Pounds (lb)"
        }
    }

    /// Convert a value from this unit to the target unit.
    func convert(_ value: Double, to target: WeightUnit) -> Double {
        if self == target { return value }
        switch (self, target) {
        case (.kg, .lb): return value / 0.45359237
        case (.lb, .kg): return value * 0.45359237
        default: return value
        }
    }
}

// MARK: - Distance Unit

enum DistanceUnit: String, CaseIterable, Identifiable {
    case km = "km"
    case miles = "miles"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .km: return "Kilometers (km)"
        case .miles: return "Miles (mi)"
        }
    }
}

// MARK: - App Theme

enum AppTheme: String, CaseIterable, Identifiable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum ProfileValidationError: Error { case invalidMeasurement }

enum ProfileLimits {
    static let heightCm = 50.0...250.0
    static let weightKg = 20.0...300.0
    static let fatPercent = 1.0...75.0
    static let calendar = Calendar(identifier: .gregorian)

    static func birthDates(today: Date = .now) -> ClosedRange<Date> {
        let day = calendar.startOfDay(for: today)
        let earliest = calendar.date(byAdding: DateComponents(year: -121, day: 1), to: day) ?? day
        let latest = calendar.date(byAdding: .year, value: -1, to: day) ?? day
        return earliest...latest
    }

    static func validBirthday(_ components: DateComponents?) -> Bool {
        guard let components else { return true }
        guard let date = calendar.date(from: components),
              calendar.dateComponents([.year, .month, .day], from: date) == components else { return false }
        return birthDates().contains(date)
    }

    static func kilograms(_ value: Double, unit: WeightUnit) -> Double? {
        let kg = unit.convert(value, to: .kg)
        if weightKg.contains(kg) { return kg }
        // Accept the two-decimal pound labels shown for the exact metric endpoints.
        if unit == .lb {
            for boundary in [weightKg.lowerBound, weightKg.upperBound] {
                let displayed = (WeightUnit.kg.convert(boundary, to: .lb) * 100).rounded() / 100
                if value == displayed { return boundary }
            }
        }
        return nil
    }
}

struct FitnessProfile: Codable, Equatable {
    var name = ""
    // Optional additions keep profiles saved by earlier versions readable.
    var fullName: String?
    var firstName: String?
    var lastName: String?
    var appearance: Avatar?
    var bodyFatPercent: Double?
    var secondaryGoals: Set<FitnessGoal>?
    var location: Location?
    var measurements: [MeasurementEntry]?

    enum Avatar: String, Codable, CaseIterable { case neutral = "Neutral", male = "Male", female = "Female" }
    enum Location: String, Codable, CaseIterable { case gym = "Gym", home = "Home", outdoor = "Outdoor", mixed = "Mixed" }

    struct MeasurementEntry: Codable, Equatable {
        let date: Date?
        let heightCm: Double?
        let weightKg: Double?
        let fat: Double?
    }

    mutating func recordChanges(from prior: Self, previousKg: Double?, currentKg: Double?, at date: Date) {
        let sameWeight = previousKg == currentKg || (previousKg != nil && currentKg != nil &&
            abs((previousKg ?? 0) - (currentKg ?? 0)) < 0.000001)
        guard !sameWeight || heightCm != prior.heightCm || bodyFatPercent != prior.bodyFatPercent else { return }
        var history = prior.measurements ?? []
        if history.isEmpty && (prior.heightCm != nil || previousKg != nil || prior.bodyFatPercent != nil) {
            history.append(.init(date: nil, heightCm: prior.heightCm, weightKg: previousKg, fat: prior.bodyFatPercent))
        }
        if heightCm != nil || currentKg != nil || bodyFatPercent != nil {
            history.append(.init(date: date, heightCm: heightCm, weightKg: currentKg, fat: bodyFatPercent))
        }
        measurements = history
    }

    var email: String?
    var birthDate: DateComponents?
    var gender: String?
    var heightCm: Double?
    var countryCode: String?
    var languageCode: String?

    var displayName: String {
        if !name.isEmpty { return name }
        let personal = [firstName, lastName].compactMap { $0 }.joined(separator: " ")
        return personal.isEmpty ? fullName ?? "" : personal
    }
    var avatar: Data?
    var beforePhoto: Data?
    var afterPhoto: Data?
    var goal: FitnessGoal = .overallFitness
    var experience: ExpertiseLevel = .beginner
    var targetKg: Double?
    var sessionMinutes = 45
    var equipment: Set<Equipment> = []
    var limitations = ""
    var checkInDate: Date?
    var sleepHours: Double?
    var energy: Energy?

    enum Equipment: String, Codable, CaseIterable {
        case bodyweight = "Bodyweight"
        case dumbbells = "Dumbbells"
        case barbell = "Barbell"
        case bench = "Bench"
        case machines = "Machines"
        case cables = "Cables"
        case bands = "Resistance bands"
        case kettlebells = "Kettlebells"
        case cardio = "Cardio equipment"
    }

    enum Energy: String, Codable, CaseIterable {
        case low = "Low"
        case moderate = "Moderate"
        case high = "High"
    }

    static var file: URL {
        URL.applicationSupportDirectory.appendingPathComponent("FitnessProfile.json")
    }

    static func load() throws -> FitnessProfile {
        do {
            return try JSONDecoder().decode(Self.self, from: Data(contentsOf: file))
        } catch CocoaError.fileReadNoSuchFile {
            return FitnessProfile()
        }
    }

    var validMeasurements: Bool {
        (heightCm.map(ProfileLimits.heightCm.contains) ?? true) &&
        (targetKg.map(ProfileLimits.weightKg.contains) ?? true) &&
        (bodyFatPercent.map(ProfileLimits.fatPercent.contains) ?? true) &&
        (sleepHours.map { (0...24).contains($0) } ?? true) &&
        (5...240).contains(sessionMinutes) && ProfileLimits.validBirthday(birthDate)
    }

    func save() throws {
        guard validMeasurements else { throw ProfileValidationError.invalidMeasurement }
        try FileManager.default.createDirectory(at: Self.file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: Self.file, options: [.atomic, .completeFileProtection])
    }
}

// MARK: - User Settings

@Observable
final class UserSettings {
    static let shared = UserSettings()

    private(set) var profile = try? FitnessProfile.load()

    func reloadProfile() {
        profile = try? FitnessProfile.load()
    }

    func saveProfile(_ value: FitnessProfile) throws {
        try value.save()
        profile = value
    }

    var currentKg: Double? {
        ProfileLimits.kilograms(userBodyweight, unit: weightUnit)
    }

    func saveMeasurements(_ draft: FitnessProfile, weightKg: Double?, unit: WeightUnit) throws {
        guard let profile else { throw CocoaError(.fileReadUnknown) }
        if let weightKg, !ProfileLimits.weightKg.contains(weightKg) {
            throw ProfileValidationError.invalidMeasurement
        }
        var updated = draft
        updated.recordChanges(from: profile, previousKg: currentKg, currentKg: weightKg, at: .now)
        try saveProfile(updated)
        if unit != weightUnit {
            weightUnit = unit
            distanceUnit = unit == .kg ? .km : .miles
        }
        if let weightKg {
            userBodyweight = WeightUnit.kg.convert(weightKg, to: unit)
        } else {
            if userBodyweight != 0 { userBodyweight = 0 }
            UserDefaults.standard.removeObject(forKey: "userBodyweight")
        }
    }

    // MARK: Units

    var weightUnit: WeightUnit {
        didSet {
            if oldValue != weightUnit {
                userBodyweight = oldValue.convert(userBodyweight, to: weightUnit)
            }
            UserDefaults.standard.set(weightUnit.rawValue, forKey: "weightUnit")
        }
    }

    var distanceUnit: DistanceUnit {
        didSet { UserDefaults.standard.set(distanceUnit.rawValue, forKey: "distanceUnit") }
    }

    // MARK: Appearance

    var appTheme: AppTheme {
        didSet { UserDefaults.standard.set(appTheme.rawValue, forKey: "appTheme") }
    }

    // MARK: Workout Defaults

    var restTimerDuration: Int {
        didSet { UserDefaults.standard.set(restTimerDuration, forKey: "restTimerDuration") }
    }

    var enableRestTimerSound: Bool {
        didSet { UserDefaults.standard.set(enableRestTimerSound, forKey: "enableRestTimerSound") }
    }

    var enableHapticFeedback: Bool {
        didSet { UserDefaults.standard.set(enableHapticFeedback, forKey: "enableHapticFeedback") }
    }

    var setCompletionNotificationsEnabled: Bool {
        didSet { UserDefaults.standard.set(setCompletionNotificationsEnabled, forKey: "setCompletionNotificationsEnabled") }
    }

    var defaultWeightIncrement: Double {
        didSet { UserDefaults.standard.set(defaultWeightIncrement, forKey: "defaultWeightIncrement") }
    }

    // MARK: Body

    var showBodyweightInStats: Bool {
        didSet { UserDefaults.standard.set(showBodyweightInStats, forKey: "showBodyweightInStats") }
    }

    var userBodyweight: Double {
        didSet { UserDefaults.standard.set(userBodyweight, forKey: "userBodyweight") }
    }

    // MARK: Calendar

    var weekStartDay: Int {
        didSet { UserDefaults.standard.set(weekStartDay, forKey: "weekStartDay") }
    }

    // MARK: Init (loads persisted values)

    private init() {
        let ud = UserDefaults.standard

        let storedUnit = WeightUnit(rawValue: ud.string(forKey: "weightUnit") ?? "kg") ?? .kg
        weightUnit = storedUnit
        distanceUnit = DistanceUnit(rawValue: ud.string(forKey: "distanceUnit") ?? "km") ?? .km
        appTheme = AppTheme(rawValue: ud.string(forKey: "appTheme") ?? "system") ?? .system

        let restVal = ud.integer(forKey: "restTimerDuration")
        restTimerDuration = restVal > 0 ? min(max(restVal, 10), 600) : 90

        enableRestTimerSound = ud.object(forKey: "enableRestTimerSound") == nil
            ? true : ud.bool(forKey: "enableRestTimerSound")
        enableHapticFeedback = ud.object(forKey: "enableHapticFeedback") == nil
            ? true : ud.bool(forKey: "enableHapticFeedback")
        setCompletionNotificationsEnabled = ud.object(forKey: "setCompletionNotificationsEnabled") == nil
            ? true : ud.bool(forKey: "setCompletionNotificationsEnabled")

        let inc = ud.double(forKey: "defaultWeightIncrement")
        defaultWeightIncrement = inc > 0 ? inc : 2.5

        showBodyweightInStats = ud.object(forKey: "showBodyweightInStats") == nil
            ? true : ud.bool(forKey: "showBodyweightInStats")

        let storedWeight = ud.double(forKey: "userBodyweight")
        userBodyweight = ProfileLimits.kilograms(storedWeight, unit: storedUnit) == nil ? 0 : storedWeight

        let weekDay = ud.integer(forKey: "weekStartDay")
        weekStartDay = weekDay > 0 ? weekDay : 2   // 1 = Sunday, 2 = Monday
    }

    // MARK: Reset

    static let allKeys: [String] = [
        "weightUnit", "distanceUnit", "appTheme",
        "restTimerDuration", "enableRestTimerSound",
        "enableHapticFeedback", "setCompletionNotificationsEnabled",
        "defaultWeightIncrement",
        "showBodyweightInStats", "userBodyweight", "weekStartDay"
    ]

    func resetAll() {
        Self.allKeys.forEach { UserDefaults.standard.removeObject(forKey: $0) }
        // Reset in-memory state to defaults
        weightUnit = .kg
        distanceUnit = .km
        appTheme = .system
        restTimerDuration = 90
        enableRestTimerSound = true
        enableHapticFeedback = true
        setCompletionNotificationsEnabled = true
        defaultWeightIncrement = 2.5
        showBodyweightInStats = true
        userBodyweight = 0
        weekStartDay = 2
    }
}


// Only in-progress edits live here. Terminal states replace the protected draft with a marker.
struct SetupProgress: Codable, Equatable {
    enum Status: String, Codable { case notStarted, inProgress, completed, skipped }
    var status: Status = .notStarted
    var step = 0
    var profile: FitnessProfile?
    var unit: WeightUnit = .kg
    var days = 4
    var weekdays: [Int] = []
    var height = ""
    var inches = ""
    var current = ""
    var target = ""
    var fat = ""
    var originalCm: Double?
    var originalKg: Double?
    var originalTarget: Double?

    static var file: URL { URL.applicationSupportDirectory.appendingPathComponent("FitSyncSetup.json") }
    var pending: Bool { status == .notStarted || status == .inProgress }

    func persist(to url: URL = Self.file) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let record = pending ? self : Self(status: status)
        try JSONEncoder().encode(record).write(to: url, options: [.atomic, .completeFileProtection])
    }

    static func launch(existing: Bool, url: URL = Self.file) throws -> Self? {
        do {
            let saved = try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
            guard saved.pending else { return nil }
            guard (0...6).contains(saved.step), (1...7).contains(saved.days),
                  saved.weekdays.allSatisfy({ (1...7).contains($0) }),
                  Set(saved.weekdays).count == saved.weekdays.count else { throw CocoaError(.fileReadCorruptFile) }
            return saved
        } catch CocoaError.fileReadNoSuchFile {
            guard !existing else { return nil }
            let fresh = Self()
            try fresh.persist(to: url)
            return fresh
        }
    }
}
