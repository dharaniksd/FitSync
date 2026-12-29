import SwiftData
import Foundation

// MARK: - Plan Duration

enum PlanDuration: String, Codable, CaseIterable {
    case fourWeeks = "4 Weeks"
    case threeWeeks    = "3 Weeks"
    case sixWeeks      = "6 Weeks"
    case eightWeeks    = "8 Weeks"
    case twelveWeeks   = "12 Weeks"
    case threeMonths   = "3 Months"
    case sixMonths     = "6 Months"
    case nineMonths    = "9 Months"
    case twelveMonths  = "12 Months"

    var totalWeeks: Int {
        switch self {
        case .fourWeeks: return 4
        case .threeWeeks:   return 3
        case .sixWeeks:     return 6
        case .eightWeeks:   return 8
        case .twelveWeeks:  return 12
        case .threeMonths:  return 13
        case .sixMonths:    return 26
        case .nineMonths:   return 39
        case .twelveMonths: return 52
        }
    }
}

// MARK: - Fitness Goal

enum FitnessGoal: String, Codable, CaseIterable {
    case weightLoss           = "Weight Loss"
    case muscleGain           = "Muscle Gain"
    case strength             = "Strength"
    case endurance            = "Endurance"
    case maintainFitness = "Maintain Fitness"
    case overallFitness       = "Overall Fitness"
    case athleticPerformance  = "Athletic Performance"
    case flexibility          = "Flexibility & Mobility"
    case bodyRecomposition    = "Body Recomposition"

    var icon: String {
        switch self {
        case .weightLoss:          return "flame.fill"
        case .muscleGain:          return "dumbbell.fill"
        case .strength:            return "bolt.fill"
        case .endurance:           return "heart.fill"
        case .overallFitness, .maintainFitness:      return "figure.run"
        case .athleticPerformance: return "trophy.fill"
        case .flexibility:         return "figure.flexibility"
        case .bodyRecomposition:   return "arrow.triangle.2.circlepath"
        }
    }

    var accentColor: String {
        switch self {
        case .weightLoss:          return "orange"
        case .muscleGain:          return "blue"
        case .strength:            return "red"
        case .endurance:           return "pink"
        case .overallFitness, .maintainFitness:      return "green"
        case .athleticPerformance: return "yellow"
        case .flexibility:         return "purple"
        case .bodyRecomposition:   return "teal"
        }
    }

    var goalDescription: String {
        switch self {
        case .weightLoss:
            return "Burn fat through cardio-focused training combined with resistance work. HIIT and moderate weights in a calorie-deficit structure."
        case .muscleGain:
            return "Progressive overload hypertrophy training. High volume, moderate-to-heavy weights, compound and isolation movements."
        case .strength:
            return "Powerlifting-style training focused on increasing 1RM on squat, bench, and deadlift. Low reps, heavy weights."
        case .endurance:
            return "Build cardiovascular and muscular endurance. High reps, circuit training, cardio integration."
        case .overallFitness, .maintainFitness:
            return "Balanced program covering strength, cardio, and flexibility. Great for general health and wellness."
        case .athleticPerformance:
            return "Sport-specific training combining power, speed, agility, and strength for peak athletic output."
        case .flexibility:
            return "Mobility and flexibility-focused plan with yoga, dynamic stretching, and foam rolling protocols."
        case .bodyRecomposition:
            return "Simultaneously lose fat and gain muscle. Balanced macros with strength + cardio combo sessions."
        }
    }
}

// MARK: - Expertise Level

enum ExpertiseLevel: String, Codable, CaseIterable {
    case beginner     = "Beginner"
    case intermediate = "Intermediate"
    case advanced     = "Advanced"

    var levelDescription: String {
        switch self {
        case .beginner:     return "0–6 months of training"
        case .intermediate: return "6 months – 2 years"
        case .advanced:     return "2+ years consistent training"
        }
    }

