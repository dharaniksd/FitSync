import SwiftUI
import SwiftData

struct SessionDetailView: View {
    let session: WorkoutSession
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirmRemoval = false
    @State private var removalError: String?
    @Query private var planDays: [PlanDay]
    @State private var showingEditSheet = false
    @State private var settings = UserSettings.shared

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .long
        f.timeStyle = .short
        return f
    }()

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: Performance.Space.xs) {
                    Text(session.displayName(planDays: planDays)).font(Performance.TypeStyle.section)
                    Label("\(session.sessionExercises.count) exercises · \(session.sessionExercises.reduce(0) { $0 + $1.measuredSets.count }) sets", systemImage: "dumbbell.fill")
                        .foregroundStyle(Performance.Ink.analytics)
                }.performanceCard()
            }.listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
            if let source = session.healthSource {
                Section("Apple Health") {
                    Text(source)
                    if let kcal = session.measuredKcal { Text("Active energy \(kcal.formatted()) kcal") }
                    if let bpm = session.averageBPM { Text("Average heart rate \(bpm.formatted()) bpm") }
                    if let meters = session.measuredMeters, meters > 0 {
                        let miles = settings.distanceUnit == .miles
                        let distance = meters / (miles ? 1609.344 : 1000)
                        Text("\(distance.formatted(.number.precision(.fractionLength(2)))) \(miles ? "mi" : "km")")
                        if session.duration > 0 && session.sessionExercises.isEmpty {
                            Text("Pace \(Duration.seconds(session.duration / distance).formatted(.time(pattern: .minuteSecond))) / \(miles ? "mi" : "km")")
                        }
                    }
                }
            }
            if session.isFinished {
                NavigationLink("Compare workouts") { WorkoutComparison(current: session) }
            }
            // Edit window banner
            if session.isEditable, let remaining = session.editTimeRemaining {
                Section {
                    HStack {
                        Image(systemName: "pencil.circle.fill")
                            .foregroundStyle(.blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Editing available")
                                .font(.subheadline.weight(.medium))
                            Text(remaining)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Edit") {
                            showingEditSheet = true
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.regular)
                    }
                }
            }

            Section {
                LabeledContent("Date", value: Self.dateFormatter.string(from: session.date))
                if let template = session.template {
                    LabeledContent("Template", value: template.title)
                }
                if session.duration > 0 {
                    LabeledContent("Duration", value: durationString(session.duration))
                }
                // Volume
                let vol = WeightUnit.kg.convert(session.totalVolume(), to: settings.weightUnit)
                if vol > 0 {
                    LabeledContent {
                        Text(String(format: "%.0f %@", vol, settings.weightUnit.rawValue))
                            .fontWeight(.medium)
                    } label: {
                        Label("Total Volume", systemImage: "scalemass.fill")
                    }
                }
                // Calories
                if session.measuredKcal == nil && session.estimatedCaloriesBurned > 0 {
                    LabeledContent {
                        HStack(spacing: 4) {
                            Image(systemName: "flame.fill")
                                .foregroundStyle(.orange)
                                .font(.caption)
                            Text("\(Int(session.estimatedCaloriesBurned)) kcal")
                                .fontWeight(.semibold)
                                .foregroundStyle(.orange)
                        }
                    } label: {
                        Label("Estimated calories", systemImage: "flame.fill")
                            .foregroundStyle(.orange)
                    }
                }
                if !session.notes.isEmpty {
                    LabeledContent("Notes", value: session.notes)
                }
            }

            ForEach(session.sortedExercises) { se in
                let isCardio = se.exercise?.isCardio == true
                Section {
                    if se.sortedSets.isEmpty {
                        Text("No sets logged")
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    } else {
                        ForEach(se.sortedSets) { entry in
                            LabeledContent("Set \(entry.setNumber)") {
                                Text(entry.measurementSummary(settings.weightUnit))
                            }
                            .monospacedDigit()
                            .accessibilityElement(children: .combine)
                        }
                    }
                } header: {
                    HStack(spacing: 6) {
                        Text(se.exercise?.name ?? "Exercise")
                            .textCase(.none)
                        if isCardio {
                            Image(systemName: "heart.fill")
                                .font(.caption2)
                                .foregroundStyle(.pink)
                        }
                    }
                }
            }
            if session.isFinished {
                Section {
                    Button("Delete Workout from FitSync", role: .destructive) { confirmRemoval = true }
                }
            }
        }
        .alert("Delete this workout from FitSync?", isPresented: $confirmRemoval) {
            Button("Delete Local Workout", role: .destructive) {
                do {
                    try session.removeHistory(in: context, exporting: HealthKitManager.shared.isExporting(session.id))
                    dismiss()
                } catch {
                    removalError = error.localizedDescription
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Removes this workout, its sets, linked attendance and local statistics. Charts and plan progress may change. Plans, templates, earned awards and Apple Health records stay intact. Any pending export for this workout stops.")
        }
        .alert("Couldn’t delete workout", isPresented: Binding(
            get: { removalError != nil }, set: { if !$0 { removalError = nil } }
        )) { Button("OK", role: .cancel) {} } message: { Text(removalError ?? "") }
        .listStyle(.insetGrouped)
        .performanceList()
        .navigationTitle("Workout details")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if session.isEditable {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingEditSheet = true
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            NavigationStack {
                EditCompletedSessionView(session: session)
            }
        }
    }

    private func durationString(_ seconds: TimeInterval) -> String {
        let m = Int(seconds) / 60
        let s = Int(seconds) % 60
        return String(format: "%d min %02d sec", m, s)
    }

    private func formatDuration(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return s == 0
            ? "\(m) min"
            : String(format: "%d:%02d min", m, s)
    }
}

