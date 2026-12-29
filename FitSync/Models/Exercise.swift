import Foundation
import SwiftData

// MARK: - Exercise Type

enum ExerciseType: String, CaseIterable, Codable {
    case strength = "strength"
    case cardio   = "cardio"

    var displayName: String {
        switch self {
        case .strength: return "Strength"
        case .cardio:   return "Cardio"
        }
    }

    var systemImage: String {
        switch self {
        case .strength: return "dumbbell.fill"
        case .cardio:   return "heart.fill"
        }
    }
}

@Model
final class Exercise {
    var id: UUID
    var name: String
    var primaryMuscle: String
    var equipment: String
    var instructions: String
    var isUserCreated: Bool
    var redirectID: UUID?
    var createdAt: Date
    @Attribute var exerciseTypeRaw: String = "strength"

    @Relationship(deleteRule: .cascade) var media: [ExerciseMedia]

    var exerciseType: ExerciseType {
        get { ExerciseType(rawValue: exerciseTypeRaw) ?? .strength }
        set { exerciseTypeRaw = newValue.rawValue }
    }

    var tracking: ExerciseTracking {
        if !isUserCreated, let profiles = BundledLibrary.shared?.tracking,
           let profile = profiles[id.uuidString.lowercased()] ?? ExerciseRegistry.identifiers[name].flatMap({ profiles[$0.lowercased()] }) {
            return profile
        }
        return exerciseType == .cardio ? .legacyCardio : .legacyStrength
    }

    var isCardio: Bool { tracking.category == "cardio" }

    init(
        id: UUID = UUID(),
        name: String,
        primaryMuscle: String = "",
        equipment: String = "",
        instructions: String = "",
        isUserCreated: Bool = false,
        createdAt: Date = Date(),
        exerciseType: ExerciseType = .strength
    ) {
        self.id = id
        self.name = name.trimmingCharacters(in: .whitespaces)
        self.primaryMuscle = primaryMuscle.trimmingCharacters(in: .whitespaces)
        self.equipment = equipment.trimmingCharacters(in: .whitespaces)
        self.instructions = instructions.trimmingCharacters(in: .whitespaces)
        self.isUserCreated = isUserCreated
        self.createdAt = createdAt
        self.exerciseTypeRaw = exerciseType.rawValue
        self.media = []
    }

    /// Validates that the exercise has required fields
    func isValid() -> Bool {
        !name.isEmpty
    }

    /// Returns validation errors if any
    func validationErrors() -> [String] {
        var errors: [String] = []
        if name.isEmpty {
            errors.append("Exercise name is required")
        }
        return errors
    }

    // Filter at presentation time so previously seeded stores need no migration.
    var instructionalMedia: [ExerciseMedia] {
        let canonical = isUserCreated ? nil : (ExerciseRegistry.namesByID[id] ?? name)
        var seen = Set<String>()
        return media.sorted { $0.order < $1.order }.filter { item in
            if item.type != .localImage, let canonical,
               !ReviewedMedia.allows(item.value, for: canonical) { return false }
            return seen.insert("\(item.type.rawValue):\(item.value)").inserted
        }
    }

    /// Returns the best image media for thumbnails.
    /// Prefers GIF images (animated), then other images, sorted by order.
    var bestThumbnailMedia: ExerciseMedia? {
        let imageMedia = instructionalMedia
            .filter { $0.type == .remoteImage || $0.type == .localImage }
            .sorted { $0.order < $1.order }

        // Prefer a GIF for animated thumbnails
        if let gif = imageMedia.first(where: { $0.value.lowercased().hasSuffix(".gif") }) {
            return gif
        }
        // Fall back to any image media
        return imageMedia.first
    }
}

