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

    init(range: Int, now: Date, first: Date?, from: Date, through: Date, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        let component: Calendar.Component = range == -1 ? .weekOfYear : range == -2 ? .month : .year
        switch range {
        case -3 ... -1: start = calendar.dateInterval(of: component, for: now)?.start ?? today
        case 0: start = calendar.startOfDay(for: first ?? now)
        case -4: start = calendar.startOfDay(for: from)
        default: start = calendar.date(byAdding: .day, value: 1 - range, to: today) ?? today
        }
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: through)) ?? now
        end = range == -4 ? min(now, Date(timeIntervalSinceReferenceDate: tomorrow.timeIntervalSinceReferenceDate.nextDown)) : now
    }

    func preceding(_ sessions: [WorkoutSession], calendar: Calendar = .current) -> [WorkoutSession] {
        let days = (calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: end)).day ?? 0) + 1
        guard let lower = calendar.date(byAdding: .day, value: -days, to: start),
              let upper = calendar.date(byAdding: .day, value: -days, to: end) else { return [] }
        return sessions.filter { $0.isFinished && $0.date >= lower && $0.date <= upper && $0.date < start }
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
    @State private var from = Calendar.current.startOfDay(for: Date.now)
    @State private var through = Date.now

    private var reportingCalendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = UserSettings.shared.weekStartDay
        return calendar
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { clock in
            let window = ProgressPeriod(range: days, now: clock.date,
                                        first: days == 0 ? sessions.filter(\.isFinished).map(\.date).min() : nil,
                                        from: from, through: through, calendar: reportingCalendar)
            let selected = window.finished(sessions)
            VStack(alignment: .leading, spacing: Performance.Space.md) {
                Picker("Reporting period", selection: $days) {
                    Text("This week").tag(-1)
                    Text("This month").tag(-2)
                    Text("Last 7 days").tag(7)
                    Text("Last 30 days").tag(30)
                    Text("Last 90 days").tag(90)
                    Text("This year").tag(-3)
                    Text("Last 365 days").tag(365)
                    Text("All time").tag(0)
                    Text("Custom range").tag(-4)
                }.pickerStyle(.menu)
                if days == -4 {
                    DatePicker("From", selection: $from, in: ...through, displayedComponents: .date)
                    DatePicker("Through", selection: $through, in: from...max(from, clock.date), displayedComponents: .date)
                }
                Text("\(window.start, style: .date) – \(window.end, style: .date)")
                    .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                if selected.isEmpty {
                    ContentUnavailableView("No completed workouts", systemImage: "chart.bar",
                        description: Text("Finish a workout or choose a longer period to see training trends."))
                        .performanceCard()
                } else {
                    let rows = MovementResult.history(selected)
                    summary(selected, rows: rows)
                    report(selected, rows: rows, window: window)
                    frequency(selected, window: window)
                    DistributionCard(rows: rows)
                }
                measurements(window)
            }
        }
    }

    private func summary(_ selected: [WorkoutSession], rows: [MovementResult]) -> some View {
        let unit = UserSettings.shared.weightUnit
        let totals = TrainingTotals(selected, unit: unit, recordedVolume: rows.reduce(0) { $0 + $1.volume })
        let records = awards.snapshot.map { ProgressRecord.earned(selected, keys: $0.ledger.records) }
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 148))], spacing: Performance.Space.sm) {
            PerformanceStatistic(title: "Workouts", value: Text(totals.workouts, format: .number), symbol: "dumbbell.fill")
            PerformanceStatistic(title: "Active time", value: Text(totals.minutes > 0 ? WorkoutSession.formattedDuration(totals.minutes * 60) : "—"), symbol: "clock")
            PerformanceStatistic(title: "Load × reps (\(unit.rawValue))", value: Text(totals.volume > 0 ? totals.volume.formatted(.number.precision(.fractionLength(0...1))) : "—"), symbol: "scalemass")
            PerformanceStatistic(title: "Sets excluding warm-ups", value: Text(rows.reduce(0) { $0 + $1.count }.formatted()), symbol: "checkmark")
            let reps = rows.reduce(0) { $0 + $1.reps }
            PerformanceStatistic(title: "Repetitions", value: Text(reps > 0 ? reps.formatted() : "—"), symbol: "repeat")
            let meters = rows.reduce(0.0) { $0 + $1.meters }
            let seconds = rows.reduce(0.0) { $0 + $1.seconds }
            if seconds > 0 {
                PerformanceStatistic(title: "Cardio time", value: Text(WorkoutSession.formattedDuration(seconds)), symbol: "timer")
                if meters > 0 {
                    let miles = UserSettings.shared.distanceUnit == .miles
                    PerformanceStatistic(title: miles ? "Distance (mi)" : "Distance (km)", value: Text(meters / (miles ? 1609.344 : 1000), format: .number.precision(.fractionLength(0...3))), symbol: "road.lanes")
                }
            }
            PerformanceStatistic(title: "Load & rep PRs", value: Text(records?.count.formatted() ?? "—"), symbol: "trophy", tint: Performance.Ink.achievement)
        }
    }

    private func frequency(_ selected: [WorkoutSession], window: ProgressPeriod) -> some View {
        let monthly = window.end.timeIntervalSince(window.start) > 100 * 86400
        let component: Calendar.Component = monthly ? .month : .day
        let calendar = Calendar.current
        let lower = calendar.dateInterval(of: component, for: window.start)?.start ?? window.start
        let upper = calendar.dateInterval(of: component, for: window.end)?.end ?? window.end
        let points = ProgressPeriod.frequency(selected, by: component)
        return VStack(alignment: .leading, spacing: Performance.Space.sm) {
            Text(monthly ? "Workouts by month" : "Workouts by day").font(Performance.TypeStyle.section)
            Chart(points, id: \.date) { point in
                BarMark(x: .value("Period", point.date, unit: component), y: .value("Workouts", point.count))
                    .foregroundStyle(Performance.Ink.analytics)
                    .accessibilityLabel(Text(point.date, format: monthly ? .dateTime.month().year() : .dateTime.month().day().year()))
                    .accessibilityValue(Text("\(point.count) workouts"))
            }
            .chartXScale(domain: lower...upper)
            .chartXAxis {
                AxisMarks(values: .stride(by: component, count: monthly ? 3 : days == 7 ? 2 : 7)) {
                    AxisValueLabel(format: monthly ? .dateTime.month(.abbreviated) : .dateTime.month().day())
                }
            }
            .frame(height: 160)
            Text("Training days · \(ProgressPeriod.frequency(selected, by: .day).count)")
                .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
        }.performanceCard()
    }

    @ViewBuilder
    private func measurements(_ window: ProgressPeriod) -> some View {
        let settings = UserSettings.shared
        let entries = (settings.profile?.measurements ?? []).compactMap { entry -> (Date, Double?, Double?)? in
            guard let date = entry.date, window.contains(date) else { return nil }
            return (date, entry.weightKg, entry.fat)
        }.sorted { $0.0 > $1.0 }
        if !entries.isEmpty {
            DisclosureGroup("Private measurement history") {
                ForEach(entries.indices, id: \.self) { index in
                    let entry = entries[index]
                    Text(entry.0, style: .date).bold()
                    if let kg = entry.1, kg.isFinite, kg > 0 {
                        let value = WeightUnit.kg.convert(kg, to: settings.weightUnit)
                        Text("\(value, format: .number.precision(.fractionLength(0...2))) \(settings.weightUnit.rawValue)")
                    }
                    if let percent = entry.2, (0...100).contains(percent) {
                        Text("Recorded body fat · \(percent, format: .number)%")
                    }
                }
            }.performanceCard()
        }
    }

    private func report(_ selected: [WorkoutSession], rows: [MovementResult], window: ProgressPeriod) -> some View {
        let prior = days == 0 ? [] : window.preceding(sessions)
        let unit = UserSettings.shared.weightUnit
        let groups = MuscleExposure.groups(rows, includeSecondary: false)
        let totals = TrainingTotals(selected, unit: unit, recordedVolume: rows.reduce(0) { $0 + $1.volume })
        let daysTrained = ProgressPeriod.frequency(selected, by: .day).count
        let sets = rows.reduce(0) { $0 + $1.count }
        var lines = [
            String(localized: "FitSync · \(window.start.formatted(date: .abbreviated, time: .omitted)) – \(window.end.formatted(date: .abbreviated, time: .omitted))"),
            String(localized: "\(selected.count) workouts · \(daysTrained) training days · \(sets) sets")
        ]
        if totals.minutes > 0 { lines.append(String(localized: "Active time · \(WorkoutSession.formattedDuration(totals.minutes * 60))")) }
        if totals.volume > 0 { lines.append(String(localized: "Recorded load × reps · \(totals.volume.formatted(.number.precision(.fractionLength(0...2)))) \(unit.rawValue)")) }
        let meters = rows.reduce(0.0) { $0 + $1.meters }
        let seconds = rows.reduce(0.0) { $0 + $1.seconds }
        if seconds > 0 { lines.append(String(localized: "Cardio · \(WorkoutSession.formattedDuration(seconds))")) }
        if meters > 0 { lines.append(String(localized: "Distance · \(meters.formatted()) m")) }
        if let ledger = awards.snapshot?.ledger {
            let records = ProgressRecord.earned(selected, keys: ledger.records).count
            let awards = ledger.grants.values.filter { $0.qualificationDate.map(window.contains) == true }.count
            lines.append(String(localized: "\(records) load and rep records · \(awards) dated awards"))
        }
        if !prior.isEmpty {
            let previous = TrainingTotals(prior, unit: unit)
            lines.append(String(localized: "Previous equivalent period · \(prior.count) workouts"))
            if previous.minutes > 0 && totals.minutes > 0 {
                lines.append(String(localized: "Previous active time · \(WorkoutSession.formattedDuration(previous.minutes * 60))"))
            }
            if previous.volume > 0 && totals.volume > 0 {
                lines.append(String(localized: "Previous load × reps · \(previous.volume.formatted(.number.precision(.fractionLength(0...2)))) \(unit.rawValue)"))
            }
        }
        for name in groups.keys.sorted() where MuscleGroup.allCases.contains(where: { $0.rawValue == name }) || ["Core", "Back", "Quads/Glutes"].contains(name) {
            lines.append(String(localized: "\(name) · \(groups[name]?.primary ?? 0) primary sets"))
        }
        lines.append(String(localized: "Logged sets only. Warm-ups excluded. Missing values and unmapped muscles omitted."))
        let preview = lines.joined(separator: "\n")
        return DisclosureGroup("Report preview") {
            Text(preview).frame(maxWidth: .infinity, alignment: .leading)
            ShareLink(item: preview) { Label("Share summary", systemImage: "square.and.arrow.up") }
        }.performanceCard()
    }

}