private struct WorkoutComparison: View {
    let current: WorkoutSession
    @Query(filter: #Predicate<WorkoutSession> { $0.isFinished }, sort: \WorkoutSession.date, order: .reverse)
    private var history: [WorkoutSession]
    @State private var selection: UUID?

    var body: some View {
        let ids = Set(current.sessionExercises.compactMap { $0.exercise?.id })
        let candidates = history.filter { other in
            other.date < current.date && (
                (current.template != nil && current.template?.id == other.template?.id) ||
                (current.sourcePlanDayId != nil && current.sourcePlanDayId == other.sourcePlanDayId) ||
                other.sessionExercises.contains { $0.exercise.map { ids.contains($0.id) } == true })
        }
        List {
            if let previous = candidates.first(where: { $0.id == selection }) ?? candidates.first {
                Picker("Earlier workout", selection: Binding(get: { previous.id }, set: { selection = $0 })) {
                    ForEach(candidates, id: \.id) { session in Text(session.date.formatted()).tag(session.id) }
                }
                let before = MovementResult.history([previous])
                let after = MovementResult.history([current])
                let same = Set(before.map { $0.exercise.id }) == Set(after.map { $0.exercise.id })
                Text("Earlier → selected · \(current.date.formatted())")
                if same && !before.isEmpty {
                    change(String(localized: "Active seconds"), previous.duration, current.duration)
                } else {
                    Text("Recorded exercises differ or are unavailable. Only matching movements are compared.")
                }
                ForEach(after, id: \.exercise.id) { row in
                    Section(row.exercise.name) {
                        if let old = before.first(where: { $0.exercise.id == row.exercise.id }) {
                            let unit = UserSettings.shared.weightUnit
                            let factor = WeightUnit.kg.convert(1, to: unit)
                            change(String(localized: "Sets"), Double(old.count), Double(row.count))
                            change(String(localized: "Reps"), Double(old.reps), Double(row.reps))
                            change(String(localized: "Load (\(unit.rawValue))"), old.load * factor, row.load * factor)
                            change(String(localized: "Volume (\(unit.rawValue) × reps)"), old.volume * factor, row.volume * factor)
                            let miles = UserSettings.shared.distanceUnit == .miles
                            let scale = miles ? 1.609344 : 1.0
                            change(miles ? "mi" : "km", old.meters / (1000 * scale), row.meters / (1000 * scale))
                            change(String(localized: "Cardio seconds"), old.seconds, row.seconds)
                            change(miles ? "s/mi" : "s/km", (old.pace ?? 0) * scale, (row.pace ?? 0) * scale)
                        } else { Text("No earlier matching sets") }
                    }
                }
                ForEach(before, id: \.exercise.id) { old in
                    if !after.contains(where: { $0.exercise.id == old.exercise.id }) {
                        Text("\(old.exercise.name) · earlier workout only")
                    }
                }
            } else {
                ContentUnavailableView("No comparable earlier workout", systemImage: "calendar")
            }
        }.navigationTitle("Compare workouts")
    }

    @ViewBuilder
    private func change(_ title: String, _ old: Double, _ new: Double) -> some View {
        if old > 0 || new > 0 {
            let format = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0...3))
            let lhs = old > 0 ? old.formatted(format) : "—"
            let rhs = new > 0 ? new.formatted(format) : "—"
            LabeledContent(title, value: "\(lhs) → \(rhs)")
        }
    }
}
