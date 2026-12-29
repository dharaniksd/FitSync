import Foundation
import SwiftData

enum MediaType: String, Codable {
    case localImage
    case remoteImage
    case youtubeVideo
}

@Model
final class ExerciseMedia {
    var id: UUID
    var type: MediaType
    /// For localImage: relative file name inside Documents/FitSyncMedia/
    /// For remoteImage: URL string
    /// For youtubeVideo: videoId string (e.g. "dQw4w9WgXcQ")
    var value: String
    var order: Int

    var provenanceData: Data?
    var exercise: Exercise?

    var provenance: MediaProvenance {
        get {
            let key = "\(type.rawValue):\(value)"
            guard let provenanceData else { return MediaProvenance.lookup(key) }
            guard let record = try? JSONDecoder().decode(MediaProvenance.self, from: provenanceData),
                  record.assetID == key else { return MediaProvenance() }
            return record
        }
        set {
            var record = newValue
            record.assetID = "\(type.rawValue):\(value)"
            provenanceData = try? JSONEncoder().encode(record)
        }
    }

    init(
        id: UUID = UUID(),
        type: MediaType,
        value: String,
        order: Int = 0
    ) {
        self.id = id
        self.type = type
        self.value = value
        self.order = order
    }
}

struct MediaProvenance: Codable, Sendable {
    enum Classification: String, Codable, Sendable {
        case aiGenerated, manuallyCreated, licensed, unknown
    }

    var assetID: String?
    var classification: Classification = .unknown
    var isVerified: Bool?
    var generationMethod: String?
    var toolName: String?
    var modelVersion: String?
    var sourceURL: URL?
    var licenseIdentifier: String?
    var attribution: String?

    var requiresDisclosure: Bool {
        classification == .aiGenerated && isVerified == true
    }

    // Keys identify exact assets. Never derive generation history from a variant or exercise.
    private static let manifest: [String: MediaProvenance] = {
        guard let url = Bundle.main.url(forResource: "provenance", withExtension: "json",
                                        subdirectory: "ExerciseGIFs"),
              let data = try? Data(contentsOf: url),
              let records = try? JSONDecoder().decode([String: MediaProvenance].self, from: data)
        else { return [:] }
        return records
    }()

    static func lookup(_ key: String) -> MediaProvenance {
        guard var record = manifest[key], record.assetID == nil || record.assetID == key
        else { return MediaProvenance() }
        record.assetID = key
        return record
    }
}