extension Exercise {
    // Match the bundled filenames without changing saved media or its order.
    var demonstrationURLs: [URL] {
        guard !isUserCreated, redirectID == nil else { return [] }
        let canonical = BundledLibrary.movements[id]?.name ?? ExerciseRegistry.namesByID[id] ?? name
        let normalizedName = ExerciseRegistry.key(canonical)
        // Today's workouts use both names for the same treadmill demonstration.
        let key = ["inclinetreadmillwalking", "inclinetreadmillwalk"].contains(normalizedName) ? "inclinetreadmill" : normalizedName
        return ["male", "female"].compactMap { variant in
            Bundle.main.url(forResource: "\(key)-\(variant)", withExtension: "gif", subdirectory: "ExerciseGIFs")
        }
    }
}

// The persisted two-case type remains the v1 exchange and custom exercise fallback.
struct ExerciseTracking: Codable, Hashable {
    let category: String
    let required: [String]
    let optional: [String]
    static let legacyStrength = Self(category: "strength", required: ["reps"], optional: ["external"])
    static let legacyCardio = Self(category: "cardio", required: ["duration"], optional: ["distance", "level"])

    func supports(_ field: String) -> Bool { required.contains(field) || optional.contains(field) }
    var isValid: Bool {
        let fields = required + optional
        let allowed: Set<String> = ["external", "added", "assistance", "perHand", "duration",
                                    "hold", "reps", "distance", "level", "side"]
        guard !required.isEmpty, !category.isEmpty, Set(fields).count == fields.count,
              Set(fields).isSubset(of: allowed), !required.contains("side"),
              fields.filter({ ["external", "added", "assistance", "perHand"].contains($0) }).count <= 1,
              !(supports("hold") && supports("duration")) else { return false }
        if ["mobility", "stretch"].contains(category) { return !supports("distance") && !supports("level") }
        return true
    }

    var timed: Bool { required.contains("duration") || supports("hold") }
    var duration: Bool { supports("duration") || supports("hold") }
    var load: Bool { supports("external") || supports("added") || supports("assistance") || supports("perHand") }
    var requiresLoad: Bool { required.contains { ["external", "assistance", "perHand"].contains($0) } }
    var volume: Bool { load && supports("reps") && !supports("assistance") }
    var loadLabel: String {
        if supports("assistance") { return String(localized: "Assistance") }
        if supports("added") { return String(localized: "Added weight") }
        if supports("perHand") { return String(localized: "Weight per hand") }
        return String(localized: "Weight")
    }
    var units: [String: String] {
        Dictionary(uniqueKeysWithValues: (required + optional).map { field in
            let unit = switch field {
            case "duration", "hold": "s"
            case "distance": "m"
            case "reps": "count"
            case "side": "left/right/both"
            case "level": "1–10"
            default: "kg/lb"
            }
            return (field, unit)
        })
    }
}

