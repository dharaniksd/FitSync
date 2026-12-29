import SwiftUI
import SwiftData

// MARK: - PlanWeekDetailView

struct PlanWeekDetailView: View {
    let plan: WorkoutPlan
    let week: PlanWeek
    @Environment(\.modelContext) private var context
    @Query private var templates: [WorkoutTemplate]
    @State private var repeatFailed = false

    private func repeatWeek(at date: Date?) {
        do { try LibraryWrite.save(in: context) { week.repeatStartedAt = date } }
        catch { repeatFailed = true }
    }

    @Query private var sessions: [WorkoutSession]
    @State private var resumedSession: WorkoutSession?
    @State private var logDay: PlanDay? = nil

    var body: some View {
        let progress = PlanProgress(plan: plan, sessions: sessions)
        List {
            // Week header
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(progress.summary(week))
                        .foregroundStyle(.secondary)
                        Text(week.focus)
                            .font(Performance.TypeStyle.section)
                        if !week.weekNotes.isEmpty {
                            HStack(spacing: 6) {
                                Image(systemName: "info.circle.fill")
                                    .foregroundStyle(Performance.Ink.achievement)
                                    .font(.caption)
                                Text(week.weekNotes)
                                    .font(.subheadline)
                                    .foregroundStyle(Performance.Ink.achievement)
                            }
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(week.trainingDays.count)")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(Performance.Ink.accentText)
                        Text("training days")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            if !week.trainingDays.isEmpty && week.trainingDays.allSatisfy({ progress.completion($0) != nil }) {
                Section {
                    if let start = week.repeatStartedAt {
                        let remaining = week.trainingDays.filter { (progress.logs[$0.id]?.date ?? .distantPast) < start }
                        if let next = remaining.first {
                            Button("Repeat \(next.label)") { logDay = next }
                                .disabled(sessions.contains { !$0.isFinished })
                            Button("End repeat") { repeatWeek(at: nil) }
                        } else {
                            Button("Finish repeated week") { repeatWeek(at: nil) }
                        }
                    } else {
                        Button("Repeat week") { repeatWeek(at: .now) }
                            .disabled(sessions.contains { !$0.isFinished })
                    }
                } footer: {
                    Text("Earlier workouts remain in history. Each scheduled day counts once toward plan completion.")
                }
                .alert("Couldn’t save repeat status", isPresented: $repeatFailed) { Button("OK") {} }
            }

            // Each day
            ForEach(week.days.sorted { ($0.weekday + 5) % 7 < ($1.weekday + 5) % 7 }) { day in
                Section {
                    if day.isRestDay {
                        HStack(spacing: 10) {
                            Image(systemName: "moon.zzz.fill")
                                .foregroundStyle(.secondary)
                                .frame(width: 28)
                            Text("Rest & Recovery Day")
                                .foregroundStyle(.secondary)
                                .font(.subheadline)
                        }
                        .padding(.vertical, 2)
                    } else if day.exercises.isEmpty {
                        Text("No exercises scheduled")
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    } else {
                        PlanDayStatus(day: day, progress: progress)
                        if let id = day.libraryTemplateID, let template = templates.first(where: { $0.id == id }) {
                            NavigationLink("View original template") { TemplateDetailView(template: template) }
                        }
                        DisclosureGroup("Exercises (\(day.exercises.count))") {
                            ForEach(day.exercises.sorted { $0.order < $1.order }) { ex in
                                ExerciseEntryRow(entry: ex)
                            }
                        }
                        PlanDayActions(day: day, progress: progress, hasActiveSession: sessions.contains { !$0.isFinished }) {
                            if let active = sessions.first(where: { !$0.isFinished }) {
                                resumedSession = active
                            } else {
                                logDay = day
                            }
                        }
                    }
                } header: {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(day.isRestDay ? Color.secondary.opacity(0.3) : Performance.Ink.accentText)
                            .frame(width: 8, height: 8)
                        Text(day.weekdayName + "  ·  " + day.label)
                            .textCase(.none)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(day.isRestDay ? .secondary : .primary)
                    }
                }
            }
        }
        .performanceList()
        .navigationTitle("Week \(plan.displayWeek(week))")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(item: $resumedSession) { session in
            NavigationStack {
                ActiveSessionView(session: session, onClose: { resumedSession = nil })
            }
        }
        .sheet(item: $logDay) { day in
            PlanWorkoutLogView(plan: plan, planDay: day)
        }
    }
}

// MARK: - ExerciseEntryRow

