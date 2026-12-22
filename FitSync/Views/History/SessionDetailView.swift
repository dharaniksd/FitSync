import SwiftUI
import SwiftData

struct SessionDetailView: View {
    let session: WorkoutSession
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
                    Label("\(session.sessionExercises.count) exercises · \(session.sessionExercises.reduce(0) { $0 + $1.sets.count }) sets", systemImage: "dumbbell.fill")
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
                        Text("Pace \(Duration.seconds(session.duration / distance).formatted(.time(pattern: .minuteSecond))) / \(miles ? "mi" : "km")")
                    }
                }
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
                let isCardio = se.usesDuration
                Section {
                    if se.sortedSets.isEmpty {
                        Text("No sets logged")
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    } else {
                        ForEach(se.sortedSets) { entry in
                            LabeledContent("Set \(entry.setNumber)") {
                                if isCardio {
                                    if let meters = entry.distanceMeters { Text("\(meters) m") }
                                    Text("\(formatDuration(entry.durationSeconds)) · Level \(entry.cardioLevel)")
                                } else {
                                    let weight = WeightUnit.kg.convert(entry.weight, to: settings.weightUnit)
                                    Text("\(weight, format: .number.precision(.fractionLength(0...2))) \(settings.weightUnit.rawValue) × \(entry.reps) reps")
                                }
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
        }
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
