import SwiftUI
import SwiftData

// MARK: - Main AI Analysis View

struct WorkoutAIAnalysisView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Exercise.name) private var library: [Exercise]
    @AppStorage("dashboardTrainingDays") private var goal = 4
    @State private var day = Calendar.current.startOfDay(for: .now)

    private struct Inputs: Equatable {
        let sessions: [UUID]
        let library: [UUID]
        let profile: FitnessProfile?
        let goal: Int
        let unit: WeightUnit
        let day: Date
    }

    private func refresh() async {
        await vm.runAnalysis(sessions: history, settings: settings, library: library, goal: goal)
    }
    @Query(filter: #Predicate<WorkoutSession> { $0.isFinished }, sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]
    @State private var vm = WorkoutAnalysisViewModel()
    @State private var settings = UserSettings.shared
    @State private var showSummarySheet = false
    @State private var selectedSuggestion: WorkoutSuggestion?
    @State private var reloadFailed = false

    private var history: [WorkoutSession] {
        sessions.filter { $0.date <= .now }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Performance.Space.lg) {
                if vm.isLoading || (vm.report == nil && vm.errorMessage == nil) {
                    PerformanceState(kind: .loading, title: "Reviewing your training…").performanceCard()
                } else if let error = vm.errorMessage {
                    PerformanceState(kind: .failure, title: "Couldn’t prepare your report", detail: Text(error),
                                     actionTitle: "Try again", action: { Task { await refresh() } }).performanceCard()
                } else if let report = vm.report {
                    focusCard(report)
                    if let deload = report.deloadRecommendation, deload.shouldDeload, !history.isEmpty {
                        DeloadRecommendationCard(deload: deload)
                    }
                    if #available(iOS 26.0, *) {
                        CoachChatLink(report: report, sessions: history, unit: settings.weightUnit)
                            .id(report.generatedAt)
                    } else {
                        Label("On-device chat requires iOS 26 and Apple Intelligence. You can still use your training report.", systemImage: "bubble.left")
                            .font(.footnote).foregroundStyle(Performance.Ink.secondary)
                    }
                    if report.suggestions.count > 1 { suggestionsSection(report: report) }
                    if history.isEmpty {
                        PerformanceState(kind: .empty(symbol: "dumbbell"), title: "Build your training history",
                            detail: Text("Complete a workout in Train to unlock activity trends and recovery insights."))
                            .performanceCard()
                    } else {
                        if !report.insights.isEmpty { scoreCard }
                        CoachActivityCard(sessions: history, date: report.generatedAt)
                        Text("Recovery estimate unavailable. Workout history shows recorded exposure and cannot establish physical readiness.")
                            .font(.footnote).foregroundStyle(.secondary)
                        if !report.insights.isEmpty { insightsSection(report: report) }
                        summaryCard(report: report)
                    }
                }
            }
            .padding(.vertical, Performance.Space.md)
        }
        .performanceScreen()
        .navigationTitle("AI Coach")
        .navigationBarTitleDisplayMode(.large)
        .refreshable { await refresh() }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Refresh report", systemImage: "arrow.clockwise") {
                    Task { await refresh() }
                }.disabled(vm.isLoading)
            }
        }
        .task(id: Inputs(sessions: sessions.map(\.id), library: library.map(\.id),
                         profile: settings.profile, goal: goal, unit: settings.weightUnit, day: day)) {
            await refresh()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { day = Calendar.current.startOfDay(for: .now) }
        }
        .task {
            for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                day = Calendar.current.startOfDay(for: .now)
            }
        }
        .sheet(isPresented: $showSummarySheet) {
            WritingToolsSummarySheet(vm: vm)
        }
        .sheet(item: $selectedSuggestion) { suggestion in
            SuggestionDetailSheet(suggestion: suggestion, exercise: Self.match(suggestion, in: library))
        }
    }

    // The recommendation engine returns names. Never guess when custom names collide.
    static func match(_ suggestion: WorkoutSuggestion, in library: [Exercise]) -> Exercise? {
        guard suggestion.tag == "Exercise options" else { return nil }
        let matches = library.filter { $0.name == suggestion.title }
        return matches.count == 1 ? matches.first : nil
    }

    private func focusCard(_ report: AIAnalysisReport) -> some View {
        VStack(alignment: .leading, spacing: Performance.Space.sm) {
            Label("Today’s focus", systemImage: "scope")
                .font(.headline).foregroundStyle(Performance.Ink.coach)
            if let focus = report.suggestions.first {
                Text(focus.title).font(Performance.TypeStyle.section).accessibilityAddTraits(.isHeader)
                Text(focus.body).fixedSize(horizontal: false, vertical: true)
            }
            if let profile = settings.profile {
                let checked = profile.checkInDate.map { Calendar.current.isDateInToday($0) } == true
                NavigationLink {
                    FitnessProfileEditor(profile: profile, checkInFirst: true)
                } label: {
                    Label(checked ? "Review today’s check-in" : "Check in for today",
                          systemImage: checked ? "checkmark.circle" : "slider.horizontal.3")
                }
                .buttonStyle(PerformanceButtonStyle(kind: .primary))
                Text("Sleep and energy are optional. Your profile also controls training goals and equipment.")
                    .font(.footnote).foregroundStyle(Performance.Ink.secondary)
            } else {
                Button("Reload fitness profile", systemImage: "arrow.clockwise") {
                    settings.reloadProfile()
                    if settings.profile == nil { reloadFailed = true }
                }
                .buttonStyle(PerformanceButtonStyle(kind: .secondary))
                .alert("Profile still unavailable", isPresented: $reloadFailed) {
                    Button("OK") {}
                } message: { Text("Unlock your device and try again. Your saved profile has not been replaced.") }
            }
            Label("Updated \(report.generatedAt, style: .time) · Local analysis", systemImage: "lock")
                .font(.footnote).foregroundStyle(Performance.Ink.secondary)
        }.performanceCard()
    }

    private var scoreCard: some View {
        VStack(alignment: .leading, spacing: Performance.Space.sm) {
            Label("Training score", systemImage: "chart.bar.fill").font(.headline)
            Text("\(vm.overallScore)/100 · \(vm.scoreLabel)").font(Performance.TypeStyle.statistic)
            ProgressView(value: Double(vm.overallScore), total: 100)
                .tint(Performance.Ink.coach).accessibilityLabel("Training score")
            Text("Based on \(vm.report?.insights.count ?? 0) training insights.")
                .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
            if let action = vm.report?.insights.first(where: { $0.severity == .warning && $0.actionable != nil })?.actionable {
                Divider()
                Label("Next step", systemImage: "scope").foregroundStyle(Performance.Ink.coach)
                Text(action)
            }
        }.performanceCard()
    }

    // MARK: - Insights Section

    private func insightsSection(report: AIAnalysisReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Label("Insights", systemImage: "lightbulb.fill")
                    .font(.title3.bold())
                    .foregroundStyle(Performance.Ink.coach)
                Spacer()
                Text("\(report.insights.count)")
                    .font(.caption.bold())
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Performance.Ink.coach.opacity(0.12), in: Capsule())
                    .foregroundStyle(Performance.Ink.coach)
            }

            // Category filter chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterChip(label: "All", icon: nil, isSelected: vm.selectedInsightCategory == nil) {
                        vm.selectedInsightCategory = nil
                    }
                    ForEach(WorkoutInsight.InsightCategory.allCases.filter { category in report.insights.contains { $0.category == category } }, id: \.self) { cat in
                        filterChip(label: cat.rawValue, icon: cat.systemImage, isSelected: vm.selectedInsightCategory == cat) {
                            vm.selectedInsightCategory = (vm.selectedInsightCategory == cat) ? nil : cat
                        }
                    }
                }
                .padding(.horizontal, 2)
            }

            // Insight cards
            ForEach(vm.filteredInsights) { insight in
                InsightCard(insight: insight)
            }
        }
    }

    // MARK: - Suggestions Section

    private func suggestionsSection(report: AIAnalysisReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Suggestions", systemImage: "sparkles")
                    .font(.title3.bold())
                    .foregroundStyle(Performance.Ink.coach)
                Spacer()
                Text("\(max(0, report.suggestions.count - 1))")
                    .font(.caption.bold())
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Performance.Ink.coach.opacity(0.12), in: Capsule())
                    .foregroundStyle(Performance.Ink.coach)
            }

            if vm.allSuggestionTags.count > 1 {
                // Tag filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip(label: "All", icon: nil, isSelected: vm.selectedSuggestionTag == nil) {
                            vm.selectedSuggestionTag = nil
                        }
                        ForEach(vm.allSuggestionTags, id: \.self) { tag in
                            filterChip(label: tag, icon: nil, isSelected: vm.selectedSuggestionTag == tag) {
                                vm.selectedSuggestionTag = (vm.selectedSuggestionTag == tag) ? nil : tag
                            }
                        }
                    }
                    .padding(.horizontal, 2)
                }
            }

            // Suggestion cards
            ForEach(vm.filteredSuggestions) { suggestion in
                Button {
                    selectedSuggestion = suggestion
                } label: {
                    SuggestionCard(suggestion: suggestion)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Summary Card (Writing Tools entry point)

    private func summaryCard(report: AIAnalysisReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Full Report", systemImage: "doc.text.fill")
                    .font(.title3.bold())
                Spacer()

            }

            Text(report.aiEnhancedText ?? report.summaryText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(6)

            Button("View and edit report", systemImage: "square.and.pencil") {
                showSummarySheet = true
            }
            .buttonStyle(PerformanceButtonStyle(kind: .secondary))
        }
        .performanceCard()
    }

    // MARK: - Filter Chip

    private func filterChip(label: String, icon: String?, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Toggle(isOn: Binding(get: { isSelected }, set: { _ in action() })) {
            if let icon { Label(LocalizedStringKey(label), systemImage: icon) }
            else { Text(LocalizedStringKey(label)) }
        }.toggleStyle(PerformanceSelectionStyle(kind: .chip))
    }
}

