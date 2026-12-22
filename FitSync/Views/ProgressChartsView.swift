import SwiftUI
import SwiftData
import Charts

struct ProgressPeriod {
    let start: Date
    let end: Date

    init(days: Int?, now: Date, calendar: Calendar = .current) {
        end = now
        start = days.flatMap { calendar.date(byAdding: .day, value: 1 - $0, to: calendar.startOfDay(for: now)) } ?? .distantPast
    }

    func contains(_ date: Date) -> Bool { date >= start && date <= end }

    func finished(_ sessions: [WorkoutSession]) -> [WorkoutSession] {
        sessions.filter { $0.isFinished && contains($0.date) }
    }

    static func frequency(_ sessions: [WorkoutSession], by component: Calendar.Component,
                          calendar: Calendar = .current) -> [(date: Date, count: Int)] {
        let grouped = Dictionary(grouping: sessions) {
            calendar.dateInterval(of: component, for: $0.date)?.start ?? calendar.startOfDay(for: $0.date)
        }
        return grouped.map { (date: $0.key, count: $0.value.count) }.sorted { $0.date < $1.date }
    }
}

struct ProgressRecord: Identifiable {
    let id: String
    let name: String
    let date: Date
    let load: Bool

    static func earned(_ sessions: [WorkoutSession], keys: Set<String>) -> [Self] {
        var seen = Set<String>()
        var rows: [Self] = []
        for session in sessions where session.isFinished {
            for entry in session.sessionExercises {
                guard let exercise = entry.exercise else { continue }
                for kind in ["load", "reps"] {
                    let key = "\(session.id)/\(exercise.id)/\(kind)"
                    if keys.contains(key), seen.insert(key).inserted {
                        rows.append(Self(id: key, name: exercise.name, date: session.date, load: kind == "load"))
                    }
                }
            }
        }
        return rows.sorted { $0.date > $1.date }
    }
}

