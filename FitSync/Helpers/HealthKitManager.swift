import Foundation
import HealthKit
import SwiftData
import SwiftUI

class HealthKitManager: NSObject, ObservableObject {
    @MainActor @Published private(set) var mirror: HKWorkoutSession?
    @MainActor @Published private(set) var mirrorPaused = false
    @MainActor @Published private(set) var metrics: WatchMetrics?

    @MainActor
    func receiveWatchWorkouts() {
        guard isAvailable else { return }
        healthStore.workoutSessionMirroringStartHandler = { session in
            Task { @MainActor in
                self.metrics = nil
                self.mirror = session
                self.mirrorPaused = session.state == .paused
                session.delegate = self
            }
        }
    }

    @MainActor @Published private(set) var isAuthorized = false
    @MainActor @Published var syncError: String?
    @MainActor @Published var weightData: [WeightDataPoint] = []

    private let healthStore = HKHealthStore()
    nonisolated(unsafe) static let shared = HealthKitManager()

    nonisolated override init() {
        super.init()
    }

    @MainActor @Published private(set) var isRequestingAccess = false

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    @MainActor
    func refreshAuthorization() {
        let allowed = HealthOptions.canWrite(available: isAvailable, authorized: healthStore.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized)
        // @Published invalidates every observing view even when the value is unchanged.
        if isAuthorized != allowed { isAuthorized = allowed }
    }

    @MainActor
    func connect() async {
        guard isAvailable, !isRequestingAccess else { return }
        if syncError != nil { syncError = nil }
        isRequestingAccess = true
        defer { isRequestingAccess = false }

        let workout = HKObjectType.workoutType()
        let energy = HKQuantityType(.activeEnergyBurned)
        do {
            try await healthStore.requestAuthorization(
                toShare: HealthOptions.export ? (HealthOptions.energy ? [workout, energy] : [workout]) : [],
                read: HealthOptions.readTypes
            )
            UserDefaults.standard.set(true, forKey: "healthRequested")
            // A completed request can still mean the user declined workout sharing.
            refreshAuthorization()
            NotificationCenter.default.post(name: .awardHealthChanged, object: nil)
            if HealthOptions.export && !isAuthorized {
                syncError = String(localized: "To sync workouts, allow FitSync to write workouts in Apple Health. You can keep logging without it.")
            }
        } catch {
            syncError = error.localizedDescription
        }
    }

    @MainActor @Published private(set) var savingSession: UUID?
    @MainActor @Published private(set) var savedSession: UUID?

