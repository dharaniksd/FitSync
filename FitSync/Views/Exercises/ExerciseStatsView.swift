import Charts
import SwiftUI
import SwiftData

/// Displays personal records and stats for an exercise
struct ExerciseStatsView: View {
    let exercise: Exercise
    @Query(filter: #Predicate<WorkoutSession> { $0.isFinished }) private var sessions: [WorkoutSession]

    var body: some View {
        ScrollView {
            MovementChart(rows: MovementResult.history(sessions.filter { session in
                session.sessionExercises.contains { $0.exercise?.id == exercise.id }
            }), filterID: exercise.id).padding()
        }
        .navigationTitle(exercise.name)
    }
}

struct MovementChart: View {
    let rows: [MovementResult]
    var filterID: UUID?
    @State private var metric = 0
    @State private var selected: Date?
    @State private var comparison: UUID?
    private var unit: WeightUnit { UserSettings.shared.weightUnit }

    private var miles: Bool { UserSettings.shared.distanceUnit == .miles }
    private var scale: Double { miles ? 1.609344 : 1 }

    private struct Series {
        let label: String
        let values: [(row: MovementResult, value: Double)]
        let lower: Bool
    }

    private func series(_ data: [MovementResult]) -> [Series] {
        var result = [Series]()
        func add(_ label: String, lower: Bool = false, mass: Bool = false,
                 _ read: (MovementResult) -> Double) {
            let points = data.compactMap { row -> (MovementResult, Double)? in
                let value = read(row)
                guard value > 0 else { return nil }
                return (row, mass ? WeightUnit.kg.convert(value, to: unit) : value)
            }
            if !points.isEmpty { result.append(Series(label: label, values: points, lower: lower)) }
        }
        add(String(localized: "Maximum load (\(unit.rawValue))"), mass: true) { $0.load }
        add(String(localized: "Most reps in a set")) { Double($0.maxReps) }
        add(String(localized: "Recorded volume (\(unit.rawValue) × reps)"), mass: true) { $0.volume }
        add(String(localized: "Best set (\(unit.rawValue) × reps)"), mass: true) { $0.bestSet }
        add(String(localized: "Estimated 1RM (\(unit.rawValue))"), mass: true) { $0.estimate }
        add(String(localized: "Longest hold (s)")) { Double($0.hold) }
        add(miles ? String(localized: "Distance (mi)") : String(localized: "Distance (km)")) { $0.meters / (1000 * scale) }
        add(String(localized: "Cardio time (s)")) { $0.seconds }
        add(miles ? String(localized: "Pace (s/mi)") : String(localized: "Pace (s/km)"), lower: true) { ($0.pace ?? 0) * scale }
        add(miles ? String(localized: "Speed (mph)") : String(localized: "Speed (km/h)")) { ($0.speed ?? 0) / scale }
        for reps in Set(data.flatMap { $0.assistance.keys }).sorted() {
            add(String(localized: "Assistance for \(reps) reps (\(unit.rawValue))"), lower: true, mass: true) {
                $0.assistance[reps] ?? 0
            }
        }
        add(String(localized: "Completed sets")) { Double($0.count) }
        return result
    }

    var body: some View {
        let data = rows.filter { filterID == nil || $0.exercise.id == filterID }
        let options = series(data)
        VStack(alignment: .leading, spacing: 12) {
            if let current = options.indices.contains(metric) ? options[metric] : options.first {
                Picker("Measure", selection: $metric) {
                    ForEach(options.indices, id: \.self) { index in Text(options[index].label).tag(index) }
                }
                Text("\(data.count) sessions · \(current.values.count) recorded values")
                plot(current)
                let meters = data.reduce(0) { $0 + $1.meters }
                let seconds = data.reduce(0) { $0 + $1.pairedSeconds }
                if meters > 0, seconds > 0 {
                    Text("Paired totals · \(meters * 3.6 / seconds / scale, format: .number.precision(.fractionLength(2))) \(miles ? "mph" : "km/h") · \(seconds * 1000 * scale / meters, format: .number.precision(.fractionLength(1))) \(miles ? "s/mi" : "s/km")")
                }
                if data.contains(where: { $0.estimate > 0 }) {
                    Text("Epley estimate for 1–10 working reps with external load. This is not a target weight.")
                        .font(.footnote)
                }
            } else {
                Text("No eligible sets in this period.")
            }
        }
    }

    private func plot(_ series: Series) -> some View {
        let values = series.values
        let format = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...2))
        let best = values.min { series.lower ? $0.value < $1.value : $0.value > $1.value }
        return VStack(alignment: .leading, spacing: 10) {
            if let best {
                Text("Period best · \(best.value, format: format) · \(best.row.date, style: .date)")
            }
            Chart(values, id: \.row.id) { point in
                PointMark(x: .value("Date", point.row.date), y: .value(series.label, point.value))
                    .accessibilityLabel(Text(point.row.date, style: .date))
                    .accessibilityValue(Text("\(series.label) · \(point.value, format: format)"))
            }
            .chartXSelection(value: $selected)
            .frame(height: 180)
            if let selected, let point = values.min(by: {
                abs($0.row.date.timeIntervalSince(selected)) < abs($1.row.date.timeIntervalSince(selected))
            }) {
                Text("\(point.row.date, style: .date) · \(point.value, format: format)")
            }
            if let last = values.last {
                Text("Latest · \(last.row.date, style: .date) · \(last.value, format: format)")
                if let previous = values.dropLast().first(where: { $0.row.id == comparison }) ?? values.dropLast().last {
                    Picker("Compare with", selection: Binding(get: { previous.row.id }, set: { comparison = $0 })) {
                        ForEach(values.dropLast().reversed(), id: \.row.id) { point in
                            Text(point.row.date.formatted()).tag(point.row.id)
                        }
                    }
                    Text("Earlier · \(previous.value, format: format) · Change \(last.value - previous.value, format: format)")
                }
            }
            DisclosureGroup("Recorded values") {
                ForEach(values.reversed(), id: \.row.id) { point in
                    LabeledContent(point.row.date.formatted(), value: point.value, format: format)
                }
            }
        }
    }
}

#Preview {
    let exercise = Exercise(name: "Bench Press", primaryMuscle: "Chest", equipment: "Barbell")
    ExerciseStatsView(exercise: exercise)
}