private struct CoachActivityCard: View {
    let sessions: [WorkoutSession]
    let date: Date
    @State private var days = 7
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let today = calendar.startOfDay(for: date)
        let start = calendar.date(byAdding: .day, value: 1 - days, to: today) ?? today
        let recent = sessions.filter { $0.date >= start && $0.date <= date }
        let activeDays = Set(recent.map { calendar.startOfDay(for: $0.date) })
        let minutes = recent.reduce(0.0) { $0 + $1.duration } / 60
        let average = recent.isEmpty ? "—" : (minutes / Double(recent.count)).formatted(.number.precision(.fractionLength(0)))

        VStack(alignment: .leading, spacing: 16) {
            Label("Training activity", systemImage: "calendar")
                .font(.headline)
            Picker("Activity period", selection: $days) {
                Text("Last 7 days").tag(7)
                Text("Last 28 days").tag(28)
            }
            .performanceSegments()

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .topLeading), count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 16) {
                metric("Workouts", recent.count.formatted(), "figure.strengthtraining.traditional")
                metric("Active days", activeDays.count.formatted(), "calendar.badge.checkmark")
                metric("Total minutes", minutes.formatted(.number.precision(.fractionLength(0))), "clock")
                metric("Minutes per workout", average, "timer")
            }
        }
        .performanceCard()
    }

    private func metric(_ title: LocalizedStringKey, _ value: String, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(Performance.Ink.coach)
                    .accessibilityHidden(true)
                Text(value)
                    .font(.system(.title2, design: .rounded, weight: .bold))
            }
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Insight Card