private struct DistributionCard: View {
    let rows: [MovementResult]
    @State private var secondary = false
    @State private var muscle: String?
    @State private var gender = BodyGender.profileChoice

    var body: some View {
        let groups = MuscleExposure.groups(rows, includeSecondary: secondary)
        let names = groups.keys.sorted { (groups[$0]?.count ?? 0) > (groups[$1]?.count ?? 0) }
        var levels = [String: Int]()
        for name in names where muscle == nil || muscle == name {
            let exact = MuscleGroup.allCases.first { $0.rawValue.caseInsensitiveCompare(name) == .orderedSame }
            for group in exact.map({ [$0] }) ?? MuscleGroup.groups(for: name) where group != .cardio {
                for id in group.svgIDs { levels[id] = max(levels[id] ?? 0, groups[name]?.intensity ?? 0) }
            }
        }
        let high = Set(levels.filter { $0.value == 3 }.keys)
        let mid = Set(levels.filter { $0.value == 2 }.keys)
        let low = Set(levels.filter { $0.value == 1 }.keys)
        return VStack(alignment: .leading, spacing: Performance.Space.sm) {
            Text("Muscle distribution").font(Performance.TypeStyle.section)
            Toggle("Include secondary muscles", isOn: $secondary)
            Text("Sets per group · unmarked 0 or unmapped · light 1–3 · orange 4–8 · red 9+. Exposure only. Secondary sets can appear in several groups.")
                .font(.footnote)
            Picker("Anatomy", selection: $gender) {
                ForEach(BodyGender.allCases, id: \.self) { option in Text(option.rawValue.capitalized).tag(option) }
            }.performanceSegments()
            TrainingAnatomy(gender: gender, recent: high, prior: mid, low: low).accessibilityHidden(true)
                .onChange(of: BodyGender.profileChoice) { _, choice in gender = choice }
                .onChange(of: names) { _, _ in muscle = nil }
            if levels.isEmpty { Text("No mapped exposure. See recorded groups below.") }
            ForEach(names, id: \.self) { name in
                if let group = groups[name] {
                    Button { muscle = muscle == name ? nil : name } label: {
                        VStack(alignment: .leading) {
                            Text(name).bold()
                            Text("\(group.primary) primary · \(group.secondary) secondary · \(group.sessions.count) workouts")
                            if let latest = group.sessions.values.max() { Text("Last recorded \(latest, style: .date)") }
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.accessibilityAddTraits(muscle == name ? .isSelected : [])
                    if muscle == name {
                        ForEach(group.sessions.sorted { $0.value > $1.value }, id: \.key) { pair in
                            Text(pair.value.formatted())
                        }
                    }
                }
            }
        }.performanceCard()
    }
}

struct ProgressChartsView: View {
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]
    @State private var settings = UserSettings.shared

    @Environment(AwardCenter.self) private var awards
    @State private var selectedTab = 0
    @State private var timeRange: ChartTimeRange = .threeMonths
    @State private var selectedExercise: UUID?
    @State private var query = ""

    private let tabs = ["Volume", "Trends", "PRs", "Streak"]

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
    }