    @MainActor
    func saveWorkout(_ session: WorkoutSession) {
        refreshAuthorization()
        guard session.modelContext != nil, !session.isDeleted,
              HealthOptions.export, session.isFinished, session.duration > 0,
              session.healthWorkoutID == nil, !session.sessionExercises.isEmpty,
              !inFlight.contains(session.id), isAuthorized else { return }
        guard mirror == nil else {
            syncError = String(localized: "Watch workout active. Phone export skipped to prevent overlap. Link the Watch workout after it finishes.")
            return
        }
        let id = session.id
        session.healthPending = true
        do { try session.modelContext?.save() } catch {
            syncError = String(localized: "Could not queue the Health export.")
            return
        }
        let start = session.date
        guard let end = session.completedAt,
              let segments = WorkoutIntervals.validated(WorkoutIntervals.read(id), start: start, end: end, active: session.duration) else {
            syncError = String(localized: "Workout saved locally. Missing timing evidence prevents Health export.")
            return
        }
        let calories = session.measuredKcal
        let config = HealthOptions.category(session).configuration
        let builder = HKWorkoutBuilder(healthStore: healthStore, configuration: config, device: .local())
        inFlight.insert(id)
        savingSession = id
        syncError = nil
        Task {
            defer { inFlight.remove(id); savingSession = inFlight.first }
            do {
                let receipt = try WorkoutIntervals.ExportState.load(id)
                if case let .saved(uuid, source) = receipt {
                    try self.acknowledge(session, uuid: uuid, source: source)
                    return
                }
                // Only inspect Health workouts when the user enabled the read path.
                if HealthOptions.enabled("healthImport", default: false) {
                    let limit = session.completedAt ?? end
                    let predicate = HKQuery.predicateForSamples(withStart: start, end: limit)
                    let query = HKSampleQueryDescriptor(predicates: [.workout(predicate)], sortDescriptors: [])
                    let visible = try await query.result(for: healthStore)
                    if let prior = visible.first(where: {
                        $0.sourceRevision.source.bundleIdentifier == Bundle.main.bundleIdentifier &&
                        $0.metadata?[HKMetadataKeyExternalUUID] as? String == id.uuidString
                    }) {
                        try self.acknowledge(session, uuid: prior.uuid, source: prior.sourceRevision.source.bundleIdentifier)
                        return
                    }
                    if receipt == nil && visible.contains(where: { $0.startDate < limit && $0.endDate > start }) {
                        session.healthPending = false
                        try session.modelContext?.save()
                        syncError = String(localized: "Overlapping workout found. Review and link it in Health settings. No new Health workout was written.")
                        return
                    }
                }
                guard receipt == nil else {
                    syncError = String(localized: "Health save unconfirmed. Enable workout review and retry to reconcile the existing activity.")
                    return
                }
                guard HealthOptions.export, session.healthWorkoutID == nil, session.modelContext != nil else { return }
                try await builder.beginCollection(at: start)
                var events: [HKWorkoutEvent] = []
                var cursor = start
                for segment in segments {
                    if segment.start > cursor {
                        events.append(HKWorkoutEvent(type: .pause, dateInterval: DateInterval(start: cursor, duration: 0), metadata: nil))
                        events.append(HKWorkoutEvent(type: .resume, dateInterval: DateInterval(start: segment.start, duration: 0), metadata: nil))
                    }
                    cursor = segment.end
                }
                if cursor < end {
                    events.append(HKWorkoutEvent(type: .pause, dateInterval: DateInterval(start: cursor, duration: 0), metadata: nil))
                }
                if !events.isEmpty { try await builder.addWorkoutEvents(events) }
                var metadata: [String: Any] = [HKMetadataKeyExternalUUID: id.uuidString,
                    HKMetadataKeySyncIdentifier: id.uuidString, HKMetadataKeySyncVersion: 1]
                if config.locationType != .unknown { metadata[HKMetadataKeyIndoorWorkout] = config.locationType == .indoor }
                try await builder.addMetadata(metadata)
                let energy = HKQuantityType(.activeEnergyBurned)
                if HealthOptions.energy, let calories, calories.isFinite, calories > 0,
                   healthStore.authorizationStatus(for: energy) == .sharingAuthorized {
                    let sample = HKQuantitySample(type: energy, quantity: HKQuantity(unit: .kilocalorie(), doubleValue: calories),
                        start: start, end: end, metadata: [HKMetadataKeySyncIdentifier: id.uuidString + ".energy", HKMetadataKeySyncVersion: 1])
                    try await builder.addSamples([sample])
                }
                try await builder.endCollection(at: end)
                guard mirror == nil, HealthOptions.export, session.healthWorkoutID == nil,
                      session.modelContext != nil, !session.isDeleted else {
                    builder.discardWorkout()
                    return
                }
                // A crash during finish leaves an uncertain export. Never issue a second blind write.
                try WorkoutIntervals.ExportState.saving.persist(id)
                let saved: HKWorkout
                do {
                    guard let result = try await builder.finishWorkout() else { throw CocoaError(.fileWriteUnknown) }
                    saved = result
                } catch {
                    try? FileManager.default.removeItem(at: WorkoutIntervals.receipt(id))
                    throw error
                }
                let source = saved.sourceRevision.source.bundleIdentifier
                try WorkoutIntervals.ExportState.saved(saved.uuid, source).persist(id)
                try self.acknowledge(session, uuid: saved.uuid, source: source)
            } catch {
                syncError = String(localized: "Workout saved locally. Check Health permissions and retry in Settings.")
            }
        }
    }

    @MainActor private func acknowledge(_ session: WorkoutSession, uuid: UUID, source: String) throws {
        guard let context = session.modelContext, !session.isDeleted else { throw CocoaError(.fileWriteUnknown) }
        let oldSource = session.healthSource
        session.healthWorkoutID = uuid
        session.healthSource = source
        session.healthPending = false
        do { try context.save() } catch {
            session.healthWorkoutID = nil
            session.healthSource = oldSource
            session.healthPending = true
            throw error
        }
        WorkoutIntervals.clear(session.id)
        UserDefaults.standard.set(Date.now, forKey: "healthLastSync")
        savedSession = session.id
    }

    @MainActor private var inFlight = Set<UUID>()

    @MainActor
    func isExporting(_ id: UUID) -> Bool { inFlight.contains(id) }

