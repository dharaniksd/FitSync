#if os(iOS) || os(watchOS)
import Foundation
import HealthKit

enum WorkoutCategory: String, CaseIterable, Codable {
    case strength = "Strength", functional = "Functional training", circuit = "Circuit"
    case indoorWalk = "Indoor walk", outdoorWalk = "Outdoor walk"
    case indoorRun = "Indoor run", outdoorRun = "Outdoor run"
    case indoorRide = "Indoor cycling", outdoorRide = "Outdoor cycling"
    case elliptical = "Elliptical", rowing = "Rowing machine", waterRow = "Outdoor rowing"
    case stairs = "Stairs", rope = "Jump rope", hiit = "HIIT", yoga = "Yoga", pilates = "Pilates"
    case mobility = "Flexibility", swim = "Swimming", hiking = "Hiking", soccer = "Soccer"
    case basketball = "Basketball", badminton = "Badminton", tennis = "Tennis", paddle = "Paddling"
    case dance = "Dance", cardio = "Mixed cardio", ski = "Cross-country skiing", other = "Other"

    var activity: HKWorkoutActivityType {
        switch self {
        case .strength: .traditionalStrengthTraining
        case .functional: .functionalStrengthTraining
        case .circuit: .crossTraining
        case .indoorWalk, .outdoorWalk: .walking
        case .indoorRun, .outdoorRun: .running
        case .indoorRide, .outdoorRide: .cycling
        case .elliptical: .elliptical
        case .rowing, .waterRow: .rowing
        case .stairs: .stairClimbing
        case .rope: .jumpRope
        case .hiit: .highIntensityIntervalTraining
        case .yoga: .yoga
        case .pilates: .pilates
        case .mobility: .flexibility
        case .swim: .swimming
        case .hiking: .hiking
        case .soccer: .soccer
        case .basketball: .basketball
        case .badminton: .badminton
        case .tennis: .tennis
        case .paddle: .paddleSports
        case .dance: .cardioDance
        case .cardio: .mixedCardio
        case .ski: .crossCountrySkiing
        case .other: .other
        }
    }

    var configuration: HKWorkoutConfiguration {
        let config = HKWorkoutConfiguration()
        config.activityType = activity
        switch self {
        case .indoorWalk, .indoorRun, .indoorRide, .elliptical, .rowing, .ski: config.locationType = .indoor
        case .outdoorWalk, .outdoorRun, .outdoorRide, .waterRow, .hiking, .paddle: config.locationType = .outdoor
        default: config.locationType = .unknown
        }
        return config
    }

    static func classify(_ name: String, strength: Bool, fallback: Self = .other) -> Self {
        let key = name.lowercased().filter(\.isLetter)
        let indoor = ["indoor","stationary","treadmill","spin"].contains(where: key.contains)
        if key.contains("rowingmachine") { return .rowing }
        if key.contains("recumbent") { return .indoorRide }
        if key.contains("treadmillrun") { return .indoorRun }
        if key.contains("waterwalking") { return .other }
        if key.contains("plank") || key.contains("carry") || key.contains("balance") { return .functional }
        if key.contains("farmer") { return .functional }
        if key.contains("walk") || key.contains("marching") { return indoor || key.contains("marching") ? .indoorWalk : .outdoorWalk }
        if key.contains("interval") || key.contains("hiit") { return .hiit }
        if key.contains("run") && !key.contains("crunch") || key.contains("jog") || key.contains("sprint") || key.contains("treadmill") {
            return indoor ? .indoorRun : .outdoorRun
        }
        if key.contains("cycl") && !key.contains("bicyclecrunch") || key.contains("bike") {
            return indoor || key == "cyclingcardio" ? .indoorRide : .outdoorRide
        }
        let rules: [(Self, [String])] = [
            (.elliptical, ["elliptical"]), (.waterRow, ["rowingwater","outdoorrowing"]),
            (.rowing, ["rowingmachine","rowingerg","indoorrowing"]), (.stairs, ["stair"]),
            (.rope, ["jumprope","skippingrope"]), (.yoga, ["yoga","sunsalutation"]),
            (.pilates, ["pilates"]), (.mobility, ["stretch","mobility","flexibility"]),
            (.swim, ["swim"]), (.hiking, ["hiking","hike"]), (.soccer, ["soccer"]),
            (.basketball, ["basketball"]), (.badminton, ["badminton"]), (.tennis, ["tennis"]),
            (.paddle, ["kayak","paddl"]), (.dance, ["dancing","zumba"]), (.ski, ["skierg"]),
            (.circuit, ["circuit"]), (.functional, ["functional","burpee","kettlebellswing","battlerope","boxjump",
                "sled","jumpingjack","highknees","jumpsquat","jumplunge","mountainclimber",
                "skaterjump","plankjack","agilityladder","buttkick"]),
            (.cardio, ["cardio","aerobics"]), (.strength, ["press","curl","squat","deadlift","cablefly","strength"])
        ]
        return rules.first { $0.1.contains(where: key.contains) }?.0 ?? (strength ? .strength : fallback)
    }
}
#endif
