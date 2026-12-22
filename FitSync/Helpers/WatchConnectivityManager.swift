import Foundation
import SwiftUI
import SwiftData
import WatchConnectivity
import WidgetKit
import ActivityKit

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

    func publishCompanion(_ value: WatchWorkout, context: ModelContext) {
        modelContext = context
        companion = value
        let restored = try? WorkoutSession.unfinished(in: context)
        if let active = restored, status == nil, !active.isPaused, let running = active.runningSince {
            let stats = SessionStats(session: active)
            let unit = UserSettings.shared.weightUnit
            track(WorkoutStatus(id: active.id, start: running.addingTimeInterval(-active.duration),
                exercises: stats.exerciseCount, sets: stats.setCount, volume: WeightUnit.kg.convert(stats.totalVolume, to: unit),
                unit: unit.rawValue, restEnd: active.restDeadline))
        }
        if let active = restored, let item = active.sessionExercises.first(where: { $0.id == value.exerciseID }),
           let draft = item.sortedSets.first(where: { !$0.isLogged }) {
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

    private func transmit() {
        guard !applyingWatchEdit, var snapshot = summary else { return }
        snapshot.active = status
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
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
            snapshot.companion?.alertID = alert?.0
            snapshot.companion?.alertText = alert?.1
            snapshot.sentAt = Date()
            let watchData = try JSONEncoder().encode(snapshot)
            try session.updateApplicationContext([TrainingSnapshot.key: watchData])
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
                print("Live Activity unavailable: \(error.localizedDescription)")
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

    nonisolated func session(_ session: WCSession, didReceiveMessageData messageData: Data,
                             replyHandler: @escaping (Data) -> Void) {
        let request = try? JSONDecoder().decode(WatchRequest.self, from: messageData)
        if let action = request?.action ?? (try? JSONDecoder().decode(WatchAction.self, from: messageData)) {
            Task { @MainActor in
                guard let context = self.modelContext else { replyHandler(Data([2])); return }
                if let event = request?.id,
                   (try? context.fetchCount(FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.lastWatchEvent == event }))) == 1 {
                    replyHandler(Data([1]))
                    return
                }
                guard let workout = try? WatchWorkoutBridge.apply(action, in: context, request: request) else {
                    replyHandler(Data([0]))
                    return
                }
                if workout.isFinished || workout.isPaused {
                    self.companion = WatchWorkoutBridge.snapshot(session: workout.isFinished ? nil : workout,
                                                                  templates: [], latest: workout.isFinished ? workout : nil)
                    self.finish()
                    self.transmit()
                    if workout.isFinished {
                        HealthKitManager.shared.saveWorkout(workout)
                        NotificationManager.shared.scheduleInactivityReminder(afterDays: NotificationManager.shared.inactivityReminderDays)
                    }
                    replyHandler(Data([1]))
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
                replyHandler(Data([1]))
            }
            return
        }
        // Return the latest published state even when background context delivery is delayed.
        let data = session.applicationContext[TrainingSnapshot.key] as? Data
        replyHandler(data ?? Data())
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}

@MainActor
enum WatchWorkoutBridge {
    static func step(_ item: SessionExercise, unit: WeightUnit) -> WatchWorkout.Step? {
        guard let entry = item.sortedSets.first(where: { !$0.isLogged }) else { return nil }
        return describe(entry, unit: unit)
    }

    static func describe(_ entry: SetEntry, unit: WeightUnit) -> WatchWorkout.Step {
        let cardio = entry.sessionExercise?.usesDuration == true
        return .init(id: entry.id, number: entry.setNumber, kind: entry.setType.displayName,
                     weight: WeightUnit.kg.convert(entry.weight, to: unit), reps: entry.reps,
                     seconds: cardio ? entry.durationSeconds : nil, level: cardio ? entry.cardioLevel : nil, revision: entry.editToken, distanceMeters: entry.distanceMeters)
    }

    static func snapshot(session: WorkoutSession?, templates: [WorkoutTemplate], latest: WorkoutSession?) -> WatchWorkout {
        let settings = UserSettings.shared
        let unit = settings.weightUnit
        var result = WatchWorkout(increment: settings.defaultWeightIncrement, unit: unit.rawValue)
        result.haptics = HealthOptions.enabled("watchFeedback")
        result.miles = settings.distanceUnit == .miles
        guard let session else {
            // Bound the context size and exclude empty templates that require the phone editor.
            result.choices = templates.lazy.filter { template in
                template.items.contains { $0.exercise != nil && $0.defaultSets > 0 }
            }.prefix(200).map { .init(id: $0.id, title: String($0.title.prefix(64))) }
            if let latest {
                let stats = SessionStats(session: latest)
                result.recap = .init(date: latest.completedAt ?? latest.date, duration: latest.duration,
                                     sets: stats.setCount, reps: stats.totalReps,
                                     volume: WeightUnit.kg.convert(stats.totalVolume, to: unit))
            }
            return result
        }
        result.sessionID = session.id
        result.startedAt = session.runningSince
        result.elapsed = session.duration
        result.completedExercises = session.sessionExercises.filter(\.isComplete).count
        result.repetitions = SessionStats(session: session).totalReps
        result.paused = session.isPaused || session.runningSince == nil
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
        let active = try WorkoutSession.unfinished(in: context)
        let settings = UserSettings.shared
        if case let .start(templateID, workoutID) = action {
            guard HealthKitManager.shared.mirror == nil else { return nil }
            guard active == nil,
                  try context.fetchCount(FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.id == workoutID })) == 0,
                  let template = try context.fetch(FetchDescriptor<WorkoutTemplate>(predicate: #Predicate { $0.id == templateID })).first,
                  template.items.contains(where: { $0.exercise != nil && $0.defaultSets > 0 }) else { return nil }
            let workout = WorkoutSession(id: workoutID, date: now)
            try LibraryWrite.save(in: context) {
                context.insert(workout)
                TemplateWorkout.populate(workout, from: template, in: context)
                workout.currentExerciseID = workout.sortedExercises.first { !$0.sets.isEmpty }?.id
                SmartLogging.prepare(workout.sortedExercises.first, context: context)
                workout.lastWatchEvent = request?.id
                WorkoutLog.resume(workout, at: now)
            }
            return workout
        }
        guard let session = active else { return nil }
        if case let .resume(id, elapsed) = action {
            guard session.id == id, session.isPaused, session.duration == elapsed else { return nil }
            try LibraryWrite.save(in: context) {
                WorkoutLog.resume(session, at: now)
                if !session.restManuallyPaused { WorkoutLog.rest(session, duration: session.frozenRest, paused: false, at: now) }
            }
            if notify { updateNotification(session, now: now) }
            return session
        }
        guard !session.isPaused, let running = session.runningSince else { return nil }
        if case let .pause(id, start) = action {
            guard id == session.id, running == start else { return nil }
            try LibraryWrite.save(in: context) { WorkoutLog.pause(session, at: now) }
            if notify { NotificationManager.shared.cancelRestTimerNotification() }
            return session
        }
        if case let .finish(id, start, count) = action {
            guard id == session.id, start == running, count > 0, count == SessionStats(session: session).setCount else { return nil }
            try LibraryWrite.save(in: context) {
                WorkoutLog.pause(session, at: now)
                WorkoutLog.rest(session, duration: 0, paused: false, at: now)
                session.lastWatchEvent = request?.id
                try WorkoutLog.finish(session, at: now, in: context)
            }
            if notify { NotificationManager.shared.cancelRestTimerNotification() }
            return session
        }
        if let request, request.created < running.addingTimeInterval(-2) { return nil }
        guard let item = session.sessionExercises.first(where: { $0.id == session.currentExerciseID }) else { return nil }
        func commit(_ entry: SetEntry, changes: () -> Void) throws {
            let time = min(now, max(running, request?.created ?? now))
            try LibraryWrite.save(in: context) {
                changes()
                entry.fillableFields = 0
                entry.completedAt = time
                entry.isLogged = true
                session.lastWatchEvent = request?.id
                SmartLogging.afterLog(item, session: session, context: context)
                let seconds = SmartLogging.autoRest && (!item.isComplete || session.currentExerciseID != item.id)
                    ? item.plannedRestSeconds ?? settings.restTimerDuration : 0
                WorkoutLog.rest(session, duration: seconds, paused: false, at: time)
                if let end = session.restDeadline, end <= now { session.restDeadline = nil }
            }
        }
        switch action {
        case .start, .pause, .resume, .finish: return nil
        case let .log(id, original, weight, reps, unit):
            guard id == session.id, unit == settings.weightUnit.rawValue, original.seconds == nil,
                  original == step(item, unit: settings.weightUnit),
                  let entry = item.sortedSets.first(where: { !$0.isLogged }),
                  item.exercise?.isCardio == false, !item.isSkipped,
                  weight.isFinite, (0...Double(Int32.max)).contains(weight), (1...Int(Int32.max)).contains(reps) else { return nil }
            try commit(entry) {
                if weight != original.weight { entry.weight = settings.weightUnit.convert(weight, to: .kg) }
                entry.reps = reps
            }
            if notify && settings.setCompletionNotificationsEnabled {
                NotificationManager.shared.scheduleSetCompletionNotification(setNumber: entry.setNumber,
                    exerciseName: item.exercise?.name ?? "", reps: reps, weight: weight, weightUnit: unit)
            }
        case let .measured(id, original, seconds, level, meters):
            guard id == session.id, original == step(item, unit: settings.weightUnit), original.seconds != nil,
                  !item.isSkipped, (1...86400).contains(seconds), (1...10).contains(level), (1...1000000).contains(meters),
                  let entry = item.sortedSets.first(where: { !$0.isLogged }) else { return nil }
            try commit(entry) {
                entry.durationSeconds = seconds
                entry.cardioLevel = level
                entry.distanceMeters = meters
                entry.reps = 0
            }
        case let .timed(id, original, seconds, level):
            guard id == session.id, original == step(item, unit: settings.weightUnit), original.seconds != nil,
                  !item.isSkipped, (1...86400).contains(seconds), (1...10).contains(level),
                  let entry = item.sortedSets.first(where: { !$0.isLogged }) else { return nil }
            try commit(entry) { entry.durationSeconds = seconds; entry.cardioLevel = level; entry.reps = 0 }
        case let .undo(id, original, unit):
            guard id == session.id, unit == settings.weightUnit.rawValue,
                  let last = item.sets.filter(\.isLogged).max(by: { $0.completedAt < $1.completedAt }),
                  describe(last, unit: settings.weightUnit) == original else { return nil }
            try LibraryWrite.save(in: context) {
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
                if direction == 0 { item.isSkipped = !item.isComplete }
                target?.isSkipped = false
                session.currentExerciseID = target?.id
                SmartLogging.prepare(target, context: context)
                WorkoutLog.rest(session, duration: 0, paused: false, at: now)
            }
        case let .adjust(id, deadline, seconds):
            guard session.id == id, session.restDeadline == deadline, deadline > now, [-15,15].contains(seconds) else { return nil }
            try LibraryWrite.save(in: context) {
                let end = deadline.addingTimeInterval(Double(seconds))
                session.restDeadline = end > now ? end : nil
            }
        case let .next(id, itemID):
            guard session.id == id, item.id == itemID, item.isComplete, let next = next(after: item, in: session) else { return nil }
            try LibraryWrite.save(in: context) {
                WorkoutLog.rest(session, duration: 0, paused: false, at: now)
                session.currentExerciseID = next.id
                SmartLogging.prepare(next, context: context)
            }
        case let .skipRest(id, deadline):
            guard session.id == id, session.restDeadline == deadline, deadline > now else { return nil }
            try LibraryWrite.save(in: context) {
                WorkoutLog.rest(session, duration: 0, paused: false, at: now)
            }
        }
        if notify { updateNotification(session, now: now) }
        return session
    }

    private static func updateNotification(_ session: WorkoutSession, now: Date) {
        NotificationManager.shared.cancelRestTimerNotification()
        if let item = session.sessionExercises.first(where: { $0.id == session.currentExerciseID }),
           let next = item.sortedSets.first(where: { !$0.isLogged }), let end = session.restDeadline, end > now {
            NotificationManager.shared.scheduleRestTimerNotification(afterSeconds: WorkoutLog.remaining(session, at: now),
                exerciseName: item.exercise?.name ?? "", nextSetNumber: next.setNumber)
        }
    }
}
