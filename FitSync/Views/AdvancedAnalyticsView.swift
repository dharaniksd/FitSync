import SwiftUI
import SwiftData
import Charts
import UniformTypeIdentifiers
import UIKit

// MARK: - Muscle training history

struct MuscleTraining: Identifiable {
    let id: String
    var latest: Date
    var sets = 0
    var exercises: [String: Int] = [:]

    static func history(_ sessions: [WorkoutSession], now: Date, calendar: Calendar = .current, loggedOnly: Bool = false) -> [Self] {
        let today = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .day, value: -6, to: today) ?? today
        var rows: [String: Self] = [:]
        for session in sessions where session.isFinished && session.date >= start && session.date <= now {
            for entry in session.sessionExercises {
                guard let exercise = entry.exercise, !exercise.isCardio else { continue }
                let count = entry.sets.filter {
                    (!loggedOnly || $0.isLogged) && $0.setType != .warmup && $0.reps > 0
                }.count
                guard count > 0 else { continue }
                let name = exercise.primaryMuscle.trimmingCharacters(in: .whitespacesAndNewlines)
                let key = name.isEmpty ? String(localized: "Other") : name
                var row = rows[key] ?? Self(id: key, latest: session.date)
                row.latest = max(row.latest, session.date)
                row.sets += count
                row.exercises[exercise.name, default: 0] += count
                rows[key] = row
            }
        }
        return rows.values.sorted { $0.latest == $1.latest ? $0.id < $1.id : $0.latest > $1.latest }
    }
}

struct TrainingAnatomy: View {
    let gender: BodyGender
    let recent: Set<String>
    let prior: Set<String>

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 0) {
                MuscleFigure(gender: gender, side: .front, primary: recent, secondary: prior)
                MuscleFigure(gender: gender, side: .back, primary: recent, secondary: prior)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14))
            HStack {
                Text("Front").frame(maxWidth: .infinity)
                Text("Back").frame(maxWidth: .infinity)
            }
            .font(.caption.bold())
        }
        .environment(\.layoutDirection, .leftToRight)
        .frame(maxWidth: 480)
        .frame(maxWidth: .infinity)
    }
}

#Preview("Muscle highlights") {
    VStack {
        ForEach(BodyGender.allCases, id: \.self) { gender in
            let prior = Set([MuscleGroup.obliques, .calves, .biceps, .traps].flatMap(\.svgIDs))
            TrainingAnatomy(gender: gender,
                            recent: Set(MuscleGroup.allCases.flatMap(\.svgIDs)).subtracting(prior),
                            prior: prior)
        }
    }
    .frame(width: 340)
}

struct MuscleRecoveryPanel: View {
    let rows: [MuscleTraining]
    let now: Date
    var dashboard = false
    @State private var gender = BodyGender.profileChoice

    private func ids(from start: TimeInterval, to end: TimeInterval) -> Set<String> {
        let groups = rows.filter { (start..<end).contains(now.timeIntervalSince($0.latest)) }
            .flatMap { row -> [MuscleGroup] in
                // Prefer a specific muscle over broader category matches such as "Back".
                if let muscle = MuscleGroup.allCases.first(where: {
                    $0.rawValue.caseInsensitiveCompare(row.id) == .orderedSame
                }) {
                    return [muscle]
                }
                return MuscleGroup.groups(for: row.id)
            }
        return Set(groups.filter { $0 != .cardio }.flatMap(\.svgIDs))
    }