    @MainActor
    func recentWorkouts() async throws -> [HKWorkout] {
        guard isAvailable else { return [] }
        let start = Calendar.current.date(byAdding: .day, value: -90, to: .now) ?? .now
        let predicate = HKQuery.predicateForSamples(withStart: start, end: .now, options: .strictEndDate)
        let query = HKSampleQueryDescriptor(predicates: [.workout(predicate)],
            sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)], limit: 200)
        return try await query.result(for: healthStore)
    }

    @MainActor
    func fetchWeightData(allHistory: Bool = false, completion: @escaping ([WeightDataPoint]) -> Void) {
        guard isAvailable, isAuthorized || UserDefaults.standard.bool(forKey: "healthRequested") else { completion([]); return }

        let weightType = HKQuantityType(.bodyMass)
        let calendar = Calendar.current
        let startDate = calendar.date(byAdding: .month, value: -3, to: Date())

        let predicate = HKQuery.predicateForSamples(withStart: allHistory ? nil : startDate, end: Date())
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)

        let query = HKSampleQuery(
            sampleType: weightType,
            predicate: predicate,
            limit: HKObjectQueryNoLimit,
            sortDescriptors: [sortDescriptor]
        ) { _, samples, _ in
            let dataPoints = (samples as? [HKQuantitySample])?.map { sample in
                WeightDataPoint(
                    date: sample.startDate,
                    weight: sample.quantity.doubleValue(for: HKUnit.gramUnit(with: .kilo))
                )
            } ?? []

            DispatchQueue.main.async {
                completion(dataPoints)
            }
        }

        healthStore.execute(query)
    }
}

struct WeightDataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let weight: Double
}

@MainActor
enum HealthOptions {
    static func canWrite(available: Bool, authorized: @autoclosure () -> Bool) -> Bool {
        available && authorized()
    }

    static func enabled(_ key: String, default value: Bool = true) -> Bool {
        UserDefaults.standard.object(forKey: key) as? Bool ?? value
    }
    static var export: Bool { enabled("healthExport") }
    static var energy: Bool { enabled("healthEnergy") }
    static var readTypes: Set<HKObjectType> {
        var types: Set<HKObjectType> = [HKQuantityType(.bodyMass)]
        if enabled("healthImport", default: false) {
            types.insert(HKObjectType.workoutType())
            if energy { types.insert(HKQuantityType(.activeEnergyBurned)) }
            if enabled("healthHeart", default: false) { types.insert(HKQuantityType(.heartRate)) }
            if enabled("healthDistance", default: false) {
                types.insert(HKQuantityType(.distanceWalkingRunning))
                types.insert(HKQuantityType(.distanceCycling))
                types.insert(HKQuantityType(.distanceSwimming))
            }
        }
        return types
    }

    static func category(_ session: WorkoutSession) -> WorkoutCategory {
        if let value = session.healthCategory.flatMap(WorkoutCategory.init(rawValue:)) { return value }
        return category(for: session.sortedExercises.filter { $0.sets.contains(where: \.isLogged) }.compactMap(\.exercise))
    }

    static func category(for exercises: [Exercise]) -> WorkoutCategory {
        let fallback = WorkoutCategory(rawValue: UserDefaults.standard.string(forKey: "healthFallback") ?? "") ?? .other
        guard enabled("healthMap") else { return fallback }
        var activities = Set<WorkoutCategory>()
        for exercise in exercises {
            let family = BundledLibrary.movements[exercise.id]?.family
            let category: WorkoutCategory
            switch family {
            case "stretch", "mobility", "breathing": category = .mobility
            case "stability", "plank", "balance", "carry", "jump", "agility", "throw": category = .functional
            case "conditioning": category = .cardio
            default: category = WorkoutCategory.classify(exercise.name, strength: !exercise.isCardio, fallback: fallback)
            }
            activities.insert(category)
            if activities.count > 1 { return .circuit }
        }
        return activities.first ?? fallback
    }

    static func overlaps(_ session: WorkoutSession, start: Date, end: Date) -> Bool {
        let finish = session.completedAt ?? session.date.addingTimeInterval(session.duration)
        return session.date < end && finish > start
    }

