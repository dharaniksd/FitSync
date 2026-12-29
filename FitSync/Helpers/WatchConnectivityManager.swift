import OSLog
import Foundation
import SwiftUI
import SwiftData
import WatchConnectivity
import WidgetKit
import ActivityKit
import HealthKit

// Publish only aggregate statistics. The app group never receives the workout database.
struct TrainingSummaryPublisher: View {
    @Query(filter: #Predicate<WorkoutSession> { $0.isFinished }) private var sessions: [WorkoutSession]
    @Query(filter: #Predicate<WorkoutSession> { !$0.isFinished }, sort: \WorkoutSession.date, order: .reverse)
    private var unfinished: [WorkoutSession]
    @Query(sort: \WorkoutTemplate.createdAt, order: .reverse) private var templates: [WorkoutTemplate]
    @Environment(\.modelContext) private var context
    @AppStorage("dashboardTrainingDays") private var goal = 4
    @AppStorage("watchFeedback") private var feedback = true
    @Environment(\.scenePhase) private var phase
    @State private var now = Date()

    private var summary: TrainingSnapshot {
        let calendar = Calendar.current
        let offset = (calendar.component(.weekday, from: now) - UserSettings.shared.weekStartDay + 7) % 7
        let start = calendar.date(byAdding: .day, value: -offset, to: calendar.startOfDay(for: now)) ?? now
        let end = calendar.date(byAdding: .day, value: 7, to: start) ?? now
        let week = sessions.filter { $0.date >= start && $0.date < end && $0.date <= Date() }
        let days = Set(week.map { calendar.startOfDay(for: $0.date) })
        return TrainingSnapshot(weekStart: start, weekEnd: end, days: days.count, goal: goal,
                                minutes: Int(week.reduce(0) { $0 + $1.duration } / 60),
                                workouts: week.count, active: nil)
    }

    var body: some View {
        Color.clear
            .onChange(of: summary, initial: true) { _, value in
                WatchConnectivityManager.shared.publish(value)
            }
            .onChange(of: WatchWorkoutBridge.snapshot(session: unfinished.first, templates: templates,
                latest: sessions.max { ($0.completedAt ?? $0.date) < ($1.completedAt ?? $1.date) }), initial: true) { _, detail in
                WatchConnectivityManager.shared.publishCompanion(detail, context: context)
            }
            .onChange(of: feedback) {
                WatchConnectivityManager.shared.publishCompanion(WatchWorkoutBridge.snapshot(session: unfinished.first,
                    templates: templates, latest: sessions.max { $0.date < $1.date }), context: context)
            }
            .onChange(of: phase) { _, state in
                if state == .active { now = Date() }
            }
            .task(id: summary.weekEnd) {
                WatchConnectivityManager.shared.setup()
                let wait = max(1, summary.weekEnd.timeIntervalSinceNow)
                do { try await Task.sleep(for: .seconds(wait)) } catch { return }
                now = Date()
            }
    }
}

@MainActor
@Observable
final class WatchConnectivityManager: NSObject, WCSessionDelegate {
    static let shared = WatchConnectivityManager()
    private(set) var isReachable = false
    private(set) var installed = false
    private(set) var paired = false
    private(set) var activated = false
    private(set) var confirmedAt: Date?

    func retrySync() {
        guard WCSession.isSupported() else { return }
        if WCSession.default.activationState == .activated {
            refreshConnection()
        } else {
            WCSession.default.activate()
        }
    }
    private(set) var errorMessage: String?
    private var summary: TrainingSnapshot?
    private var companion: WatchWorkout?
    private var alert: (UUID, String)?

    func announce(_ text: String) {
        alert = (UUID(), text)
        transmit()
    }
    private weak var modelContext: ModelContext?

    private var launchedWorkout: UUID?

    private func launchWatchIfNeeded() {
        guard installed, let detail = companion, let id = detail.sessionID,
              !detail.paused, detail.startedAt != nil, launchedWorkout != id,
              HealthKitManager.shared.isAuthorized, HealthKitManager.shared.mirror == nil else { return }
        launchedWorkout = id
        let configuration = (detail.category.flatMap(WorkoutCategory.init(rawValue:)) ?? .strength).configuration
        HKHealthStore().startWatchApp(with: configuration) { _, _ in }
    }

    func publishCompletion(_ session: WorkoutSession, context: ModelContext) {
        WorkoutDiagnostics.state.info("Workout completed \(session.id.uuidString, privacy: .private)")
        publishCompanion(WatchWorkoutBridge.snapshot(session: nil, templates: [], latest: session), context: context)
    }

    func publishCancellation(_ id: UUID, context: ModelContext) {
        var detail = WatchWorkout()
        detail.endedSessionID = id
        publishCompanion(detail, context: context)
    }

    // A refresh must read SwiftData even if no SwiftUI change notification was delivered.
    func refreshWorkout() {
        guard let context = modelContext else { return }
        do {
            let active = try WorkoutSession.unfinished(in: context)
            if let active {
                publishCompanion(WatchWorkoutBridge.snapshot(session: active, templates: [], latest: nil), context: context)
            } else {
                var query = FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.isFinished },
                    sortBy: [SortDescriptor(\.completedAt, order: .reverse)])
                query.fetchLimit = 1
                let latest = try context.fetch(query).first
                let templates = try context.fetch(FetchDescriptor<WorkoutTemplate>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))
                publishCompanion(WatchWorkoutBridge.snapshot(session: nil, templates: templates, latest: latest), context: context)
            }
        } catch {
            WorkoutDiagnostics.recovery.error("Workout refresh failed")
        }
    }

    func publishCompanion(_ value: WatchWorkout, context: ModelContext) {
        modelContext = context
        if let id = value.sessionID, companion?.sessionID != id {
            WorkoutDiagnostics.state.info("Workout started or restored \(id.uuidString, privacy: .private)")
        }
        if let prior = companion?.unit, prior != value.unit {
            WorkoutDiagnostics.units.debug("Display unit changed")
        }
        companion = value
        if value.sessionID == nil || value.paused { finish() }
        launchWatchIfNeeded()
        let restored = try? WorkoutSession.unfinished(in: context)
        if let active = restored, active.id == value.sessionID, !active.isPaused, let running = active.runningSince {
            let stats = SessionStats(session: active)
            let unit = UserSettings.shared.weightUnit
            applyingWatchEdit = true
            track(WorkoutStatus(id: active.id, start: running.addingTimeInterval(-active.duration),
                exercises: stats.exerciseCount, sets: stats.setCount, volume: WeightUnit.kg.convert(stats.totalVolume, to: unit),
                unit: unit.rawValue, restEnd: active.restDeadline))
            if status?.restEnd != active.restDeadline, let owner = active.currentExerciseID {
                rest(owner: restOwner ?? owner, until: active.restDeadline)
            }
            applyingWatchEdit = false
        }
        if let active = restored, let item = active.sessionExercises.first(where: { $0.id == value.exerciseID }),
           let draft = item.currentSet {
            let prior = SmartLogging.history(item, context: context)
            companion?.history = SetInput.previous(for: draft, in: item.sortedSets, history: prior).map {
                WatchWorkoutBridge.describe($0, unit: UserSettings.shared.weightUnit)
            }
        }
        transmit()
    }
    private var status: WorkoutStatus?
    private var activity: Activity<FitSyncActivity>?
    private var didSetup = false
    private var restOwner: UUID?

    func setup() {
        guard !didSetup else { return }
        didSetup = true
        for old in Activity<FitSyncActivity>.activities where old.id != activity?.id {
            Task { await old.end(nil, dismissalPolicy: .immediate) }
        }
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func publish(_ value: TrainingSnapshot) {
        summary = value
        transmit()
    }

    // A Watch edit can update both the set and the rest clock. Publish them together.
    private var applyingWatchEdit = false
    private var lastPublished: Date?
    private var lastPublication: Int?

    private func transmit() {
        guard !applyingWatchEdit, var snapshot = summary else { return }
        snapshot.active = status
        guard let data = try? JSONEncoder().encode(WeeklyWidgetData(snapshot)) else { return }
        let defaults = UserDefaults(suiteName: TrainingSnapshot.group)
        if defaults?.data(forKey: TrainingSnapshot.key) != data {
            defaults?.set(data, forKey: TrainingSnapshot.key)
            WidgetCenter.shared.reloadTimelines(ofKind: TrainingSnapshot.widgetKind)
        }
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        do {
            snapshot.companion = companion
            guard let companion else { return }
            if companion.paused || companion.sessionID == nil { snapshot.active = nil }
            if let active = snapshot.active, active.id != companion.sessionID { return }
            snapshot.companion?.alertID = alert?.0
            snapshot.companion?.alertText = alert?.1
            snapshot.sentAt = Date()
            let publication = UserDefaults.standard.integer(forKey: "watchPublication") + 1
            UserDefaults.standard.set(publication, forKey: "watchPublication")
            snapshot.publication = publication
            // Keep the active workout intact. Drop offline template plans first for large libraries.
            var watchData = try JSONEncoder().encode(snapshot)
            if watchData.count > 60000, var detail = snapshot.companion {
                for index in detail.choices.indices.reversed() where watchData.count > 60000 {
                    guard detail.choices[index].plan != nil else { continue }
                    detail.choices[index].plan = nil
                    snapshot.companion = detail
                    watchData = try JSONEncoder().encode(snapshot)
                }
            }
            WorkoutDiagnostics.transport.debug("Publishing revision \(publication)")
            try session.updateApplicationContext([TrainingSnapshot.key: watchData])
            lastPublished = snapshot.sentAt
            lastPublication = publication
            if session.isReachable {
                session.sendMessageData(watchData) { reply in
                    guard reply == Data([1]) else { return }
                    Task { @MainActor in self.confirmedAt = Date() }
                } errorHandler: { _ in
                    // The queued application context remains available for background delivery.
                }
            }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func track(_ value: WorkoutStatus) {
        setup()
        var next = value
        if status?.id == next.id {
            next.restEnd = status?.restEnd
            next.restStart = status?.restStart
        } else {
            finish()
        }
        guard status != next else { return }
        status = next
        transmit()
        let content = ActivityContent(state: next, staleDate: next.restEnd ?? next.expires)
        if let activity {
            Task { await activity.update(content) }
        } else if ActivityAuthorizationInfo().areActivitiesEnabled {
            do {
                activity = try Activity.request(attributes: FitSyncActivity(sessionID: next.id), content: content)
            } catch {
                print("Live Activity unavailable")
            }
        }
    }

    func rest(owner: UUID, until end: Date?) {
        guard var next = status, end != nil || restOwner == owner else { return }
        restOwner = end == nil ? nil : owner
        next.restStart = end == nil ? nil : Date()
        next.restEnd = end
        status = next
        transmit()
        if let activity {
            let content = ActivityContent(state: next, staleDate: next.restEnd ?? next.expires)
            Task { await activity.update(content) }
        }
    }

    func finish() {
        guard status != nil else { return }
        status = nil
        restOwner = nil
        if let activity {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
        activity = nil
        transmit()
    }

    private func refreshConnection() {
        guard WCSession.default.activationState == .activated else { return }
        activated = true
        paired = WCSession.default.isPaired
        installed = paired && WCSession.default.isWatchAppInstalled
        if !installed { confirmedAt = nil }
        isReachable = WCSession.default.isReachable
        WorkoutDiagnostics.transport.info("Connectivity changed reachable=\(self.isReachable)")
        launchWatchIfNeeded()
        transmit()
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in self.refreshConnection() }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in self.refreshConnection() }
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in self.refreshConnection() }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        guard let data = userInfo["setRequest"] as? Data,
              let request = WatchRequest.decodeBounded(data),
              request.supportsBackgroundDelivery else { return }
        self.session(session, didReceiveMessageData: data) { reply in
            guard reply != Data([2]) else { return }
            session.transferUserInfo(["setReply": reply, "event": request.id.uuidString])
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData messageData: Data,
                             replyHandler: @escaping (Data) -> Void) {
        guard messageData.count <= WatchRequest.maximumBytes else { replyHandler(Data([0])); return }
        let request = WatchRequest.decodeBounded(messageData)
        if let action = request?.action ?? (try? JSONDecoder().decode(WatchAction.self, from: messageData)) {
            Task { @MainActor in
                WorkoutDiagnostics.transport.debug("Workout request received")
                guard let context = self.modelContext else { replyHandler(Data([2])); return }
                // An older application context can arrive after the final interactive reply.
                // Return the phone publication time so the Watch can reject that stale state.
                @MainActor func acknowledge() {
                    if let request, request.acknowledgesPublication == true,
                       let publication = self.lastPublication, let date = self.lastPublished,
                       let data = try? JSONEncoder().encode(WatchReceipt(event: request.id, publication: publication, sentAt: date)) {
                        replyHandler(data)
                    } else if request?.projected == true, let date = self.lastPublished,
                       let data = try? JSONEncoder().encode(date) {
                        replyHandler(data)
                    } else { replyHandler(Data([1])) }
                }
                if case let .cancelEmpty(id) = action {
                    do {
                        if let workout = try context.fetch(FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.id == id })).first {
                            guard !workout.isFinished, !workout.sessionExercises.contains(where: { item in
                                item.sets.contains { $0.isLogged }
                            }) else { replyHandler(Data([0])); return }
                            try WorkoutLog.discard(workout, in: context)
                            if self.companion?.sessionID == id {
                                self.publishCancellation(id, context: context)
                            }
                        }
                        acknowledge()
                    } catch { replyHandler(Data([2])) }
                    return
                }
                if let event = request?.id,
                   (try? context.fetchCount(FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.lastWatchEvent == event }))) == 1 {
                    WorkoutDiagnostics.transport.debug("Duplicate operation ignored")
                    acknowledge()
                    return
                }
                let workout: WorkoutSession
                do {
                    guard let saved = try WatchWorkoutBridge.apply(action, in: context, request: request) else {
                        replyHandler(Data([0]))
                        return
                    }
                    workout = saved
                } catch {
                    WorkoutDiagnostics.persistence.error("Watch operation save failed")
                    replyHandler(Data([2]))
                    return
                }
                if case .start = action { self.launchedWorkout = workout.id }
                if workout.isFinished || workout.isPaused {
                    self.companion = WatchWorkoutBridge.snapshot(session: workout.isFinished ? nil : workout,
                                                                  templates: [], latest: workout.isFinished ? workout : nil)
                    self.finish()
                    self.transmit()
                    if workout.isFinished {
                        HealthKitManager.shared.saveWorkout(workout)
                        NotificationManager.shared.scheduleInactivityReminder(afterDays: NotificationManager.shared.inactivityReminderDays)
                    }
                    acknowledge()
                    return
                }
                guard let running = workout.runningSince else { replyHandler(Data([0])); return }
                let stats = SessionStats(session: workout)
                let unit = UserSettings.shared.weightUnit
                self.applyingWatchEdit = true
                self.companion = WatchWorkoutBridge.snapshot(session: workout, templates: [], latest: nil)
                self.track(WorkoutStatus(id: workout.id, start: running.addingTimeInterval(-workout.duration),
                    exercises: stats.exerciseCount, sets: stats.setCount,
                    volume: WeightUnit.kg.convert(stats.totalVolume, to: unit), unit: unit.rawValue))
                if let owner = workout.currentExerciseID {
                    if let previous = self.restOwner, previous != owner { self.rest(owner: previous, until: nil) }
                    self.rest(owner: owner, until: workout.restDeadline)
                }
                self.applyingWatchEdit = false
                self.transmit()
                acknowledge()
            }
            return
        }
        // Return the latest published state even when background context delivery is delayed.
        Task { @MainActor in
            self.refreshWorkout()
            replyHandler(session.applicationContext[TrainingSnapshot.key] as? Data ?? Data())
        }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}

