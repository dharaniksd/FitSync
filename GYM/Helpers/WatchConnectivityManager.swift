import Foundation
import SwiftUI
import SwiftData
import WatchConnectivity
import WidgetKit
import ActivityKit

// Publish only aggregate statistics. The app group never receives the workout database.
struct TrainingSummaryPublisher: View {
    @Query(filter: #Predicate<WorkoutSession> { $0.isFinished }) private var sessions: [WorkoutSession]
    @AppStorage("dashboardTrainingDays") private var goal = 4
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

    private func transmit() {
        guard var snapshot = summary else { return }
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
        // Return the latest published state even when background context delivery is delayed.
        let data = session.applicationContext[TrainingSnapshot.key] as? Data
        replyHandler(data ?? Data())
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}