    static func score(_ session: WorkoutSession, _ workout: HKWorkout) -> Int {
        let end = session.completedAt ?? session.date.addingTimeInterval(session.duration)
        var score = category(session).activity == workout.workoutActivityType ? 2 : 0
        if abs(session.date.timeIntervalSince(workout.startDate)) <= 300 { score += 2 }
        if abs(end.timeIntervalSince(workout.endDate)) <= 300 { score += 2 }
        if abs(session.duration - workout.duration) <= 300 { score += 1 }
        if session.healthSource == workout.sourceRevision.source.bundleIdentifier { score += 1 }
        return score
    }

    static func name(_ workout: HKWorkout) -> String {
        let indoor = workout.metadata?[HKMetadataKeyIndoorWorkout] as? Bool
        let matches = WorkoutCategory.allCases.filter { $0.activity == workout.workoutActivityType }
        if matches.count > 1, indoor == nil {
            switch workout.workoutActivityType {
            case .running: return "Running"
            case .walking: return "Walking"
            case .cycling: return "Cycling"
            default: return "Rowing"
            }
        }
        return matches.first(where: { ($0.configuration.locationType == .indoor) == (indoor == true) })?.rawValue
            ?? matches.first?.rawValue ?? "Apple Health workout (\(workout.workoutActivityType.rawValue))"
    }

    // Isolate the HealthKit read boundary so review and duplicate checks can run without device permissions.
    struct Activity {
        let uuid: UUID
        let title: String
        let source: String
        let startDate: Date
        let endDate: Date
        let duration: TimeInterval
        var external: String?
        var standalone = false
        var energy: Double?
        var distance: Double?
        var heartRate: Double?
    }

    static func attach(_ workout: HKWorkout, to existing: WorkoutSession?, in context: ModelContext) throws {
        let input = Activity(uuid: workout.uuid, title: name(workout), source: workout.sourceRevision.source.bundleIdentifier,
            startDate: workout.startDate, endDate: workout.endDate, duration: workout.duration,
            external: workout.metadata?[HKMetadataKeyExternalUUID] as? String,
            standalone: workout.metadata?["FitSyncWatchStandalone"] as? Bool == true,
            energy: energy ? workout.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity()?.doubleValue(for: .kilocalorie()) : nil,
            distance: enabled("healthDistance", default: false) ? workout.totalDistance?.doubleValue(for: .meter()) : nil,
            heartRate: enabled("healthHeart", default: false) ? workout.statistics(for: HKQuantityType(.heartRate))?.averageQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute())) : nil)
        try attach(input, to: existing, in: context)
        UserDefaults.standard.set(Date.now, forKey: "healthLastSync")
    }

    static func attach(_ workout: Activity, to existing: WorkoutSession?, in context: ModelContext) throws {
        let sessions = try context.fetch(FetchDescriptor<WorkoutSession>())
        let externalID = workout.external.flatMap(UUID.init(uuidString:))
        guard workout.duration.isFinite, workout.duration > 0, workout.duration <= workout.endDate.timeIntervalSince(workout.startDate) + 1, workout.startDate < workout.endDate, workout.endDate <= Date.now,
              [workout.energy, workout.distance, workout.heartRate].compactMap({ $0 }).allSatisfy({ $0.isFinite && $0 >= 0 }),
              !sessions.contains(where: { $0.healthWorkoutID == workout.uuid || $0.id == workout.uuid || $0.id == externalID }),
              (workout.standalone || workout.source != Bundle.main.bundleIdentifier) else {
            throw ExchangeError("Already imported, exported or unavailable.")
        }
        let overlaps = sessions.filter { Self.overlaps($0, start: workout.startDate, end: workout.endDate) }
        if let existing {
            guard existing.isFinished, existing.healthWorkoutID == nil, existing.healthPending != true,
                  overlaps.contains(where: { $0.id == existing.id }) else { throw ExchangeError("Review this match again.") }
        } else if !overlaps.isEmpty || sessions.contains(where: { !$0.isFinished && $0.date < workout.endDate }) {
            throw ExchangeError("Overlapping workout. Link an existing record or ignore this activity.")
        }
        try LibraryWrite.save(in: context) {
            let row = existing ?? WorkoutSession(id: workout.uuid, date: workout.startDate, duration: workout.duration,
                                                 isFinished: true, completedAt: workout.endDate)
            if existing == nil {
                row.savedWorkoutName = workout.title
                context.insert(row)
                context.insert(AttendanceRecord(date: row.date, isAttended: true, sessionId: row.id.uuidString, duration: row.duration))
            }
            row.healthWorkoutID = workout.uuid
            row.healthSource = workout.source
            row.healthPending = false
            row.measuredKcal = workout.energy
            row.measuredMeters = workout.distance
            row.averageBPM = workout.heartRate
        }
    }
}

