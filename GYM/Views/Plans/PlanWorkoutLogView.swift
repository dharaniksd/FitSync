import SwiftUI
import SwiftData

// MARK: - PlanWorkoutLogView
//
// Pre-populates an ActiveSessionView with the exercises from a PlanDay.
// Presents as a full-screen navigation stack on top of the caller.

struct PlanWorkoutLogView: View {
    let plan: WorkoutPlan
    let planDay: PlanDay

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var allExercises: [Exercise]

    private struct WorkoutSelection {
        let session: WorkoutSession
        let isExisting: Bool
    }

    @State private var selection: WorkoutSelection?
    @State private var startFailed = false
    @State private var previewExercise: Exercise?
    @State private var missingExerciseNames: [String] = []
    @State private var showMissingAlert = false

    var body: some View {
        // Replace the preview in place so starting a workout needs no navigation push.
        NavigationStack {
            if let selection {
                ActiveSessionView(
                    session: selection.session,
                    showExistingOptions: selection.isExisting,
                    onClose: { dismiss() }
                )
            } else {
                workoutPreview
            }
        }
    }

    private var workoutPreview: some View {
        List {
            // Day summary header
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        Image(systemName: "figure.strengthtraining.traditional")
                            .font(.title2)
                            .foregroundStyle(Color.accentColor)
                            .frame(width: 48, height: 48)
                            .background(Color.accentColor.opacity(0.12),
                                        in: RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 3) {
                            Text(planDay.label)
                                .font(.headline)
                            Text(plan.title)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }

                    HStack(spacing: 16) {
                        Label("\(planDay.exercises.count) exercises", systemImage: "list.number")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Label(planDay.weekdayName, systemImage: "calendar")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            // Exercise list preview
            Section {
                if planDay.exercises.isEmpty {
                    Text("No exercises in this day")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                } else {
                    ForEach(planDay.exercises.sorted { $0.order < $1.order }) { entry in
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.exerciseName)
                                    .font(.subheadline.weight(.medium))
                                HStack(spacing: 8) {
                                    Text("\(entry.sets) sets × \(entry.reps)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if entry.restSeconds > 0 {
                                        Label(restLabel(entry.restSeconds), systemImage: "timer")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                if !entry.entryNotes.isEmpty {
                                    Text(entry.entryNotes)
                                        .font(.caption)
                                        .foregroundStyle(.orange)
                                        .lineLimit(2)
                                }
                            }
                            Spacer()
                            if let exercise = allExercises.first(where: {
                                $0.name.caseInsensitiveCompare(entry.exerciseName) == .orderedSame
                            }) {
                                Button("Preview", systemImage: "eye") {
                                    previewExercise = exercise
                                }
                                .font(.subheadline)
                            } else {
                                Image(systemName: "exclamationmark.circle.fill")
                                    .foregroundStyle(.orange)
                                    .accessibilityLabel("Missing from exercise library")
                            }
                        }
                        .padding(.vertical, 2)
                        if let exercise = allExercises.first(where: { $0.name.caseInsensitiveCompare(entry.exerciseName) == .orderedSame }) {
                            ExerciseHistoryCard(exercise: exercise, target: PlannedWorkout.parseReps(entry.reps))
                        }
                    }
                }
            } header: {
                Label("Exercises", systemImage: "dumbbell.fill")
                    .textCase(.none)
                    .font(.subheadline.weight(.semibold))
            }

            // Begin button
            Section {
                Button {
                    startSession()
                } label: {
                    Label("Begin Workout", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(.white)
                }
                .listRowBackground(Color.accentColor)
            }
        }
        .listStyle(.insetGrouped)
        .sheet(item: $previewExercise) { exercise in
            ExercisePreviewSheet(exercise: exercise)
        }
        .navigationTitle("Log Planned Workout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
        .alert("Some Exercises Not Found", isPresented: $showMissingAlert) {
            Button("Start Anyway") { createAndNavigate() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The following exercises are not in your library and will be skipped:\n\n\(missingExerciseNames.joined(separator: ", "))\n\nYou can add them manually during the session.")
        }
        .alert("Couldn’t check for an existing workout. Please try again.", isPresented: $startFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    // MARK: - Helpers

    private func restLabel(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds)s" }
        let m = seconds / 60
        let s = seconds % 60
        return s == 0 ? "\(m)m" : "\(m)m \(s)s"
    }

    private func startSession() {
        let missing = planDay.exercises
            .sorted { $0.order < $1.order }
            .filter { entry in
                !allExercises.contains { $0.name.caseInsensitiveCompare(entry.exerciseName) == .orderedSame }
            }
            .map { $0.exerciseName }

        if missing.isEmpty {
            createAndNavigate()
        } else {
            missingExerciseNames = missing
            showMissingAlert = true
        }
    }

    private func createAndNavigate() {
        guard selection == nil else { return }
        do {
            if let existing = try WorkoutSession.unfinished(in: context) {
                selection = WorkoutSelection(session: existing, isExisting: true)
                return
            }

            let session = WorkoutSession()
            try context.transaction {
                context.insert(session)
                PlannedWorkout.populate(session, plan: plan, planDay: planDay, allExercises: allExercises, context: context)
            }
            selection = WorkoutSelection(session: session, isExisting: false)
        } catch {
            startFailed = true
        }
    }

}

@MainActor
enum PlannedWorkout {
    static func populate(_ session: WorkoutSession, plan: WorkoutPlan, planDay: PlanDay,
                         allExercises: [Exercise], context: ModelContext) {
        session.sourcePlanId = plan.id
        session.sourcePlanDayId = planDay.id

        var order = 0
        for entry in planDay.exercises.sorted(by: { $0.order < $1.order }) {
            guard let exercise = allExercises.first(where: {
                $0.name.caseInsensitiveCompare(entry.exerciseName) == .orderedSame
            }) else { continue }

            let se = SessionExercise(order: order)
            se.exerciseNotes = entry.entryNotes
            se.session = session
            se.exercise = exercise
            context.insert(se)

            let setCount = max(entry.sets, 1)
            // Parse target reps from plan (e.g. "8-12" → 10, "AMRAP" → 12, "8" → 8)
            let target = entry.reps.lowercased().trimmingCharacters(in: .whitespaces)
            let amount = Int(target.prefix(while: { $0.isNumber }))
            let minutes = target.hasSuffix(" min") ? amount : nil
            let seconds = target.hasSuffix(" sec") ? amount : nil
            let duration = minutes.map { $0 * 60 } ?? seconds ?? 0
            // Strength holds use seconds in the rep field, as in the plank template.
            let targetReps = exercise.isCardio && duration > 0 ? 0 : seconds ?? parseReps(entry.reps)
            for i in 1...setCount {
                let setEntry = SetEntry(setNumber: i, reps: targetReps, weight: 0)
                setEntry.durationSeconds = duration
                setEntry.sessionExercise = se
                context.insert(setEntry)
            }
            order += 1
        }

        session.currentExerciseID = session.sortedExercises.first?.id
    }

    /// Best-effort parse of a reps string like "8-12", "AMRAP", "10", "30 sec"
    static func parseReps(_ repsString: String) -> Int {
        let trimmed = repsString.trimmingCharacters(in: .whitespaces)
        // Range like "8-12" → take upper bound
        if trimmed.contains("-") {
            let parts = trimmed.split(separator: "-")
            if let last = parts.last, let n = Int(last.trimmingCharacters(in: .whitespaces)) { return n }
        }
        // Plain number
        if let n = Int(trimmed) { return n }
        // Fallback for AMRAP / descriptive
        return 10
    }
}