struct ExerciseEntryRow: View {
    let entry: PlanExerciseEntry
    @Query private var library: [Exercise]
    @State private var preview: Exercise?

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text("\(entry.order). \(ExerciseRegistry.resolve(entry, in: library)?.name ?? entry.exerciseName)")
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text("\(entry.sets) × \(entry.reps)")
                    .font(.subheadline)
                    .foregroundStyle(Performance.Ink.accentText)
            }

            if let exercise = ExerciseRegistry.resolve(entry, in: library) {
                Button {
                    preview = exercise
                } label: {
                    HStack(spacing: Performance.Space.sm) {
                        ExerciseArtwork(exercise: exercise, size: 64)
                        Label("Demonstration", systemImage: "play.circle")
                            .font(.subheadline.weight(.medium))
                    }
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Preview \(exercise.name)")
                .sheet(item: $preview) { ExercisePreviewSheet(exercise: $0) }
                ExerciseHistoryCard(exercise: exercise, target: PlannedWorkout.parseReps(entry.reps))
            }
            HStack(spacing: 12) {
                if entry.restSeconds > 0 {
                    Label(restLabel(entry.restSeconds), systemImage: "timer")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if !entry.entryNotes.isEmpty {
                    Label(entry.entryNotes, systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(.blue)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.vertical, 3)
    }

    private func restLabel(_ seconds: Int) -> String {
        if seconds >= 60 {
            let m = seconds / 60
            let s = seconds % 60
            return s == 0 ? "\(m) min rest" : "\(m):\(String(format: "%02d", s)) rest"
        }
        return "\(seconds)s rest"
    }
}


private struct PlanDayStatus: View {
    let day: PlanDay
    let progress: PlanProgress

    var body: some View {
        if progress.activeDayID == day.id {
            Label("In progress", systemImage: "play.circle.fill").foregroundStyle(Performance.Ink.achievement)
        } else if let log = progress.logs[day.id] {
            NavigationLink {
                SessionDetailView(session: log)
            } label: {
                Label("Completed · \((log.completedAt ?? log.date).formatted(date: .abbreviated, time: .omitted))", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        } else if let date = day.manuallyCompletedAt {
            Label("Marked complete · \(date.formatted(date: .abbreviated, time: .omitted))", systemImage: "checkmark.circle")
                .foregroundStyle(.green)
        } else if day.skippedAt != nil {
            Label("Skipped", systemImage: "forward.end").foregroundStyle(.secondary)
        } else if progress.next?.id == day.id {
            Label("Up Next", systemImage: "arrow.right.circle.fill").foregroundStyle(Performance.Ink.accentText)
        } else {
            Label("Pending", systemImage: "circle").foregroundStyle(.secondary)
        }
    }
}

private struct PlanDayActions: View {
    let day: PlanDay
    let progress: PlanProgress
    let hasActiveSession: Bool
    let start: () -> Void
    @Environment(\.modelContext) private var context
    @State private var choosingDate = false
    @State private var date = Date()
    @State private var confirmingRepeat = false
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if day.id == progress.activeDayID {
                Button("Resume Workout", systemImage: "play.fill", action: start)
                    .buttonStyle(PerformanceButtonStyle(kind: .primary))
            } else if progress.completion(day) != nil {
                Button("Repeat Workout", systemImage: "repeat") { confirmingRepeat = true }
                    .disabled(hasActiveSession)
                if progress.logs[day.id] == nil {
                    Button("Undo Manual Completion") { update() }
                }
            } else if day.skippedAt != nil {
                Button("Undo Skip", systemImage: "arrow.uturn.backward") { update() }
            } else {
                Button("Start Workout", systemImage: "play.fill", action: start)
                    .buttonStyle(PerformanceButtonStyle(kind: .primary))
                    .disabled(hasActiveSession)
                Button("Mark as Completed", systemImage: "checkmark.circle") {
                    date = .now
                    choosingDate = true
                }
                Button("Skip Workout", systemImage: "forward.end") { update(skipped: .now) }
            }
        }
        .buttonStyle(.borderless)
        .confirmationDialog("Repeat this workout?", isPresented: $confirmingRepeat, titleVisibility: .visible) {
            Button("Repeat Workout", action: start)
        } message: {
            Text("Your earlier completion will be kept. This workout counts once toward plan progress.")
        }
        .sheet(isPresented: $choosingDate) {
            NavigationStack {
                Form {
                    Text(day.label).font(.headline)
                    DatePicker("Completed on", selection: $date, in: ...Date.now, displayedComponents: .date)
                    Text("This updates your plan without adding sets or a workout to History.")
                        .foregroundStyle(.secondary)
                }
                .navigationTitle("Mark as Completed")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { choosingDate = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            choosingDate = false
                            update(completed: date)
                        }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
        .alert("Couldn’t save plan progress. Please try again.", isPresented: $failed) {
            Button("OK", role: .cancel) {}
        }
    }

    private func update(completed: Date? = nil, skipped: Date? = nil) {
        let previous = (day.manuallyCompletedAt, day.skippedAt)
        day.manuallyCompletedAt = completed
        day.skippedAt = skipped
        do {
            try context.save()
        } catch {
            (day.manuallyCompletedAt, day.skippedAt) = previous
            failed = true
        }
    }
}