struct InsightCard: View {
    let insight: WorkoutInsight

    var body: some View {
        VStack(alignment: .leading, spacing: Performance.Space.xs) {
            Label {
                switch insight.severity {
                case .positive: Text("Win")
                case .warning: Text("Action")
                case .tip: Text("Tip")
                case .neutral: Text(LocalizedStringKey(insight.category.rawValue))
                }
            } icon: { Image(systemName: insight.category.systemImage) }
            .font(.subheadline.bold())
            .foregroundStyle(insight.severity == .warning ? Performance.Ink.destructive : Performance.Ink.coach)
            Text(insight.title).font(Performance.TypeStyle.card)
            Text(insight.detail).foregroundStyle(Performance.Ink.secondary)
            if let action = insight.actionable {
                Divider()
                Label(action, systemImage: "arrow.right.circle").font(.subheadline.bold())
            }
        }.performanceCard()
    }
}

struct SuggestionCard: View {
    let suggestion: WorkoutSuggestion

    var body: some View {
        VStack(alignment: .leading, spacing: Performance.Space.xs) {
            HStack {
                Label(LocalizedStringKey(suggestion.tag), systemImage: suggestion.icon)
                    .font(.subheadline.bold()).foregroundStyle(Performance.Ink.coach)
                Spacer()
                Image(systemName: "chevron.right").accessibilityHidden(true)
            }
            Text(suggestion.title).font(Performance.TypeStyle.card)
            Text(suggestion.body).font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }.performanceCard()
    }
}

// MARK: - Suggestion Detail Sheet

struct SuggestionDetailSheet: View {
    let suggestion: WorkoutSuggestion
    let exercise: Exercise?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Label(LocalizedStringKey(suggestion.tag), systemImage: suggestion.icon)
                        .foregroundStyle(Performance.Ink.coach).font(.headline)

                    Text(suggestion.title)
                        .font(.title2.bold())

                    Divider()

                    Text(suggestion.body)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .lineSpacing(5)

                    if let exercise {
                        NavigationLink {
                            ExerciseDetailView(exercise: exercise)
                        } label: {
                            Label("View exercise", systemImage: "figure.strengthtraining.traditional")
                        }.buttonStyle(PerformanceButtonStyle(kind: .primary))
                    }
                }
                .performanceCard()
                .padding(.vertical)
            }
            .performanceScreen()
            .navigationTitle("Suggestion")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Writing Tools Summary Sheet (iOS 18+ Apple Intelligence)

