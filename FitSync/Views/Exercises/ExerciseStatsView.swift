import Charts
import SwiftUI
import SwiftData

/// Displays personal records and stats for an exercise
struct ExerciseStatsView: View {
    let exercise: Exercise
    @Query private var personalRecords: [PersonalRecord]
    @Query private var stats: [WorkoutStats]
    @State private var settings = UserSettings.shared

    private var personalRecord: PersonalRecord? {
        personalRecords.filter { $0.exerciseId == exercise.id }.max { ($0.maxWeight, $0.maxReps) < ($1.maxWeight, $1.maxReps) }
    }

    private var recentStats: [WorkoutStats] {
        Array(stats
            .filter { $0.exerciseId == exercise.id }
            .sorted { $0.recordedDate > $1.recordedDate }
            .prefix(5)
            .reversed())
    }

    private var avgVolumeLastWeek: Double {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let recentStats = stats.filter {
            $0.exerciseId == exercise.id && $0.recordedDate >= weekAgo
        }
        guard !recentStats.isEmpty else { return 0 }
        return recentStats.reduce(0) { $0 + $1.totalVolume } / Double(recentStats.count)
    }

    var body: some View {
        Section("Performance") {
            // Personal Record
            if let pr = personalRecord {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Personal Record", systemImage: "star.fill")
                        .foregroundStyle(.orange)
                        .font(.subheadline.bold())
                    Text("\(WeightUnit.kg.convert(pr.maxWeight, to: settings.weightUnit), format: .number) \(settings.weightUnit.rawValue) × \(pr.maxReps)")
                        .font(.title3.bold())
                    Text("Achieved: \(pr.achievedDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
            }

            // Stats
            if !recentStats.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Avg Volume (7d)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("\(WeightUnit.kg.convert(avgVolumeLastWeek, to: settings.weightUnit), format: .number) \(settings.weightUnit.rawValue)")
                                .font(.headline)
                        }
                        Spacer()
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Last Session")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("\(WeightUnit.kg.convert(recentStats.last?.totalVolume ?? 0, to: settings.weightUnit), format: .number) \(settings.weightUnit.rawValue)")
                                .font(.headline)
                        }
                    }

                    Chart(recentStats) { stat in
                        let volume = WeightUnit.kg.convert(stat.totalVolume, to: settings.weightUnit)
                        BarMark(x: .value("Date", stat.recordedDate), y: .value("Volume", volume))
                            .foregroundStyle(Performance.Ink.analytics)
                            .accessibilityLabel(Text(stat.recordedDate, style: .date))
                            .accessibilityValue(Text("\(volume, format: .number) \(settings.weightUnit.rawValue)"))
                    }
                    .chartYAxisLabel(settings.weightUnit.rawValue)
                    .frame(height: 150)
                }
                .padding(.vertical, 8)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("No data yet")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("Complete a workout with this exercise to see stats")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 8)
            }
        }
    }
}

#Preview {
    let exercise = Exercise(name: "Bench Press", primaryMuscle: "Chest", equipment: "Barbell")
    ExerciseStatsView(exercise: exercise)
}
