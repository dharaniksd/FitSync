import SwiftUI
import SwiftData

struct RootView: View {
    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Home", systemImage: "house.fill") }
            WorkoutLibrary()
                .modifier(WorkoutBar())
                .tabItem { Label("Workouts", systemImage: "dumbbell.fill") }
            NavigationStack { ProgressHome() }
                .modifier(WorkoutBar())
                .tabItem { Label("Progress", systemImage: "chart.bar.fill") }
            NavigationStack { WorkoutAIAnalysisView() }
                .modifier(WorkoutBar())
                .tabItem { Label("Coach", systemImage: "bubble.left.fill") }
            NavigationStack { SettingsView() }
                .modifier(WorkoutBar())
                .tabItem { Label("Profile", systemImage: "person.fill") }
        }
        .tint(.indigo)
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
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(.bar)
                switch section {
                case .plans: WorkoutPlansView()
                case .templates: TemplatesView()
                case .exercises: ExercisesView()
                }
            }
            .navigationTitle("Workouts")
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
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.bar)
            switch selected {
            case .overview:
                ScrollView {
                    ProgressDestinations().padding()
                }
                .background(Color(.systemGroupedBackground))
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
        .padding()
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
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
                        HStack {
                            Image(systemName: session.isPaused ? "pause.circle.fill" : "play.circle.fill")
                                .foregroundStyle(.green)
                            VStack(alignment: .leading) {
                                Text("Resume Workout").font(.headline)
                                Text("\(session.sessionExercises.filter(\.isComplete).count) of \(session.sessionExercises.count) exercises")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            WorkoutClock(session: session)
                            Image(systemName: "chevron.up")
                        }
                        .padding()
                        .background(.regularMaterial)
                    }
                    .buttonStyle(.plain)
                }
            }
            .fullScreenCover(item: $presented) { session in
                NavigationStack {
                    ActiveSessionView(session: session, onClose: { presented = nil })
                }
            }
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