    var body: some View {
        let recent = ids(from: 0, to: 86400)
        let prior = ids(from: 86400, to: 172800).subtracting(recent)
        VStack(alignment: .leading, spacing: 14) {
            if !dashboard {
                Text("Last 7 days · independent of the report range")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if rows.isEmpty {
                Text("Log strength sets to see which muscles you trained recently.")
                    .foregroundStyle(dashboard ? AnyShapeStyle(Performance.Ink.secondary) : AnyShapeStyle(.secondary))
            } else {
                Picker("Body diagram", selection: $gender) {
                    Text("Male").tag(BodyGender.male)
                    Text("Female").tag(BodyGender.female)
                }
                .performanceSegments()
                TrainingAnatomy(gender: gender, recent: recent, prior: prior)
                    .onChange(of: BodyGender.profileChoice) { _, choice in gender = choice }
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Label {
                        Text("Under 24 hours")
                    } icon: {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(Performance.Ink.muscle)
                            .frame(width: 22, height: 16)
                    }
                    Label {
                        Text("24 to 48 hours")
                    } icon: {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(.orange)
                            .frame(width: 22, height: 16)
                    }
                }
                .font(.subheadline.bold())
                if dashboard {
                    Text("Colors show time since training. Recovery isn’t measured. The list includes older sets and muscles outside the diagram. Warm-ups and cardio are excluded.")
                        .font(.footnote).foregroundStyle(Performance.Ink.secondary)
                } else {
                    Text("Highlighted muscles show time since the last logged workout, not measured recovery. The list includes older sets and groups without a diagram match. Warm-ups and cardio are excluded.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                ForEach(rows) { row in
                    Divider()
                    DisclosureGroup {
                        ForEach(row.exercises.keys.sorted(), id: \.self) { name in
                            LabeledContent(name, value: (row.exercises[name] ?? 0).formatted())
                                .font(.subheadline)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(row.id).font(.headline)
                            let hours = max(0, now.timeIntervalSince(row.latest) / 3600)
                            if dashboard {
                                Text(row.sets == 1 ? LocalizedStringKey("1 set") : "\(row.sets) sets")
                                    .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                                Text("Last trained \(row.latest, format: .dateTime.weekday().hour().minute())")
                                    .font(.footnote).foregroundStyle(Performance.Ink.secondary)
                            } else {
                                ProgressView(value: min(hours, 48), total: 48)
                                    .tint(hours < 24 ? .red : hours < 48 ? .orange : .green)
                                    .accessibilityLabel("Time since training")
                                    .accessibilityValue("\(Int(hours)) hours")
                                Text(hours >= 48 ? "48+ hours since training" : "Elapsed time in a 48-hour window")
                                    .font(.caption2).foregroundStyle(.secondary)
                                Text("Sets: \(row.sets) · Last trained \(row.latest.formatted(.relative(presentation: .numeric)))")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .frame(minHeight: Performance.Size.target)
                    }
                }
            }
        }
    }
}

struct TrainingTotals {
    let workouts: Int
    let minutes: Double
    let volume: Double
    let energy: Double

    init(_ sessions: [WorkoutSession], unit: WeightUnit) {
        workouts = sessions.count
        minutes = sessions.reduce(0) { $0 + $1.duration } / 60
        volume = WeightUnit.kg.convert(sessions.reduce(0) { $0 + $1.totalVolume() }, to: unit)
        energy = sessions.reduce(0) { $0 + $1.activeKcal }
    }

    func values(unit: WeightUnit) -> [String] {
        let format = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0))
        return [workouts.formatted(), minutes.formatted(format),
                volume.formatted(format) + " " + unit.rawValue, energy.formatted(format)]
    }
}

private struct PeriodComparison: View {
    let current: TrainingTotals
    let previous: TrainingTotals
    let unit: WeightUnit
    let days: Int

