import SwiftUI
import SwiftData
import Foundation

#if DEBUG
private extension FitSyncApp {
    struct ChartFixtureSeed: View {
        @Environment(\.modelContext) private var context
        var body: some View {
            Color.clear.task {
                for row in FitSyncApp.syntheticHistory { context.insert(row) }
                try? context.save()
            }
        }
    }

    static var syntheticHistory: [WorkoutSession] {
        let session = WorkoutSession(date: Date.now.addingTimeInterval(-300), duration: 180, isFinished: true)
        let item = SessionExercise()
        item.exercise = Exercise(name: "Synthetic exercise with a long equipment and variation description", primaryMuscle: "Chest")
        let entry = SetEntry(reps: 8, weight: 25)
        entry.isLogged = true
        entry.sessionExercise = item
        item.sets = [entry]
        let bike = SessionExercise(order: 1)
        bike.exercise = Exercise(name: "Bicycle", isUserCreated: true, exerciseType: .cardio)
        let ride = SetEntry(durationSeconds: 120)
        ride.isLogged = true
        ride.distanceMeters = 500
        ride.sessionExercise = bike
        bike.sets = [ride]
        session.sessionExercises = [item, bike]
        let previous = WorkoutSession(date: session.date.addingTimeInterval(-86400), duration: 140, isFinished: true)
        let earlier = SessionExercise()
        earlier.exercise = item.exercise
        let first = SetEntry(reps: 7, weight: 20)
        first.isLogged = true
        first.sessionExercise = earlier
        earlier.sets = [first]
        previous.sessionExercises = [earlier]
        return [session, previous]
    }
}
#endif

@main
struct FitSyncApp: App {
    @State private var store = WorkoutStore()
    @State private var settings = UserSettings.shared

    @State private var awards = AwardCenter()

    init() {
        HealthKitManager.shared.receiveWatchWorkouts()
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-progressUITests") {
                NavigationStack {
                    if ProcessInfo.processInfo.arguments.contains("-calendarFixture") {
                        GymTrackerView().background(ChartFixtureSeed())
                    } else if ProcessInfo.processInfo.arguments.contains("-chartFixture") {
                        ProgressChartsView().background(ChartFixtureSeed())
                    } else {
                        ScrollView {
                            ProgressDashboard(sessions: ProcessInfo.processInfo.arguments.contains("-emptyHistory") ? [] : Self.syntheticHistory)
                                .padding()
                        }.navigationTitle("Progress")
                    }
                }
                .environment(awards)
                .modelContainer(for: [WorkoutSession.self, AttendanceRecord.self, WorkoutPlan.self], inMemory: true)
            } else if ProcessInfo.processInfo.arguments.contains("-libraryUITests") {
                NavigationStack { LibraryFixture() }
                    .modelContainer(for: [Exercise.self, WorkoutSession.self, WorkoutTemplate.self], inMemory: true)
            } else if ProcessInfo.processInfo.arguments.contains("-historyDraftUITests") {
                HistoryDraftFixture()
                    .modelContainer(for: [WorkoutSession.self, WorkoutPlan.self, AttendanceRecord.self, WorkoutStats.self], inMemory: true)
            } else if ProcessInfo.processInfo.arguments.contains("-setCardUITests") {
                WorkoutInputPreview(completed: 0)
                    .modelContainer(for: WorkoutSession.self, inMemory: true)
            } else if ProcessInfo.processInfo.arguments.contains("-trophyUITests") {
                TrophyPreview(useTestStore: true,
                              detail: ProcessInfo.processInfo.arguments.contains("-trophyDetail"),
                              locked: ProcessInfo.processInfo.arguments.contains("-trophyLocked"))
                    .modelContainer(for: [WorkoutSession.self, WorkoutGoal.self, WorkoutPlan.self, AwardArchive.self], inMemory: true)
            } else if ProcessInfo.processInfo.arguments.contains("-exchangeUITests") {
                NavigationStack {
                    if ProcessInfo.processInfo.arguments.contains("-healthReviewUITest") {
                        HealthPreferences()
                    } else {
                        ExchangeHome()
                    }
                }
                    .modelContainer(for: [WorkoutPlan.self, Exercise.self, WorkoutTemplate.self, WorkoutSession.self, PersonalRecord.self], inMemory: true)
            } else {
                appContent
            }
            #else
            appContent
            #endif
        }
    }

    private var appContent: some View {
        Group {
            if let container = store.container {
                Group {
                    if let setup = store.setup {
                        NavigationStack {
                            FitnessProfileEditor(profile: setup.profile ?? FitnessProfile(), setup: setup) {
                                store.setup = nil
                            }
                        }
                    } else {
                        RootView()
                    }
                }
                    .background { TrainingSummaryPublisher() }
                    .modifier(AwardHost(center: awards))
                    .environment(awards)
                    .modelContainer(container)
                    .task {
                        await NotificationManager.shared.checkAuthorizationStatus()
                        guard NotificationManager.shared.isAuthorized else { return }
                        NotificationManager.shared.reapplyReminderIfNeeded()
                        NotificationManager.shared.scheduleInactivityReminder(
                            afterDays: NotificationManager.shared.inactivityReminderDays
                        )
                    }
            } else if let message = store.failure {
                ContentUnavailableView {
                    Label("Workout history unavailable", systemImage: "externaldrive.badge.exclamationmark")
                } description: {
                    Text(message)
                } actions: {
                    Button("Try Again") { Task { await store.open() } }
                        .buttonStyle(.borderedProminent)
                }
            } else {
                VStack(spacing: 20) {
                    Image(systemName: "dumbbell.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.indigo)
                        .accessibilityHidden(true)
                    Text(verbatim: "FitSync")
                        .font(.largeTitle.bold())
                    ProgressView("Loading workouts…")
                        .controlSize(.large)
                        .tint(.indigo)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemBackground))
                .task { await store.open() }
            }
        }
        .preferredColorScheme(settings.appTheme.colorScheme)
    }
}

