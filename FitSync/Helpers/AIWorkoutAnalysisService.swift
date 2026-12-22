import Foundation
import NaturalLanguage

// MARK: - Analysis Models

struct WorkoutInsight: Identifiable, Equatable {
    let id = UUID()
    let category: InsightCategory
    let title: String
    let detail: String
    let severity: InsightSeverity
    let actionable: String?

    enum InsightCategory: String, CaseIterable {
        case volume      = "Volume"
        case frequency   = "Frequency"
        case balance     = "Balance"
        case recovery    = "Recovery"
        case progression = "Progression"
        case streak      = "Streak"

        var systemImage: String {
            switch self {
            case .volume:      return "chart.bar.fill"
            case .frequency:   return "calendar.badge.clock"
            case .balance:     return "scale.3d"
            case .recovery:    return "heart.fill"
            case .progression: return "arrow.up.right.circle.fill"
            case .streak:      return "flame.fill"
            }
        }
    }

    enum InsightSeverity {
        case positive, neutral, warning, tip

        var color: String {
            switch self {
            case .positive: return "green"
            case .neutral:  return "blue"
            case .warning:  return "orange"
            case .tip:      return "purple"
            }
        }
    }
}

struct WorkoutSuggestion: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let body: String
    let icon: String
    let tag: String
}

struct AIAnalysisReport: Equatable {
    var insights: [WorkoutInsight]
    var suggestions: [WorkoutSuggestion]
    var summaryText: String           // Used with Writing Tools / text editing
    var generatedAt: Date
    var aiEnhancedText: String?       // Populated by Apple Intelligence Writing Tools
    var recoveryScore: RecoveryScore?
    var deloadRecommendation: DeloadRecommendation?
}

// MARK: - Recovery Score

struct RecoveryScore: Equatable {
    /// 0–100 score estimating training readiness
    let score: Int
    let label: String
    let detail: String
    let factors: [RecoveryFactor]

    var color: String {
        switch score {
        case 80...100: return "green"
        case 60..<80:  return "blue"
        case 40..<60:  return "orange"
        default:       return "red"
        }
    }

    struct RecoveryFactor: Identifiable, Equatable {
        let id = UUID()
        let name: String
        let impact: Int   // -50…+50
        let description: String
    }
}

// MARK: - Deload Recommendation

struct DeloadRecommendation: Equatable {
    let shouldDeload: Bool
    let urgency: DeloadUrgency
    let reasons: [String]
    let suggestedDuration: Int   // days
    let targetVolumePercent: Int // e.g. 50 = "reduce to 50% of normal volume"

    enum DeloadUrgency: String, Equatable {
        case suggested  = "Suggested"
        case recommended = "Recommended"
        case urgent     = "Urgent"
    }
}


// MARK: - AI Workout Analysis Service

/// On-device workout analysis using NaturalLanguage + rule-based ML.
/// On iOS 18+ devices with Apple Intelligence enabled the summary text
/// is surfaced through Writing Tools so the user can refine it naturally.
final class AIWorkoutAnalysisService {

    static let shared = AIWorkoutAnalysisService()
    private init() {}

    // MARK: - Public API

    /// Analyse an array of finished WorkoutSession objects and return an AIAnalysisReport.
    @MainActor
    func analyse(sessions: [WorkoutSession], settings: UserSettings, library: [Exercise], goal: Int) async -> AIAnalysisReport {
        let finished = sessions.filter { $0.isFinished && $0.date <= Date() }
        let insights = buildInsights(from: finished, settings: settings, goal: goal)
        let recovery = computeRecoveryScore(sessions: finished)
        let deload = computeDeloadRecommendation(sessions: finished)
        let suggestions = buildSuggestions(from: finished, library: library, settings: settings,
                                           recovery: recovery, deload: deload, goal: goal)
        let summary = suggestions.map { "\($0.title)\n\($0.body)" }.joined(separator: "\n\n") + "\n\n" +
            buildSummaryText(sessions: finished, insights: insights, settings: settings)

        return AIAnalysisReport(
            insights: insights,
            suggestions: suggestions,
            summaryText: summary,
            generatedAt: Date(),
            aiEnhancedText: nil,
            recoveryScore: recovery,
            deloadRecommendation: deload
        )
    }