    var body: some View {
        let values = current.values(unit: unit)
        let prior = previous.values(unit: unit)
        let labels: [LocalizedStringKey] = ["Workouts", "Minutes", "Volume", "Energy (kcal)"]
        VStack(alignment: .leading, spacing: 12) {
            Text("Last \(days) days compared with the previous \(days) days")
                .font(.caption).foregroundStyle(.secondary)
            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 10) {
                GridRow {
                    Text("Metric")
                    Text("Current")
                    Text("Previous")
                }
                .font(.caption.bold()).foregroundStyle(.secondary)
                ForEach(labels.indices, id: \.self) { index in
                    GridRow {
                        Text(labels[index])
                        Text(values[index]).bold()
                        Text(prior[index]).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .font(.subheadline.monospacedDigit())
        }
    }
}

private struct AnalyticsPDF: FileDocument {
    static var readableContentTypes: [UTType] { [.pdf] }
    let data: Data

    init(configuration: ReadConfiguration) throws {
        guard let contents = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        data = contents
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }

    @MainActor
    init(start: Date, end: Date, totals: TrainingTotals, unit: WeightUnit,
         exercises: [(name: String, volume: Double, sessions: Int)]) {
        let bounds = CGRect(x: 0, y: 0, width: 612, height: 792)
        data = UIGraphicsPDFRenderer(bounds: bounds).pdfData { context in
            context.beginPage()
            let ink = UIColor(red: 0.10, green: 0.13, blue: 0.22, alpha: 1)
            let accent = UIColor(red: 0.26, green: 0.26, blue: 0.76, alpha: 1)
            func line(_ text: String, y: CGFloat, size: CGFloat, bold: Bool = false,
                      right: Bool = false, width: CGFloat = 516) {
                let style = NSMutableParagraphStyle()
                style.alignment = right ? .right : .left
                style.lineBreakMode = .byTruncatingTail
                let attributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: size, weight: bold ? .bold : .regular),
                    .foregroundColor: bold ? accent : ink,
                    .paragraphStyle: style
                ]
                (text as NSString).draw(in: CGRect(x: right ? 564 - width : 48, y: y, width: width, height: 40),
                                        withAttributes: attributes)
            }
            line(String(localized: "FitSync · Training report"), y: 48, size: 26, bold: true)
            line(start.formatted(date: .abbreviated, time: .omitted) + " – " + end.formatted(date: .abbreviated, time: .omitted), y: 90, size: 15)
            let titles = [String(localized: "Completed workouts"), String(localized: "Minutes trained"),
                          String(localized: "Total volume"), String(localized: "Estimated energy (kcal)")]
            let values = totals.values(unit: unit)
            for i in titles.indices {
                let y = CGFloat(150 + 45 * i)
                line(titles[i], y: y, size: 16, width: 300)
                line(values[i], y: y, size: 16, bold: true, right: true, width: 210)
            }
            line(String(localized: "Top exercises by volume"), y: 365, size: 20, bold: true)
            for (index, exercise) in exercises.prefix(5).enumerated() {
                let y = CGFloat(420 + index * 48)
                line(exercise.name, y: y, size: 15, width: 310)
                line(exercise.volume.formatted(.number.precision(.fractionLength(0))) + " " + unit.rawValue,
                     y: y, size: 15, right: true, width: 196)
            }
            line(String(localized: "Volume is the sum of weight × repetitions across logged sets."), y: 710, size: 12)
        }
    }
}

// MARK: - Main Analytics View

struct AdvancedAnalyticsView: View {
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]
    @State private var timeRange: TimeRange = .lastMonth
    @State private var now = Date()
    @State private var exporting = false
    @State private var exportFailed = false
    @State private var document: AnalyticsPDF?
    @Environment(\.scenePhase) private var scenePhase
    @State private var settings = UserSettings.shared

    enum TimeRange: String, CaseIterable {
        case lastWeek   = "1W"
        case lastMonth  = "1M"
        case threeMonths = "3M"
        case allTime    = "All"

        var label: String { rawValue }

        var days: Int? {
            switch self {
            case .lastWeek:    return 7
            case .lastMonth:   return 30
            case .threeMonths: return 90
            case .allTime:     return nil
            }
        }
    }

    // MARK: – Computed helpers

    private func start(days: Int) -> Date {
        let calendar = Calendar.current
        return calendar.date(byAdding: .day, value: 1 - days, to: calendar.startOfDay(for: now)) ?? now
    }

    private var filteredSessions: [WorkoutSession] {
        let cutoff = timeRange.days.map { start(days: $0) } ?? .distantPast
        return sessions.filter { $0.isFinished && $0.date >= cutoff && $0.date <= now }
    }

    private func previousSessions(days: Int) -> [WorkoutSession] {
        let lower = start(days: days * 2)
        let upper = start(days: days)
        return sessions.filter { $0.isFinished && $0.date >= lower && $0.date < upper }
    }

    private func displayWeight(_ kg: Double) -> Double {
        WeightUnit.kg.convert(kg, to: settings.weightUnit)
    }

    private var unit: String { settings.weightUnit.rawValue }

    // Summary stats
    private var totalWorkouts: Int { filteredSessions.count }

    private var totalVolume: Double {
        filteredSessions.flatMap { $0.sessionExercises }.flatMap { $0.sets }
            .reduce(0) { $0 + Double($1.weight) * Double($1.reps) }
    }

    private var totalCalories: Double {
        filteredSessions.reduce(0) { $0 + $1.activeKcal }
    }

    private var totalDuration: TimeInterval {
        filteredSessions.reduce(0) { $0 + $1.duration }
    }

    private var attendance = TrainingAttendance()
    private var currentStreak: Int {
        TrainingAttendance.streak(attendance.days(including: sessions))
    }