@MainActor
@Observable
private final class WorkoutStore {
    private(set) var container: ModelContainer?
    var setup: SetupProgress?
    private(set) var failure: String?
    private var opening = false

    func open() async {
        guard !opening, container == nil else { return }
        opening = true
        failure = nil
        defer { opening = false }

        let schema = Schema([
            Exercise.self,
            ExerciseMedia.self,
            WorkoutTemplate.self,
            LibrarySeed.self,
            TemplateItem.self,
            WorkoutSession.self,
            SessionExercise.self,
            SetEntry.self,
            AttendanceRecord.self,
            PersonalRecord.self,
            WorkoutStats.self,
            WorkoutGoal.self,
            Achievement.self,
            AwardArchive.self,
            WorkoutPlan.self,
            PlanWeek.self,
            PlanDay.self,
            PlanExerciseEntry.self
        ])

        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            cloudKitDatabase: .none
        )

        let backup = StoreBackup(store: modelConfiguration.url)
        do {
            try await Task.detached(priority: .userInitiated) {
                try backup.prepare()
            }.value
        } catch {
            failure = String(localized: "FitSync couldn’t prepare a safe copy of your data. Check available storage and unlock your device, then try again. Keep the app installed.")
            return
        }

        do {
            // Record first launch before opening the store. Seeding creates data even on a fresh install.
            let existing = FileManager.default.fileExists(atPath: modelConfiguration.url.path)
                || FileManager.default.fileExists(atPath: FitnessProfile.file.path)
                || (UserSettings.allKeys + ["dashboardTrainingDays", "profilePreferredWeekdays", NotificationManager.reminderEnabledKey])
                    .contains { UserDefaults.standard.object(forKey: $0) != nil }
            let progress = try SetupProgress.launch(existing: existing)
            // SwiftData performs compatible lightweight migrations at the existing URL.
            let opened = try await Task.detached(priority: .userInitiated) {
                try ModelContainer(for: schema, configurations: [modelConfiguration])
            }.value
            if progress != nil {
                let history = try opened.mainContext.fetchCount(FetchDescriptor<WorkoutSession>())
                if history > 0 {
                    try SetupProgress(status: .skipped).persist()
                } else {
                    setup = progress
                }
            }
            try SeedData.insertIfNeeded(into: opened.mainContext)
            try BundledLibrary.install(in: opened.mainContext, plansOnly: false)
            container = opened
            await Task.detached(priority: .utility) { backup.commit() }.value
        } catch {
            // Never reset or seed a replacement store after a failed migration.
            failure = String(localized: "FitSync couldn’t open your workout data. Unlock your device and try again. If this continues, keep the app installed so your local files remain available.")
        }
    }
}

// The app is the sole writer. Copy the closed SQLite store and its journal together
// before opening any ModelContext. Never rotate a snapshot after a failed open.
private nonisolated struct StoreBackup: Sendable {
    let store: URL
    private var files: FileManager { .default }
    private var root: URL {
        store.deletingLastPathComponent().appendingPathComponent("FitSyncBackups", isDirectory: true)
    }
    private var pending: URL { root.appendingPathComponent("Pending", isDirectory: true) }
    private var latest: URL { root.appendingPathComponent("Latest", isDirectory: true) }
    private var previous: URL { root.appendingPathComponent("Previous", isDirectory: true) }

    private func validateStore(_ url: URL) throws {
        // A truncated file must never become the next recovery snapshot.
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        guard let header = try handle.read(upToCount: 100), header.count == 100,
              header.starts(with: "SQLite format 3\0".utf8) else {
            throw CocoaError(.fileReadCorruptFile)
        }
    }

    func prepare(copy: (URL, URL) throws -> Void = { try FileManager.default.copyItem(at: $0, to: $1) }) throws {
        let exists = files.fileExists(atPath: store.path)
        let companions = ["-wal", "-shm", "-journal"].map { URL(fileURLWithPath: store.path + $0) }
        guard exists else {
            // An isolated journal or backup can indicate a missing database.
            if files.fileExists(atPath: root.path) || companions.contains(where: { files.fileExists(atPath: $0.path) }) {
                throw CocoaError(.fileReadNoSuchFile)
            }
            return
        }
        try validateStore(store)
        if files.fileExists(atPath: pending.path) {
            try validateStore(pending.appendingPathComponent(store.lastPathComponent))
            return
        }

        try files.createDirectory(at: root, withIntermediateDirectories: true)
        let staging = root.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try files.createDirectory(at: staging, withIntermediateDirectories: false)
        do {
            try copy(store, staging.appendingPathComponent(store.lastPathComponent))
            for file in companions where files.fileExists(atPath: file.path) {
                try copy(file, staging.appendingPathComponent(file.lastPathComponent))
            }
            try validateStore(staging.appendingPathComponent(store.lastPathComponent))
            try files.moveItem(at: staging, to: pending)
        } catch {
            try? files.removeItem(at: staging)
            throw error
        }
    }

    func commit() {
        guard files.fileExists(atPath: pending.path) else { return }
        do {
            if files.fileExists(atPath: latest.path) {
                if files.fileExists(atPath: previous.path) {
                    try files.removeItem(at: previous)
                }
                try files.moveItem(at: latest, to: previous)
            }
            try files.moveItem(at: pending, to: latest)
        } catch {
            // Pending remains available for recovery if rotation is interrupted.
            print("FitSync backup rotation failed: \((error as NSError).code)")
        }
    }
}