    // MARK: - Filtered Data

    private var filteredSessions: [WorkoutSession] {
        let now = Date.now
        let finished = sessions.filter { $0.isFinished && $0.date <= now }
        guard let cutoff = timeRange.cutoffDate else { return finished }
        return finished.filter { $0.date >= cutoff }
    }

    private var unit: String { settings.weightUnit.rawValue }

    // MARK: - Volume Tab

    private var volumeTab: some View {
        let data = volumeByDay.filter { $0.volume > 0 }
        return VStack(alignment: .leading, spacing: 12) {
            chartCard(title: "Volume Over Time", subtitle: "Recorded external load × reps, excluding warm-ups") {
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

            if !data.isEmpty { summaryCard(stats: [
                ("Total Sessions", "\(filteredSessions.count)"),
                ("Total Volume", "\(totalVolume.formatted(.number.precision(.fractionLength(0)))) \(unit)"),
                ("Best Session", "\(bestSessionVolume.formatted(.number.precision(.fractionLength(0)))) \(unit)")
            ]) }
        }
    }

    // MARK: - 1RM Tab

    private var oneRMTab: some View {
        let rows = MovementResult.history(filteredSessions)
        let exercises = Dictionary(grouping: rows, by: { $0.exercise.id }).values.compactMap { $0.first?.exercise }
            .filter { ExerciseRegistry.matchesSearch(query, name: $0.name, fields: [$0.equipment], custom: $0.isUserCreated) }
            .sorted { $0.name < $1.name }
        let choice = exercises.first { $0.id == selectedExercise } ?? exercises.first
        return VStack(alignment: .leading) {
            TextField("Search exercises and aliases", text: $query).textFieldStyle(.roundedBorder)
            if let choice {
                Menu {
                    ForEach(exercises, id: \.id) { exercise in
                        Button("\(exercise.name) · \(exercise.equipment)") { selectedExercise = exercise.id }
                    }
                } label: {
                    Label("\(choice.name) · \(choice.equipment)", systemImage: "chevron.down")
                }
                MovementChart(rows: rows, filterID: choice.id).id(choice.id)
            } else { emptyChart }
        }
    }

    private var prsTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            let earned = ProgressRecord.earned(filteredSessions, keys: awards.snapshot?.ledger.records ?? [])
            ForEach(earned) { row in
                VStack(alignment: .leading, spacing: Performance.Space.xs) {
                    Label(row.name, systemImage: "trophy.fill").foregroundStyle(Performance.Ink.achievement)
                    Text(row.load ? "More weight at the same reps" : "More reps at the same weight")
                    Text(row.date, style: .date).font(.caption)
                }.performanceCard()
            }
            if earned.isEmpty {
                ContentUnavailableView(
                    "No PRs Yet",
                    systemImage: "trophy.fill",
                    description: Text("Choose a wider period or log comparable sets to track improvements.")
                )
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
            let v = sesh.flatMap { $0.sessionExercises }.flatMap { $0.measuredSets }
                .reduce(0) { $0 + $1.trainingVolume }
            return (date, WeightUnit.kg.convert(v, to: settings.weightUnit))
        }.sorted { $0.date < $1.date }
    }

    private var totalVolume: Double {
        WeightUnit.kg.convert(filteredSessions.reduce(0) { $0 + $1.totalVolume() }, to: settings.weightUnit)
    }

    private var bestSessionVolume: Double {
        WeightUnit.kg.convert(filteredSessions.map { $0.totalVolume() }.max() ?? 0, to: settings.weightUnit)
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