    // Volume per day
    private var volumeByDay: [(date: Date, volume: Double)] {
        let cal = Calendar.current
        let grouped = Dictionary(grouping: filteredSessions) { cal.startOfDay(for: $0.date) }
        return grouped.map { date, sesh in
            let v = sesh.flatMap { $0.sessionExercises }.flatMap { $0.sets }
                .reduce(0) { $0 + Double($1.weight) * Double($1.reps) }
            return (date, displayWeight(v))
        }.sorted { $0.date < $1.date }
    }

    // Muscle group distribution
    private var muscleBreakdown: [(muscle: String, count: Int)] {
        var map: [String: Int] = [:]
        for se in filteredSessions.flatMap({ $0.sessionExercises }) {
            let muscle = se.exercise?.primaryMuscle ?? ""
            let m = muscle.isEmpty ? String(localized: "Other") : muscle
            map[m, default: 0] += 1
        }
        return map.map { (muscle: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
            .prefix(6)
            .map { $0 }
    }

    // Top exercises by total volume
    private var topExercises: [(name: String, volume: Double, sessions: Int)] {
        var map: [String: (volume: Double, sessions: Int)] = [:]
        for se in filteredSessions.flatMap({ $0.sessionExercises }) {
            guard let name = se.exercise?.name else { continue }
            let v = se.sets.reduce(0) { $0 + Double($1.weight) * Double($1.reps) }
            let existing = map[name] ?? (0, 0)
            map[name] = (existing.volume + v, existing.sessions + 1)
        }
        return map.map { (name: $0.key, volume: displayWeight($0.value.volume), sessions: $0.value.sessions) }
            .sorted { $0.volume > $1.volume }
            .prefix(5).map { $0 }
    }

    // PR tracking (best set ever in filtered range)
    private var personalRecords: [(name: String, weight: Double, improvement: Double)] {
        var best: [String: (first: Double, last: Double)] = [:]
        for session in filteredSessions.sorted(by: { $0.date < $1.date }) {
            for se in session.sessionExercises {
                guard let name = se.exercise?.name else { continue }
                let mx = se.sets.map { Double($0.weight) }.max() ?? 0
                if best[name] == nil {
                    best[name] = (mx, mx)
                } else {
                    let prev = best[name]!
                    best[name] = (prev.first, max(prev.last, mx))
                }
            }
        }
        return best.compactMap { name, data in
            let imp = data.last - data.first
            guard imp > 0 else { return nil }
            return (name, displayWeight(data.last), displayWeight(imp))
        }.sorted { $0.improvement > $1.improvement }.prefix(5).map { $0 }
    }

    // Weekly heatmap: last 7 weeks × 7 days
    private var heatmapData: [[Bool]] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let workoutDays = Set(
            filteredSessions.map { cal.startOfDay(for: $0.date) }
        )
        var grid: [[Bool]] = []
        for week in (0..<8).reversed() {
            var row: [Bool] = []
            for day in 0..<7 {
                let offset = -(week * 7 + (6 - day))
                guard let d = cal.date(byAdding: .day, value: offset, to: today) else {
                    row.append(false); continue
                }
                row.append(workoutDays.contains(d))
            }
            grid.append(row)
        }
        return grid
    }

    // MARK: – Body

    var body: some View {
        Group {
            ScrollView {
                LazyVStack(spacing: 20) {

                    // ── Time Range Pill Selector ─────────────────────────
                    timeRangeSelector

                    AnalyticsCard(title: "Muscle activity · Last 7 days", icon: "figure.strengthtraining.traditional", accent: .indigo) {
                        MuscleRecoveryPanel(rows: MuscleTraining.history(sessions, now: now), now: now)
                    }

                    if let days = timeRange.days {
                        AnalyticsCard(title: "Period comparison", icon: "arrow.left.arrow.right", accent: .teal) {
                            PeriodComparison(current: TrainingTotals(filteredSessions, unit: settings.weightUnit),
                                             previous: TrainingTotals(previousSessions(days: days), unit: settings.weightUnit),
                                             unit: settings.weightUnit, days: days)
                        }
                    }
                    if filteredSessions.isEmpty {
                        emptyState
                    } else {
                        // ── Summary Cards ────────────────────────────────
                        summaryCards

                        // ── Volume Trend Chart ───────────────────────────
                        AnalyticsCard(title: "Volume Trend", icon: "chart.line.uptrend.xyaxis", accent: .blue) {
                            VolumeTrendChart(data: volumeByDay, unit: unit)
                        }

                        // ── Workout Heatmap ──────────────────────────────
                        AnalyticsCard(title: "Activity Heatmap", icon: "calendar", accent: .green) {
                            HeatmapView(grid: heatmapData)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel("Training days in the last eight weeks within this period")
                                .accessibilityValue(Text("\(heatmapData.flatMap { $0 }.filter { $0 }.count) days"))
                        }

                        // ── Muscle Group Breakdown ───────────────────────
                        if !muscleBreakdown.isEmpty {
                            AnalyticsCard(title: "Muscle Groups", icon: "figure.strengthtraining.traditional", accent: .purple) {
                                MuscleBreakdownView(data: muscleBreakdown)
                            }
                        }

                        // ── Strength PRs ─────────────────────────────────
                        if !personalRecords.isEmpty {
                            AnalyticsCard(title: "Strength Gains", icon: "trophy.fill", accent: .orange) {
                                StrengthGainsView(records: personalRecords, unit: unit)
                            }
                        }

                        // ── Top Exercises ─────────────────────────────────
                        if !topExercises.isEmpty {
                            AnalyticsCard(title: "Top Exercises", icon: "star.fill", accent: .yellow) {
                                TopExercisesView(exercises: topExercises, unit: unit)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Performance.Ink.background)
            .navigationTitle("Analytics")
            .onAppear { now = Date() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { now = Date() }
            }
            .onChange(of: sessions.map(\.id)) { now = Date() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Export PDF", systemImage: "doc.badge.arrow.up") {
                        let first = timeRange.days.map { start(days: $0) } ?? filteredSessions.last?.date ?? now
                        document = AnalyticsPDF(start: first, end: now,
                                                totals: TrainingTotals(filteredSessions, unit: settings.weightUnit),
                                                unit: settings.weightUnit, exercises: topExercises)
                        exporting = true
                    }
                    .disabled(filteredSessions.isEmpty)
                }
            }
            .fileExporter(isPresented: $exporting, document: document, contentType: .pdf, defaultFilename: "FitSync-Report") { result in
                if case .failure = result { exportFailed = true }
                document = nil
            }
            .alert("Couldn’t export the report", isPresented: $exportFailed) {
                Button("OK") {}
            }
            .navigationBarTitleDisplayMode(.large)
        }
    }

    // MARK: – Sub-views

    private var timeRangeSelector: some View {
        Picker("Reporting period", selection: $timeRange) {
            ForEach(TimeRange.allCases, id: \.self) { range in
                Text(range.label).tag(range)
            }
        }.performanceSegments()
    }

    private var summaryCards: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 152))], spacing: 12) {
            StatCard(value: "\(totalWorkouts)", label: "Workouts", icon: "figure.walk", color: .blue)
            StatCard(value: formatVolume(displayWeight(totalVolume)) + " " + unit, label: "Total Volume", icon: "scalemass.fill", color: .orange)
            StatCard(value: formatDuration(totalDuration), label: "Total Time", icon: "clock.fill", color: .green)
            StatCard(value: "\(currentStreak)d", label: "Current streak", icon: "flame.fill", color: .red)
            if totalCalories > 0 {
                StatCard(value: formatCalories(totalCalories), label: "Estimated kcal", icon: "flame.fill", color: .orange)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text("No Data Yet")
                .font(.title2.bold())
            Text("Complete some workouts to see your analytics here.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 60)
    }

    // MARK: – Formatters

    private func formatVolume(_ v: Double) -> String {
        v >= 1000 ? String(format: "%.1fk", v / 1000) : String(format: "%.0f", v)
    }

    private func formatCalories(_ c: Double) -> String {
        c >= 1000 ? String(format: "%.1fk", c / 1000) : String(format: "%.0f", c)
    }

    private func formatDuration(_ t: TimeInterval) -> String {
        let h = Int(t) / 3600
        let m = (Int(t) % 3600) / 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }
}

// MARK: - Reusable Card Container

private struct AnalyticsCard<Content: View>: View {
    let title: String
    let icon: String
    let accent: Color
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.footnote.bold())
                    .foregroundStyle(.white)
                    .padding(6)
                    .background(accent, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(title)
                    .font(.headline)
                Spacer()
            }
            content
        }
        .padding(16)
        .background(Performance.Ink.surface, in: RoundedRectangle(cornerRadius: Performance.Radius.card, style: .continuous))
    }
}

