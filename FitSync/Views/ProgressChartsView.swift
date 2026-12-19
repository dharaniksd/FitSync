import SwiftUI
import SwiftData
import Charts

// MARK: - Progress Charts View

struct ProgressChartsView: View {
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]
    @Query(sort: \PersonalRecord.achievedDate, order: .reverse) private var prs: [PersonalRecord]
    @State private var settings = UserSettings.shared

    @State private var selectedTab = 0
    @State private var timeRange: ChartTimeRange = .threeMonths
    @State private var selectedExercise: String = ""

    private let tabs = ["Volume", "1RM", "PRs", "Streak"]

    var body: some View {
        VStack(spacing: 0) {
            // Tab bar
            Picker("Chart", selection: $selectedTab) {
                ForEach(tabs.indices, id: \.self) { i in
                    Text(tabs[i]).tag(i)
                }
            }
            .pickerStyle(.segmented)
            .padding([.horizontal, .top])

            // Time range picker
            HStack {
                ForEach(ChartTimeRange.allCases, id: \.self) { range in
                    Button {
                        withAnimation { timeRange = range }
                    } label: {
                        Text(range.label)
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(timeRange == range ? Color.accentColor : Color(.systemGray5))
                            .foregroundStyle(timeRange == range ? .white : .primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)

            ScrollView {
                VStack(spacing: 20) {
                    switch selectedTab {
                    case 0: volumeTab
                    case 1: oneRMTab
                    case 2: prsTab
                    case 3: streakTab
                    default: EmptyView()
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Progress")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            // Default to first exercise
            if selectedExercise.isEmpty, let name = topExerciseNames.first {
                selectedExercise = name
            }
        }
    }

    // MARK: - Filtered Data

    private var filteredSessions: [WorkoutSession] {
        let finished = sessions.filter { $0.isFinished }
        guard let cutoff = timeRange.cutoffDate else { return finished }
        return finished.filter { $0.date >= cutoff }
    }

    private var topExerciseNames: [String] {
        let names = sessions.filter(\.isFinished)
            .flatMap { $0.sessionExercises }
            .compactMap { $0.exercise?.name }
        var freq: [String: Int] = [:]
        for n in names { freq[n, default: 0] += 1 }
        return freq.sorted { $0.value > $1.value }.prefix(10).map(\.key)
    }

    private var unit: String { settings.weightUnit.rawValue }

    // MARK: - Volume Tab

    private var volumeTab: some View {
        let data = volumeByDay
        return VStack(alignment: .leading, spacing: 12) {
            chartCard(title: "Volume Over Time", subtitle: "Total weight lifted per session") {
                if data.isEmpty {
                    emptyChart
                } else {
                    Chart(data, id: \.date) { item in
                        BarMark(
                            x: .value("Date", item.date, unit: .day),
                            y: .value("Volume", item.volume)
                        )
                        .foregroundStyle(Color.accentColor.gradient)
                        .cornerRadius(4)
                    }
                    .frame(height: 200)
                    .chartYAxisLabel(unit)
                }
            }

            summaryCard(stats: [
                ("Total Sessions", "\(filteredSessions.count)"),
                ("Total Volume", "\(totalVolume.formatted(.number.precision(.fractionLength(0)))) \(unit)"),
                ("Best Session", "\(bestSessionVolume.formatted(.number.precision(.fractionLength(0)))) \(unit)")
            ])
        }
    }

    // MARK: - 1RM Tab

    private var oneRMTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Exercise picker
            Menu {
                ForEach(topExerciseNames, id: \.self) { name in
                    Button(name) { selectedExercise = name }
                }
            } label: {
                HStack {
                    Text(selectedExercise.isEmpty ? "Select Exercise" : selectedExercise)
                        .font(.headline)
                    Image(systemName: "chevron.down")
                        .font(.caption)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color(.systemGray5))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            let data = oneRMHistory(for: selectedExercise)
            chartCard(title: "Estimated 1RM", subtitle: "Epley formula: weight × (1 + reps/30)") {
                if data.isEmpty {
                    emptyChart
                } else {
                    Chart(data, id: \.date) { item in
                        LineMark(
                            x: .value("Date", item.date),
                            y: .value("1RM", item.value)
                        )
                        .foregroundStyle(Color.purple.gradient)
                        .lineStyle(StrokeStyle(lineWidth: 2))

                        AreaMark(
                            x: .value("Date", item.date),
                            y: .value("1RM", item.value)
                        )
                        .foregroundStyle(Color.purple.opacity(0.1).gradient)
                    }
                    .frame(height: 200)
                    .chartYAxisLabel(unit)
                }
            }

            if let best = data.map(\.value).max() {
                summaryCard(stats: [
                    ("Best Est. 1RM", "\(best.formatted(.number.precision(.fractionLength(1)))) \(unit)"),
                    ("Sessions Tracked", "\(data.count)"),
                    ("Progress", progressDelta(data))
                ])
            }

            // Progressive overload suggestion
            if let suggestion = progressiveOverloadSuggestion(for: selectedExercise) {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Progressive Overload Suggestion")
                            .font(.headline)
                        Text("Try \(suggestion.formatted(.number.precision(.fractionLength(1)))) \(unit) next session")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .background(Color.green.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    // MARK: - PRs Tab

    private var prsTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            if prs.isEmpty {
                ContentUnavailableView(
                    "No PRs Yet",
                    systemImage: "trophy.fill",
                    description: Text("PRs are automatically detected when you beat your best weight on an exercise")
                )
            } else {
                ForEach(prs.prefix(20)) { pr in
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(Color.yellow.opacity(0.15))
                                .frame(width: 48, height: 48)
                            Image(systemName: "trophy.fill")
                                .foregroundStyle(.yellow)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(pr.exerciseName)
                                .font(.headline)
                            Text(pr.statsFormatted())
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(pr.achievedDate.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }

    // MARK: - Streak Tab

    private var streakTab: some View {
        let streakData = workoutFrequencyData

        return VStack(alignment: .leading, spacing: 12) {
            summaryCard(stats: [
                ("Current Streak", "\(currentStreak) days 🔥"),
                ("Longest Streak", "\(longestStreak) days"),
                ("This Month", "\(sessionsThisMonth) workouts")
            ])

            chartCard(title: "Workout Frequency", subtitle: "Sessions per week") {
                if streakData.isEmpty {
                    emptyChart
                } else {
                    Chart(streakData, id: \.week) { item in
                        BarMark(
                            x: .value("Week", item.week),
                            y: .value("Sessions", item.count)
                        )
                        .foregroundStyle(Color.orange.gradient)
                        .cornerRadius(4)
                    }
                    .frame(height: 200)
                    .chartYAxisLabel("sessions")
                }
            }

            // Streak calendar heatmap
            chartCard(title: "Activity Heatmap", subtitle: "Last 12 weeks") {
                WorkoutHeatmapView(sessions: Array(sessions.filter(\.isFinished)))
            }
        }
    }

    // MARK: - Computed Data

    private var volumeByDay: [(date: Date, volume: Double)] {
        let cal = Calendar.current
        let grouped = Dictionary(grouping: filteredSessions) { cal.startOfDay(for: $0.date) }
        return grouped.map { date, sesh in
            let v = sesh.flatMap { $0.sessionExercises }.flatMap { $0.sets }
                .reduce(0) { $0 + Double($1.weight) * Double($1.reps) }
            return (date, WeightUnit.kg.convert(v, to: settings.weightUnit))
        }.sorted { $0.date < $1.date }
    }

    private var totalVolume: Double {
        WeightUnit.kg.convert(filteredSessions.reduce(0) { $0 + $1.totalVolume() }, to: settings.weightUnit)
    }

    private var bestSessionVolume: Double {
        WeightUnit.kg.convert(filteredSessions.map { $0.totalVolume() }.max() ?? 0, to: settings.weightUnit)
    }

    private func oneRMHistory(for exerciseName: String) -> [(date: Date, value: Double)] {
        guard !exerciseName.isEmpty else { return [] }
        return filteredSessions.compactMap { session -> (Date, Double)? in
            let best = session.sessionExercises
                .filter { $0.exercise?.name == exerciseName }
                .flatMap { $0.sets.filter { $0.setType == .working } }
                .map { $0.estimatedOneRepMax }
                .max() ?? 0
            return best > 0 ? (session.date, WeightUnit.kg.convert(best, to: settings.weightUnit)) : nil
        }.sorted { $0.0 < $1.0 }
    }

    private func progressiveOverloadSuggestion(for exerciseName: String) -> Double? {
        guard !exerciseName.isEmpty else { return nil }
        let recentSessions = sessions.filter(\.isFinished).prefix(3)
        let recentSets = recentSessions.flatMap { $0.sessionExercises }
            .filter { $0.exercise?.name == exerciseName }
            .flatMap { $0.sets.filter { $0.setType == .working } }
        guard !recentSets.isEmpty else { return nil }
        let maxW = recentSets.map { $0.weight }.max() ?? 0
        guard maxW > 0 else { return nil }
        let avgReps = recentSets.map { $0.reps }.reduce(0, +) / recentSets.count
        return WeightUnit.kg.convert(avgReps >= 10 ? maxW + 2.5 : maxW, to: settings.weightUnit)
    }

    private func progressDelta(_ data: [(date: Date, value: Double)]) -> String {
        guard data.count >= 2 else { return "–" }
        let delta = data.last!.value - data.first!.value
        let sign = delta >= 0 ? "+" : ""
        return "\(sign)\(delta.formatted(.number.precision(.fractionLength(1)))) \(unit)"
    }

    private var attendance = TrainingAttendance()
    private var currentStreak: Int {
        TrainingAttendance.streak(attendance.days(including: sessions))
    }

    private var longestStreak: Int {
        let cal = Calendar.current
        let days = Set(sessions.filter(\.isFinished).map { cal.startOfDay(for: $0.date) }).sorted()
        var maxStreak = 0, cur = 0
        var prev: Date? = nil
        for day in days {
            if let p = prev, cal.dateComponents([.day], from: p, to: day).day == 1 {
                cur += 1
            } else { cur = 1 }
            maxStreak = max(maxStreak, cur)
            prev = day
        }
        return maxStreak
    }

    private var sessionsThisMonth: Int {
        let cal = Calendar.current
        return sessions.filter(\.isFinished).filter {
            cal.isDate($0.date, equalTo: Date(), toGranularity: .month)
        }.count
    }

    private var workoutFrequencyData: [(week: String, count: Int)] {
        let cal = Calendar.current
        let finished = filteredSessions
        var grouped: [String: Int] = [:]
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        for session in finished {
            let weekStart = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: session.date))!
            let key = formatter.string(from: weekStart)
            grouped[key, default: 0] += 1
        }
        return grouped.sorted { a, b in
            let df = DateFormatter(); df.dateFormat = "MMM d"
            return (df.date(from: a.key) ?? Date()) < (df.date(from: b.key) ?? Date())
        }.suffix(12).map { ($0.key, $0.value) }
    }

    // MARK: - UI Helpers

    private func chartCard<Content: View>(title: String, subtitle: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            content()
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func summaryCard(stats: [(String, String)]) -> some View {
        HStack {
            ForEach(stats, id: \.0) { label, value in
                VStack(spacing: 4) {
                    Text(value).font(.headline)
                    Text(label).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                if label != stats.last?.0 {
                    Divider()
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var emptyChart: some View {
        ContentUnavailableView(
            "Not Enough Data",
            systemImage: "chart.line.uptrend.xyaxis",
            description: Text("Log more workouts to see your progress")
        )
        .frame(height: 150)
    }
}

// MARK: - Chart Time Range

enum ChartTimeRange: String, CaseIterable {
    case oneMonth     = "1M"
    case threeMonths  = "3M"
    case sixMonths    = "6M"
    case oneYear      = "1Y"
    case allTime      = "All"

    var label: String { rawValue }

    var cutoffDate: Date? {
        switch self {
        case .oneMonth:    return Calendar.current.date(byAdding: .month, value: -1, to: Date())
        case .threeMonths: return Calendar.current.date(byAdding: .month, value: -3, to: Date())
        case .sixMonths:   return Calendar.current.date(byAdding: .month, value: -6, to: Date())
        case .oneYear:     return Calendar.current.date(byAdding: .year, value: -1, to: Date())
        case .allTime:     return nil
        }
    }
}

// MARK: - Heatmap View

struct WorkoutHeatmapView: View {
    let sessions: [WorkoutSession]

    private let columns = 12   // 12 weeks
    private let rows    = 7    // 7 days

    private var workoutDays: Set<String> {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        return Set(sessions.map { fmt.string(from: $0.date) })
    }

    private func cellDate(week: Int, day: Int) -> Date {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let daysBack = (columns - 1 - week) * 7 + (6 - day)
        return cal.date(byAdding: .day, value: -daysBack, to: today) ?? today
    }

    private func hasWorkout(week: Int, day: Int) -> Bool {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        return workoutDays.contains(fmt.string(from: cellDate(week: week, day: day)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(0..<rows, id: \.self) { day in
                HStack(spacing: 2) {
                    ForEach(0..<columns, id: \.self) { week in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(hasWorkout(week: week, day: day) ? Color.accentColor : Color(.systemGray5))
                            .frame(width: 16, height: 16)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