struct ProgressDashboard: View {
    let sessions: [WorkoutSession]
    @Environment(AwardCenter.self) private var awards
    @State private var days = 30
    @State private var gender = BodyGender.profileChoice

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { clock in
            let window = ProgressPeriod(days: days, now: clock.date)
            let selected = window.finished(sessions)
            VStack(alignment: .leading, spacing: Performance.Space.md) {
                Picker("Last days including today", selection: $days) {
                    Text("7 days").tag(7)
                    Text("30 days").tag(30)
                    Text("365 days").tag(365)
                }.performanceSegments()
                Text("\(window.start, style: .date) – \(window.end, style: .date)")
                    .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                if selected.isEmpty {
                    ContentUnavailableView("No completed workouts", systemImage: "chart.bar",
                        description: Text("Finish a workout or choose a longer period to see training trends."))
                        .performanceCard()
                } else {
                    summary(selected)
                    frequency(selected, window: window)
                    distribution(selected)
                }
            }
        }
    }

    private func summary(_ selected: [WorkoutSession]) -> some View {
        let unit = UserSettings.shared.weightUnit
        let totals = TrainingTotals(selected, unit: unit)
        let records = awards.snapshot.map { ProgressRecord.earned(selected, keys: $0.ledger.records) }
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 148))], spacing: Performance.Space.sm) {
            PerformanceStatistic(title: "Workouts", value: Text(totals.workouts, format: .number), symbol: "dumbbell.fill")
            PerformanceStatistic(title: "Duration", value: Text(WorkoutSession.formattedDuration(totals.minutes * 60)), symbol: "clock")
            PerformanceStatistic(title: "Volume (\(unit.rawValue))", value: Text(totals.volume, format: .number.precision(.fractionLength(0...1))), symbol: "scalemass")
            PerformanceStatistic(title: "Load & rep PRs", value: Text(records?.count.formatted() ?? "—"), symbol: "trophy", tint: Performance.Ink.achievement)
        }
    }

    private func frequency(_ selected: [WorkoutSession], window: ProgressPeriod) -> some View {
        let component: Calendar.Component = days == 365 ? .month : .day
        let calendar = Calendar.current
        let lower = calendar.dateInterval(of: component, for: window.start)?.start ?? window.start
        let upper = calendar.dateInterval(of: component, for: window.end)?.end ?? window.end
        let points = ProgressPeriod.frequency(selected, by: component)
        return VStack(alignment: .leading, spacing: Performance.Space.sm) {
            Text(days == 365 ? "Workouts by month" : "Workouts by day").font(Performance.TypeStyle.section)
            Chart(points, id: \.date) { point in
                BarMark(x: .value("Period", point.date, unit: component), y: .value("Workouts", point.count))
                    .foregroundStyle(Performance.Ink.analytics)
                    .accessibilityLabel(Text(point.date, format: days == 365 ? .dateTime.month().year() : .dateTime.month().day().year()))
                    .accessibilityValue(Text("\(point.count) workouts"))
            }
            .chartXScale(domain: lower...upper)
            .chartXAxis {
                AxisMarks(values: .stride(by: component, count: days == 365 ? 3 : days == 30 ? 7 : 2)) {
                    AxisValueLabel(format: days == 365 ? .dateTime.month(.abbreviated) : .dateTime.month().day())
                }
            }
            .frame(height: 160)
            Text("Training days · \(ProgressPeriod.frequency(selected, by: .day).count)")
                .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
        }.performanceCard()
    }

    private func distribution(_ selected: [WorkoutSession]) -> some View {
        let counts = Dictionary(grouping: selected.flatMap(\.sessionExercises)) { item in
            let name = item.exercise?.primaryMuscle ?? ""
            return name.isEmpty ? String(localized: "Other") : name
        }.mapValues(\.count)
        let names = counts.keys.sorted { (counts[$0] ?? 0) > (counts[$1] ?? 0) }
        let ids = Set(names.flatMap { name -> [MuscleGroup] in
            if let exact = MuscleGroup.allCases.first(where: { $0.rawValue.caseInsensitiveCompare(name) == .orderedSame }) {
                return [exact]
            }
            return MuscleGroup.groups(for: name)
        }.filter { $0 != .cardio }.flatMap(\.svgIDs))
        return VStack(alignment: .leading, spacing: Performance.Space.sm) {
            Text("Muscle distribution").font(Performance.TypeStyle.section)
            Text("Exercise entries by primary muscle").font(.subheadline).foregroundStyle(Performance.Ink.secondary)
            if !ids.isEmpty {
                Picker("Anatomy", selection: $gender) {
                    ForEach(BodyGender.allCases, id: \.self) { option in Text(option.rawValue.capitalized).tag(option) }
                }.performanceSegments()
                TrainingAnatomy(gender: gender, recent: ids, prior: []).accessibilityHidden(true)
                    .onChange(of: BodyGender.profileChoice) { _, choice in gender = choice }
            }
            if names.isEmpty { Text("No exercises recorded in this period.") }
            ForEach(names, id: \.self) { name in
                LabeledContent(name, value: counts[name] ?? 0, format: .number)
            }
        }.performanceCard()
    }
}

// MARK: - Progress Charts View

