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
        await vm.runAnalysis(sessions: sessions, settings: settings, library: library, goal: goal)
    }
    @Query(filter: #Predicate<WorkoutSession> { $0.isFinished }, sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]
    @State private var vm = WorkoutAnalysisViewModel()
    @State private var settings = UserSettings.shared
    @State private var showSummarySheet = false
    @State private var selectedSuggestion: WorkoutSuggestion?

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                if vm.isLoading {
                    loadingView
                } else if let report = vm.report {
                    if let focus = report.suggestions.first {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Today’s focus", systemImage: "scope")
                                .font(.headline).foregroundStyle(.indigo)
                            Text(focus.title).font(.title2.bold())
                            Text(focus.body).font(.subheadline)
                            if let profile = settings.profile {
                                NavigationLink {
                                    FitnessProfileEditor(profile: profile)
                                } label: {
                                    Label("Profile and check-in", systemImage: "slider.horizontal.3")
                                }
                                .font(.subheadline.bold())
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                    }
                    if #available(iOS 26.0, *) {
                        CoachChatLink(report: report, sessions: sessions, unit: settings.weightUnit)
                            .id(report.generatedAt)
                    }
                    suggestionsSection(report: report)
                    if sessions.isEmpty {
                        emptyStateView
                    } else {
                        scoreCard
                        CoachActivityCard(sessions: sessions, date: report.generatedAt)
                        if let recovery = report.recoveryScore {
                            RecoveryScoreCard(recovery: recovery)
                        }
                        if let deload = report.deloadRecommendation, deload.shouldDeload {
                            DeloadRecommendationCard(deload: deload)
                        }
                        insightsSection(report: report)
                        summaryCard(report: report)
                    }
                } else {
                    emptyStateView
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("AI Coach")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    Task { await refresh() }
                } label: {
                    Label("Analyse", systemImage: "arrow.clockwise")
                }
                .disabled(vm.isLoading || sessions.isEmpty)
            }
        }
        .task(id: Inputs(sessions: sessions.map(\.id), library: library.map(\.id),
                         profile: settings.profile, goal: goal, unit: settings.weightUnit, day: day)) {
            await refresh()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { day = Calendar.current.startOfDay(for: .now) }
        }
        .sheet(isPresented: $showSummarySheet) {
            WritingToolsSummarySheet(vm: vm)
        }
        .sheet(item: $selectedSuggestion) { suggestion in
            SuggestionDetailSheet(suggestion: suggestion)
        }
    }

    // MARK: - Loading

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.4)
            Text("AI Coach is analysing your workouts…")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: 18) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: 60))
                .foregroundStyle(.purple.gradient)

            Text("AI Coach")
                .font(.title2.bold())

            Text("Complete a workout to see your training insights and suggestions here.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }

    // MARK: - Score Card

    private var scoreCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 20) {
                // Circular score
                ZStack {
                    Circle()
                        .stroke(
                            scoreSwiftUIColor.opacity(0.2),
                            lineWidth: 10
                        )
                    Circle()
                        .trim(from: 0, to: CGFloat(vm.overallScore) / 100.0)
                        .stroke(
                            scoreSwiftUIColor.gradient,
                            style: StrokeStyle(lineWidth: 10, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.8), value: vm.overallScore)

                    VStack(spacing: 2) {
                        Text("\(vm.overallScore)")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundStyle(scoreSwiftUIColor)
                        Text("/100")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 90, height: 90)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Training Score")
                            .font(.headline)
                        Spacer()
                        Image(systemName: "brain.head.profile")
                            .foregroundStyle(.purple)
                    }
                    Text(vm.scoreLabel)
                        .font(.title2.bold())
                        .foregroundStyle(scoreSwiftUIColor)

                    if let report = vm.report {
                        Text("Based on \(report.insights.count) insights • Updated \(report.generatedAt.formatted(.relative(presentation: .named)))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if let action = vm.report?.insights.first(where: { $0.severity == .warning && $0.actionable != nil })?.actionable {
                Divider()
                Label("Next step", systemImage: "scope")
                    .font(.subheadline.bold())
                    .foregroundStyle(.purple)
                Text(action).font(.subheadline)
            }
        }
        .padding()
        .background(
            LinearGradient(colors: [.purple.opacity(0.14), .indigo.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 16)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(scoreSwiftUIColor.opacity(0.3), lineWidth: 1)
        )
    }

    private var scoreSwiftUIColor: Color {
        switch vm.scoreColor {
        case "purple": return .purple
        case "green":  return .green
        case "blue":   return .blue
        case "orange": return .orange
        default:       return .red
        }
    }

    // MARK: - Insights Section

    private func insightsSection(report: AIAnalysisReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Label("Insights", systemImage: "lightbulb.fill")
                    .font(.title3.bold())
                    .foregroundStyle(.yellow)
                Spacer()
                Text("\(report.insights.count)")
                    .font(.caption.bold())
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(.yellow.opacity(0.15), in: Capsule())
                    .foregroundStyle(.yellow)
            }

            // Category filter chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterChip(label: "All", icon: nil, isSelected: vm.selectedInsightCategory == nil) {
                        vm.selectedInsightCategory = nil
                    }
                    ForEach(WorkoutInsight.InsightCategory.allCases, id: \.self) { cat in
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
                Label("AI Suggestions", systemImage: "sparkles")
                    .font(.title3.bold())
                    .foregroundStyle(.purple)
                Spacer()
                Text("\(max(0, report.suggestions.count - 1))")
                    .font(.caption.bold())
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(.purple.opacity(0.15), in: Capsule())
                    .foregroundStyle(.purple)
            }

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
            .font(.caption.bold())
            .foregroundStyle(.blue)
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Filter Chip

    private func filterChip(label: String, icon: String?, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon {
                    Image(systemName: icon).font(.caption)
                }
                Text(label).font(.caption.bold())
            }
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(isSelected ? Color.accentColor : Color(.systemGray5), in: Capsule())
            .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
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
            .pickerStyle(.segmented)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .topLeading), count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 16) {
                metric("Workouts", recent.count.formatted(), "figure.strengthtraining.traditional")
                metric("Active days", activeDays.count.formatted(), "calendar.badge.checkmark")
                metric("Total minutes", minutes.formatted(.number.precision(.fractionLength(0))), "clock")
                metric("Minutes per workout", average, "timer")
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }

    private func metric(_ title: LocalizedStringKey, _ value: String, _ icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(.indigo)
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
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(severityColor.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: insight.category.systemImage)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(severityColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(insight.title)
                        .font(.subheadline.bold())
                    Spacer()
                    severityBadge
                }
                Text(insight.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if let action = insight.actionable {
                    Label(action, systemImage: "arrow.right.circle.fill")
                        .font(.caption.bold())
                        .foregroundStyle(severityColor)
                        .padding(.top, 2)
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(severityColor.opacity(0.2), lineWidth: 1)
        )
    }

    private var severityColor: Color {
        switch insight.severity {
        case .positive: return .green
        case .neutral:  return .blue
        case .warning:  return .orange
        case .tip:      return .purple
        }
    }

    @ViewBuilder
    private var severityBadge: some View {
        switch insight.severity {
        case .positive:
            Text("✓ Win")
                .font(.caption2.bold())
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(.green.opacity(0.15), in: Capsule())
                .foregroundStyle(.green)
        case .warning:
            Text("⚠ Action")
                .font(.caption2.bold())
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(.orange.opacity(0.15), in: Capsule())
                .foregroundStyle(.orange)
        case .tip:
            Text("💡 Tip")
                .font(.caption2.bold())
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(.purple.opacity(0.15), in: Capsule())
                .foregroundStyle(.purple)
        case .neutral:
            EmptyView()
        }
    }
}

