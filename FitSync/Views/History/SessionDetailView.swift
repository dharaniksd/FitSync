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
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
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
                if session.estimatedCaloriesBurned > 0 {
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
                        Label("Calories Burned", systemImage: "flame.fill")
                            .foregroundStyle(.orange)
                    }
                }
                if !session.notes.isEmpty {
                    LabeledContent("Notes", value: session.notes)
                }
            }

            ForEach(session.sortedExercises) { se in
                let isCardio = se.exercise?.isCardio ?? false
                Section {
                    if se.sortedSets.isEmpty {
                        Text("No sets logged")
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    } else {
                        // Header row
                        HStack {
                            Text("Set").frame(width: 40, alignment: .leading)
                            Spacer()
                            if isCardio {
                                Text("Duration").frame(width: 80, alignment: .trailing)
                                Text("Level").frame(width: 55, alignment: .trailing)
                            } else {
                                Text("Weight").frame(width: 70, alignment: .trailing)
                                Text("Reps").frame(width: 50, alignment: .trailing)
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        ForEach(se.sortedSets) { entry in
                            HStack {
                                Text("\(entry.setNumber)").frame(width: 40, alignment: .leading)
                                Spacer()
                                if isCardio {
                                    Text(formatDuration(entry.durationSeconds))
                                        .frame(width: 80, alignment: .trailing)
                                    Text("Lvl \(entry.cardioLevel)")
                                        .frame(width: 55, alignment: .trailing)
                                } else {
                                    Text(String(format: "%.1f %@", WeightUnit.kg.convert(entry.weight, to: settings.weightUnit), settings.weightUnit.rawValue))
                                        .frame(width: 70, alignment: .trailing)
                                    Text("\(entry.reps) reps")
                                        .frame(width: 70, alignment: .trailing)
                                }
                            }
                            .font(.subheadline)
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
        .navigationTitle(session.displayName(planDays: planDays))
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