enum ExerciseRegistry {
    static let redirects = [
        "Pull-ups": "Pull-Up",
        "Seated Row": "Seated Cable Row",
        "Skipping Rope": "Jump Rope",
        "Cycling (Cardio)": "Stationary Bike",
        "Leg Curl": "Lying Leg Curl",
        "Dumbbell Row": "One-arm Dumbbell Row",
        "Calf Raises": "Standing Calf Raise",
    ]
    static let aliases = [
        "Dumbbell Lateral Raise": "Lateral Raise",
        "Assisted Dips": "Assisted Dip",
        "EZ-Bar Biceps Curl": "EZ Bar Curl",
        "Plank (Timed)": "Plank",
        "Incline Treadmill Walking": "Incline Treadmill Walk",
        "Triceps Rope Pushdown": "Tricep Pushdown",
        "DB Bench Press": "Dumbbell Bench Press",
        "DB RDL": "Dumbbell Romanian Deadlift",
        "KB Deadlift": "Kettlebell Deadlift",
        "Pull-ups": "Pull-Up",
        "Seated Row": "Seated Cable Row",
        "Skipping Rope": "Jump Rope",
        "Cycling (Cardio)": "Stationary Bike",
        "Leg Curl": "Lying Leg Curl",
        "Dumbbell Row": "One-arm Dumbbell Row",
        "Calf Raises": "Standing Calf Raise",
        "Push-Up": "Push-ups",
        "Back Squat": "Barbell Back Squat",
        "Flat Bench Press": "Bench Press",
        "Barbell Bench Press": "Bench Press",
        "BB Bench Press": "Bench Press",
        "Barbell Row": "Bent Over Row",
        "Burpee": "Burpees",
        "Box Jump": "Box Jumps",
        "Jump Squat": "Jump Squats",
        "Jumping Lunge": "Jump Lunges",
        "Jumping Lunges": "Jump Lunges",
        "Kettlebell Swing": "Kettlebell Swings",
        "KB Swing": "Kettlebell Swings",
        "KB Swings": "Kettlebell Swings",
        "Farmer Carry": "Farmer's Walk",
        "Farmers Carry": "Farmer's Walk",
        "Skull Crusher": "Skull Crushers",
        "Battle Rope": "Battle Ropes",
        "Single Arm Dumbbell Row": "One-arm Dumbbell Row",
        "Single Arm DB Row": "One-arm Dumbbell Row",
        "Overhead Tricep Extension": "Overhead Triceps Extension",
        "Tricep Overhead Extension": "Overhead Triceps Extension",
        "Calf Raise": "Standing Calf Raise",
        "Chest Fly Machine": "Pec Deck Machine",
        "RDL": "Romanian Deadlift",
        "OHP": "Overhead Press",
        "DB Shoulder Press": "Dumbbell Shoulder Press",
        "BB Curl": "Barbell Curl",
        "DB Curl": "Dumbbell Curl",
        "Lat Pulldowns": "Lat Pulldown",
        "Incline Barbell Press": "Incline Bench Press",
        "Close Grip Bench Press": "Close-Grip Bench Press",
    ]
    static let families = [
        "pullup": "pull-up",
        "weightedpullup": "pull-up",
        "assistedpullup": "pull-up",
        "pushups": "push-up",
        "squats": "squat",
        "barbellbacksquat": "squat",
        "bulgariansplitsquat": "squat",
        "hacksquat": "squat",
        "jumpsquats": "squat",
        "benchpress": "bench-press",
        "inclinebenchpress": "bench-press",
        "inclinedumbbellpress": "bench-press",
        "declinebenchpress": "bench-press",
        "closegripbenchpress": "bench-press",
        "machinechestpress": "bench-press",
        "deadlift": "deadlift",
        "romaniandeadlift": "deadlift",
        "plank": "plank",
        "plankjacks": "plank",
        "seatedcablerow": "row",
        "bentoverrow": "row",
        "tbarrow": "row",
        "onearmdumbbellrow": "row",
        "lyinglegcurl": "leg-curl",
        "seatedlegcurl": "leg-curl",
        "standingcalfraise": "calf-raise",
        "seatedcalfraise": "calf-raise",
    ]
    static let identifiers = [
        "Ab Wheel Rollout": "11c25b13-7aa9-5430-8c16-712bede7e5fc",
        "Aerobics": "c27a514e-0537-5b74-b3af-4d5438657161",
        "Agility Ladder Drills": "e27f93b6-afd9-57de-9862-116ae9d3feee",
        "Arnold Press": "d7adf6b3-d646-5193-92d7-cb412015b348",
        "Assisted Dip": "a042f5cd-7b38-5906-8795-cd56ead5256d",
        "Assisted Pull-Up": "eb6cfd2c-6f2f-557c-9be9-35aa51148140",
        "Badminton": "d058bf74-20b9-5f9d-bf8e-a7b5fccc5bd4",
        "Barbell Back Squat": "6edb47cc-4537-5fe1-be77-28304d6cf8c4",
        "Barbell Curl": "4d3c9ab4-eb39-5799-a822-467df70d319a",
        "Basketball": "aa2b39f9-7748-543f-b963-c8ec376b4142",
        "Battle Ropes": "2ec19e07-29a7-5a1c-aa0a-75284b284cbd",
        "Bench Press": "8110da6e-9f8d-5f58-9d41-c020bc67b8a8",
        "Bent Over Row": "2180f93a-550c-5b30-8784-fa2846957ce0",
        "Bicycle Crunch": "60959533-579f-562b-a795-3ef260fa2b43",
        "Box Jumps": "51f5f19d-8f76-5289-8dc5-c9c3fb968af1",
        "Brisk Walking": "890a51cb-f01a-562b-a1df-3a29691e89fa",
        "Bulgarian Split Squat": "440a5d15-ae2c-5d76-a781-4a53deb7ebc4",
        "Burpees": "3bb7b1ed-3147-525d-865c-1722a9798936",
        "Butt Kicks": "f5ceaea1-4d33-54a4-835a-28ce05d80bd4",
        "Cable Crunch": "69003e08-a73f-50e8-9fa5-b2caa3036a37",
        "Cable Curl": "73fa0ad5-cee8-5768-992b-76d70698e226",
        "Cable Fly": "9425acbe-fd10-53a6-bea7-36668b98d275",
        "Cable Kickbacks": "d96b09ef-0af0-5a81-b8f2-aed4c1c2a629",
        "Cable Lateral Raise": "cc872e0d-de7f-5a34-8642-1abcc2db1f92",
        "Chest Fly": "dab48633-04bf-5e3b-9c86-54395274b94a",
        "Close-Grip Bench Press": "6047774f-ad1b-5249-b593-2333c37934e0",
        "Close-Grip Lat Pulldown": "f15b499f-2bb0-56da-b4db-8628d3439b9c",
        "Concentration Curl": "ec6b8707-71d4-5d05-aa25-43e0cf95997d",
        "Crunches": "a5b2a47c-4a38-5788-bb81-9765c98de85b",
        "Cycling (Outdoor)": "51eaca12-c43d-52b2-84c7-5551ab04208b",
        "Dancing (Zumba / Freestyle)": "ee27c618-3f26-5dde-9e09-95305e72c4de",
        "Deadlift": "592ba6a2-799f-5109-ae3e-b8560b582dc2",
        "Decline Bench Press": "8bcc981f-df41-50a7-9716-32b6895c5956",
        "Dips": "1a791f82-4a01-5537-944c-4fce04aa00f8",
        "Dumbbell Curl": "ccc6b68e-a3a3-5346-b7cf-bea94cf50319",
        "Dumbbell Shoulder Press": "34c27a1a-d635-5919-a76a-efd0c04fa0ca",
        "EZ Bar Curl": "4d2e783c-e6a9-577f-94cc-64e9b12c64c4",
        "Elliptical": "d1059861-ee17-57b9-adb4-8ce6ed258db6",
        "Face Pull": "19d50838-21b2-58e2-a633-177bccd291e2",
        "Farmer's Walk": "d6e8eab5-1b07-5376-8f73-6be88e2f532b",
        "Football (Soccer)": "777e4803-cd97-50ab-8a42-cd860f9c48f5",
        "Front Raise": "d7e5aac7-46b4-5327-bfcb-f05a499079c6",
        "Glute Bridge": "4f98b355-bd0a-5324-9dde-529fe92545b0",
        "Good Mornings": "abeb3ed9-0d1c-53b9-8b2a-5e211a2d5d03",
        "Hack Squat": "c28ad5cd-3034-507f-a8d0-d5ebb2c03962",
        "Hammer Curl": "aacd6663-a816-56b0-9d9b-81f02d880cd9",
        "Hanging Knee Raise": "56cd3fd1-7192-5438-b715-bb65e2721195",
        "Hanging Leg Raise": "4d7b3632-0aa0-5b64-bc4e-99376395e5d9",
        "High Knees": "1ec227cd-b99a-5c23-843f-72493bf600b3",
        "Hiking": "91c6f03c-96d3-5f74-b284-5d3a74ba17d1",
        "Hip Thrust": "5e7d3947-c6cf-5f41-bc60-36e713c35e6d",
        "Hyperextensions": "f17d4233-a803-545b-bae0-f5b8e2c0e7a5",
        "Incline Bench Press": "4bc8906b-3799-5a66-9a8a-11149dd26340",
        "Incline Dumbbell Curl": "2b24d5c2-2f87-5071-85b3-1a2a177cdfd3",
        "Incline Dumbbell Press": "0e02b801-49d3-51dd-a038-b7f1c87b9cac",
        "Jogging": "6b8727d9-21ae-5648-995a-d92b8eefdb18",
        "Jump Lunges": "3fc1c1dc-d433-5618-a8ae-735673ccf064",
        "Jump Rope": "b3205ead-fb37-5ca0-9f4f-d1d91539d204",
        "Jump Squats": "73e422c9-751c-574f-8780-a5f8c7b454f3",
        "Jumping Jacks": "4d539c6e-0405-51a2-b63c-b1fee8212620",
        "Kayaking": "5f9d24b5-f120-5874-a625-96e72cb4f7de",
        "Kettlebell Swings": "cc86c73c-c692-599c-b54e-20a0703c9f4d",
        "Kickbacks": "8125c179-b151-5b68-aafe-14463590751d",
        "Lat Pulldown": "00bffa23-fa93-5904-a51f-82c1545ef4b0",
        "Lateral Raise": "76ae48bc-9fa1-5f69-86a7-9f2934168d80",
        "Leg Extension": "ab06134a-ac1a-51ae-9393-c5afae4b8b8d",
        "Leg Press": "bf2e4d66-6324-5a82-9dc3-f67a6edd5a0a",
        "Leg Raises": "0e9ca22e-7dea-5090-ae39-1f519edeead3",
        "Lunges": "f3784428-a0dd-5688-9935-3e324305835b",
        "Lying Leg Curl": "4fe3b822-1791-587c-91e0-bc9ef335184f",
        "Machine Chest Press": "1d15ea06-1832-5d42-8e84-d3198cd995fc",
        "Marching in Place": "65654ff9-17a7-51e5-a773-5c96a8122afd",
        "Mountain Climbers": "1c94f74f-bd01-5a5c-8ee3-6d80312ba36c",
        "Nordic Hamstring Curl": "3d58afad-6e82-52a1-850c-2402f2cf890e",
        "One-arm Dumbbell Row": "cd18ac86-95a1-5f36-9650-b8d4483469ac",
        "Overhead Press": "ba77153f-b37c-598c-892c-0e1e54671864",
        "Overhead Triceps Extension": "0da9f001-ecc9-577a-9240-98cc2873cb3f",
        "Pec Deck Machine": "49f884c7-e637-5337-87ea-5ff700005853",
        "Plank": "003afa7e-8a1c-5d4f-9e40-421acd9c509f",
        "Plank Jacks": "f7d8251c-77f9-57bf-a62e-c8f8e80405b0",
        "Preacher Curl": "cfca7877-af3d-5e6b-9002-fc382302461d",
        "Pull-Up": "2035e0bf-4b92-5a11-afda-5b0422d67ddc",
        "Push Press": "efbf2b9a-6114-5a07-a30c-4e5edfe8e165",
        "Push-ups": "037d9639-dfa3-5fa1-9bc3-c8b97abcd0a7",
        "Rear Delt Fly": "b8f1fd48-5894-529a-ba02-23301ef8dd7c",
        "Reverse Pec Deck Fly": "3e2cf63c-4d32-5832-bcf8-b96634384ce6",
        "Romanian Deadlift": "749d4306-0151-5770-ad22-b52596382171",
        "Rowing (Water)": "615be659-40b8-59a4-898f-e9535484a49e",
        "Rowing Machine": "1a922940-dc3e-5533-b857-f6567d7968fc",
        "Running": "98e8dbbc-966f-5e4a-8501-5dba1132b2a4",
        "Russian Twist": "12e2e090-c4c4-5885-a48d-ada212679b5c",
        "Seated Cable Row": "821c927e-3046-5210-826f-717922628206",
        "Seated Calf Raise": "0fc02bab-18cc-50e3-85ab-4f9de4963d69",
        "Seated Leg Curl": "a83ae399-d478-575c-a692-97f867a25ca3",
        "Shrugs": "4688d81d-b961-5cf6-885c-e60013cd0417",
        "Skater Jumps": "a1bc7137-ec34-59d2-bfc6-87cf10cc8923",
        "Ski Erg": "85c1ac97-5869-501c-82e6-0ad8dd9a528c",
        "Skull Crushers": "452fe1ae-d031-5eb5-b875-fbc4ddc13d2a",
        "Sled Pull": "e1a4c342-f806-5328-b435-bebb6f9bf668",
        "Sled Push": "b3f21688-4c24-51a1-b5f1-af463a1b4c68",
        "Spin Cycling": "ab2682eb-09f7-57de-b678-fec4e54d0fc9",
        "Sprint Intervals": "ef9225a4-45c0-5d4b-8869-7de9bcdd5b1b",
        "Sprinting": "a71afeec-2e43-5cc4-bf60-3ab75b2dba82",
        "Squats": "b3a9f8ea-667f-5149-ae99-2c8f51881e92",
        "Stair Climber": "f53ef447-f292-5add-8020-3285e685f99a",
        "Stair Climbing": "b1686862-af59-5f80-bd1d-479feb2789f4",
        "Standing Calf Raise": "430a1dbe-6092-5e0c-bff4-f0cb2b38ae88",
        "Stationary Bike": "59b9696b-c888-5d77-8852-666025d8564a",
        "Stretching": "0dea319e-a625-56c7-ab61-0a783b453c9a",
        "Swimming": "7b7ecaa1-407e-5449-ae8d-5ea0dc583408",
        "T-Bar Row": "3287e057-4729-5b35-a44d-f691cb2e13c7",
        "Tennis": "1c299ef8-6191-52c3-8504-90eea6b15bcb",
        "Trail Running": "353ead44-5fa7-5942-9180-2e4bb313dfb8",
        "Treadmill (Cardio)": "3884a2e9-2eab-5859-83af-b32bd108d287",
        "Tricep Pushdown": "f717ee0d-2874-5ba3-b19d-dc5b726d6668",
        "Upright Row": "19cbd14f-1d7f-5471-84c0-a6251d74437c",
        "Walking": "8778bd34-0427-5e0c-9424-a4c1945edca7",
        "Weighted Pull-Up": "a128f712-d885-5ffa-8542-23156b991b02",
    ]
    static let namesByID = Dictionary(uniqueKeysWithValues: identifiers.compactMap { name, raw in
        UUID(uuidString: raw).map { ($0, name) }
    })