// MARK: - Suggestion Card

struct SuggestionCard: View {
    let suggestion: WorkoutSuggestion

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.purple.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: suggestion.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.purple)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(suggestion.title)
                        .font(.subheadline.bold())
                    Spacer()
                    Text(suggestion.tag)
                        .font(.caption2.bold())
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(Color.purple.opacity(0.12), in: Capsule())
                        .foregroundStyle(.purple)
                }
                Text(suggestion.body)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)

                Text("Tap to read more →")
                    .font(.caption2)
                    .foregroundStyle(.blue)
                    .padding(.top, 2)
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
        .contentShape(RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Suggestion Detail Sheet

struct SuggestionDetailSheet: View {
    let suggestion: WorkoutSuggestion
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Icon header
                    HStack {
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(.purple.opacity(0.12))
                                .frame(width: 80, height: 80)
                            Image(systemName: suggestion.icon)
                                .font(.system(size: 36))
                                .foregroundStyle(.purple)
                        }
                        Spacer()
                    }
                    .padding(.top, 8)

                    Text(suggestion.tag.uppercased())
                        .font(.caption.bold())
                        .foregroundStyle(.purple)
                        .tracking(1.5)

                    Text(suggestion.title)
                        .font(.title2.bold())

                    Divider()

                    Text(suggestion.body)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .lineSpacing(5)

                    Spacer()
                }
                .padding()
            }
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
                    .background(.blue.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))

                    // Editable text — long-press to open Writing Tools on iOS 18+
                    Text("Long-press the text below to access Writing Tools (iOS 18 + Apple Intelligence required).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)

                    TextEditor(text: $editableText)
                        .font(.body)
                        .frame(minHeight: 300)
                        .padding(10)
                        .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 14))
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

    private var color: Color {
        switch recovery.color {
        case "green":  return .green
        case "blue":   return .blue
        case "orange": return .orange
        default:       return .red
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Recovery Score", systemImage: "heart.fill")
                    .font(.title3.bold())
                    .foregroundStyle(color)
                Spacer()
                Text("\(recovery.score)/100")
                    .font(.headline.bold())
                    .foregroundStyle(color)
            }

            ProgressView(value: Double(recovery.score), total: 100)
                .tint(color)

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
                    HStack {
                        Image(systemName: factor.impact >= 0 ? "plus.circle.fill" : "minus.circle.fill")
                            .foregroundStyle(factor.impact >= 0 ? .green : .red)
                            .font(.caption)
                        Text(factor.name)
                            .font(.caption.bold())
                        Spacer()
                        Text(factor.description)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 180)
                    }
                }
            }
        }
        .padding()
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(color.opacity(0.25), lineWidth: 1))
    }
}

// MARK: - Deload Recommendation Card

struct DeloadRecommendationCard: View {
    let deload: DeloadRecommendation

    private var urgencyColor: Color {
        switch deload.urgency {
        case .suggested:   return .blue
        case .recommended: return .orange
        case .urgent:      return .red
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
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

            Text("Reduce to \(deload.targetVolumePercent)% of normal volume for \(deload.suggestedDuration) days to allow full recovery.")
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
        .padding()
        .background(urgencyColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(urgencyColor.opacity(0.25), lineWidth: 1))
    }
}