    var icon: String {
        switch self {
        case .beginner:     return "1.circle.fill"
        case .intermediate: return "2.circle.fill"
        case .advanced:     return "3.circle.fill"
        }
    }
}

// MARK: - WorkoutPlan Model

@Model
final class WorkoutPlan {
    var id: UUID
    var title: String
    var planDescription: String
    var goalRaw: String
    var expertiseRaw: String
    var durationRaw: String
    var startDate: Date
    var pausedAt: Date?
    var isActive: Bool
    var isDefaultPlan: Bool
    @Relationship(deleteRule: .cascade) var weeks: [PlanWeek]
    var createdAt: Date

    var goal: FitnessGoal {
        get { FitnessGoal(rawValue: goalRaw) ?? .overallFitness }
        set { goalRaw = newValue.rawValue }
    }

    var expertise: ExpertiseLevel {
        get { ExpertiseLevel(rawValue: expertiseRaw) ?? .beginner }
        set { expertiseRaw = newValue.rawValue }
    }

    var duration: PlanDuration {
        get { PlanDuration(rawValue: durationRaw) ?? .twelveWeeks }
        set { durationRaw = newValue.rawValue }
    }

    init(
        title: String,
        description: String,
        goal: FitnessGoal,
        expertise: ExpertiseLevel,
        duration: PlanDuration,
        startDate: Date = Date(),
        isDefaultPlan: Bool = false
    ) {
        self.id = UUID()
        self.title = title
        self.planDescription = description
        self.goalRaw = goal.rawValue
        self.expertiseRaw = expertise.rawValue
        self.durationRaw = duration.rawValue
        self.startDate = startDate
        self.isActive = false
        self.isDefaultPlan = isDefaultPlan
        self.weeks = []
        self.createdAt = Date()
    }

    var endDate: Date {
        Calendar.current.date(
            byAdding: .weekOfYear,
            value: duration.totalWeeks,
            to: startDate
        ) ?? startDate
    }

    var currentWeekIndex: Int? {
        guard isActive else { return nil }
        let today = Date()
        guard today >= startDate && today <= endDate else { return nil }
        let elapsed = Calendar.current.dateComponents([.weekOfYear], from: startDate, to: today)
        return min((elapsed.weekOfYear ?? 0), duration.totalWeeks - 1)
    }

    var progressPercentage: Double {
        guard isActive else { return 0 }
        let today = Date()
        guard today >= startDate else { return 0 }
        if today >= endDate { return 1.0 }
        let total = endDate.timeIntervalSince(startDate)
        let elapsed = today.timeIntervalSince(startDate)
        return elapsed / total
    }

    var completedWeeks: Int {
        currentWeekIndex ?? 0
    }

    var currentWeek: PlanWeek? {
        guard let idx = currentWeekIndex else { return nil }
        return weeks.first { $0.weekNumber == idx + 1 }
    }

    var todayScheduledDay: PlanDay? {
        guard let week = currentWeek else { return nil }
        let weekday = Calendar.current.component(.weekday, from: Date()) // 1=Sun
        return week.days.first { $0.weekday == weekday }
    }
}

// MARK: - PlanWeek Model

@Model
final class PlanWeek {
    var id: UUID
    var repeatStartedAt: Date?
    var weekNumber: Int
    var focus: String
    var weekNotes: String
    @Relationship(deleteRule: .cascade) var days: [PlanDay]

    init(weekNumber: Int, focus: String, notes: String = "") {
        self.id = UUID()
        self.weekNumber = weekNumber
        self.focus = focus
        self.weekNotes = notes
        self.days = []
    }
}

// MARK: - PlanDay Model

@Model
final class PlanDay {
    var id: UUID
    var libraryTemplateID: UUID?
    var weekday: Int        // 1=Sun, 2=Mon ... 7=Sat
    var label: String
    var isRestDay: Bool
    var manuallyCompletedAt: Date?
    var skippedAt: Date?
    @Relationship(deleteRule: .cascade) var exercises: [PlanExerciseEntry]