struct HealthPreferences: View {
    @ObservedObject private var health = HealthKitManager.shared
    @AppStorage("healthExport") private var export = true
    @AppStorage("healthImport") private var importing = false
    @AppStorage("healthEnergy") private var energy = true
    @AppStorage("healthHeart") private var heart = false
    @AppStorage("healthDistance") private var distance = false
    @AppStorage("healthMap") private var mapping = true
    @AppStorage("healthFallback") private var fallback = WorkoutCategory.other.rawValue
    @Environment(\.modelContext) private var context
    @State private var pending: [WorkoutSession] = []
    @State private var reviewing = false
    @State private var fetchFailed = false

    private func refreshPending() {
        do {
            pending = try context.fetch(FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.healthPending == true }))
            fetchFailed = false
        } catch {
            fetchFailed = true
        }
        lastSync = UserDefaults.standard.object(forKey: "healthLastSync") as? Date
    }

    @State private var lastSync = UserDefaults.standard.object(forKey: "healthLastSync") as? Date

    var body: some View {
        HealthScroll {
            HealthCard("Permissions") {
                Toggle("Export finished workouts", isOn: $export)
                Toggle("Review Apple Health workouts", isOn: $importing)
                Toggle("Active energy", isOn: $energy)
                if importing {
                    Toggle("Average heart rate", isOn: $heart)
                    Toggle("Workout distance", isOn: $distance)
                }
                Button("Review Health permissions") { Task { await health.connect() } }
                    .disabled(health.isRequestingAccess)
                Text("Allow access in Health → Profile → Apps and Services → FitSync. Empty results do not indicate permission status. Only available measured active energy is exported.")
                if importing {
                    Button("Import or Link Workouts") { reviewing = true }
                        .disabled(health.isRequestingAccess)
                }
            }
            HealthCard("Workout category") {
                Toggle("Automatic mapping", isOn: $mapping)
                Picker(mapping ? "Unmatched activity" : "Default activity", selection: $fallback) {
                    ForEach(WorkoutCategory.allCases, id: \.rawValue) { Text($0.rawValue).tag($0.rawValue) }
                }
            }
            HealthCard("Synchronization") {
                if fetchFailed { Button("Retry loading pending workouts", action: refreshPending) }
                Label("Duplicate checks enabled", systemImage: "checkmark.shield")
                if let lastSync { Text("Last sync \(lastSync.formatted())") }
                Button("Retry pending exports (\(pending.count))") {
                    for row in pending { health.saveWorkout(row) }
                }.disabled(!export || pending.isEmpty || health.savingSession != nil)
                if let error = health.syncError { Text(error) }
                Text("Enable workout review to check visible workouts before export. If another app is recording, turn off export before finishing and link the activity later.")
            }
        }
        .navigationDestination(isPresented: $reviewing) { HealthReview() }
        .onAppear(perform: refreshPending)
        .onChange(of: health.savingSession) { _, active in
            if active == nil { refreshPending() }
        }
        .navigationTitle("Apple Health")
    }
}

private struct HealthReview: View {
    @Environment(\.modelContext) private var context
    private struct ReviewRow: Identifiable {
        let workout: HKWorkout
        let title: String
        let overlaps: Bool
        let candidates: [WorkoutSession]
        var id: UUID { workout.uuid }
    }

    @State private var rows: [ReviewRow] = []
    @State private var workouts: [HKWorkout] = []
    @State private var loading = true
    @State private var message = ""
    @AppStorage("ignoredHealthIDs") private var ignored = ""
    @State private var selection: HKWorkout?
    @State private var target: WorkoutSession?
    @State private var confirming = false

