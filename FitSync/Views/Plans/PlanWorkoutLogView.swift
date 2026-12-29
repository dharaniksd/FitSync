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
                            .foregroundStyle(Performance.Ink.accentText)
                            .frame(width: 48, height: 48)
                            .background(Performance.Ink.accentText.opacity(0.12),
                                        in: RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 3) {
                            Text(planDay.label)
                                .font(.headline)
                            Text(plan.title)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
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
                                Text(ExerciseRegistry.resolve(entry, in: allExercises)?.name ?? entry.exerciseName)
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
                                        .foregroundStyle(Performance.Ink.achievement)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            Spacer()
                            if let exercise = ExerciseRegistry.resolve(entry, in: allExercises) {
                                Button {
                                    previewExercise = exercise
                                } label: {
                                    ExerciseArtwork(exercise: exercise, size: 68)
                                        .overlay(alignment: .bottomTrailing) {
                                            Image(systemName: "play.circle.fill").symbolRenderingMode(.palette)
                                                .foregroundStyle(Performance.Ink.onAccent, Performance.Ink.accent)
                                        }
                                }
                                .accessibilityLabel("Preview \(exercise.name)")
                            } else {
                                Image(systemName: "exclamationmark.circle.fill")
                                    .foregroundStyle(Performance.Ink.achievement)
                                    .accessibilityLabel("Missing from exercise library")
                            }
                        }
                        .padding(.vertical, 2)
                        if let exercise = ExerciseRegistry.resolve(entry, in: allExercises) {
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
                }
                .buttonStyle(PerformanceButtonStyle(kind: .primary))
                .listRowBackground(Color.clear)
            }
        }
        .performanceList()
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
                ExerciseRegistry.resolve(entry, in: allExercises) == nil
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
            let result = try WorkoutLog.start(in: context) { session in
                PlannedWorkout.populate(session, plan: plan, planDay: planDay, allExercises: allExercises, context: context)
            }
            selection = WorkoutSelection(session: result.session, isExisting: result.existing)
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
            guard let exercise = ExerciseRegistry.resolve(entry, in: allExercises) else { continue }

            let se = SessionExercise(order: order)
            se.exerciseNotes = entry.entryNotes
            se.plannedRestSeconds = entry.restSeconds
            se.session = session
            se.exercise = exercise
            context.insert(se)

            let setCount = max(entry.sets, 1)
            // Parse target reps from plan (e.g. "8-12" → 10, "AMRAP" → 12, "8" → 8)
            let target = entry.reps.lowercased().trimmingCharacters(in: .whitespaces)
            let amount = Int(target.prefix(while: { $0.isNumber }))
            let minutes = target.contains(" min") ? amount : nil
            let seconds = target.contains(" sec") ? amount : nil
            let rules = exercise.tracking
            let timeTarget = minutes != nil || seconds != nil
            let duration = rules.duration ? minutes.map { min($0, 1440) * 60 } ?? seconds ?? 0 : 0
            let meters = exercise.tracking.supports("distance") && target.hasSuffix("m") ? amount : nil
            let targetReps = timeTarget || target.hasSuffix("m") || !rules.supports("reps") ? 0 : parseReps(entry.reps)
            if target.contains("each") || target.contains("/leg") || (duration == 0 && meters == nil && targetReps == 0) {
                se.exerciseNotes += "\n" + entry.reps
            }
            for i in 1...setCount {
                let setEntry = SetEntry(setNumber: i, reps: targetReps, weight: 0)
                setEntry.durationSeconds = duration
                setEntry.distanceMeters = meters
                setEntry.fillableFields = SmartLogging.load | SmartLogging.level
                let parts = entry.entryNotes.prefix(while: { !$0.isNewline }).split(separator: " ")
                if exercise.tracking.load, parts.count == 4, entry.entryNotes.hasPrefix("[FitSync target] "),
                   let value = Double(parts[2]), let unit = WeightUnit(rawValue: String(parts[3])),
                   value.isFinite, (0...3000).contains(unit.convert(value, to: .kg)) {
                    setEntry.weight = unit.convert(value, to: .kg)
                    setEntry.fillableFields = SmartLogging.level
                }
                // Only the supplied dimensions are locked. Keep the original prescription on the plan.
                if rules.supports("reps") && targetReps == 0 { setEntry.fillableFields = (setEntry.fillableFields ?? 0) | SmartLogging.reps }
                if rules.duration && duration == 0 { setEntry.fillableFields = (setEntry.fillableFields ?? 0) | SmartLogging.duration }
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
        if trimmed.contains(" each") || trimmed.hasSuffix("/leg") { return Int(trimmed.prefix(while: { $0.isNumber })) ?? 0 }
        // Plain number
        if let n = Int(trimmed) { return n }
        // Fallback for AMRAP / descriptive
        return 10
    }
}