struct WritingToolsSummarySheet: View {
    @Bindable var vm: WorkoutAnalysisViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var editableText: String = ""
    @State private var isCopied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Apple Intelligence banner
                    HStack(spacing: 10) {
                        Image(systemName: "apple.intelligence")
                            .font(.title3)
                            .foregroundStyle(.blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Apple Intelligence")
                                .font(.subheadline.bold())
                            Text("Use Writing Tools to rewrite, summarise or proofread your AI report.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Performance.Ink.surface, in: RoundedRectangle(cornerRadius: Performance.Radius.card))

                    // Editable text — long-press to open Writing Tools on iOS 18+
                    Text("Long-press the text below to access Writing Tools (iOS 18 + Apple Intelligence required).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)

                    TextEditor(text: $editableText)
                        .font(.body)
                        .frame(minHeight: 300)
                        .padding(10)
                        .scrollContentBackground(.hidden)
                        .accessibilityLabel("Editable workout report")
                        .background(Performance.Ink.surface, in: RoundedRectangle(cornerRadius: Performance.Radius.input))
                        // Writing Tools is automatically available on TextEditor/TextField in iOS 18
                        // when Apple Intelligence is enabled — no extra API needed.

                    // Quick action buttons
                    HStack(spacing: 12) {
                        Button {
                            UIPasteboard.general.string = editableText
                            isCopied = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { isCopied = false }
                        } label: {
                            Label(isCopied ? "Copied!" : "Copy", systemImage: isCopied ? "checkmark" : "doc.on.doc")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.bordered)
                        .tint(isCopied ? .green : .primary)

                        Button {
                            vm.applyWritingToolsResult(editableText)
                            dismiss()
                        } label: {
                            Label("Save", systemImage: "checkmark.circle.fill")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding()
            }
            .background(Performance.Ink.background)
            .navigationTitle("Full AI Report")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        vm.applyWritingToolsResult(editableText)
                        dismiss()
                    }
                    .bold()
                }
            }
            .onAppear {
                editableText = vm.writingToolsText
            }
        }
    }
}

// MARK: - Recovery Score Card

struct RecoveryScoreCard: View {
    let recovery: RecoveryScore

    private let color = Performance.Ink.coach

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading) {
                Label("Recovery estimate", systemImage: "heart.fill")
                    .font(.title3.bold())
                    .foregroundStyle(color)
                Spacer()
                Text("\(recovery.score)/100 · Workout history only")
                    .font(.headline.bold())
                    .foregroundStyle(color)
            }

            ProgressView(value: Double(recovery.score), total: 100)
                .tint(color)
                .accessibilityLabel("Recovery estimate")

            HStack {
                Text(recovery.label)
                    .font(.headline)
                    .foregroundStyle(color)
                Spacer()
            }

            Text(recovery.detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if !recovery.factors.isEmpty {
                Divider()
                ForEach(recovery.factors) { factor in
                    VStack(alignment: .leading) {
                        Label(factor.name, systemImage: factor.impact >= 0 ? "plus.circle.fill" : "minus.circle.fill")
                            .font(.subheadline.bold())
                        Text(factor.description)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .performanceCard()
    }
}

// MARK: - Deload Recommendation Card

struct DeloadRecommendationCard: View {
    let deload: DeloadRecommendation

    private var urgencyColor: Color {
        switch deload.urgency {
        case .suggested:   return Performance.Ink.analytics
        case .recommended: return Performance.Ink.coach
        case .urgent:      return Performance.Ink.destructive
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading) {
                Label("Deload Recommended", systemImage: "arrow.down.circle.fill")
                    .font(.title3.bold())
                    .foregroundStyle(urgencyColor)
                Spacer()
                Text(deload.urgency.rawValue)
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(urgencyColor.opacity(0.15))
                    .foregroundStyle(urgencyColor)
                    .clipShape(Capsule())
            }

            Text("Consider reducing training volume to \(deload.targetVolumePercent)% of your usual amount for \(deload.suggestedDuration) days.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text("Why now?")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                ForEach(deload.reasons, id: \.self) { reason in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(urgencyColor)
                            .padding(.top, 2)
                        Text(reason)
                            .font(.caption)
                    }
                }
            }
        }
        .performanceCard()
    }
}

#if DEBUG
private struct CoachPreview: View {
    var includeHistory = false

    var body: some View {
        NavigationStack { WorkoutAIAnalysisView() }
            .modelContainer(for: [WorkoutSession.self, Exercise.self], inMemory: true) { result in
                if includeHistory, case .success(let container) = result {
                    container.mainContext.insert(WorkoutSession(duration: 1200, isFinished: true))
                    try? container.mainContext.save()
                }
            }
    }
}
#Preview("Coach · Light") { CoachPreview().preferredColorScheme(.light) }
#Preview("Coach · Dark") { CoachPreview(includeHistory: true).preferredColorScheme(.dark) }
#Preview("Coach · Larger text") { CoachPreview().frame(width: 320).preferredColorScheme(.dark).dynamicTypeSize(.accessibility2) }
#endif
