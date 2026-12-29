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


    private enum DashboardRoute: Hashable {
        case quickStart, templates, achievements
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

    private var suggestedRoutine: String? {
        // Quick Start lists Monday through Saturday, with Sunday reserved for rest.
        let index = (Calendar.current.component(.weekday, from: now) + 5) % 7
        return PhaseThreeDay.schedule.indices.contains(index) ? PhaseThreeDay.schedule[index].title : nil
    }

    private var active: WorkoutSession? { allSessions.first { !$0.isFinished } }

    private var weekDates: [Date] { trainingWeek(containing: now) }

    @Query(filter: #Predicate<WorkoutPlan> { $0.isActive }) private var plans: [WorkoutPlan]
    @Query private var library: [Exercise]
    @State private var missingDay: PlanDay?

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: Performance.Space.lg) {
                    TodayGreeting(now: now)
                    ActivePlanHomeCard(plan: plans.first, active: active, sessions: allSessions,
                                       suggestedRoutine: suggestedRoutine, start: startPlannedWorkout,
                                       quickStart: { path.append(DashboardRoute.quickStart) },
                                       templates: templates.isEmpty ? nil : { path.append(DashboardRoute.templates) })
                    WeeklySummary(dates: weekDates, sessions: allSessions, goal: weeklyGoal, dashboard: true)
                    TodayRecovery(rows: MuscleTraining.history(allSessions, now: now, loggedOnly: true), now: now)
                    TodayAwards { path.append(DashboardRoute.achievements) }
                    RecentActivity(sessions: Array(allSessions.lazy.filter(\.isFinished).prefix(3)), dashboard: true)
                }
                .frame(maxWidth: 680)
                .padding(.vertical, Performance.Space.md)
                .padding(.horizontal, Performance.Space.lg)
                .frame(maxWidth: .infinity)
                .foregroundStyle(Performance.Ink.text)
                .tint(Performance.Ink.accentText)
            }
            .background(Performance.Ink.background.ignoresSafeArea())
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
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
            .navigationDestination(for: DashboardRoute.self) { picker in
                switch picker {
                case .quickStart:
                    QuickStartPicker(start: startQuickWorkout)
                case .templates:
                    TemplatePicker(onSelect: startWorkout(from:))
                case .achievements:
                    AwardGallery().navigationTitle("Trophy Room")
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
            ExerciseRegistry.resolve(entry, in: library) != nil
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
            let result = try WorkoutLog.start(in: context, populate: populate)
            openWorkout(result.session, existing: result.existing)
        } catch {
            startFailed = true
        }
    }

    private func populate(_ session: WorkoutSession, from day: PhaseThreeDay?, library: [Exercise]) {
        for (order, movement) in (day?.exercises ?? []).enumerated() {
            let name = movement.name == "Incline Treadmill" ? "Incline Treadmill Walk" : movement.name
            let exercise: Exercise
            if let existing = ExerciseRegistry.resolve(name, in: library) {
                exercise = existing
            } else {
                // An unresolved collision is never permission to create another exercise.
                guard !library.contains(where: { ExerciseRegistry.key($0.name) == ExerciseRegistry.key(name) }) else { continue }
                exercise = Exercise(name: name, primaryMuscle: movement.muscle,
                                    exerciseType: movement.muscle == "Cardio" ? .cardio : .strength)
                context.insert(exercise)
            }
            let item = SessionExercise(order: order, exerciseNotes: movement.target)
            item.session = session
            item.exercise = exercise
            context.insert(item)
            for number in 1...movement.sets {
                let entry = SetEntry(setNumber: number, reps: movement.reps, durationSeconds: movement.seconds)
                entry.fillableFields = SmartLogging.load | SmartLogging.level
                entry.sessionExercise = item
                context.insert(entry)
            }
        }
    }

    private func startWorkout(from template: WorkoutTemplate) {
        startSession { session in
            TemplateWorkout.populate(session, from: template, in: context)
        }
    }
}

