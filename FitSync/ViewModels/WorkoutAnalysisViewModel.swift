import SwiftUI
import SwiftData

// MARK: - WorkoutAnalysisViewModel

@MainActor
@Observable
final class WorkoutAnalysisViewModel {

    // MARK: State

    private var analysedSessionIDs: [UUID] = []
    var report: AIAnalysisReport?
    var isLoading: Bool = false
    var errorMessage: String?
    var selectedInsightCategory: WorkoutInsight.InsightCategory? = nil
    var selectedSuggestionTag: String? = nil
    var showWritingToolsSheet: Bool = false

    // MARK: Filtered

    var filteredInsights: [WorkoutInsight] {
        guard let cat = selectedInsightCategory else { return report?.insights ?? [] }
        return report?.insights.filter { $0.category == cat } ?? []
    }

    var filteredSuggestions: [WorkoutSuggestion] {
        let cards = Array((report?.suggestions ?? []).dropFirst())
        guard let tag = selectedSuggestionTag else { return cards }
        return cards.filter { $0.tag == tag }
    }

    var allSuggestionTags: [String] {
        let tags = report?.suggestions.dropFirst().map { $0.tag } ?? []
        return Array(Set(tags)).sorted()
    }

    // MARK: - Public

    func runAnalysis(sessions: [WorkoutSession], settings: UserSettings, library: [Exercise], goal: Int) async {
        let ids = sessions.map(\.id)
        isLoading = true
        defer { isLoading = false }
        var result = await AIWorkoutAnalysisService.shared.analyse(sessions: sessions, settings: settings, library: library, goal: goal)
        guard !Task.isCancelled else { return }
        if analysedSessionIDs == ids && report?.summaryText == result.summaryText {
            result.aiEnhancedText = report?.aiEnhancedText
        }
        analysedSessionIDs = ids
        selectedInsightCategory = nil
        selectedSuggestionTag = nil
        report = result
    }

    /// Called when the user edits/refines summary via Apple Intelligence Writing Tools
    func applyWritingToolsResult(_ text: String) {
        report?.aiEnhancedText = text
    }

    /// The text exposed to Writing Tools — prefers AI-enhanced version if available
    var writingToolsText: String {
        report?.aiEnhancedText ?? report?.summaryText ?? ""
    }

    // MARK: - Score

    /// 0–100 overall score computed from insights
    var overallScore: Int {
        guard let report = report, !report.insights.isEmpty else { return 0 }
        var score = 60
        for insight in report.insights {
            switch insight.severity {
            case .positive: score += 8
            case .neutral:  score += 2
            case .warning:  score -= 10
            case .tip:      score += 1
            }
        }
        return min(max(score, 0), 100)
    }

    var scoreLabel: String {
        switch overallScore {
        case 85...: return "Elite"
        case 70...: return "Strong"
        case 55...: return "Good"
        case 40...: return "Building"
        default:    return "Starting Out"
        }
    }

    var scoreColor: String {
        switch overallScore {
        case 85...: return "purple"
        case 70...: return "green"
        case 55...: return "blue"
        case 40...: return "orange"
        default:    return "red"
        }
    }
}
