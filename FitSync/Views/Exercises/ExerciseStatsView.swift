import SwiftUI
import SwiftData

/// Displays personal records and stats for an exercise
struct ExerciseStatsView: View {
    let exercise: Exercise
    @Query private var personalRecords: [PersonalRecord]
    @Query private var stats: [WorkoutStats]
    @State private var settings = UserSettings.shared

    private var personalRecord: PersonalRecord? {
        personalRecords.first { $0.exerciseId == exercise.id }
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
                    Text(pr.statsFormatted())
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
                            Text(String(format: "%.0f %@", avgVolumeLastWeek, settings.weightUnit.rawValue))
                                .font(.headline)
                        }
                        Spacer()
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Last Session")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(recentStats.last?.volumeFormatted() ?? "—")
                                .font(.headline)
                        }
                    }

                    // Mini chart data
                    HStack(alignment: .bottom, spacing: 4) {
                        ForEach(recentStats) { stat in
                            VStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.accentColor)
                                    .frame(height: max(10, min(80, CGFloat(stat.totalVolume / 10))))
                                Text(stat.recordedDate.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(height: 100)
                    .padding(.vertical, 8)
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