    static let originalEquipment = [
        "Cycling (Cardio)": "Cardio Machine",
        "Stationary Bike": "Cardio Machine",
        "Calf Raises": "Machine/Bodyweight",
        "Dumbbell Row": "Dumbbell",
        "Jump Rope": "Jump Rope",
        "Leg Curl": "Machine",
        "Lying Leg Curl": "Machine",
        "One-arm Dumbbell Row": "Dumbbell",
        "Pull-Up": "Bodyweight",
        "Pull-ups": "Bodyweight",
        "Seated Cable Row": "Cable",
        "Seated Row": "Cable",
        "Skipping Rope": "Bodyweight",
        "Standing Calf Raise": "Machine/Bodyweight",
    ]

    static func normalize(_ value: String) -> String {
        value.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                      locale: Locale(identifier: "en_US_POSIX")).filter { $0.isLetter || $0.isNumber }
    }

    private static let searchAliases = Dictionary(grouping: aliases.keys) { normalize(aliases[$0] ?? $0) }

    static func matchesSearch(_ query: String, name: String, fields: [String], custom: Bool) -> Bool {
        guard !query.isEmpty else { return true }
        let token = normalize(name)
        if (custom ? normalize(query) : key(query)) == token { return true }
        let values = [name] + fields + (custom ? [] : searchAliases[token] ?? [])
        return query.split(whereSeparator: \.isWhitespace).allSatisfy { word in
            values.contains { $0.localizedStandardContains(String(word)) }
        }
    }

    private static let index = Dictionary(uniqueKeysWithValues: aliases.map { (normalize($0.key), normalize($0.value)) })

    static func key(_ value: String) -> String {
        let token = normalize(value)
        return index[token] ?? token
    }

    static func equipmentKey(_ value: String) -> String {
        let token = normalize(value)
        return ["db":"dumbbell", "dumbbells":"dumbbell", "bb":"barbell", "kb":"kettlebell",
                "kettlebells":"kettlebell", "cablemachine":"cable", "bw":"bodyweight"][token] ?? token
    }

    static func compatibleEquipment(_ hint: String, with actual: String) -> Bool {
        let requested = equipmentKey(hint)
        if requested.isEmpty || requested == equipmentKey(actual) { return true }
        if requested == "cardio" && equipmentKey(actual) == "cardiomachine" { return true }
        return actual.split(separator: "/").contains { equipmentKey(String($0)) == requested }
    }

    static func resolve(_ entry: PlanExerciseEntry, in library: [Exercise]) -> Exercise? {
        if let id = entry.exerciseID { return library.first { $0.id == id && $0.redirectID == nil } }
        return resolve(entry.exerciseName, in: library)
    }

    static func resolve(_ name: String, in library: [Exercise]) -> Exercise? {
        let requested = key(name)
        let hits = library.filter { $0.redirectID == nil && key($0.name) == requested }
        let exact = hits.filter { normalize($0.name) == normalize(name) }
        if exact.count == 1 { return exact.first }
        return hits.count == 1 ? hits.first : nil
    }
}