// Exact legacy seed pairs only. Keep saved rows, custom exercises and shared URLs intact.
enum ReviewedMedia {
    private static let excluded: [String: Set<String>] = [
        "Ab Wheel Rollout": ["https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"],
        "Aerobics": ["cnyTQDSE884", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Aerobics.gif"],
        "Agility Ladder Drills": ["dZgVxmf6jkA", "https://images.unsplash.com/photo-1601422407692-ec4eeec1d9b3?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Agility_Ladder_Drills.gif"],
        "Arnold Press": ["https://images.unsplash.com/photo-1532029837206-abbe2b7620e3?w=800"],
        "Badminton": ["0LKFsOLR7yU", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Badminton.gif"],
        "Barbell Back Squat": ["ultWKEGEagU"],
        "Barbell Curl": ["https://images.unsplash.com/photo-1583454110551-21f2fa2afe61?w=800"],
        "Basketball": ["wMBq3B5yqNA", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Basketball.gif"],
        "Battle Ropes": ["a4vjV1LEHiE", "https://images.unsplash.com/photo-1520948013839-62020f374478?w=800"],
        "Bench Press": ["https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=800"],
        "Bent Over Row": ["https://images.unsplash.com/photo-1603287681836-b174ce5074c2?w=800"],
        "Bicycle Crunch": ["https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"],
        "Box Jumps": ["hxldG9FX4j8", "https://images.unsplash.com/photo-1601422407692-ec4eeec1d9b3?w=800"],
        "Bulgarian Split Squat": ["https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800"],
        "Burpees": ["https://images.unsplash.com/photo-1599058917765-a780eda07a3e?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Burpees.gif"],
        "Butt Kicks": ["brFHyOtTwH4", "https://images.unsplash.com/photo-1552674605-db6ffd4facb5?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Butt_Kicks.gif"],
        "Cable Curl": ["https://images.unsplash.com/photo-1598575468023-85b93d837b41?w=800"],
        "Cable Fly": ["https://images.unsplash.com/photo-1598575468023-85b93d837b41?w=800"],
        "Cable Kickbacks": ["aN5L1aSmFzc", "https://images.unsplash.com/photo-1598575468023-85b93d837b41?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Cable_Kickbacks.gif"],
        "Close-Grip Bench Press": ["https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=800"],
        "Concentration Curl": ["https://images.unsplash.com/photo-1583454110551-21f2fa2afe61?w=800"],
        "Cycling (Outdoor)": ["Ry7t3LDKC0M", "https://images.unsplash.com/photo-1476445704028-a36e0c798192?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Cycling_Outdoor.gif"],
        "Dancing (Zumba / Freestyle)": ["d9kQK5Ds0wo", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Dancing_Zumba___Freestyle.gif"],
        "Dips": ["https://images.unsplash.com/photo-1598971639058-fab3c3109a00?w=800"],
        "Dumbbell Curl": ["https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?w=800"],
        "Elliptical": ["MnIpbFsiIcw", "https://images.unsplash.com/photo-1540497077202-7c8a3999166f?w=800"],
        "Face Pull": ["https://images.unsplash.com/photo-1598575468023-85b93d837b41?w=800"],
        "Farmer's Walk": ["https://images.unsplash.com/photo-1526506118085-60ce8714f8c5?w=800"],
        "Football (Soccer)": ["ug7GIFXVq4s", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Football_Soccer.gif"],
        "Front Raise": ["gzDFmJCFrvY", "https://images.unsplash.com/photo-1541534741688-6078c6bfb5c5?w=800"],
        "Glute Bridge": ["https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"],
        "Good Mornings": ["https://images.unsplash.com/photo-1517836357463-d25dfeac3438?w=800"],
        "Hammer Curl": ["https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?w=800"],
        "Hanging Leg Raise": ["https://images.unsplash.com/photo-1598971639058-fab3c3109a00?w=800"],
        "High Knees": ["https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/High_Knees.gif"],
        "Hiking": ["https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Hiking.gif"],
        "Hip Thrust": ["https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"],
        "Hyperextensions": ["https://images.unsplash.com/photo-1544033527-b192f19eb40b?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Hyperextensions.gif"],
        "Incline Bench Press": ["https://images.unsplash.com/photo-1597452485669-2c7bb5fef90d?w=800"],
        "Incline Dumbbell Curl": ["https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?w=800"],
        "Jump Lunges": ["https://images.unsplash.com/photo-1601422407692-ec4eeec1d9b3?w=800"],
        "Jump Rope": ["u3zgKRFc0qs", "https://images.unsplash.com/photo-1517836357463-d25dfeac3438?w=800"],
        "Jump Squats": ["XOTO2qWRy9U"],
        "Jumping Jacks": ["d9kQK5Ds0wo", "https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Jumping_Jacks.gif"],
        "Kayaking": ["gh5-CbMSBLk", "https://images.unsplash.com/photo-1530549387789-4c1017266635?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Kayaking.gif"],
        "Kickbacks": ["https://images.unsplash.com/photo-1581009137042-c552e485697a?w=800"],
        "Lat Pulldown": ["https://images.unsplash.com/photo-1534368786749-b63e05c92717?w=800"],
        "Lateral Raise": ["https://images.unsplash.com/photo-1532029837206-abbe2b7620e3?w=800"],
        "Leg Extension": ["https://images.unsplash.com/photo-1596357395104-ba989e72b5ec?w=800"],
        "Leg Press": ["https://images.unsplash.com/photo-1596357395104-ba989e72b5ec?w=800"],
        "Leg Raises": ["Pr1ieGZ5atk", "https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"],
        "Lunges": ["https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800"],
        "Marching in Place": ["d9kQK5Ds0wo", "https://images.unsplash.com/photo-1476480862126-209bfaa8edc8?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Marching_in_Place.gif"],
        "Mountain Climbers": ["https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800"],
        "One-arm Dumbbell Row": ["https://images.unsplash.com/photo-1581009137042-c552e485697a?w=800"],
        "Overhead Triceps Extension": ["https://images.unsplash.com/photo-1574680096145-d05b474e2155?w=800"],
        "Pec Deck Machine": ["https://images.unsplash.com/photo-1596357395104-ba989e72b5ec?w=800"],
        "Plank": ["https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Plank.gif"],
        "Plank Jacks": ["cnyTQDSE884", "https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Plank_Jacks.gif"],
        "Preacher Curl": ["https://images.unsplash.com/photo-1581009137042-c552e485697a?w=800"],
        "Pull-Up": ["https://images.unsplash.com/photo-1598971639058-fab3c3109a00?w=800"],
        "Rear Delt Fly": ["https://images.unsplash.com/photo-1541534741688-6078c6bfb5c5?w=800"],
        "Romanian Deadlift": ["https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"],
        "Rowing (Water)": ["4zWu1yuJ0_g", "https://images.unsplash.com/photo-1530549387789-4c1017266635?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Rowing_Water.gif"],
        "Rowing Machine": ["https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Rowing_Machine.gif"],
        "Russian Twist": ["wkD8rjdDKBY", "https://images.unsplash.com/photo-1544033527-b192f19eb40b?w=800"],
        "Seated Cable Row": ["https://images.unsplash.com/photo-1534368786749-b63e05c92717?w=800"],
        "Seated Calf Raise": ["https://images.unsplash.com/photo-1596357395104-ba989e72b5ec?w=800"],
        "Skater Jumps": ["XOTO2qWRy9U", "https://images.unsplash.com/photo-1599058917765-a780eda07a3e?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Skater_Jumps.gif"],
        "Ski Erg": ["4zWu1yuJ0_g", "https://images.unsplash.com/photo-1519505907962-0a6cb0167c73?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Ski_Erg.gif"],
        "Skull Crushers": ["https://images.unsplash.com/photo-1574680178050-55c6a6a96e0a?w=800"],
        "Sled Pull": ["aA5EGQjG1k4", "https://images.unsplash.com/photo-1526506118085-60ce8714f8c5?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Sled_Pull.gif"],
        "Sled Push": ["aA5EGQjG1k4", "https://images.unsplash.com/photo-1526506118085-60ce8714f8c5?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Sled_Push.gif"],
        "Spin Cycling": ["Ry7t3LDKC0M", "https://images.unsplash.com/photo-1540497077202-7c8a3999166f?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Spin_Cycling.gif"],
        "Sprint Intervals": ["https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Sprint_Intervals.gif"],
        "Sprinting": ["https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Sprinting.gif"],
        "Squats": ["ultWKEGEagU"],
        "Stair Climber": ["VCPp1DRoQ50", "https://images.unsplash.com/photo-1538805060514-97d9cc17730c?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Stair_Climber.gif"],
        "Stair Climbing": ["VCPp1DRoQ50", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Stair_Climbing.gif"],
        "Standing Calf Raise": ["YMBKLiP_gSg", "https://images.unsplash.com/photo-1574680096145-d05b474e2155?w=800"],
        "Stationary Bike": ["Ry7t3LDKC0M", "https://images.unsplash.com/photo-1540497077202-7c8a3999166f?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Stationary_Bike.gif"],
        "Swimming": ["gh5-CbMSBLk", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Swimming.gif"],
        "T-Bar Row": ["https://images.unsplash.com/photo-1526506118085-60ce8714f8c5?w=800"],
        "Tennis": ["B2ariSf-WJ4", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Tennis.gif"],
        "Trail Running": ["https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=800"],
        "Treadmill (Cardio)": ["9k2FYM93xWc", "https://images.unsplash.com/photo-1538805060514-97d9cc17730c?w=800", "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/Treadmill_Cardio.gif"],
        "Tricep Pushdown": ["https://images.unsplash.com/photo-1574680178050-55c6a6a96e0a?w=800"],
        "Upright Row": ["https://images.unsplash.com/photo-1583454110551-21f2fa2afe61?w=800"],
    ]

    static func allows(_ value: String, for name: String) -> Bool {
        excluded[name]?.contains(value) != true
    }
}
