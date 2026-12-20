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
        sessions.filter { $0.isFinished }
    }

    private var filteredSessions: [WorkoutSession] {
        let cal = Calendar.current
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
            $0.displayName(planDays: planDays).localizedCaseInsensitiveContains(searchText)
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
    private var totalWorkouts: Int  { finishedSessions.count }
    private var totalSets: Int      { finishedSessions.reduce(0) { $0 + $1.sessionExercises.reduce(0) { $0 + $1.sets.count } } }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                summaryHeader
                periodFilterBar
                if groupedSessions.isEmpty {
                    emptyState
                } else {
                    sessionGroups
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Search workouts")
        .navigationDestination(for: WorkoutSession.self) { session in
            SessionDetailView(session: session)
        }
    }

    // MARK: Summary Header

    private var summaryHeader: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            HistoryStatCard(value: "\(totalWorkouts)",    label: "Workouts", icon: "checkmark.circle.fill", color: .blue)
            HistoryStatCard(value: "\(totalSets)",        label: "Total Sets", icon: "flame.fill",         color: .orange)
            HistoryStatCard(value: durationDisplay,      label: "Total Time", icon: "clock.fill",          color: .green)
        }
    }

    private var durationDisplay: String {
        WorkoutSession.formattedDuration(finishedSessions.reduce(0) { $0 + $1.duration })
    }

    // MARK: Period Filter Bar

    private var periodFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(HistoryPeriod.allCases, id: \.self) { period in
                    Button {
                        withAnimation { filterPeriod = period }
                    } label: {
                        Text(period.rawValue)
                            .font(.subheadline.bold())
                            .foregroundStyle(filterPeriod == period ? .white : .primary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                filterPeriod == period ? Color.accentColor : Color(.secondarySystemGroupedBackground),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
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
            Text("Complete a workout to see it here.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(36)
        .frame(maxWidth: .infinity)
    }

    // MARK: Session Groups

    private var sessionGroups: some View {
        VStack(spacing: 20) {
            ForEach(groupedSessions, id: \.key) { group in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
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
                    .background(Color(.secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }
}

// MARK: - History Stat Card

private struct HistoryStatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(color, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.title3.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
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
        session.sessionExercises.reduce(0) { $0 + $1.sets.count }
    }

    var body: some View {
        HStack(spacing: 14) {
            // Colored dot
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.subheadline)
                    .foregroundStyle(Color.accentColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(title)
                        .lineLimit(2)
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
                HStack(spacing: 10) {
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
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}
