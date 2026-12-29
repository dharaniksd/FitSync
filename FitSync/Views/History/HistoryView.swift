import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]
    @Query private var planDays: [PlanDay]
    @State private var searchText = ""
    @State private var filterPeriod: HistoryPeriod = .all

    enum HistoryPeriod: String, CaseIterable {
        case all    = "All Time"
        case week   = "This Week"
        case month  = "This Month"
        case year   = "This Year"
    }

    private var finishedSessions: [WorkoutSession] {
        sessions.filter { $0.isFinished && $0.date <= .now }
    }

    private var filteredSessions: [WorkoutSession] {
        var cal = Calendar.current
        cal.firstWeekday = UserSettings.shared.weekStartDay
        let now = Date()
        let periodFiltered: [WorkoutSession]
        switch filterPeriod {
        case .all:   periodFiltered = finishedSessions
        case .week:  periodFiltered = finishedSessions.filter { cal.isDate($0.date, equalTo: now, toGranularity: .weekOfYear) }
        case .month: periodFiltered = finishedSessions.filter { cal.isDate($0.date, equalTo: now, toGranularity: .month) }
        case .year:  periodFiltered = finishedSessions.filter { cal.isDate($0.date, equalTo: now, toGranularity: .year) }
        }
        guard !searchText.isEmpty else { return periodFiltered }
        return periodFiltered.filter {
            $0.displayName(planDays: planDays).localizedStandardContains(searchText) ||
            $0.sessionExercises.contains { $0.exercise?.name.localizedStandardContains(searchText) == true }
        }
    }

    private var groupedSessions: [(key: String, date: Date, sessions: [WorkoutSession])] {
        let cal = Calendar.current
        let formatter = DateFormatter()
        formatter.dateStyle = .medium

        var groups: [String: (date: Date, sessions: [WorkoutSession])] = [:]
        for session in filteredSessions {
            let key: String
            if cal.isDateInToday(session.date) {
                key = "Today"
            } else if cal.isDateInYesterday(session.date) {
                key = "Yesterday"
            } else {
                key = formatter.string(from: session.date)
            }
            let existing = groups[key]
            groups[key] = (date: existing?.date ?? session.date, sessions: (existing?.sessions ?? []) + [session])
        }
        return groups.sorted { $0.value.date > $1.value.date }
                     .map { (key: $0.key, date: $0.value.date, sessions: $0.value.sessions) }
    }

    // Summary stats
    private var totalWorkouts: Int  { filteredSessions.count }
    private var totalSets: Int      { filteredSessions.reduce(0) { $0 + $1.sessionExercises.reduce(0) { $0 + $1.measuredSets.count } } }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                periodFilterBar
                summaryHeader
                if groupedSessions.isEmpty {
                    emptyState
                } else {
                    sessionGroups
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .background(Performance.Ink.background)
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Search workouts or exercises")
        .navigationDestination(for: WorkoutSession.self) { session in
            SessionDetailView(session: session)
        }
    }

    // MARK: Summary Header

    private var summaryHeader: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 135))], spacing: Performance.Space.sm) {
            PerformanceStatistic(title: "Workouts", value: Text(totalWorkouts, format: .number), symbol: "dumbbell")
            PerformanceStatistic(title: "Sets", value: Text(totalSets, format: .number), symbol: "repeat")
            PerformanceStatistic(title: "Duration", value: Text(durationDisplay), symbol: "clock")
            let unit = UserSettings.shared.weightUnit
            let total = WeightUnit.kg.convert(filteredSessions.reduce(0) { $0 + $1.totalVolume() }, to: unit)
            PerformanceStatistic(title: "Volume (\(unit.rawValue))", value: Text(total > 0 ? total.formatted(.number.precision(.fractionLength(0...1))) : "—"), symbol: "scalemass")
        }
    }

    private var durationDisplay: String {
        WorkoutSession.formattedDuration(filteredSessions.reduce(0) { $0 + $1.duration })
    }

    // MARK: Period Filter Bar

    private var periodFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(HistoryPeriod.allCases, id: \.self) { period in
                    Toggle(LocalizedStringKey(period.rawValue), isOn: Binding(
                        get: { filterPeriod == period }, set: { _ in filterPeriod = period }
                    )).toggleStyle(PerformanceSelectionStyle(kind: .chip))
                }
            }
        }
    }

    // MARK: Empty State

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)
            Text("No Workouts Found")
                .font(.title3.bold())
            Text(finishedSessions.isEmpty ? "Complete a workout to see it here." : "Clear your search or select a wider period.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(36)
        .frame(maxWidth: .infinity)
    }

    // MARK: Session Groups

    private var sessionGroups: some View {
        LazyVStack(spacing: 20) {
            ForEach(groupedSessions, id: \.key) { group in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "circle.fill").font(.caption2).foregroundStyle(Performance.Ink.analytics).accessibilityHidden(true)
                        Text(group.key)
                            .font(.subheadline.bold())
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(group.sessions.count) session\(group.sessions.count == 1 ? "" : "s")")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.leading, 4)

                    VStack(spacing: 0) {
                        ForEach(Array(group.sessions.enumerated()), id: \.element.id) { idx, session in
                            NavigationLink(value: session) {
                                HistorySessionCard(session: session, title: session.displayName(planDays: planDays))
                            }
                            .buttonStyle(.plain)
                            .contentShape(Rectangle())

                            if idx < group.sessions.count - 1 {
                                Divider().padding(.leading, 56)
                            }
                        }
                    }
                    .background(Performance.Ink.surface,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }
}

// MARK: - History Session Card

private struct HistorySessionCard: View {
    let session: WorkoutSession
    let title: String

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.timeStyle = .short
        return f
    }()

    private var durationText: String {
        guard session.duration > 0 else { return "" }
        return WorkoutSession.formattedDuration(session.duration)
    }

    private var setsCount: Int {
        session.sessionExercises.reduce(0) { $0 + $1.measuredSets.count }
    }

    var body: some View {
        HStack(spacing: 14) {
            // Colored dot
            ZStack {
                Circle()
                    .fill(Performance.Ink.analytics.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.subheadline)
                    .foregroundStyle(Performance.Ink.analytics)
            }

            VStack(alignment: .leading, spacing: 4) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .fixedSize(horizontal: false, vertical: true)
                        .font(.subheadline.bold())
                    if session.isEditable {
                        Text("Editable")
                            .font(.caption2.bold())
                            .foregroundStyle(.blue)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.1), in: Capsule())
                    }
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 85), alignment: .leading)]) {
                    Label(Self.timeFormatter.string(from: session.date), systemImage: "clock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Label("\(session.sessionExercises.count) ex", systemImage: "dumbbell.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if setsCount > 0 {
                        Label(setsCount == 1 ? LocalizedStringKey("1 set") : "\(setsCount) sets", systemImage: "checkmark.circle")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if !durationText.isEmpty {
                        Label(durationText, systemImage: "timer")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, Performance.Space.md)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}
