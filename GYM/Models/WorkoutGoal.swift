import Foundation
import SwiftData

// MARK: - Goal Type

enum GoalType: String, CaseIterable, Codable {
    case weeklyFrequency  = "weekly_frequency"
    case totalVolume      = "total_volume"
    case exerciseWeight   = "exercise_weight"
    case exerciseReps     = "exercise_reps"
    case streak           = "streak"
    case bodyweight       = "bodyweight"
    case caloriesBurned   = "calories_burned"   // weekly kcal target

    var displayName: String {
        switch self {
        case .weeklyFrequency:  return "Weekly Workouts"
        case .totalVolume:      return "Total Volume"
        case .exerciseWeight:   return "Lift Target Weight"
        case .exerciseReps:     return "Hit Target Reps"
        case .streak:           return "Workout Streak"
        case .bodyweight:       return "Bodyweight Goal"
        case .caloriesBurned:   return "Calories Burned"
        }
    }

    var systemImage: String {
        switch self {
        case .weeklyFrequency:  return "calendar.badge.checkmark"
        case .totalVolume:      return "scalemass.fill"
        case .exerciseWeight:   return "arrow.up.circle.fill"
        case .exerciseReps:     return "repeat.circle.fill"
        case .streak:           return "flame.fill"
        case .bodyweight:       return "figure.stand"
        case .caloriesBurned:   return "flame.circle.fill"
        }
    }

    var unit: String {
        switch self {
        case .weeklyFrequency:  return "workouts/week"
        case .totalVolume:      return UserSettings.shared.weightUnit.rawValue
        case .exerciseWeight:   return UserSettings.shared.weightUnit.rawValue
        case .exerciseReps:     return "reps"
        case .streak:           return "days"
        case .bodyweight:       return UserSettings.shared.weightUnit.rawValue
        case .caloriesBurned:   return "kcal/week"
        }
    }
}

// MARK: - Goal Status

enum GoalStatus: String, Codable {
    case active    = "active"
    case completed = "completed"
    case failed    = "failed"
    case paused    = "paused"
}

// MARK: - WorkoutGoal Model

@Model
final class WorkoutGoal {
    var id: UUID
    var title: String
    var goalTypeRaw: String
    var targetValue: Double
    var currentValue: Double
    var exerciseName: String      // for exercise-specific goals
    var statusRaw: String
    var createdAt: Date
    var deadline: Date?
    var completedAt: Date?
    var notes: String

    var goalType: GoalType {
        get { GoalType(rawValue: goalTypeRaw) ?? .weeklyFrequency }
        set { goalTypeRaw = newValue.rawValue }
    }

    var status: GoalStatus {
        get { GoalStatus(rawValue: statusRaw) ?? .active }
        set { statusRaw = newValue.rawValue }
    }

    var progress: Double {
        guard targetValue > 0 else { return 0 }
        return min(currentValue / targetValue, 1.0)
    }

    var progressPercent: Int { Int(progress * 100) }

    var isCompleted: Bool { status == .completed || progress >= 1.0 }

    init(
        id: UUID = UUID(),
        title: String,
        goalType: GoalType,
        targetValue: Double,
        currentValue: Double = 0,
        exerciseName: String = "",
        status: GoalStatus = .active,
        createdAt: Date = Date(),
        deadline: Date? = nil,
        completedAt: Date? = nil,
        notes: String = ""
    ) {
        self.id = id
        self.title = title
        self.goalTypeRaw = goalType.rawValue
        self.targetValue = targetValue
        self.currentValue = currentValue
        self.exerciseName = exerciseName
        self.statusRaw = status.rawValue
        self.createdAt = createdAt
        self.deadline = deadline
        self.completedAt = completedAt
        self.notes = notes
    }
}

// MARK: - Achievement Model

enum AchievementCategory: String, CaseIterable, Codable {
    case milestone   = "milestone"
    case streak      = "streak"
    case strength    = "strength"
    case volume      = "volume"
    case consistency = "consistency"
    case explorer    = "explorer"
}

@Model
final class Achievement {
    var id: UUID
    var title: String
    var detail: String
    var systemImage: String
    var categoryRaw: String
    var earnedAt: Date?
    var isEarned: Bool
    var threshold: Double   // numeric threshold that unlocks it

    var category: AchievementCategory {
        get { AchievementCategory(rawValue: categoryRaw) ?? .milestone }
        set { categoryRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        title: String,
        detail: String,
        systemImage: String,
        category: AchievementCategory,
        isEarned: Bool = false,
        earnedAt: Date? = nil,
        threshold: Double = 0
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.systemImage = systemImage
        self.categoryRaw = category.rawValue
        self.isEarned = isEarned
        self.earnedAt = earnedAt
        self.threshold = threshold
    }
}

// MARK: - Achievement Definitions

struct AchievementDefinition {
    let id: String
    let title: String
    let detail: String
    let systemImage: String
    let category: AchievementCategory
    let threshold: Double
    let checkUnlocked: ([WorkoutSession]) -> Bool