extension Exercise {
    var familyID: String { BundledLibrary.movements[id]?.family ?? ExerciseRegistry.families[ExerciseRegistry.key(name)] ?? ExerciseRegistry.key(name) }
}

extension ExerciseRegistry {
    enum RemovalError: LocalizedError {
        case referenced, unavailable

        var errorDescription: String? {
            switch self {
            case .referenced:
                String(localized: "This exercise is linked to workouts, plans, templates, records, goals, aliases or media. Keep it to preserve those links.")
            case .unavailable:
                String(localized: "Only unused custom exercises can be deleted. Finish any pending edits and try again.")
            }
        }
    }

    @MainActor
    static func removeCustom(_ exercise: Exercise, in context: ModelContext,
                             beforeSave: () throws -> Void = {}) throws {
        guard exercise.modelContext === context, exercise.isUserCreated, !context.hasChanges,
              exercise.redirectID == nil else { throw RemovalError.unavailable }
        let id = exercise.id
        let library = try context.fetch(FetchDescriptor<Exercise>())
        // Legacy goals and some plan rows predate UUID links. Fail closed on ambiguous aliases.
        let name = key(exercise.name)
        guard library.filter({ $0.id == id }).count == 1, exercise.media.isEmpty,
              !library.contains(where: { $0.redirectID == id }),
              try !context.fetch(FetchDescriptor<SessionExercise>()).contains(where: { $0.exercise?.id == id }),
              try !context.fetch(FetchDescriptor<TemplateItem>()).contains(where: { $0.exercise?.id == id }),
              try !context.fetch(FetchDescriptor<PlanExerciseEntry>()).contains(where: {
                  $0.exerciseID == id || ($0.exerciseID == nil && key($0.exerciseName) == name)
              }),
              try !context.fetch(FetchDescriptor<PersonalRecord>()).contains(where: { $0.exerciseId == id }),
              try !context.fetch(FetchDescriptor<WorkoutStats>()).contains(where: { $0.exerciseId == id }),
              try !context.fetch(FetchDescriptor<WorkoutGoal>()).contains(where: {
                  !$0.exerciseName.isEmpty && key($0.exerciseName) == name
              }) else { throw RemovalError.referenced }
        try LibraryWrite.save(in: context) {
            context.delete(exercise)
            try beforeSave()
        }
    }
}
