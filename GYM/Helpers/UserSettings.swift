import SwiftUI

// MARK: - Weight Unit

enum WeightUnit: String, CaseIterable, Identifiable {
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
        case (.kg, .lb): return value * 2.20462
        case (.lb, .kg): return value / 2.20462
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

struct FitnessProfile: Codable, Equatable {
    var name = ""
    // Optional additions keep profiles saved by earlier versions readable.
    var fullName: String?
    var email: String?
    var birthDate: DateComponents?
    var gender: String?
    var heightCm: Double?
    var countryCode: String?
    var languageCode: String?

    var displayName: String { name.isEmpty ? fullName ?? "" : name }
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

    func save() throws {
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

        weightUnit = WeightUnit(rawValue: ud.string(forKey: "weightUnit") ?? "kg") ?? .kg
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

        userBodyweight = ud.double(forKey: "userBodyweight")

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