    static let all: [AchievementDefinition] = [
        // Milestone
        AchievementDefinition(
            id: "first_workout", title: "First Step 🏁",
            detail: "Completed your very first workout",
            systemImage: "1.circle.fill", category: .milestone, threshold: 1,
            checkUnlocked: { sessions in sessions.filter(\.isFinished).count >= 1 }
        ),
        AchievementDefinition(
            id: "ten_workouts", title: "Getting Serious 💪",
            detail: "Completed 10 workouts",
            systemImage: "10.circle.fill", category: .milestone, threshold: 10,
            checkUnlocked: { sessions in sessions.filter(\.isFinished).count >= 10 }
        ),
        AchievementDefinition(
            id: "fifty_workouts", title: "Half Century 🎯",
            detail: "Completed 50 workouts",
            systemImage: "50.circle.fill", category: .milestone, threshold: 50,
            checkUnlocked: { sessions in sessions.filter(\.isFinished).count >= 50 }
        ),
        AchievementDefinition(
            id: "hundred_workouts", title: "Century Club 🏆",
            detail: "Completed 100 workouts",
            systemImage: "100.circle.fill", category: .milestone, threshold: 100,
            checkUnlocked: { sessions in sessions.filter(\.isFinished).count >= 100 }
        ),
        // Streak
        AchievementDefinition(
            id: "streak_7", title: "Week Warrior 🔥",
            detail: "Maintained a 7-day workout streak",
            systemImage: "flame.fill", category: .streak, threshold: 7,
            checkUnlocked: { sessions in
                let cal = Calendar.current
                var streak = 0
                var day = cal.startOfDay(for: Date())
                for _ in 0..<365 {
                    if sessions.filter(\.isFinished).contains(where: { cal.startOfDay(for: $0.date) == day }) {
                        streak += 1
                        day = cal.date(byAdding: .day, value: -1, to: day) ?? day
                    } else { break }
                }
                return streak >= 7
            }
        ),
        AchievementDefinition(
            id: "streak_30", title: "Iron Commitment 🦾",
            detail: "Maintained a 30-day workout streak",
            systemImage: "bolt.fill", category: .streak, threshold: 30,
            checkUnlocked: { sessions in
                let cal = Calendar.current
                var streak = 0
                var day = cal.startOfDay(for: Date())
                for _ in 0..<365 {
                    if sessions.filter(\.isFinished).contains(where: { cal.startOfDay(for: $0.date) == day }) {
                        streak += 1
                        day = cal.date(byAdding: .day, value: -1, to: day) ?? day
                    } else { break }
                }
                return streak >= 30
            }
        ),
        // Volume
        AchievementDefinition(
            id: "volume_1000", title: "Volume King 👑",
            detail: "Lifted 1,000 \(UserSettings.shared.weightUnit.rawValue) total volume in a single session",
            systemImage: "scalemass.fill", category: .volume, threshold: 1000,
            checkUnlocked: { sessions in
                sessions.filter(\.isFinished).contains { $0.totalVolume() >= 1000 }
            }
        ),
        AchievementDefinition(
            id: "volume_10000", title: "Volume Monster 🦣",
            detail: "Accumulated 10,000 \(UserSettings.shared.weightUnit.rawValue) total volume all-time",
            systemImage: "chart.bar.fill", category: .volume, threshold: 10000,
            checkUnlocked: { sessions in
                sessions.filter(\.isFinished).reduce(0) { $0 + $1.totalVolume() } >= 10000
            }
        ),
        // Strength
        AchievementDefinition(
            id: "double_bodyweight", title: "Double Trouble 💥",
            detail: "Achieved estimated 1RM of 2× bodyweight on any exercise",
            systemImage: "arrow.up.circle.fill", category: .strength, threshold: 2,
            checkUnlocked: { sessions in
                let bw = UserSettings.shared.userBodyweight
                guard bw > 0 else { return false }
                return sessions.filter(\.isFinished)
                    .flatMap { $0.sessionExercises }
                    .contains { $0.bestEstimated1RM() >= bw * 2 }
            }
        ),
        // Consistency
        AchievementDefinition(
            id: "four_week_consistent", title: "Consistent Crusher 📅",
            detail: "Worked out at least 3 days every week for 4 consecutive weeks",
            systemImage: "calendar.badge.checkmark", category: .consistency, threshold: 4,
            checkUnlocked: { sessions in
                let cal = Calendar.current
                let finished = sessions.filter(\.isFinished)
                var weeks = 0
                for weekOffset in 0..<4 {
                    let start = cal.date(byAdding: .weekOfYear, value: -weekOffset, to: Date())!
                    let weekStart = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: start))!
                    let weekEnd = cal.date(byAdding: .day, value: 7, to: weekStart)!
                    let count = Set(finished.filter { $0.date >= weekStart && $0.date < weekEnd }
                        .map { cal.startOfDay(for: $0.date) }).count
                    if count >= 3 { weeks += 1 }
                }
                return weeks >= 4
            }
        ),
        // Explorer
        AchievementDefinition(
            id: "explorer_10", title: "Explorer 🗺️",
            detail: "Logged 10 different exercises",
            systemImage: "figure.strengthtraining.traditional", category: .explorer, threshold: 10,
            checkUnlocked: { sessions in
                let names = sessions.filter(\.isFinished)
                    .flatMap { $0.sessionExercises }
                    .compactMap { $0.exercise?.name }
                return Set(names).count >= 10
            }
        ),
        // Calorie achievements
        AchievementDefinition(
            id: "calories_500", title: "Furnace 🔥",
            detail: "Burned 500 kcal in a single workout",
            systemImage: "flame.fill", category: .milestone, threshold: 500,
            checkUnlocked: { sessions in
                sessions.filter(\.isFinished).contains { $0.estimatedCaloriesBurned >= 500 }
            }
        ),
        AchievementDefinition(
            id: "calories_5000", title: "Inferno 🌋",
            detail: "Burned 5,000 kcal across all workouts",
            systemImage: "flame.circle.fill", category: .volume, threshold: 5000,
            checkUnlocked: { sessions in
                sessions.filter(\.isFinished).reduce(0) { $0 + $1.estimatedCaloriesBurned } >= 5000
            }
        ),
    ]
}