    // MARK: - Recovery Score Engine

    private func computeRecoveryScore(sessions: [WorkoutSession]) -> RecoveryScore {
        var score = 80
        var factors: [RecoveryScore.RecoveryFactor] = []

        // Factor 1: Days since last workout
        let daysSinceLast: Int
        if let lastDate = sessions.sorted(by: { $0.date > $1.date }).first?.date {
            daysSinceLast = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: lastDate), to: Calendar.current.startOfDay(for: Date())).day ?? 0
        } else {
            daysSinceLast = 7
        }

        if daysSinceLast == 0 {
            score -= 15
            factors.append(RecoveryScore.RecoveryFactor(name: "Trained Today", impact: -15,
                description: "You trained today — muscles may still be recovering."))
        } else if daysSinceLast == 1 {
            score -= 5
            factors.append(RecoveryScore.RecoveryFactor(name: "Trained Yesterday", impact: -5,
                description: "One rest day is minimal. Consider a lighter session."))
        } else if daysSinceLast >= 2 {
            score += 10
            factors.append(RecoveryScore.RecoveryFactor(name: "Rest Days", impact: +10,
                description: "\(daysSinceLast) days since last workout — good recovery time."))
        }

        // Factor 2: Volume trend (overreaching check)
        let last7Vol = totalVolume(sessions: sessions.filter { $0.date >= daysAgo(7) })
        let prior7Vol = totalVolume(sessions: sessions.filter { $0.date >= daysAgo(14) && $0.date < daysAgo(7) })
        if prior7Vol > 0 {
            let ratio = last7Vol / prior7Vol
            if ratio > 1.5 {
                score -= 20
                factors.append(RecoveryScore.RecoveryFactor(name: "Volume Spike", impact: -20,
                    description: String(format: "Volume jumped %.0f%% vs prior week — overreaching risk.", (ratio - 1) * 100)))
            } else if ratio < 0.7 && prior7Vol > 0 {
                score += 10
                factors.append(RecoveryScore.RecoveryFactor(name: "Reduced Load", impact: +10,
                    description: "Lower training load this week supports recovery."))
            }
        }

        // Factor 3: Back-to-back training days
        let consecutivePairs = countConsecutiveDayPairs(sessions: sessions.filter { $0.date >= daysAgo(7) })
        if consecutivePairs >= 3 {
            score -= 15
            factors.append(RecoveryScore.RecoveryFactor(name: "Consecutive Days", impact: -15,
                description: "Multiple back-to-back training days increase fatigue."))
        }

        // Factor 4: Workout frequency last 4 weeks
        let last28Count = sessions.filter { $0.date >= daysAgo(28) }.count
        if last28Count >= 16 {
            score -= 10
            factors.append(RecoveryScore.RecoveryFactor(name: "High Frequency Block", impact: -10,
                description: "4+ workouts/week sustained for a month — fatigue may be accumulating."))
        } else if last28Count >= 8 {
            score += 5
            factors.append(RecoveryScore.RecoveryFactor(name: "Consistent Training", impact: +5,
                description: "Good training frequency suggests well-adapted recovery capacity."))
        }

        score = max(0, min(100, score))

        let label: String
        let detail: String
        switch score {
        case 80...100:
            label = "Well Recovered"
            detail = "Recent workout load is low. This estimate uses workout history only."
        case 60..<80:
            label = "Recovering"
            detail = "This estimate reflects recent workouts. Consider your energy and sleep before training."
        case 40..<60:
            label = "Fatigued"
            detail = "Consider a lighter session or active recovery today."
        default:
            label = "High Fatigue"
            detail = "Your body needs rest. A complete rest day or gentle movement is recommended."
        }

        return RecoveryScore(score: score, label: label, detail: detail, factors: factors)
    }

    // MARK: - Deload Recommendation Engine

    private func computeDeloadRecommendation(sessions: [WorkoutSession]) -> DeloadRecommendation {
        var reasons: [String] = []
        var deloadScore = 0

        // Criterion 1: 4+ consecutive weeks of high volume
        let weeklyVolumes: [Double] = (0..<6).map { weekOffset in
            let start = daysAgo(weekOffset * 7 + 7)
            let end   = daysAgo(weekOffset * 7)
            return totalVolume(sessions: sessions.filter { $0.date >= start && $0.date < end })
        }
        let highVolumeWeeks = weeklyVolumes.prefix(while: { $0 > 0 }).count
        if highVolumeWeeks >= 4 {
            deloadScore += 3
            reasons.append("4+ consecutive weeks of consistent training volume")
        }

        // Criterion 2: Frequency over 5 sessions/week recently
        let last7Count = sessions.filter { $0.date >= daysAgo(7) }.count
        if last7Count >= 5 {
            deloadScore += 2
            reasons.append("High training frequency (\(last7Count) sessions last week)")
        }

        // Criterion 3: Total sessions in 6 weeks
        let totalSessions6w = sessions.filter { $0.date >= daysAgo(42) }.count
        if totalSessions6w >= 18 {
            deloadScore += 2
            reasons.append("Heavy training block (\(totalSessions6w) sessions in 6 weeks)")
        }

        // Criterion 4: Back-to-back sessions pattern
        let consecutivePairs = countConsecutiveDayPairs(sessions: sessions.filter { $0.date >= daysAgo(14) })
        if consecutivePairs >= 4 {
            deloadScore += 2
            reasons.append("Frequent back-to-back training days detected")
        }

        // Criterion 5: Volume spike
        let last7Vol  = totalVolume(sessions: sessions.filter { $0.date >= daysAgo(7) })
        let prior7Vol = totalVolume(sessions: sessions.filter { $0.date >= daysAgo(14) && $0.date < daysAgo(7) })
        if prior7Vol > 0 && last7Vol / prior7Vol > 1.4 {
            deloadScore += 2
            reasons.append("Volume increased >40% vs prior week")
        }

        // A regular training schedule alone is insufficient to recommend a deload.
        let shouldDeload = deloadScore >= 3 && reasons.count >= 2
        let urgency: DeloadRecommendation.DeloadUrgency
        switch deloadScore {
        case 7...: urgency = .urgent
        case 5..<7: urgency = .recommended
        default:   urgency = .suggested
        }

        return DeloadRecommendation(
            shouldDeload: shouldDeload,
            urgency: urgency,
            reasons: reasons,
            suggestedDuration: deloadScore >= 7 ? 7 : 5,
            targetVolumePercent: deloadScore >= 7 ? 40 : 50
        )
    }


    // MARK: - Insights Engine

    private func buildInsights(from sessions: [WorkoutSession], settings: UserSettings, goal: Int) -> [WorkoutInsight] {
        var insights: [WorkoutInsight] = []

        // --- Streak ---
        let streak = currentStreak(sessions: sessions)
        if streak >= 7 {
            insights.append(WorkoutInsight(
                category: .streak,
                title: "🔥 \(streak)-Day Streak!",
                detail: "You've been consistent for \(streak) days in a row. Incredible dedication!",
                severity: .positive,
                actionable: nil
            ))
        } else if streak > 0 {
            insights.append(WorkoutInsight(
                category: .streak,
                title: "\(streak)-Day Streak",
                detail: "Keep it going! Consistency is the key to long-term progress.",
                severity: .neutral,
                actionable: nil
            ))
        }

        // --- Frequency (last 4 weeks) ---
        let last28 = sessions.filter { $0.date >= daysAgo(28) }
        let trainingDays = Set(last28.map { Calendar.current.startOfDay(for: $0.date) }).count
        let average = Double(trainingDays) / 4
        insights.append(WorkoutInsight(
            category: .frequency,
            title: String(localized: "Training frequency"),
            detail: String(localized: "Four-week average: \(average.formatted(.number.precision(.fractionLength(0...1)))) training days per week. Your target is \(goal)."),
            severity: average >= Double(goal) ? .positive : .neutral,
            actionable: nil
        ))

        // --- Volume trend (last 2 weeks vs previous 2 weeks) ---
        let recent2w = sessions.filter { $0.date >= daysAgo(14) }
        let prev2w = sessions.filter { $0.date >= daysAgo(28) && $0.date < daysAgo(14) }
        let recentVol = totalVolume(sessions: recent2w)
        let prevVol = totalVolume(sessions: prev2w)

        if prevVol > 0 {
            let change = (recentVol - prevVol) / prevVol * 100
            if change > 10 {
                insights.append(WorkoutInsight(
                    category: .volume,
                    title: "Volume Increasing ↑",
                    detail: String(format: "Your training volume rose by %.0f%% compared to the previous 2 weeks.", change),
                    severity: .positive,
                    actionable: nil
                ))
            } else if change < -15 {
                insights.append(WorkoutInsight(
                    category: .volume,
                    title: "Volume Dropped",
                    detail: String(format: "Volume fell by %.0f%% vs the prior 2 weeks. Planned deload or missed sessions?", abs(change)),
                    severity: .warning,
                    actionable: nil
                ))
            }
        }

        // --- Muscle balance ---
        let muscleMap = muscleGroupCounts(sessions: sessions.filter { $0.date >= daysAgo(28) })
        let pushCount = (muscleMap["Chest"] ?? 0) + (muscleMap["Triceps"] ?? 0) + (muscleMap["Shoulders"] ?? 0)
        let pullCount = (muscleMap["Back"] ?? 0) + (muscleMap["Biceps"] ?? 0)
        if pushCount > 0 && pullCount > 0 {
            let ratio = Double(pushCount) / Double(pullCount)
            if ratio > 1.8 {
                insights.append(WorkoutInsight(
                    category: .balance,
                    title: "Push-Heavy Imbalance",
                    detail: "Your push-to-pull ratio is \(String(format: "%.1f", ratio)):1. This may lead to shoulder issues over time.",
                    severity: .warning,
                    actionable: nil
                ))
            } else if ratio < 0.6 {
                insights.append(WorkoutInsight(
                    category: .balance,
                    title: "Pull-Heavy Imbalance",
                    detail: "You're doing significantly more pulling than pushing. Ensure you're also training chest and shoulders.",
                    severity: .warning,
                    actionable: nil
                ))
            } else {
                insights.append(WorkoutInsight(
                    category: .balance,
                    title: "Balanced Push/Pull",
                    detail: "Your push-to-pull ratio looks healthy — great for joint longevity.",
                    severity: .positive,
                    actionable: nil
                ))
            }
        }

        // --- Recovery (sessions on consecutive days) ---
        let consecutivePairs = countConsecutiveDayPairs(sessions: sessions.filter { $0.date >= daysAgo(28) })
        if consecutivePairs >= 5 {
            insights.append(WorkoutInsight(
                category: .recovery,
                title: "Recovery Risk",
                detail: "You've trained on back-to-back days \(consecutivePairs) times this month. Make sure you're getting quality sleep and nutrition.",
                severity: .warning,
                actionable: "Consider inserting at least one full rest day between intense sessions."
            ))
        }

        // --- Progression (PR detection using NL similarity) ---
        let prExercises = detectProgressedExercises(sessions: sessions)
        if !prExercises.isEmpty {
            let names = prExercises.prefix(3).joined(separator: ", ")
            insights.append(WorkoutInsight(
                category: .progression,
                title: "Personal Records Set",
                detail: "You've hit new personal bests on: \(names). Keep pushing!",
                severity: .positive,
                actionable: nil
            ))
        }

        return insights
    }

    // MARK: - Personalized coaching

    @MainActor
    private func buildSuggestions(
        from sessions: [WorkoutSession], library: [Exercise], settings: UserSettings,
        recovery: RecoveryScore, deload: DeloadRecommendation, goal: Int
    ) -> [WorkoutSuggestion] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        func start(_ days: Int) -> Date {
            calendar.date(byAdding: .day, value: -days, to: today) ?? today
        }
        let recent = sessions.filter { $0.date >= start(6) }
        let previous = sessions.filter { $0.date >= start(13) && $0.date < start(6) }
        func days(_ values: [WorkoutSession]) -> Int {
            Set(values.map { calendar.startOfDay(for: $0.date) }).count
        }
        let minutes = recent.reduce(0) { $0 + $1.duration } / 60
        let weekly = WorkoutSuggestion(
            title: String(localized: "Your week in review"),
            body: String(localized: "Training days in the last 7 days: \(days(recent)). Previous 7 days: \(days(previous)). Minutes trained this period: \(minutes.formatted(.number.precision(.fractionLength(0)))). Weekly target: \(goal)."),
            icon: "calendar", tag: "Weekly review"
        )
        func focus(_ title: String, _ reason: String) -> [WorkoutSuggestion] {
            [WorkoutSuggestion(title: title, body: reason, icon: "scope", tag: "Today"), weekly]
        }
        guard let profile = settings.profile else {
            return focus(String(localized: "Profile unavailable"), String(localized: "Reload your fitness profile in Settings before choosing exercises."))
        }
        guard profile.limitations.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return focus(String(localized: "Review your movement limits"),
                         String(localized: "You saved a limitation. FitSync can’t assess it from notes, so exercise and weight suggestions are paused. Follow your clinician’s guidance."))
        }
        if let date = profile.checkInDate, calendar.isDateInToday(date) {
            let low = profile.energy == .low
            let short = profile.sleepHours.map { $0 < 6 } ?? false
            if low || short {
                let reason = low ? String(localized: "You reported low energy today.") : String(localized: "You logged less than six hours of sleep.")
                return focus(String(localized: "Keep today easy"), String(localized: "\(reason) Consider rest or comfortable movement. Skip load increases today."))
            }
        }
        if recovery.score < 60 || deload.shouldDeload {
            return focus(String(localized: "Make room for recovery"),
                         String(localized: "Your recent training load suggests a lighter day. Review the factors below before deciding whether to train."))
        }
        if recent.contains(where: { $0.date >= today }) {
            return focus(String(localized: "Workout logged"), String(localized: "You’ve already trained today. Review your sets and record how they felt before planning your next session."))
        }

        let theme: String
        switch profile.goal {
        case .strength: theme = String(localized: "Focus on controlled strength sets with ample rest.")
        case .muscleGain: theme = String(localized: "Prioritize repeatable working sets with a full range of motion.")
        case .endurance: theme = String(localized: "Use a steady pace you can sustain throughout the session.")
        case .weightLoss: theme = String(localized: "Choose a repeatable mix of movement and resistance work.")
        case .overallFitness, .maintainFitness: theme = String(localized: "Mix familiar movements from different muscle groups.")
        case .athleticPerformance: theme = String(localized: "Practice your sport’s movement patterns while fresh.")
        case .flexibility: theme = String(localized: "Choose gentle mobility work within a comfortable range.")
        case .bodyRecomposition: theme = String(localized: "Prioritize consistent resistance work and track your reps.")
        }
        let checkedIn = profile.checkInDate.map { calendar.isDateInToday($0) } == true
        let checkIn = checkedIn ? String(localized: "Today’s check-in reviewed.") : String(localized: "Add today’s sleep and energy in your profile.")
        var result = focus(String(localized: "\(profile.goal.rawValue) · \(profile.sessionMinutes) min"),
                           String(localized: "\(theme) \(checkIn)"))
        guard profile.goal != .flexibility else { return result }

        let history = sessions.filter { $0.date >= start(42) }.sorted { $0.date > $1.date }
        var byExercise: [UUID: [(date: Date, sets: [SetEntry])]] = [:]
        var lastTrained: [String: Date] = [:]
        for session in history {
            var seen = Set<UUID>()
            for entry in session.sessionExercises {
                guard let exercise = entry.exercise, seen.insert(exercise.id).inserted else { continue }
                let sets = entry.sets.filter { $0.setType == .working && $0.reps > 0 && $0.weight > 0 }
                if !sets.isEmpty { byExercise[exercise.id, default: []].append((session.date, sets)) }
                if lastTrained[exercise.primaryMuscle] == nil { lastTrained[exercise.primaryMuscle] = session.date }
            }
        }
        let cardio = profile.goal == .endurance
        let options = library.filter {
            $0.isCardio == cardio && matches($0, equipment: profile.equipment)
        }.sorted {
            let familiarA = byExercise[$0.id] != nil
            let familiarB = byExercise[$1.id] != nil
            if familiarA != familiarB { return familiarA }
            let a = lastTrained[$0.primaryMuscle] ?? .distantPast
            let b = lastTrained[$1.primaryMuscle] ?? .distantPast
            if a != b { return a < b }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
        let limit = min(profile.experience == .beginner ? 3 : 5, max(1, profile.sessionMinutes / 10))
        var muscles = Set<String>()
        for exercise in options {
            guard muscles.count < limit else { break }
            let muscle = exercise.primaryMuscle
            guard muscles.insert(muscle).inserted else { continue }
            var lines = [String(localized: "\(muscle) · \(exercise.equipment)")]
            if let date = lastTrained[muscle] {
                lines.append(String(localized: "Last logged for this muscle: \(date.formatted(date: .abbreviated, time: .omitted))."))
            }
            if let logs = byExercise[exercise.id], !cardio {
                lines.append(loadGuidance(logs: logs, settings: settings, beginner: profile.experience == .beginner))
            }
            if let swap = options.first(where: { $0.id != exercise.id && $0.primaryMuscle == muscle }) {
                lines.append(String(localized: "Alternative: \(swap.name)."))
            }
            result.append(WorkoutSuggestion(title: exercise.name, body: lines.joined(separator: " "), icon: exercise.isCardio ? "heart.fill" : "dumbbell.fill", tag: "Exercise options"))
        }
        if muscles.isEmpty {
            result.append(WorkoutSuggestion(title: String(localized: "No matching exercises"),
                body: String(localized: "Check the equipment in your fitness profile or add matching exercises to your library."),
                icon: "slider.horizontal.3", tag: "Equipment"))
        }
        return result
    }

    private func matches(_ exercise: Exercise, equipment: Set<FitnessProfile.Equipment>) -> Bool {
        let key = exercise.equipment.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let required: FitnessProfile.Equipment
        switch key {
        case "bodyweight", "body weight", "none", "no equipment":
            return equipment.isEmpty || equipment.contains(.bodyweight)
        case "dumbbell", "dumbbells": required = .dumbbells
        case "barbell": required = .barbell
        case "bench": required = .bench
        case "machine", "machines": required = .machines
        case "cable", "cables", "cable machine": required = .cables
        case "band", "bands", "resistance band", "resistance bands": required = .bands
        case "kettlebell", "kettlebells": required = .kettlebells
        case "cardio", "cardio equipment", "treadmill", "stationary bike", "elliptical": required = .cardio
        default: return false
        }
        if exercise.name.localizedCaseInsensitiveContains("bench") && !equipment.contains(.bench) { return false }
        return equipment.contains(required)
    }

    private func loadGuidance(logs: [(date: Date, sets: [SetEntry])], settings: UserSettings, beginner: Bool) -> String {
        guard let last = logs.first, let top = last.sets.max(by: { ($0.weight, $0.reps) < ($1.weight, $1.reps) }) else { return "" }
        let unit = settings.weightUnit
        let weight = WeightUnit.kg.convert(top.weight, to: unit).formatted(.number.precision(.fractionLength(0...2)))
        let reference = String(localized: "Last working set at your top weight: \(weight) \(unit.rawValue) × \(top.reps).")
        let repeated = last.date >= daysAgo(14) && !last.sets.contains(where: { $0.rpe >= 9 }) && logs.prefix(3).allSatisfy { log in
            log.sets.map(\.weight).max() == top.weight &&
            log.sets.filter { $0.weight == top.weight }.map(\.reps).max() == top.reps
        }
        if logs.count >= 3 && repeated {
            return String(localized: "\(reference) Same top weight and reps in three sessions. Review technique and effort before changing the load.")
        }
        if last.date < daysAgo(14) || last.sets.contains(where: { $0.rpe >= 9 }) {
            return String(localized: "\(reference) Start lighter and reassess after warming up.")
        }
        if !beginner && last.sets.count >= 2 && last.sets.allSatisfy({ $0.rpe > 0 && $0.rpe <= 7 }) {
            return String(localized: "\(reference) If that weight still feels comfortable, try one more rep at the same weight.")
        }
        return String(localized: "\(reference) Use that as a starting reference and adjust for comfort.")
    }

    // MARK: - Summary Text (used with Writing Tools)

    private func buildSummaryText(
        sessions: [WorkoutSession],
        insights: [WorkoutInsight],
        settings: UserSettings
    ) -> String {
        let last30 = sessions.filter { $0.date >= daysAgo(30) }
        let totalVol = WeightUnit.kg.convert(totalVolume(sessions: last30), to: settings.weightUnit)
        let avgDuration = last30.isEmpty ? 0 : last30.reduce(0) { $0 + $1.duration } / Double(last30.count)
        let streak = currentStreak(sessions: sessions)
        let unit = settings.weightUnit.rawValue

        var lines: [String] = []
        lines.append("## FitSync Workout Analysis Report")
        lines.append("Generated: \(DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short))")
        lines.append("")
        lines.append("### Last 30 Days Summary")
        lines.append("- Total sessions: \(last30.count)")
        lines.append(String(format: "- Total volume: %.0f \(unit)", totalVol))
        lines.append(String(format: "- Avg session duration: %.0f min", avgDuration / 60))
        lines.append("- Current streak: \(streak) day\(streak == 1 ? "" : "s")")
        lines.append("")
        lines.append("### Key Insights")
        for insight in insights {
            lines.append("**\(insight.title)**: \(insight.detail)")
            if let action = insight.actionable {
                lines.append("  → \(action)")
            }
        }
        lines.append("")


        return lines.joined(separator: "\n")
    }

    // MARK: - NL-Powered Helpers

    /// Uses NLTagger to detect exercise names from notes that indicate progression.
    private func detectProgressedExercises(sessions: [WorkoutSession]) -> [String] {
        // Group by exercise, check if max weight in last 14 days > max weight in prior period
        let recent = sessions.filter { $0.date >= daysAgo(14) }
        let prior  = sessions.filter { $0.date >= daysAgo(28) && $0.date < daysAgo(14) }

        var recentMax: [String: Double] = [:]
        for se in recent.flatMap({ $0.sessionExercises }) {
            guard let name = se.exercise?.name else { continue }
            let m = se.sets.map { $0.weight }.max() ?? 0
            recentMax[name] = max(recentMax[name] ?? 0, m)
        }
        var priorMax: [String: Double] = [:]
        for se in prior.flatMap({ $0.sessionExercises }) {
            guard let name = se.exercise?.name else { continue }
            let m = se.sets.map { $0.weight }.max() ?? 0
            priorMax[name] = max(priorMax[name] ?? 0, m)
        }

        var progressed: [String] = []
        for (name, rm) in recentMax {
            if let pm = priorMax[name], rm > pm {
                progressed.append(name)
            }
        }
        return progressed.sorted()
    }

    /// NL embedding similarity — finds exercises semantically related to a query.
    func findSimilarExercises(to query: String, from exercises: [String]) -> [String] {
        guard let embedding = NLEmbedding.wordEmbedding(for: .english) else {
            return []
        }
        let queryTokens = query.lowercased().components(separatedBy: .whitespaces)
        return exercises.filter { exercise in
            let tokens = exercise.lowercased().components(separatedBy: .whitespaces)
            for qt in queryTokens {
                for et in tokens {
                    let dist = embedding.distance(between: qt, and: et)
                    if dist < 0.6 { return true }
                }
            }
            return false
        }
    }

    // MARK: - Private Utilities

    private func daysAgo(_ n: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -n, to: Date()) ?? Date()
    }

    private func totalVolume(sessions: [WorkoutSession]) -> Double {
        sessions.flatMap { $0.sessionExercises }.flatMap { $0.sets }
            .reduce(0) { $0 + $1.weight * Double($1.reps) }
    }

    private func currentStreak(sessions: [WorkoutSession]) -> Int {
        let cal = Calendar.current
        var streak = 0

        var day = cal.startOfDay(for: Date())
        for _ in 0..<365 {
            if sessions.contains(where: { cal.startOfDay(for: $0.date) == day }) {
                streak += 1
                day = cal.date(byAdding: .day, value: -1, to: day) ?? day
            } else { break }
        }
        return streak
    }

    private func muscleGroupCounts(sessions: [WorkoutSession]) -> [String: Int] {
        var map: [String: Int] = [:]
        for se in sessions.flatMap({ $0.sessionExercises }) {
            let m = se.exercise?.primaryMuscle ?? ""
            guard !m.isEmpty else { continue }
            map[m, default: 0] += 1
        }
        return map
    }

    private func countConsecutiveDayPairs(sessions: [WorkoutSession]) -> Int {
        let cal = Calendar.current
        let days = Set(sessions.map { cal.startOfDay(for: $0.date) }).sorted()
        var count = 0
        for (previous, current) in zip(days, days.dropFirst()) {
            let diff = cal.dateComponents([.day], from: previous, to: current).day ?? 0
            if diff == 1 { count += 1 }
        }
        return count
    }
}
