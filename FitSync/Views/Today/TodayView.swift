import SwiftUI
import SwiftData

func trainingWeek(containing now: Date) -> [Date] {
    let calendar = Calendar.current
    let weekday = calendar.component(.weekday, from: now)
    let offset = (weekday - UserSettings.shared.weekStartDay + 7) % 7
    return (0..<7).compactMap {
        calendar.date(byAdding: .day, value: $0 - offset, to: calendar.startOfDay(for: now))
    }
}

// MARK: - TodayView

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutSession.date, order: .reverse) private var allSessions: [WorkoutSession]
    @Query(sort: \WorkoutTemplate.createdAt, order: .reverse) private var templates: [WorkoutTemplate]


    private enum WorkoutPicker: Hashable {
        case quickStart, templates
    }

    struct ExistingWorkout: Hashable {
        var prompt = true
        let session: WorkoutSession
    }

    @State private var path = NavigationPath()
    @State private var startFailed = false
    @State private var now = Date()
    @AppStorage("dashboardTrainingDays") private var weeklyGoal = 4

    // MARK: - Computed properties

    private var calendar: Calendar { .current }

    private var todaySessions: [WorkoutSession] {
        allSessions.filter { calendar.isDateInToday($0.date) }
    }
    private var activeSessions: [WorkoutSession] { allSessions.filter { !$0.isFinished } }
    private var finishedToday: [WorkoutSession]  { todaySessions.filter { $0.isFinished } }

    private var weekDates: [Date] { trainingWeek(containing: now) }

    @Query(filter: #Predicate<WorkoutPlan> { $0.isActive }) private var plans: [WorkoutPlan]
    @Query private var library: [Exercise]
    @State private var missingDay: PlanDay?

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(now, format: .dateTime.weekday(.wide).month(.wide).day())
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    HomeWeek(dates: weekDates, sessions: allSessions)
                    ActivePlanHomeCard(plan: plans.first, active: activeSessions.first,
                                       sessions: allSessions, start: startPlannedWorkout,
                                       quickStart: { path.append(WorkoutPicker.quickStart) })
                    if activeSessions.isEmpty {
                        HStack {
                            if plans.first != nil || !finishedToday.isEmpty {
                                Button("Quick Start") { path.append(WorkoutPicker.quickStart) }
                                    .frame(maxWidth: .infinity)
                            }
                            if !templates.isEmpty {
                                Button("Templates") { path.append(WorkoutPicker.templates) }
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .font(.headline)
                    }
                    WeeklySummary(dates: weekDates, sessions: allSessions, goal: weeklyGoal)
                    DisclosureGroup {
                        MuscleRecoveryPanel(rows: MuscleTraining.history(allSessions, now: now), now: now)
                            .padding(.top, 10)
                    } label: {
                        Label("Muscle recovery", systemImage: "figure.strengthtraining.traditional")
                            .font(.headline)
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
                    RecentActivity(sessions: Array(allSessions.lazy.filter(\.isFinished).prefix(3)))
                }
                .frame(maxWidth: 680)
                .padding(.horizontal)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Today")
            .task {
                while !Task.isCancelled {
                    now = Date()
                    do { try await Task.sleep(for: .seconds(60)) } catch { break }
                }
            }
            .navigationDestination(for: WorkoutSession.self) { session in
                if session.isFinished {
                    SessionDetailView(session: session)
                } else {
                    ActiveSessionView(session: session)
                }
            }
            .navigationDestination(for: PersistentIdentifier.self) { id in
                PlanDetailView(id: id)
            }
            .navigationDestination(for: WorkoutPicker.self) { picker in
                switch picker {
                case .quickStart:
                    QuickStartPicker(start: startQuickWorkout)
                case .templates:
                    TemplatePicker(onSelect: startWorkout(from:))
                }
            }
            .navigationDestination(for: ExistingWorkout.self) { existing in
                ActiveSessionView(session: existing.session, showExistingOptions: existing.prompt)
            }
        }
        .modifier(WorkoutBar(hidden: path.isEmpty))
        .onChange(of: plans.first?.persistentModelID) { missingDay = nil }
        .sheet(item: $missingDay) { day in
            if let plan = plans.first {
                PlanWorkoutLogView(plan: plan, planDay: day)
            }
        }
        .alert("Couldn’t start workout. Please try again.", isPresented: $startFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    private func startPlannedWorkout(_ day: PlanDay) {
        guard let plan = plans.first else { return }
        // Keep the existing preview and confirmation when the library is incomplete.
        guard day.exercises.allSatisfy({ entry in
            library.contains { $0.name.caseInsensitiveCompare(entry.exerciseName) == .orderedSame }
        }) else {
            missingDay = day
            return
        }
        startSession { session in
            PlannedWorkout.populate(session, plan: plan, planDay: day, allExercises: library, context: context)
        }
    }

    // MARK: - Helpers

    // Replace the picker so closing the logger returns directly to Today.
    private func openWorkout(_ session: WorkoutSession, existing: Bool) {
        var destination = NavigationPath()
        if existing {
            destination.append(ExistingWorkout(session: session))
        } else {
            destination.append(ExistingWorkout(prompt: false, session: session))
        }
        path = destination
    }

    private func startQuickWorkout(_ day: PhaseThreeDay?, library: [Exercise]) {
        startSession { session in
            session.notes = day?.title ?? ""
            populate(session, from: day, library: library)
        }
    }

    private func startSession(populate: (WorkoutSession) -> Void) {
        do {
            if let existing = try WorkoutSession.unfinished(in: context) {
                openWorkout(existing, existing: true)
                return
            }

            let session = WorkoutSession()
            try context.transaction {
                context.insert(session)
                populate(session)
                session.currentExerciseID = session.sortedExercises.first?.id
            }
            openWorkout(session, existing: false)
        } catch {
            startFailed = true
        }
    }

    private func populate(_ session: WorkoutSession, from day: PhaseThreeDay?, library: [Exercise]) {
        for (order, movement) in (day?.exercises ?? []).enumerated() {
            // The session editor uses cardio entries for all duration-based sets.
            let timed = movement.seconds > 0
            let exercise: Exercise
            if let existing = library.first(where: {
                $0.name.caseInsensitiveCompare(movement.name) == .orderedSame && $0.isCardio == timed
            }) {
                exercise = existing
            } else {
                exercise = Exercise(name: movement.name, primaryMuscle: movement.muscle,
                                    exerciseType: timed ? .cardio : .strength)
                context.insert(exercise)
            }
            let item = SessionExercise(order: order, exerciseNotes: movement.target)
            item.session = session
            item.exercise = exercise
            context.insert(item)
            for number in 1...movement.sets {
                let entry = SetEntry(setNumber: number, reps: movement.reps, durationSeconds: movement.seconds)
                entry.sessionExercise = item
                context.insert(entry)
            }
        }
    }

    private func startWorkout(from template: WorkoutTemplate) {
        startSession { session in
            session.template = template
            for item in template.sortedItems {
                guard let exercise = item.exercise else { continue }
                let se = SessionExercise(order: item.order)
                se.session = session
                se.exercise = exercise
                context.insert(se)
                guard item.defaultSets > 0 else { continue }
                for i in 1...item.defaultSets {
                    let entry = SetEntry(setNumber: i, reps: item.defaultReps, weight: 0)
                    entry.sessionExercise = se
                    context.insert(entry)
                }
            }
        }
    }
}

// MARK: – Template picker sheet

private struct PhaseThreeDay {
    let title: String
    var focus = ""
    let exercises: [Movement]

    struct Movement {
        let name: String
        let muscle: String
        let sets: Int
        let reps: Int
        let seconds: Int
        let target: String

        init(_ name: String, _ muscle: String, sets: Int, reps: Int = 0,
             upper: Int? = nil, seconds: Int = 0, cue: String = "") {
            self.name = name
            self.muscle = muscle
            self.sets = sets
            self.reps = reps
            self.seconds = seconds
            let prescription: String
            if seconds > 0 {
                prescription = sets == 1
                    ? String(localized: "\(seconds / 60) min")
                    : String(localized: "\(sets) × \(seconds) sec")
            } else if let upper {
                prescription = String(localized: "\(sets) × \(reps)–\(upper)")
            } else {
                prescription = String(localized: "\(sets) × \(reps)")
            }
            target = cue.isEmpty ? prescription : "\(prescription) · \(cue)"
        }
    }

    static let schedule = [
        PhaseThreeDay(title: String(localized: "Monday · Upper Body Strength"), focus: String(localized: "Use heavier weights with controlled reps."), exercises: [
            Movement("Bench Press", "Chest", sets: 4, reps: 6, upper: 8, cue: String(localized: "Barbell")),
            Movement("Lat Pulldown", "Back", sets: 3, reps: 8, upper: 10),
            Movement("Seated Cable Row", "Back", sets: 3, reps: 8, upper: 10),
            Movement("Dumbbell Shoulder Press", "Shoulders", sets: 3, reps: 8, upper: 10),
            Movement("Dumbbell Curl", "Biceps", sets: 2, reps: 12),
            Movement("Triceps Rope Pushdown", "Triceps", sets: 2, reps: 12),
            Movement("Incline Treadmill", "Cardio", sets: 1, seconds: 900),
        ]),
        PhaseThreeDay(title: String(localized: "Tuesday · Lower Body Strength"), exercises: [
            Movement("Barbell Back Squat", "Legs", sets: 4, reps: 6, upper: 8),
            Movement("Romanian Deadlift", "Legs", sets: 3, reps: 8, upper: 10),
            Movement("Leg Press", "Legs", sets: 3, reps: 10),
            Movement("Seated Leg Curl", "Legs", sets: 3, reps: 12),
            Movement("Standing Calf Raise", "Calves", sets: 3, reps: 15),
            Movement("Plank (Timed)", "Core", sets: 3, seconds: 60),
            Movement("Stationary Bike", "Cardio", sets: 1, seconds: 600),
        ]),
        PhaseThreeDay(title: String(localized: "Wednesday · Cardio + Abs"), focus: String(localized: "Keep most cardio moderate to support recovery."), exercises: [
            Movement("Incline Treadmill Walking", "Cardio", sets: 1, seconds: 1200),
            Movement("Elliptical", "Cardio", sets: 1, seconds: 900),
            Movement("Stationary Bike", "Cardio", sets: 1, seconds: 900),
            Movement("Hanging Knee Raise", "Core", sets: 3, reps: 12),
            Movement("Cable Crunch", "Core", sets: 3, reps: 15),
            Movement("Russian Twist", "Core", sets: 3, reps: 20),
            Movement("Stretching", "Mobility", sets: 1, seconds: 300),
        ]),
        PhaseThreeDay(title: String(localized: "Thursday · Push"), focus: String(localized: "Chest, shoulders and triceps"), exercises: [
            Movement("Incline Dumbbell Press", "Chest", sets: 3, reps: 10, upper: 12),
            Movement("Machine Chest Press", "Chest", sets: 3, reps: 10, upper: 12),
            Movement("Cable Fly", "Chest", sets: 3, reps: 12, upper: 15),
            Movement("Dumbbell Lateral Raise", "Shoulders", sets: 3, reps: 15),
            Movement("Overhead Triceps Extension", "Triceps", sets: 3, reps: 12),
            Movement("Assisted Dips", "Triceps", sets: 2, reps: 10),
            Movement("Incline Treadmill", "Cardio", sets: 1, seconds: 900),
        ]),
        PhaseThreeDay(title: String(localized: "Friday · Pull"), focus: String(localized: "Back and biceps"), exercises: [
            Movement("Assisted Pull-Up", "Back", sets: 3, reps: 8, upper: 10),
            Movement("One-arm Dumbbell Row", "Back", sets: 3, reps: 10),
            Movement("Close-Grip Lat Pulldown", "Back", sets: 3, reps: 12),
            Movement("Face Pull", "Shoulders", sets: 3, reps: 15),
            Movement("Reverse Pec Deck Fly", "Shoulders", sets: 3, reps: 12),
            Movement("EZ-Bar Biceps Curl", "Biceps", sets: 3, reps: 10, upper: 12),
            Movement("Hammer Curl", "Biceps", sets: 2, reps: 12),
            Movement("Elliptical", "Cardio", sets: 1, seconds: 600),
        ]),
        PhaseThreeDay(title: String(localized: "Saturday · Legs + Conditioning"), exercises: [
            Movement("Hack Squat", "Legs", sets: 3, reps: 12, cue: String(localized: "Or goblet squat")),
            Movement("Bulgarian Split Squat", "Legs", sets: 3, reps: 10, cue: String(localized: "Per leg")),
            Movement("Hip Thrust", "Glutes", sets: 3, reps: 12),
            Movement("Leg Extension", "Legs", sets: 3, reps: 15),
            Movement("Lying Leg Curl", "Legs", sets: 3, reps: 12),
            Movement("Seated Calf Raise", "Calves", sets: 3, reps: 15),
            Movement("Bicycle Intervals", "Cardio", sets: 1, seconds: 720),
        ]),
    ]
}

private struct QuickStartPicker: View {
    @Query private var library: [Exercise]
    let start: (PhaseThreeDay?, [Exercise]) -> Void

    var body: some View {
        List {
            Button("Empty session", systemImage: "plus") { start(nil, library) }
            Section {
                ForEach(PhaseThreeDay.schedule, id: \.title) { day in
                    Button {
                        start(day, library)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(day.title).font(.headline)
                            if !day.focus.isEmpty {
                                Text(day.focus).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Text("Sunday · Rest").foregroundStyle(.secondary)
            } header: {
                Text("Phase 3")
            } footer: {
                Text("4–6 weeks · 60–75 minutes per workout · 5 strength days per week")
            }
        }
        .navigationTitle("Quick Start")
    }
}

private struct TemplatePicker: View {
    @Query(sort: \WorkoutTemplate.createdAt, order: .reverse) private var templates: [WorkoutTemplate]
    @State private var searchText = ""

    private var matches: [WorkoutTemplate] {
        searchText.isEmpty ? templates : templates.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.notes.localizedCaseInsensitiveContains(searchText)
        }
    }

    let onSelect: (WorkoutTemplate) -> Void

    var body: some View {
        List(matches) { template in
            Button {
                onSelect(template)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(template.title).font(.headline)
                    HStack(spacing: 8) {
                        if !template.notes.isEmpty {
                            Text(template.notes)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Text("\(template.items.count) exercises")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
        }
        .listStyle(.insetGrouped)
        .overlay {
            if matches.isEmpty { ContentUnavailableView.search(text: searchText) }
        }
        .searchable(text: $searchText, prompt: "Search templates")
        .navigationTitle("Choose Template")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: – Session row (used in other views)

struct SessionRowView: View {
    let session: WorkoutSession

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.timeStyle = .short
        return f
    }()

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    if let tpl = session.template {
                        Text(tpl.title).font(.headline)
                    } else {
                        Text("Quick Workout").font(.headline)
                    }
                    if !session.isFinished {
                        Text("Active")
                            .font(.caption2.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.accentColor, in: Capsule())
                    }
                }
                Text(Self.timeFormatter.string(from: session.date))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(session.sessionExercises.count) exercises")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Today Stat Pill (kept for compatibility)

private struct TodayStatPill: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.caption.bold())
                .foregroundStyle(color)
            Text(value)
                .font(.subheadline.bold())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.1), in: Capsule())
    }
}