// MARK: - Stat Card

private struct StatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Performance.Ink.surface, in: RoundedRectangle(cornerRadius: Performance.Radius.card, style: .continuous))
    }
}

// MARK: - Volume Trend Chart

private struct VolumeTrendChart: View {
    let data: [(date: Date, volume: Double)]
    let unit: String

    private var maxVol: Double { data.map { $0.volume }.max() ?? 1 }

    var body: some View {
        Chart(data, id: \.date) { item in
            AreaMark(
                x: .value("Date", item.date, unit: .day),
                yStart: .value("Base", 0),
                yEnd: .value("Volume", item.volume)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [Color.blue.opacity(0.4), Color.blue.opacity(0.05)],
                    startPoint: .top, endPoint: .bottom
                )
            )
            LineMark(
                x: .value("Date", item.date, unit: .day),
                y: .value("Volume", item.volume)
            )
            .foregroundStyle(Color.blue)
            .lineStyle(StrokeStyle(lineWidth: 2.5))
            .interpolationMethod(.linear)
            PointMark(
                x: .value("Date", item.date, unit: .day),
                y: .value("Volume", item.volume)
            )
            .foregroundStyle(Color.blue)
            .symbolSize(30)
            .accessibilityLabel(Text(item.date, style: .date))
            .accessibilityValue(Text("\(item.volume, format: .number) \(unit)"))
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: max(1, data.count / 5))) {
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.4))
                AxisValueLabel(format: .dateTime.month(.abbreviated).day(), centered: true)
                    .font(.caption2)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) {
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.4, dash: [4]))
                AxisValueLabel()
                    .font(.caption2)
            }
        }
        .chartYScale(domain: 0...max(1, maxVol * 1.2))
        .frame(height: 180)

        if let avg = data.isEmpty ? nil : data.map({ $0.volume }).reduce(0, +) / Double(data.count) {
            HStack {
                Label("Avg / session", systemImage: "minus")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(String(format: "%.0f %@", avg, unit))
                    .font(.caption.bold())
            }
            .padding(.top, 4)
        }
    }
}