@MainActor
enum WatchWorkoutBridge {
    static func step(_ item: SessionExercise, unit: WeightUnit) -> WatchWorkout.Step? {
        guard let entry = item.currentSet else { return nil }
        return describe(entry, unit: unit)
    }

    static func describe(_ entry: SetEntry, unit: WeightUnit) -> WatchWorkout.Step {
        let rules = entry.sessionExercise?.tracking ?? .legacyStrength
        let cardio = rules.timed
        return .init(id: entry.id, number: entry.setNumber, kind: entry.setType.displayName,
                     weight: WeightUnit.kg.convert(entry.weight, to: unit), reps: entry.reps,
                     seconds: cardio ? entry.durationSeconds : nil, level: rules.supports("level") ? entry.cardioLevel : nil,
                     revision: entry.editToken, distanceMeters: rules.supports("distance") ? entry.distanceMeters : nil,
                     fill: entry.fillableFields, fields: rules.required + rules.optional,
                     interval: rules.duration && !cardio ? entry.durationSeconds : nil, requiredLoad: rules.requiresLoad)
    }

    static func snapshot(session: WorkoutSession?, templates: [WorkoutTemplate], latest: WorkoutSession?) -> WatchWorkout {
        let settings = UserSettings.shared
        let unit = settings.weightUnit
        var result = WatchWorkout(increment: settings.defaultWeightIncrement, unit: unit.rawValue)
        result.haptics = HealthOptions.enabled("watchFeedback")
        result.miles = settings.distanceUnit == .miles
        result.autoFill = SmartLogging.enabled
        result.defaultRest = settings.restTimerDuration
        guard let session else {
            // Bound the context size and exclude empty templates that require the phone editor.
            result.choices = templates.lazy.filter { template in
                template.items.contains { $0.exercise != nil && $0.defaultSets > 0 }
            }.prefix(200).map { template in
                let plan = template.sortedItems.compactMap { item -> WatchWorkout.Target? in
                    guard let exercise = item.exercise else { return nil }
                    let rules = exercise.tracking
                    let legacy = !rules.supports("reps")
                    return .init(exercise: exercise.id, name: String(exercise.name.prefix(96)), count: item.defaultSets,
                                 reps: legacy ? 0 : item.defaultReps,
                                 seconds: rules.timed ? item.targetSeconds ?? 0 : nil,
                                 rest: SmartLogging.autoRest ? item.restSeconds ?? settings.restTimerDuration : 0,
                                 fields: rules.required + rules.optional, interval: rules.duration && !rules.timed ? item.targetSeconds ?? 0 : nil, requiredLoad: rules.requiresLoad)
                }
                let exercises = template.sortedItems.filter { $0.defaultSets > 0 }.compactMap(\.exercise)
                return .init(id: template.id, title: String(template.title.prefix(64)), plan: plan,
                             category: HealthOptions.category(for: exercises).rawValue)
            }
            if let latest {
                result.endedSessionID = latest.id
                result.lastEvent = latest.lastWatchEvent
                result.completedSetIDs = latest.sessionExercises.flatMap { $0.sets.filter(\.isLogged).map(\.id) }
                let stats = SessionStats(session: latest)
                result.recap = .init(date: latest.completedAt ?? latest.date, duration: latest.duration,
                                     sets: stats.setCount, reps: stats.totalReps,
                                     volume: WeightUnit.kg.convert(stats.totalVolume, to: unit))
            }
            return result
        }
        result.category = session.healthCategory ?? HealthOptions.category(for: session.sortedExercises.compactMap(\.exercise)).rawValue
        result.manualRest = session.restManuallyPaused
        result.movements = session.sortedExercises.map { item in
            let sets = item.sortedSets
            return WatchWorkout.Movement(id: item.id, exercise: item.exercise?.id,
                name: String((item.exercise?.name ?? "").prefix(96)), total: sets.count,
                rest: SmartLogging.autoRest ? item.plannedRestSeconds ?? settings.restTimerDuration : 0,
                drafts: sets.filter { !$0.isLogged }.map { describe($0, unit: unit) },
                group: SmartLogging.advance && item.isInSuperset ? item.supersetGroupID : nil,
                skipped: item.isSkipped, last: sets.last(where: { $0.isLogged }).map { describe($0, unit: unit) })
        }
        result.sessionID = session.id
        result.planID = session.sourcePlanId
        result.lastEvent = session.lastWatchEvent
        result.completedSetIDs = session.sessionExercises.flatMap { $0.sets.filter(\.isLogged).map(\.id) }
        result.completedExerciseIDs = session.sessionExercises.filter(\.isComplete).map(\.id)
        result.startedAt = session.runningSince
        result.elapsed = session.duration
        result.completedExercises = session.sessionExercises.filter(\.isComplete).count
        result.repetitions = SessionStats(session: session).totalReps
        result.paused = session.isPaused || session.runningSince == nil
        if result.paused {
            let stats = SessionStats(session: session)
            result.pausedStatus = WorkoutStatus(id: session.id, start: session.date, exercises: stats.exerciseCount,
                sets: stats.setCount, volume: WeightUnit.kg.convert(stats.totalVolume, to: unit), unit: unit.rawValue)
        }
        result.frozenRest = session.frozenRest
        if let item = session.sessionExercises.first(where: { $0.id == session.currentExerciseID }) {
            result.exerciseID = item.id
            result.totalSets = item.sets.count
            result.previous = item.sortedSets.filter(\.isLogged).max { $0.completedAt < $1.completedAt }.map { describe($0, unit: unit) }
            result.exerciseName = item.exercise.map { String($0.name.prefix(96)) }
            result.step = step(item, unit: unit)
            result.hasNext = item.isComplete && next(after: item, in: session) != nil
        }
        return result
    }