    var body: some View {
        HealthScroll {
            if loading { ProgressView("Reading recent workouts…") }
            if !message.isEmpty { Text(message) }
            if !loading && rows.isEmpty { Text("No new visible workouts in the last 90 days. Check read access in Health.") }
            ForEach(rows) { row in
                let workout = row.workout
                HealthCard(row.title) {
                    Text(workout.sourceRevision.source.name)
                    Text(workout.startDate.formatted())
                    Text(Duration.seconds(workout.duration), format: .units(allowed: [.hours, .minutes, .seconds]))
                    if !row.overlaps {
                        Button("Import as separate activity") { choose(workout, nil) }
                    } else {
                        Text("Overlapping workouts. Review the closest matches first.")
                        ForEach(row.candidates) { row in
                            Button("Link \(row.savedWorkoutName ?? HealthOptions.category(row).rawValue) · \(row.date.formatted())") { choose(workout, row) }
                        }
                    }
                    Button("Ignore") { ignored += workout.uuid.uuidString + ","; rows.removeAll { $0.id == workout.uuid } }
                }
            }
            if !ignored.isEmpty { Button("Show ignored workouts") { ignored = ""; reloadRows() } }
        }
        .confirmationDialog("Confirm this activity? Existing sets will be preserved.", isPresented: $confirming, titleVisibility: .visible) {
            Button("Confirm") {
                guard let selection else { return }
                do {
                    try HealthOptions.attach(selection, to: target, in: context)
                    reloadRows()
                    message = String(localized: "Workout saved")
                } catch { message = error.localizedDescription }
            }
        }
        .task {
            defer { loading = false }
            do {
                workouts = try await HealthKitManager.shared.recentWorkouts()
                reloadRows()
            }
            catch { message = String(localized: "Could not read workouts. Check Health access and try again.") }
        }
        .navigationTitle("Review Workouts")
    }

    // Keep HealthKit reads, SwiftData fetches and match scoring out of SwiftUI layout.
    private func reloadRows() {
        do {
            let sessions = try context.fetch(FetchDescriptor<WorkoutSession>())
            let known = Set(sessions.map(\.id) + sessions.compactMap(\.healthWorkoutID))
            let hidden = Set(ignored.split(separator: ",").map(String.init))
            rows = workouts.compactMap { workout in
                let external = (workout.metadata?[HKMetadataKeyExternalUUID] as? String).flatMap(UUID.init(uuidString:))
                guard !known.contains(workout.uuid), !hidden.contains(workout.uuid.uuidString),
                      external.map(known.contains) != true,
                      workout.metadata?["FitSyncWatchStandalone"] as? Bool == true ||
                        workout.sourceRevision.source.bundleIdentifier != Bundle.main.bundleIdentifier else { return nil }
                let matches = sessions.filter { HealthOptions.overlaps($0, start: workout.startDate, end: workout.endDate) }
                let candidates = matches.filter { $0.isFinished && $0.healthWorkoutID == nil && $0.healthPending != true }
                    .sorted { HealthOptions.score($0, workout) > HealthOptions.score($1, workout) }
                return ReviewRow(workout: workout, title: HealthOptions.name(workout),
                                 overlaps: !matches.isEmpty, candidates: candidates)
            }
        } catch {
            rows = []
            message = String(localized: "Could not load saved workouts. Reopen this screen to retry.")
        }
    }

    private func choose(_ workout: HKWorkout, _ row: WorkoutSession?) {
        selection = workout
        target = row
        confirming = true
    }
}

private struct HealthScroll<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Performance.Space.lg) {
                content
            }
            .frame(maxWidth: 680)
            .padding()
        }
        .background(Performance.Ink.background.ignoresSafeArea())
    }
}

private struct HealthCard<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Performance.Space.md) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .performanceCard()
    }
}

extension HealthKitManager: HKWorkoutSessionDelegate {
    nonisolated func workoutSession(_ session: HKWorkoutSession, didChangeTo state: HKWorkoutSessionState,
                                    from old: HKWorkoutSessionState, date: Date) {
        Task { @MainActor in
            guard self.mirror === session else { return }
            self.mirrorPaused = state == .paused
            if state == .ended { self.mirror = nil; self.metrics = nil }
        }
    }

    nonisolated func workoutSession(_ session: HKWorkoutSession, didReceiveDataFromRemoteWorkoutSession data: [Data]) {
        guard let latest = data.compactMap({ try? JSONDecoder().decode(WatchMetrics.self, from: $0) })
            .max(by: { $0.date < $1.date }) else { return }
        Task { @MainActor in
            guard self.mirror === session, latest.date > (self.metrics?.date ?? .distantPast) else { return }
            self.metrics = latest
        }
    }

    nonisolated func workoutSession(_ session: HKWorkoutSession, didFailWithError error: Error) {
        Task { @MainActor in
            guard self.mirror === session else { return }
            self.metrics = nil
            self.mirror = nil
            self.syncError = String(localized: "Watch session interrupted. Check the workout on your Watch.")
        }
    }
}