// MARK: - Activity Heatmap

private struct HeatmapView: View {
    let grid: [[Bool]] // [week][dayOfWeek]
    private let days = ["M", "T", "W", "T", "F", "S", "S"]
    private let cellSize: CGFloat = 28
    private let gap: CGFloat = 4

    var body: some View {
        VStack(spacing: 8) {
            // Day labels
            HStack(spacing: gap) {
                ForEach(days.indices, id: \.self) { i in
                    Text(days[i])
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: cellSize)
                }
            }
            // Grid
            HStack(alignment: .top, spacing: gap) {
                ForEach(grid.indices, id: \.self) { week in
                    VStack(spacing: gap) {
                        ForEach(grid[week].indices, id: \.self) { day in
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(grid[week][day] ? Color.green : Color(.systemFill))
                                .frame(width: cellSize, height: cellSize)
                                .overlay(
                                    grid[week][day] ?
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(.white)
                                    : nil
                                )
                        }
                    }
                }
            }
            HStack {
                Label("Rest", systemImage: "square.fill")
                    .font(.caption2)
                    .foregroundStyle(Color(.systemFill))
                Label("Workout", systemImage: "square.fill")
                    .font(.caption2)
                    .foregroundStyle(.green)
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

// MARK: - Muscle Breakdown

private struct MuscleBreakdownView: View {
    let data: [(muscle: String, count: Int)]

    private var total: Int { data.reduce(0) { $0 + $1.count } }

    private let palette: [Color] = [.purple, .blue, .green, .orange, .red, .yellow]

    var body: some View {
        VStack(spacing: 0) {
            // Ring chart
            ZStack {
                ForEach(Array(data.enumerated()), id: \.offset) { idx, item in
                    DonutSlice(
                        startAngle: startAngle(for: idx),
                        endAngle: endAngle(for: idx),
                        color: palette[idx % palette.count]
                    )
                }
                VStack(spacing: 2) {
                    Text("\(total)")
                        .font(.title.bold())
                    Text("sets")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 160)
            .padding(.bottom, 12)

            // Legend
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 152))], spacing: 8) {
                ForEach(Array(data.enumerated()), id: \.offset) { idx, item in
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(palette[idx % palette.count])
                            .frame(width: 12, height: 12)
                        Text(item.muscle)
                            .font(.caption)
                            .lineLimit(1)
                        Spacer()
                        Text("\(Int((Double(item.count) / Double(total)) * 100))%")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func cumulative(upTo index: Int) -> Double {
        data.prefix(index).reduce(0) { $0 + Double($1.count) }
    }

    private func startAngle(for index: Int) -> Angle {
        Angle(degrees: (cumulative(upTo: index) / Double(total)) * 360 - 90)
    }

    private func endAngle(for index: Int) -> Angle {
        Angle(degrees: (cumulative(upTo: index + 1) / Double(total)) * 360 - 90)
    }
}

private struct DonutSlice: View {
    let startAngle: Angle
    let endAngle: Angle
    let color: Color

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let radius = size / 2
            let innerRadius = radius * 0.58
            Path { path in
                path.move(to: CGPoint(
                    x: center.x + innerRadius * cos(CGFloat(startAngle.radians)),
                    y: center.y + innerRadius * sin(CGFloat(startAngle.radians))
                ))
                path.addArc(center: center, radius: innerRadius,
                            startAngle: startAngle, endAngle: endAngle, clockwise: false)
                path.addLine(to: CGPoint(
                    x: center.x + radius * cos(CGFloat(endAngle.radians)),
                    y: center.y + radius * sin(CGFloat(endAngle.radians))
                ))
                path.addArc(center: center, radius: radius,
                            startAngle: endAngle, endAngle: startAngle, clockwise: true)
                path.closeSubpath()
            }
            .fill(color)
        }
    }
}

// MARK: - Strength Gains

private struct StrengthGainsView: View {
    let records: [(name: String, weight: Double, improvement: Double)]
    let unit: String

    var body: some View {
        VStack(spacing: 12) {
            ForEach(Array(records.enumerated()), id: \.offset) { idx, record in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        HStack(spacing: 6) {
                            Text("#\(idx + 1)")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                                .frame(width: 24)
                            Text(record.name)
                                .font(.subheadline.bold())
                                .lineLimit(1)
                        }
                        Spacer()
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.up.right")
                                .font(.caption.bold())
                                .foregroundStyle(.green)
                            Text(String(format: "+%.1f %@", record.improvement, unit))
                                .font(.caption.bold())
                                .foregroundStyle(.green)
                        }
                    }
                    // Progress bar
                    let maxImp = records.map { $0.improvement }.max() ?? 1
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(.systemFill))
                                .frame(height: 6)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(
                                    LinearGradient(colors: [.orange, .yellow],
                                                   startPoint: .leading, endPoint: .trailing)
                                )
                                .frame(width: geo.size.width * CGFloat(record.improvement / maxImp), height: 6)
                        }
                    }
                    .frame(height: 6)
                    Text(String(format: "Best: %.1f %@", record.weight, unit))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                if idx < records.count - 1 {
                    Divider()
                }
            }
        }
    }
}

// MARK: - Top Exercises

private struct TopExercisesView: View {
    let exercises: [(name: String, volume: Double, sessions: Int)]
    let unit: String

    private var maxVol: Double { exercises.map { $0.volume }.max() ?? 1 }

    var body: some View {
        VStack(spacing: 12) {
            ForEach(Array(exercises.enumerated()), id: \.offset) { idx, ex in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("\(idx + 1). \(ex.name)")
                            .font(.subheadline.bold())
                            .lineLimit(1)
                        Spacer()
                        Text(String(format: "%.0f %@", ex.volume, unit))
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(.systemFill))
                                .frame(height: 6)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(
                                    LinearGradient(colors: [.yellow, .orange],
                                                   startPoint: .leading, endPoint: .trailing)
                                )
                                .frame(width: geo.size.width * CGFloat(maxVol > 0 ? ex.volume / maxVol : 0), height: 6)
                        }
                    }
                    .frame(height: 6)
                    Text("\(ex.sessions) session\(ex.sessions == 1 ? "" : "s")")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                if idx < exercises.count - 1 {
                    Divider()
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    AdvancedAnalyticsView()
        .modelContainer(for: [WorkoutSession.self, PlanDay.self, AttendanceRecord.self], inMemory: true)
}