@MainActor
enum TemplateWorkout {
    static func populate(_ session: WorkoutSession, from template: WorkoutTemplate, in context: ModelContext) {
        session.template = template
        for item in template.sortedItems {
            guard let exercise = item.exercise else { continue }
            let se = SessionExercise(order: item.order)
            se.session = session
            se.exercise = exercise
            context.insert(se)
            guard item.defaultSets > 0 else { continue }
            se.plannedRestSeconds = item.restSeconds
            let legacyTime = item.targetSeconds == nil && !exercise.tracking.supports("reps") && item.defaultReps > 0
            if let seconds = item.targetSeconds, !exercise.tracking.duration {
                se.exerciseNotes = String(localized: "Original target · \(seconds) s. Review the applicable measurements.")
            } else if legacyTime {
                se.exerciseNotes = String(localized: "Legacy target \(item.defaultReps). Confirm its unit and enter elapsed time.")
            } else if item.perSide == true {
                se.exerciseNotes = String(localized: "Log the repetitions completed on each side.")
            }
            for i in 1...item.defaultSets {
                let entry = SetEntry(setNumber: i, reps: legacyTime ? 0 : item.defaultReps, weight: 0, durationSeconds: exercise.tracking.duration ? item.targetSeconds ?? 0 : 0)
                entry.fillableFields = SmartLogging.load | SmartLogging.level
                if item.targetSeconds != nil && exercise.tracking.supports("reps") { entry.fillableFields = (entry.fillableFields ?? 0) | SmartLogging.reps }
                if item.targetSeconds == nil && !legacyTime {
                    entry.fillableFields = (entry.fillableFields ?? 0) | SmartLogging.duration
                }
                entry.sessionExercise = se
                context.insert(entry)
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
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Performance.Space.md) {
                Button("Empty session", systemImage: "plus") { start(nil, library) }
                    .buttonStyle(PerformanceButtonStyle(kind: .primary))
                Text("Phase 3").font(Performance.TypeStyle.section).accessibilityAddTraits(.isHeader)
                Text("4–6 weeks · 60–75 minutes per workout · 5 strength days per week")
                    .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                ForEach(PhaseThreeDay.schedule, id: \.title) { day in
                    Button {
                        start(day, library)
                    } label: {
                        VStack(alignment: .leading, spacing: Performance.Space.sm) {
                            Label(day.title, systemImage: "play.circle.fill")
                                .font(.headline).foregroundStyle(Performance.Ink.accentText)
                                .fixedSize(horizontal: false, vertical: true)
                            if !day.focus.isEmpty {
                                Text(day.focus).font(.subheadline)
                            }
                            Text(day.exercises.prefix(3).map(\.name).joined(separator: " · "))
                                .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                            Text("\(day.exercises.count) exercises").font(.footnote.weight(.semibold))
                        }
                        .performanceCard()
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Starts this workout")
                }
                Label("Sunday · Rest", systemImage: "moon.zzz.fill")
                    .foregroundStyle(Performance.Ink.secondary).performanceCard()
            }
            .padding(.vertical, Performance.Space.md)
        }
        .performanceScreen()
        .navigationTitle("Start Workout")
        .navigationBarTitleDisplayMode(.inline)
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
                                .fixedSize(horizontal: false, vertical: true)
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
        .performanceList()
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

private struct TodayGreeting: View {
    let now: Date

    private var greeting: Text {
        let name = UserSettings.shared.profile?.displayName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        switch Calendar.current.component(.hour, from: now) {
        case 5..<12: return name.isEmpty ? Text("Good morning") : Text("Good morning, \(name)")
        case 12..<18: return name.isEmpty ? Text("Good afternoon") : Text("Good afternoon, \(name)")
        default: return name.isEmpty ? Text("Good evening") : Text("Good evening, \(name)")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Performance.Space.xxs) {
            Text(now, format: .dateTime.weekday(.wide).month(.wide).day())
                .font(.subheadline.weight(.medium)).foregroundStyle(Performance.Ink.secondary)
            greeting.font(Performance.TypeStyle.title).accessibilityAddTraits(.isHeader)
        }
    }
}

private struct TodayRecovery: View {
    let rows: [MuscleTraining]
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: Performance.Space.sm) {
            Label("Muscle recovery", systemImage: "figure.strengthtraining.traditional")
                .font(Performance.TypeStyle.section).accessibilityAddTraits(.isHeader)
            if !rows.isEmpty {
                Text("Strength training over the last 7 days")
                    .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
            }
            MuscleRecoveryPanel(rows: rows, now: now, dashboard: true)
        }
        .performanceCard()
    }
}

#if DEBUG
// Disposable preview records never touch the user's store or publish workout updates.
private struct DashboardPreview: View {
    enum Scenario { case empty, active, history, recovery, planned, resumeBar }
    let scenario: Scenario
    @State private var awards = AwardCenter()

