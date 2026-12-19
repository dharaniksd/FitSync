import Foundation

// MARK: - CalorieBurnCalculator
// MET (Metabolic Equivalent of Task) based calorie estimator.
// Formula: kcal = MET × bodyWeight(kg) × durationHours
// Source: Compendium of Physical Activities (Ainsworth et al.)

struct CalorieBurnCalculator {

    // MARK: - MET Table
    // Ordered by specificity – first match wins.

    private static let metTable: [(keywords: [String], met: Double)] = [
        // High-intensity cardio / HIIT
        (["jump rope", "skipping"],                              11.0),
        (["burpee"],                                             10.0),
        (["mountain climber"],                                   10.0),
        (["sprint", "treadmill run"],                            9.5),
        (["stair", "step mill"],                                  9.0),
        (["rowing machine", "rower", "row machine"],              7.0),
        (["stationary bike", "cycling", "bike"],                  7.0),
        (["battle rope"],                                         8.5),
        (["box jump", "jump squat", "broad jump"],                8.0),
        (["kettlebell swing"],                                    7.5),
        (["elliptical"],                                          5.5),
        (["treadmill walk", "walk"],                              3.5),
        (["sled push", "sled"],                                   9.0),
        (["farmer carry", "farmer walk"],                         5.0),

        // Heavy compound strength
        (["power clean", "hang clean", "hang snatch"],            6.5),
        (["deadlift", "trap bar"],                                6.0),
        (["back squat", "front squat", "goblet squat"],           5.5),
        (["hack squat"],                                          5.0),
        (["romanian deadlift", "rdl", "stiff leg deadlift"],      5.0),
        (["bench press", "close grip bench"],                     5.0),
        (["barbell row", "bent over row"],                        4.5),
        (["overhead press", "military press", "push press", "ohp"], 4.5),

        // Moderate compound
        (["pull-up", "pull up", "pullup", "weighted pull",
          "chin up", "chinup", "lat pulldown"],                   4.0),
        (["dip", "chest dip"],                                    3.8),
        (["push-up", "push up", "pushup"],                        3.8),
        (["lunge", "split squat", "bulgarian"],                   4.0),
        (["hip thrust", "glute bridge"],                          3.5),
        (["leg press"],                                           4.0),
        (["incline", "decline"],                                  4.5),

        // Isolation / machines / cables
        (["curl", "extension", "fly", "raise",
          "cable", "machine", "pullover"],                        3.0),

        // Core
        (["plank", "crunch", "ab wheel", "hanging leg",
          "cable crunch", "rollout", "bicycle"],                  3.5),

        // Mobility / recovery
        (["stretch", "yoga", "mobility", "foam roll",
          "sun salutation", "pigeon", "child"],                   2.5),

        // Cardio fallback
        (["cardio", "run", "jog"],                                8.0),

        // General strength fallback (must be last)
        ([""],                                                    3.5)
    ]

    // MARK: - Public API

    /// Returns the MET value for an exercise name.
    static func met(for exerciseName: String) -> Double {
        let lower = exerciseName.lowercased()
        for entry in metTable {
            if entry.keywords.contains(where: { kw in
                !kw.isEmpty && lower.contains(kw)
            }) {
                return entry.met
            }
        }
        return 3.5
    }

    /// Computes total calories burned for a finished WorkoutSession.
    /// Weights in SetEntry are stored in the user's chosen unit — we convert to kg for the formula.
    static func totalCalories(for session: WorkoutSession) -> Double {
        let settings = UserSettings.shared
        let bodyweightKg = bodyweightInKg(settings: settings)
        guard bodyweightKg > 20 else { return estimateFromDuration(session.duration, bodyweightKg: 75) }

        var total = 0.0
        let weightToKg: Double = settings.weightUnit == .lb ? 0.453592 : 1.0

        for se in session.sessionExercises {
            let name  = se.exercise?.name ?? ""
            let metV  = met(for: name)
            let isCardio = se.exercise?.isCardio ?? false

            for set in se.sets {
                if isCardio {
                    // Cardio: use actual duration in set
                    let durationHours = Double(set.durationSeconds) / 3600.0
                    total += metV * bodyweightKg * durationHours
                } else {
                    // Strength: estimate active time as ~3 sec/rep
                    let reps = set.reps
                    guard reps > 0 else { continue }
                    let activeHours = Double(reps) * 3.0 / 3600.0
                    let liftedKg    = set.weight * weightToKg
                    // Load bonus: heavier relative to bodyweight = more kcal
                    let loadFactor  = liftedKg > 0 ? min(1.0 + (liftedKg / bodyweightKg) * 0.15, 2.5) : 1.0
                    total += metV * bodyweightKg * activeHours * loadFactor
                }
            }
        }

        // Add passive burn during rest periods (approx 60% of total session time is rest)
        let durationHours = session.duration / 3600.0
        let restBurn = 1.2 * bodyweightKg * durationHours * 0.6
        total += restBurn

        return (total * 10).rounded() / 10   // round to 1 decimal
    }

    /// Quick estimate when no set data is available (e.g. live session display).
    static func estimateFromDuration(_ durationSeconds: TimeInterval, bodyweightKg: Double = 75) -> Double {
        // Average MET of 5.0 for a general workout
        let hours = durationSeconds / 3600.0
        return (5.0 * bodyweightKg * hours * 10).rounded() / 10
    }

    /// Returns the user's bodyweight always in kg regardless of their unit setting.
    static func bodyweightInKg(settings: UserSettings) -> Double {
        let bw = settings.userBodyweight
        guard bw > 0 else { return 0 }
        return settings.weightUnit == .lb ? bw * 0.453592 : bw
    }

    /// Formatted calorie string, e.g. "312 kcal"
    static func formatted(_ calories: Double) -> String {
        if calories <= 0 { return "" }
        return "\(Int(calories.rounded())) kcal"
    }
}