    init(weekday: Int, label: String, isRestDay: Bool = false) {
        self.id = UUID()
        self.weekday = weekday
        self.label = label
        self.isRestDay = isRestDay
        self.exercises = []
    }

    var weekdayName: String {
        let symbols = Calendar.current.weekdaySymbols
        guard weekday >= 1 && weekday <= 7 else { return "" }
        return symbols[weekday - 1]
    }

    var shortWeekdayName: String {
        let symbols = Calendar.current.shortWeekdaySymbols
        guard weekday >= 1 && weekday <= 7 else { return "" }
        return symbols[weekday - 1]
    }
}

// MARK: - PlanExerciseEntry Model

@Model
final class PlanExerciseEntry {
    var id: UUID
    var exerciseID: UUID?
    var exerciseName: String
    var sets: Int
    var reps: String        // e.g. "8-12" or "AMRAP" or "30 sec"
    var restSeconds: Int
    var entryNotes: String
    var order: Int

    init(
        exerciseName: String,
        sets: Int,
        reps: String,
        restSeconds: Int = 90,
        notes: String = "",
        order: Int = 0
    ) {
        self.id = UUID()
        self.exerciseName = exerciseName
        self.sets = sets
        self.reps = reps
        self.restSeconds = restSeconds
        self.entryNotes = notes
        self.order = order
    }
}


extension PlanWeek {
    var trainingDays: [PlanDay] {
        days.filter { !$0.isRestDay && !$0.exercises.isEmpty }
            .sorted { ($0.weekday + 5) % 7 < ($1.weekday + 5) % 7 }
    }
}

extension WorkoutPlan {
    func displayWeek(_ week: PlanWeek) -> Int {
        title == DefaultPlansBuilder.phaseThreeTitle && weekNumberStartsAtOne ? week.weekNumber + 7 : week.weekNumber
    }

    private var weekNumberStartsAtOne: Bool {
        weeks.contains { $0.weekNumber == 1 }
    }
}

// Use day IDs across the entire plan. Repeats count once and deleting the last
// linked log reopens the day unless it also has a manual decision.
struct PlanProgress {
    let weeks: [PlanWeek]
    let logs: [UUID: WorkoutSession]
    let activeDayID: UUID?
    let pending: [PlanDay]
    let total: Int

    init(plan: WorkoutPlan, sessions: [WorkoutSession]) {
        weeks = plan.weeks.sorted { $0.weekNumber < $1.weekNumber }
        var finished: [UUID: WorkoutSession] = [:]
        var active: UUID?
        for session in sessions where session.sourcePlanId == plan.id {
            guard let id = session.sourcePlanDayId else { continue }
            if session.isFinished {
                if let prior = finished[id], prior.date > session.date { continue }
                finished[id] = session
            } else {
                active = id
            }
        }
        logs = finished
        activeDayID = active
        let days = weeks.flatMap(\.trainingDays)
        total = days.count
        pending = days.filter { finished[$0.id] == nil && $0.manuallyCompletedAt == nil && $0.skippedAt == nil }
    }

    var next: PlanDay? { pending.first { $0.id != activeDayID } }
    var currentWeek: PlanWeek? {
        guard let id = pending.first?.id else { return nil }
        return weeks.first { $0.days.contains { $0.id == id } }
    }
    var fraction: Double { total == 0 ? 0 : Double(total - pending.count) / Double(total) }

    func completion(_ day: PlanDay) -> Date? {
        if let log = logs[day.id] { return log.completedAt ?? log.date }
        return day.manuallyCompletedAt
    }

    func summary(_ week: PlanWeek) -> String {
        let days = week.trainingDays
        let done = days.filter { completion($0) != nil }.count
        let skipped = days.filter { completion($0) == nil && $0.skippedAt != nil }.count
        if skipped > 0 {
            return String(localized: "\(done) of \(days.count) completed · \(skipped) skipped")
        }
        return String(localized: "\(done) of \(days.count) completed")
    }
}