    var body: some View {
        Group {
            if scenario == .recovery {
                ScrollView {
                    TodayRecovery(rows: [MuscleTraining(id: "Chest", latest: .now, sets: 1, exercises: ["Bench press": 1])], now: .now)
                        .padding()
                }
                .background(Performance.Ink.background)
            } else {
                Group {
                    if scenario == .resumeBar {
                        TabView {
                            NavigationStack { AwardGallery().navigationTitle("Trophy Room") }
                                .modifier(WorkoutBar())
                                .tabItem { Label("Today", systemImage: "house.fill") }
                        }
                    } else {
                        RootView()
                    }
                }
                    .environment(awards)
                    .modelContainer(for: [WorkoutSession.self, WorkoutTemplate.self, Exercise.self, WorkoutPlan.self,
                                          AttendanceRecord.self, PersonalRecord.self, WorkoutStats.self, WorkoutGoal.self,
                                          Achievement.self, AwardArchive.self, LibrarySeed.self], inMemory: true) { result in
                        guard case .success(let container) = result else { return }
                        if scenario == .planned {
                            let plan = WorkoutPlan(title: "Strength", description: "", goal: .overallFitness,
                                                   expertise: .beginner, duration: .threeWeeks)
                            plan.isActive = true
                            let week = PlanWeek(weekNumber: 1, focus: "")
                            let day = PlanDay(weekday: 2, label: "Upper body")
                            day.exercises = [PlanExerciseEntry(exerciseName: "Bench press", sets: 3, reps: "8")]
                            week.days = [day]
                            plan.weeks = [week]
                            container.mainContext.insert(plan)
                            try? container.mainContext.save()
                        } else if scenario != .empty {
                            let session = WorkoutSession(isFinished: scenario == .history)
                            container.mainContext.insert(session)
                            let entry = SessionExercise()
                            entry.exercise = Exercise(name: "Bench press", primaryMuscle: "Chest")
                            let set = SetEntry(reps: 8)
                            set.isLogged = true
                            entry.sets = [set]
                            session.sessionExercises = [entry]
                            try? container.mainContext.save()
                        }
                        Task { await awards.refresh(container) }
                    }
            }
        }
    }
}

#Preview("Today · New") { DashboardPreview(scenario: .empty).preferredColorScheme(.light) }
#Preview("Today · Active") { DashboardPreview(scenario: .active).preferredColorScheme(.dark) }
#Preview("Today · Returning") { DashboardPreview(scenario: .history).preferredColorScheme(.light) }
#Preview("Today · Compact AX3") {
    DashboardPreview(scenario: .empty).frame(width: 320).dynamicTypeSize(.accessibility3).preferredColorScheme(.dark)
}
#Preview("Today · Recovery") { DashboardPreview(scenario: .recovery).preferredColorScheme(.dark) }
#Preview("Today · Plan") { DashboardPreview(scenario: .planned).preferredColorScheme(.light) }
#Preview("Today · Resume bar") { DashboardPreview(scenario: .resumeBar).preferredColorScheme(.dark) }
#Preview("Today · Recovery AX3") {
    DashboardPreview(scenario: .recovery).dynamicTypeSize(.accessibility3).preferredColorScheme(.light)
}
#endif
