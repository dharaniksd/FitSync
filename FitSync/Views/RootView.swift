import SwiftUI
import SwiftData

struct RootView: View {
    var body: some View {
        // Keep legacy controls on their existing tint while the tab bar adopts Performance.
        TabView {
            TodayView()
                .tint(.indigo)
                .tabItem { Label("Today", systemImage: "house.fill") }
            WorkoutLibrary()
                .tint(.indigo)
                .modifier(WorkoutBar())
                .tabItem { Label("Train", systemImage: "dumbbell.fill") }
            NavigationStack { ProgressHome() }
                .tint(Performance.Ink.accentText)
                .modifier(WorkoutBar())
                .tabItem { Label("Progress", systemImage: "chart.bar.fill") }
            NavigationStack { WorkoutAIAnalysisView() }
                .tint(.indigo)
                .modifier(WorkoutBar())
                .tabItem { Label("Coach", systemImage: "bubble.left.fill") }
            NavigationStack { SettingsView() }
                .tint(.indigo)
                .modifier(WorkoutBar())
                .tabItem { Label("You", systemImage: "person.fill") }
        }
        .tint(Performance.Ink.accentText)
    }
}

private struct WorkoutLibrary: View {
    private enum LibrarySection { case plans, templates, exercises }
    @State private var section = LibrarySection.plans

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Workouts", selection: $section) {
                    Text("Plans").tag(LibrarySection.plans)
                    Text("Templates").tag(LibrarySection.templates)
                    Text("Exercises").tag(LibrarySection.exercises)
                }
                .performanceSegments()
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Performance.Ink.background)
                switch section {
                case .plans: WorkoutPlansView()
                case .templates: TemplatesView()
                case .exercises: ExercisesView()
                }
            }
            .navigationTitle("Train")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct ProgressHome: View {
    private enum SectionChoice { case overview, history, calendar }
    @State private var selected = SectionChoice.overview

    var body: some View {
        VStack(spacing: 0) {
            Picker("Progress", selection: $selected) {
                Text("Overview").tag(SectionChoice.overview)
                Text("History").tag(SectionChoice.history)
                Text("Calendar").tag(SectionChoice.calendar)
            }
            .performanceSegments()
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(Performance.Ink.background)
            switch selected {
            case .overview:
                ScrollView {
                    VStack(spacing: Performance.Space.lg) { ProgressDestinations() }.padding(Performance.Space.lg)
                }
                .background(Performance.Ink.background)
                .navigationTitle("Progress")
            case .history:
                HistoryView()
            case .calendar:
                GymTrackerView()
            }
        }
        .navigationTitle("Progress")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ProgressDestinations: View {
    @Query(filter: #Predicate<WorkoutSession> { $0.isFinished }, sort: \WorkoutSession.date, order: .reverse)
    private var sessions: [WorkoutSession]
    @AppStorage("dashboardTrainingDays") private var goal = 4

    var body: some View {
        ProgressDashboard(sessions: sessions)
        WeeklySummary(dates: trainingWeek(containing: .now), sessions: sessions, goal: goal)
            .padding(.bottom)
        VStack(alignment: .leading, spacing: 14) {
            NavigationLink {
                ProgressChartsView()
            } label: {
                HStack {
                    Label("Charts & Records", systemImage: "chart.line.uptrend.xyaxis")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .frame(minHeight: 44)
            }
            Divider()
            NavigationLink {
                AdvancedAnalyticsView()
            } label: {
                HStack {
                    Label("Advanced Analytics", systemImage: "chart.bar")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .frame(minHeight: 44)
            }
            Divider()
            NavigationLink {
                GoalsAndAchievementsView()
            } label: {
                HStack {
                    Label("Goals & Achievements", systemImage: "target")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .frame(minHeight: 44)
            }
        }
        .performanceCard()
        RecentActivity(sessions: Array(sessions.prefix(3)))
            .navigationDestination(for: WorkoutSession.self) { session in
                SessionDetailView(session: session)
            }
    }
}

struct WorkoutEditorVisible: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

struct WorkoutBar: ViewModifier {
    @Query(filter: #Predicate<WorkoutSession> { !$0.isFinished }, sort: \WorkoutSession.date, order: .reverse)
    private var sessions: [WorkoutSession]
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var editing = false
    @State private var presented: WorkoutSession?
    var hidden = false

    func body(content: Content) -> some View {
        content
            .onPreferenceChange(WorkoutEditorVisible.self) { editing = $0 }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !hidden, !editing, let session = sessions.first {
                    Button {
                        presented = session
                    } label: {
                        let layout = typeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Performance.Space.xxs))
                            : AnyLayout(HStackLayout(spacing: Performance.Space.sm))
                        layout {
                            VStack(alignment: .leading, spacing: Performance.Space.xxs) {
                                Label("Resume Workout", systemImage: session.isPaused ? "pause.circle.fill" : "play.circle.fill")
                                    .font(.headline).foregroundStyle(Performance.Ink.accentText)
                                let total = session.sessionExercises.count
                                if total > 0 {
                                    let count = session.sessionExercises.filter(\.isComplete).count
                                    WorkoutExerciseCount(completed: count, total: total)
                                        .font(.caption).foregroundStyle(Performance.Ink.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            WorkoutClock(session: session).foregroundStyle(Performance.Ink.text)
                        }
                        .padding(Performance.Space.sm)
                        .performanceFloatingSurface()
                        .padding(.horizontal, Performance.Space.md)
                        .padding(.vertical, Performance.Space.xxs)
                        .accessibilityElement(children: .combine)
                    }
                    .buttonStyle(.plain)
                }
            }
            .fullScreenCover(item: $presented) { session in
                NavigationStack {
                    ActiveSessionView(session: session, onClose: { presented = nil })
                }
                .tint(.indigo)
            }
    }
}

struct WorkoutExerciseCount: View {
    let completed: Int
    let total: Int

    var body: some View {
        Text(total == 1 ? LocalizedStringKey("\(completed) of 1 exercise") : "\(completed) of \(total) exercises")
    }
}

struct WorkoutClock: View {
    let session: WorkoutSession

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            Text(Duration.seconds(session.elapsed(at: timeline.date)), format: .time(pattern: .minuteSecond))
                .monospacedDigit()
        }
    }
}

#if DEBUG
#Preview("Training · Light") {
    WorkoutLibrary()
        .modelContainer(for: [WorkoutSession.self, WorkoutPlan.self, WorkoutTemplate.self, LibrarySeed.self], inMemory: true)
        .preferredColorScheme(.light)
}

#Preview("Training · Long titles") {
    ScrollView {
        PlanRowView(plan: WorkoutPlan(title: "Full-body strength and conditioning for beginners",
                                      description: "", goal: .strength, expertise: .beginner, duration: .sixWeeks))
            .performanceCard()
            .padding()
    }
    .frame(width: 320)
    .background(Performance.Ink.background)
    .dynamicTypeSize(.accessibility3)
    .preferredColorScheme(.dark)
}

#Preview("Training · Add exercise") {
    AddEditExerciseView(exercise: nil)
        .modelContainer(for: Exercise.self, inMemory: true)
        .preferredColorScheme(.dark)
}

#Preview("Training · Exercise library") {
    NavigationStack { ExercisesView() }
        .modelContainer(for: Exercise.self, inMemory: true) { result in
            if case .success(let container) = result {
                container.mainContext.insert(Exercise(name: "Bench Press", primaryMuscle: "Chest", equipment: "Barbell"))
                container.mainContext.insert(Exercise(name: "Incline Dumbbell Press", primaryMuscle: "Chest", equipment: "Dumbbell"))
                try? container.mainContext.save()
            }
        }
        .preferredColorScheme(.light)
}
#endif