    private static func next(after item: SessionExercise, in session: WorkoutSession) -> SessionExercise? {
        let pending = session.sortedExercises.filter { !$0.isComplete && !$0.isSkipped }
        return pending.first { $0.order > item.order } ?? pending.first
    }

    // The phone serializes edits. Delayed logs must still match the exact draft.
    static func apply(_ action: WatchAction, in context: ModelContext, now: Date = .now,
                      notify: Bool = true, request: WatchRequest? = nil) throws -> WorkoutSession? {
        let eventTime = min(request?.created ?? now, now)
        let active = try WorkoutSession.unfinished(in: context)
        let settings = UserSettings.shared
        if case let .start(templateID, workoutID) = action {
            guard HealthKitManager.shared.mirror == nil else { return nil }
            guard active == nil,
                  try context.fetchCount(FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.id == workoutID })) == 0,
                  let template = try context.fetch(FetchDescriptor<WorkoutTemplate>(predicate: #Predicate { $0.id == templateID })).first,
                  template.items.contains(where: { $0.exercise != nil && $0.defaultSets > 0 }) else { return nil }
            if let rows = request?.initial {
                let items = template.sortedItems.filter { $0.exercise != nil }
                let ids = rows.flatMap { [$0.id] + $0.drafts.map(\.id) }
                guard Set(ids).count == ids.count, rows.count == items.count,
                      zip(rows, items).allSatisfy({ row, item in
                          row.exercise == item.exercise?.id && row.drafts.count == max(0, item.defaultSets)
                      }) else { return nil }
            }
            let workout = WorkoutSession(id: workoutID, date: eventTime)
            try LibraryWrite.save(in: context) {
                context.insert(workout)
                TemplateWorkout.populate(workout, from: template, in: context)
                if let rows = request?.initial {
                    for (item, row) in zip(workout.sortedExercises, rows) {
                        item.id = row.id
                        for (entry, draft) in zip(item.sortedSets, row.drafts) {
                            entry.id = draft.id
                            // A template default applies to the exercise. Individual plan targets stay locked.
                            if !item.usesDuration {
                                entry.fillableFields = (entry.fillableFields ?? 0) | SmartLogging.reps
                            }
                        }
                    }
                }
                workout.currentExerciseID = workout.sortedExercises.first { !$0.sets.isEmpty }?.id
                SmartLogging.prepare(workout.sortedExercises.first, context: context)
                workout.lastWatchEvent = request?.id
                WorkoutLog.resume(workout, at: eventTime)
            }
            return workout
        }
        guard let session = active else { return nil }
        if case let .resume(id, elapsed) = action {
            guard session.id == id, session.isPaused, session.duration == elapsed else { return nil }
            try LibraryWrite.save(in: context) {
                session.lastWatchEvent = request?.id
                WorkoutLog.resume(session, at: eventTime)
                if !session.restManuallyPaused { WorkoutLog.rest(session, duration: session.frozenRest, paused: false, at: eventTime) }
            }
            if notify { updateNotification(session, now: now) }
            return session
        }
        guard !session.isPaused, let running = session.runningSince else { return nil }
        if case let .pause(id, start) = action {
            guard id == session.id, running == start else { return nil }
            guard eventTime >= running else { return nil }
            try LibraryWrite.save(in: context) {
                session.lastWatchEvent = request?.id
                WorkoutLog.pause(session, at: eventTime)
            }
            if notify { NotificationManager.shared.cancelRestTimerNotification() }
            return session
        }
        if case let .finish(id, start, count) = action {
            guard id == session.id, start == running, count > 0, count == SessionStats(session: session).setCount else { return nil }
            // Offline delivery must not turn time spent waiting for the phone into exercise.
            let finishedAt = min(request?.created ?? now, now)
            guard finishedAt >= running,
                  !session.sessionExercises.contains(where: { item in
                      item.sets.contains { $0.isLogged && $0.completedAt > finishedAt.addingTimeInterval(2) }
                  }) else { return nil }
            try WorkoutLog.finish(session, at: finishedAt, in: context, watchEvent: request?.id)
            if notify { NotificationManager.shared.cancelRestTimerNotification() }
            return session
        }
        if let request, request.created < running.addingTimeInterval(-2) { return nil }
        // Navigation on the phone may have moved since an offline set was recorded.
        let selection = session.currentExerciseID
        let target = request?.loggedSet?.step.id
        guard let item = session.sessionExercises.first(where: { row in
            if let target { return row.currentSet?.id == target }
            return row.id == selection
        }) else { return nil }
        let rules = item.tracking
        guard (0...3).contains(request?.side ?? 0), (0...86400).contains(request?.interval ?? 0) else { return nil }
        func matches(_ original: WatchWorkout.Step) -> Bool {
            guard let current = step(item, unit: settings.weightUnit) else { return false }
            if original == current { return true }
            if original.fields == nil {
                var legacy = current
                legacy.fields = nil
                legacy.interval = nil
                legacy.requiredLoad = nil
                if legacy == original { return true }
            }
            // History and unit conversion can change auto-filled values during offline replay.
            guard request?.projected == true, current.id == original.id, current.revision == original.revision,
                  current.kind == original.kind, current.number == original.number,
                  (current.seconds == nil) == (original.seconds == nil) else { return false }
            let mask = current.fill ?? 0
            return (current.side == 0 || current.side == original.side)
                && (mask & SmartLogging.duration != 0 || current.interval == original.interval)
                && (mask & SmartLogging.load != 0 || current.weight == original.weight)
                && (mask & SmartLogging.reps != 0 || current.reps == original.reps)
                && (mask & SmartLogging.duration != 0 || current.seconds == original.seconds)
                && (mask & SmartLogging.level != 0 || current.level == original.level)
                && (mask & SmartLogging.distanceEdited == 0 || current.distanceMeters == original.distanceMeters)
        }
        func commit(_ entry: SetEntry, changes: () -> Void) throws {
            let time = max(running, eventTime)
            try LibraryWrite.save(in: context) {
                changes()
                entry.fillableFields = (entry.fillableFields ?? 0) & 96
                if item.tracking.supports("side"), let side = request?.side { entry.side = side }
                entry.completedAt = time
                entry.isLogged = true
                session.lastWatchEvent = request?.id
                SmartLogging.afterLog(item, session: session, context: context)
                guard selection == item.id else { return }
                if request?.projected == true, item.isComplete, session.currentExerciseID == item.id,
                   let target = next(after: item, in: session) {
                    session.currentExerciseID = target.id
                    SmartLogging.prepare(target, context: context)
                }
                let seconds = SmartLogging.autoRest && (!item.isComplete || session.currentExerciseID != item.id)
                    ? item.plannedRestSeconds ?? settings.restTimerDuration : 0
                WorkoutLog.rest(session, duration: seconds, paused: false, at: time)
            }
        }
        switch action {
        case .start, .pause, .resume, .finish, .cancelEmpty: return nil
        case let .log(id, original, weight, reps, unit):
            guard id == session.id, unit == settings.weightUnit.rawValue, original.seconds == nil,
                  matches(original),
                  let entry = item.currentSet,
                  !rules.timed, !item.isSkipped,
                  !rules.requiresLoad || weight > 0, rules.load || weight == original.weight,
                  weight.isFinite, (0...Double(Int32.max)).contains(weight), (rules.supports("reps") ? (1...Int(Int32.max)).contains(reps) :
                    reps == 0 && (1...1000000).contains(request?.carryMeters ?? 0)) else { return nil }
            try commit(entry) {
                if rules.required.contains("distance") { entry.distanceMeters = request?.carryMeters }
                if rules.duration, let interval = request?.interval { entry.durationSeconds = interval }
                if rules.load && (weight != original.weight || request?.projected == true) { entry.weight = settings.weightUnit.convert(weight, to: .kg) }
                entry.reps = reps
            }
            if rules.volume && notify && now.timeIntervalSince(eventTime) < 5 && settings.setCompletionNotificationsEnabled {
                NotificationManager.shared.scheduleSetCompletionNotification(setNumber: entry.setNumber,
                    exerciseName: item.exercise?.name ?? "", reps: reps, weight: weight, weightUnit: unit)
            }
        case let .measured(id, original, seconds, level, meters):
            guard id == session.id, rules.timed, matches(original), original.seconds != nil,
                  !item.isSkipped, (1...86400).contains(seconds), (1...10).contains(level), (1...1000000).contains(meters),
                  let entry = item.currentSet else { return nil }
            guard rules.supports("distance") else { return nil }
            try commit(entry) {
                entry.durationSeconds = seconds
                if rules.supports("level") { entry.cardioLevel = level }
                entry.distanceMeters = meters
                entry.reps = 0
            }
        case let .timed(id, original, seconds, level):
            guard id == session.id, rules.timed, matches(original), original.seconds != nil,
                  !item.isSkipped, (1...86400).contains(seconds), (1...10).contains(level),
                  let entry = item.currentSet else { return nil }
            if rules.requiresLoad {
                guard request?.holdUnit == settings.weightUnit.rawValue, let load = request?.holdWeight,
                      load.isFinite, load > 0, load <= Double(Int32.max) else { return nil }
            }
            try commit(entry) {
                entry.durationSeconds = seconds
                if rules.supports("level") { entry.cardioLevel = level }
                if rules.supports("distance"), request?.clearDistance == true { entry.distanceMeters = nil }
                if rules.requiresLoad, let load = request?.holdWeight { entry.weight = settings.weightUnit.convert(load, to: .kg) }
            }
        case let .undo(id, original, unit):
            guard id == session.id, unit == settings.weightUnit.rawValue,
                  let last = item.sets.filter(\.isLogged).max(by: { $0.completedAt < $1.completedAt }),
                  describe(last, unit: settings.weightUnit) == original else { return nil }
            try LibraryWrite.save(in: context) {
                session.lastWatchEvent = request?.id
                last.isLogged = false
                last.editToken = UUID()
                WorkoutLog.rest(session, duration: 0, paused: false, at: now)
            }
        case let .move(id, exercise, direction):
            guard id == session.id, item.id == exercise, [-1, 0, 1].contains(direction),
                  let index = session.sortedExercises.firstIndex(where: { $0.id == exercise }) else { return nil }
            let ordered = session.sortedExercises
            let destination = index + (direction == -1 ? -1 : 1)
            let target = ordered.indices.contains(destination) ? ordered[destination] : nil
            guard target != nil || direction == 0 else { return nil }
            try LibraryWrite.save(in: context) {
                session.lastWatchEvent = request?.id
                if direction == 0 { item.isSkipped = !item.isComplete }
                target?.isSkipped = false
                session.currentExerciseID = target?.id
                SmartLogging.prepare(target, context: context)
                WorkoutLog.rest(session, duration: 0, paused: false, at: now)
            }
        case let .rest(id, previous, frozen, seconds, pause):
            guard session.id == id, previous == session.restDeadline, frozen == session.frozenRest,
                  (0...86400).contains(seconds) else { return nil }
            try LibraryWrite.save(in: context) {
                session.lastWatchEvent = request?.id
                WorkoutLog.rest(session, duration: seconds, paused: pause, at: eventTime)
            }
        case let .adjust(id, deadline, seconds):
            guard session.id == id, session.restDeadline == deadline, deadline > eventTime, [-15,15].contains(seconds) else { return nil }
            try LibraryWrite.save(in: context) {
                session.lastWatchEvent = request?.id
                let end = deadline.addingTimeInterval(Double(seconds))
                session.restDeadline = end > eventTime ? end : nil
            }
        case let .next(id, itemID):
            guard session.id == id, item.id == itemID, item.isComplete, let next = next(after: item, in: session) else { return nil }
            try LibraryWrite.save(in: context) {
                session.lastWatchEvent = request?.id
                WorkoutLog.rest(session, duration: 0, paused: false, at: now)
                session.currentExerciseID = next.id
                SmartLogging.prepare(next, context: context)
            }
        case let .skipRest(id, deadline):
            guard session.id == id, session.restDeadline == deadline, deadline > eventTime else { return nil }
            try LibraryWrite.save(in: context) {
                session.lastWatchEvent = request?.id
                WorkoutLog.rest(session, duration: 0, paused: false, at: now)
            }
        }
        WorkoutDiagnostics.progression.debug("Operation persisted and progression calculated \(session.id.uuidString, privacy: .private)")
        if notify { updateNotification(session, now: now) }
        return session
    }

    private static func updateNotification(_ session: WorkoutSession, now: Date) {
        NotificationManager.shared.cancelRestTimerNotification()
        if let item = session.sessionExercises.first(where: { $0.id == session.currentExerciseID }),
           let next = item.currentSet, let end = session.restDeadline, end > now {
            NotificationManager.shared.scheduleRestTimerNotification(afterSeconds: WorkoutLog.remaining(session, at: now),
                exerciseName: item.exercise?.name ?? "", nextSetNumber: next.setNumber)
        }
    }
}