struct ProgressChartsView: View {
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]
    @Query(sort: \PersonalRecord.achievedDate, order: .reverse) private var prs: [PersonalRecord]
    @State private var settings = UserSettings.shared

    @Environment(AwardCenter.self) private var awards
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
            .performanceSegments()
            .padding([.horizontal, .top])

            Picker("Chart period", selection: $timeRange) {
                ForEach(ChartTimeRange.allCases, id: \.self) { range in Text(range.label).tag(range) }
            }.performanceSegments().padding(.horizontal).padding(.vertical, Performance.Space.xs)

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
        .background(Performance.Ink.background)
        .navigationTitle("Charts & Records")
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
        let now = Date.now
        let finished = sessions.filter { $0.isFinished && $0.date <= now }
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
            chartCard(title: "Volume Over Time", subtitle: "Total weight lifted per training day") {
                if data.isEmpty {
                    emptyChart
                } else {
                    Chart(data, id: \.date) { item in
                        BarMark(
                            x: .value("Date", item.date, unit: .day),
                            y: .value("Volume", item.volume)
                        )
                        .foregroundStyle(Performance.Ink.analytics)
                        .accessibilityLabel(Text(item.date, style: .date))
                        .accessibilityValue(Text("\(item.volume, format: .number) \(unit)"))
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

                        PointMark(x: .value("Date", item.date), y: .value("Estimated 1RM", item.value))
                            .foregroundStyle(Performance.Ink.analytics)
                            .accessibilityLabel(Text(item.date, style: .date))
                            .accessibilityValue(Text("\(item.value, format: .number) \(unit)"))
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
            let earned = ProgressRecord.earned(filteredSessions, keys: awards.snapshot?.ledger.records ?? [])
            let saved = prs.filter { $0.achievedDate >= (timeRange.cutoffDate ?? .distantPast) && $0.achievedDate <= .now }
            ForEach(earned) { row in
                VStack(alignment: .leading, spacing: Performance.Space.xs) {
                    Label(row.name, systemImage: "trophy.fill").foregroundStyle(Performance.Ink.achievement)
                    Text(row.load ? "More weight at the same reps" : "More reps at the same weight")
                    Text(row.date, style: .date).font(.caption)
                }.performanceCard()
            }
            if saved.isEmpty && earned.isEmpty {
                ContentUnavailableView(
                    "No PRs Yet",
                    systemImage: "trophy.fill",
                    description: Text("Choose a wider period or log comparable sets to track improvements.")
                )
            } else {
                ForEach(saved) { pr in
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
                            Text("\(WeightUnit.kg.convert(pr.maxWeight, to: settings.weightUnit), format: .number) \(unit) × \(pr.maxReps)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(pr.achievedDate.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .background(Performance.Ink.surface)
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
                        .foregroundStyle(Performance.Ink.analytics)
                        .accessibilityLabel(Text(item.week, style: .date))
                        .accessibilityValue(Text("\(item.count) sessions"))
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

    private var workoutFrequencyData: [(week: Date, count: Int)] {
        var calendar = Calendar.current
        calendar.firstWeekday = settings.weekStartDay
        return ProgressPeriod.frequency(filteredSessions, by: .weekOfYear, calendar: calendar).suffix(12).map { ($0.date, $0.count) }
    }

    private func chartCard<Content: View>(title: String, subtitle: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            content()
        }
        .performanceCard()
    }

    private func summaryCard(stats: [(String, String)]) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 105))]) {
            ForEach(stats, id: \.0) { label, value in
                VStack(spacing: 4) {
                    Text(value).font(.headline)
                    Text(label).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .performanceCard()
    }

    private var emptyChart: some View {
        ContentUnavailableView(
            "Not Enough Data",
            systemImage: "chart.line.uptrend.xyaxis",
            description: Text("Log more workouts to see your progress")
        )
        .frame(minHeight: 150)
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
        let today = Calendar.current.startOfDay(for: .now)
        switch self {
        case .oneMonth:    return Calendar.current.date(byAdding: .month, value: -1, to: today)
        case .threeMonths: return Calendar.current.date(byAdding: .month, value: -3, to: today)
        case .sixMonths:   return Calendar.current.date(byAdding: .month, value: -6, to: today)
        case .oneYear:     return Calendar.current.date(byAdding: .year, value: -1, to: today)
        case .allTime:     return nil
        }
    }
}

// MARK: - Heatmap View

struct WorkoutHeatmapView: View {
    let sessions: [WorkoutSession]

    private let columns = 12   // 12 weeks
    private let rows    = 7    // 7 days

    private func cellDate(week: Int, day: Int) -> Date {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let daysBack = (columns - 1 - week) * 7 + (6 - day)
        return cal.date(byAdding: .day, value: -daysBack, to: today) ?? today
    }

    var body: some View {
        let start = cellDate(week: 0, day: 0)
        let days = Set(sessions.filter { $0.date >= start && $0.date <= .now }.map { Calendar.current.startOfDay(for: $0.date) })
        VStack(alignment: .leading, spacing: 2) {
            ForEach(0..<rows, id: \.self) { day in
                HStack(spacing: 2) {
                    ForEach(0..<columns, id: \.self) { week in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(days.contains(cellDate(week: week, day: day)) ? Performance.Ink.analytics : Performance.Ink.elevated)
                            .frame(width: 16, height: 16)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Training days in the last twelve weeks")
        .accessibilityValue(Text("\(days.count) days"))
    }
}

#if DEBUG
private struct ProgressSample: View {
    var empty = false
    var body: some View {
        ScrollView {
            ProgressDashboard(sessions: empty ? [] : [WorkoutSession(duration: 900, isFinished: true)])
                .padding(Performance.Space.lg)
        }.background(Performance.Ink.background).environment(AwardCenter())
    }
}
#Preview("Progress · Light") { ProgressSample().preferredColorScheme(.light) }
#Preview("Progress · Compact") { ProgressSample().frame(width: 320).preferredColorScheme(.dark) }
#Preview("Progress · Empty") { ProgressSample(empty: true).dynamicTypeSize(.accessibility2).preferredColorScheme(.dark) }
#endif
