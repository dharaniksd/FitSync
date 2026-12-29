import OSLog
import SwiftUI
import WatchConnectivity
import WatchKit
import HealthKit

@MainActor
final class WatchRecoveryDelegate: NSObject, WKApplicationDelegate {
    func handle(_ workoutConfiguration: HKWorkoutConfiguration) {
        TrainingReceiver.shared.connect()
        TrainingReceiver.shared.refresh()
    }

    func handleActiveWorkoutRecovery() {
        Task { await WatchHealthWorkout.shared.recover() }
    }
}

@main
struct FitSyncWatchApp: App {
    @State private var receiver = TrainingReceiver.shared
    @WKApplicationDelegateAdaptor(WatchRecoveryDelegate.self) private var recovery
    @State private var live = WatchHealthWorkout.shared

    var body: some Scene {
        WindowGroup {
            ContentView(receiver: receiver)
                .environment(live)
                .task { receiver.connect(); await live.recover(); receiver.ready() }
        }
    }
}

@MainActor
@Observable
final class TrainingReceiver: NSObject, WCSessionDelegate {
    private(set) var snapshot: TrainingSnapshot?

    private(set) var reachable = false
    private(set) var sending = false
    var actionFailed = false
    private(set) var syncing = false
    private(set) var syncFailed = false
    private(set) var receivedAt: Date?

    #if DEBUG
    static func preview(_ snapshot: TrainingSnapshot, online: Bool = true) -> TrainingReceiver {
        let result = TrainingReceiver(outbox: nil)
        result.snapshot = snapshot
        result.journal.snapshot = snapshot
        result.reachable = online
        return result
    }
    #endif

    static let shared = TrainingReceiver(outbox: URL.documentsDirectory.appendingPathComponent("pending-set.json"))
    private let outbox: URL?

    init(outbox: URL?) {
        self.outbox = outbox
        super.init()
        restore()
    }

    private struct Journal: Codable {
        var snapshot: TrainingSnapshot?
        var queue: [WatchRequest] = []
        var conflict = false
        var review: [WatchRequest]?
        var edit: WatchWorkout.Step?
        var drafts: [UUID: WatchWorkout.Step]?
        var closed: [UUID]?
        var acknowledgedPublication: Int?
        var lastRestAlert: Date?
        var completed: [WatchWorkout.Step] = []
    }

    private var journal = Journal()
    private var connected = false
    private var sendAttempt: UUID?
    private var refreshAttempt: UUID?
    private var recovered = false
    private var lastLog = Date.distantPast
    private var newest = Date.distantPast
    private(set) var notice: String?
    var pending: WatchRequest? { journal.queue.first }
    var review: [WatchRequest] { journal.review ?? [] }
    var conflict: Bool { journal.conflict }
    var count: Int { journal.queue.count }
    var queued: [WatchRequest] { journal.queue }
    var edit: WatchWorkout.Step? {
        guard let step = snapshot?.companion?.step else { return nil }
        guard let draft = journal.drafts?[step.id] ?? journal.edit, draft.id == step.id,
              draft.revision == step.revision, draft.fields == step.fields else { return nil }
        return draft
    }
    var awaitingPhone: Bool { pending != nil && (snapshot?.companion?.sessionID == nil || pending?.projected != true) }

    func claimRestAlert(_ deadline: Date) -> Bool {
        guard snapshot?.active?.restEnd == deadline, journal.lastRestAlert != deadline else { return false }
        var next = journal
        next.lastRestAlert = deadline
        return save(next)
    }

    func ready() {
        recovered = true
        reconcile()
    }

    private func reconcile() {
        guard !storageUnavailable, recovered else { return }
        let live = WatchHealthWorkout.shared
        live.update(snapshot?.companion)
    }

    @discardableResult
    private func save(_ next: Journal) -> Bool {
        #if DEBUG
        let start = ContinuousClock.now
        defer {
            if start.duration(to: .now) > .milliseconds(100) {
                WorkoutDiagnostics.persistence.warning("Watch journal blocked main actor over 100 ms")
            }
        }
        #endif
        do {
            if let outbox {
                try JSONEncoder().encode(next).write(to: outbox, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            }
            journal = next
            WorkoutDiagnostics.persistence.debug("Watch journal persisted")
            snapshot = next.snapshot
            return true
        } catch {
            actionFailed = true
            return false
        }
    }

    func edit(_ step: WatchWorkout.Step, weight: Double, reps: Int) {
        edit(step) { $0.weight = weight; $0.reps = reps }
    }

    func edit(_ step: WatchWorkout.Step, change: (inout WatchWorkout.Step) -> Void) {
        guard snapshot?.companion?.step == step else { return }
        var draft = edit ?? step
        change(&draft)
        guard draft != (edit ?? step), draft.id == step.id, draft.revision == step.revision,
              (0...Double(Int32.max)).contains(draft.weight),
              (0...Int(Int32.max)).contains(draft.reps) else { return }
        WorkoutDiagnostics.progression.debug("Draft update requested")
        var next = journal
        next.edit = nil
        if next.drafts == nil { next.drafts = [:] }
        next.drafts?[step.id] = draft
        save(next)
    }

    private func close(_ id: UUID, in next: inout Journal) {
        next.closed = Array(((next.closed ?? []) + [id]).suffix(64))
        next.drafts = nil
        next.edit = nil
    }

    func discardPending() {
        guard !sending else { return }
        var next = journal
        next.queue = []
        next.conflict = false
        next.snapshot = nil
        next.drafts = nil
        next.edit = nil
        next.completed = []
        if save(next) { reconcile(); refresh() }
    }

    func send(_ action: WatchAction, side: Int? = nil, interval: Int? = nil, meters: Int? = nil,
              holdWeight: Double? = nil, holdUnit: String? = nil) {
        guard !conflict, !awaitingPhone else { return }
        var request = WatchRequest(id: UUID(), created: .now, action: action, side: side, interval: interval, carryMeters: meters, holdWeight: holdWeight, holdUnit: holdUnit)
        if let target = request.loggedSet,
           target.session != snapshot?.companion?.sessionID || target.step != snapshot?.companion?.step {
            WorkoutDiagnostics.progression.debug("Duplicate or stale set ignored")
            return
        }
        request.acknowledgesPublication = true
        request.exerciseName = snapshot?.companion?.exerciseName
        if case .timed = action, edit?.distanceMeters == 0 { request.clearDistance = true }
        var next = journal
        if case let .start(template, _) = action {
            request.initial = snapshot?.companion?.choices.first { $0.id == template }?.plan?.map { $0.instantiate() }
        }
        let logging: Bool
        switch action {
        case .log, .timed, .measured: logging = true
        default: logging = false
        }
        WorkoutDiagnostics.progression.debug("Action requested \(request.id.uuidString, privacy: .private)")
        if logging && request.created.timeIntervalSince(lastLog) < 0.7 { return }
        if next.snapshot?.project(request) == true {
            request.projected = true
            if logging, let done = next.snapshot?.companion?.movements?.first(where: {
                $0.id == snapshot?.companion?.exerciseID
            })?.last { next.completed.append(done) }
        } else {
            guard pending == nil else { return }
            switch action {
            case .undo, .next: guard reachable else { return }
            case .start: guard reachable, request.initial == nil else { return }
            default: guard snapshot?.companion?.movements == nil else { return }
            }
        }
        if logging, let id = snapshot?.companion?.step?.id {
            next.drafts?[id] = nil
            next.edit = nil
        }
        next.queue.append(request)
        guard save(next) else { return }
        WorkoutDiagnostics.transport.debug("Queued operation \(request.id.uuidString, privacy: .private)")
        if logging {
            lastLog = request.created
            if snapshot?.companion?.haptics != false { WKInterfaceDevice.current().play(.success) }
        }
        reconcile()
        retryPending()
    }

    func resumeSync() {
        guard !storageUnavailable, WCSession.isSupported() else { return }
        let session = WCSession.default
        if !connected { connect(); return }
        guard session.activationState == .activated else { session.activate(); return }
        reachable = session.isReachable
        accept(session.receivedApplicationContext[TrainingSnapshot.key] as? Data, cached: true)
        if pending == nil || conflict { refresh() } else { retryPending() }
    }

    // Only the queue head can be transferred. A delayed copy still targets the original set UUID.
    private func enqueueBackground(_ request: WatchRequest) {
        let session = WCSession.default
        guard request.supportsBackgroundDelivery, session.activationState == .activated,
              !session.outstandingUserInfoTransfers.contains(where: { $0.userInfo["event"] as? String == request.id.uuidString }),
              let data = try? JSONEncoder().encode(request) else { return }
        session.transferUserInfo(["setRequest": data, "event": request.id.uuidString])
    }

    func backgroundReply(_ reply: Data, event: UUID) {
        guard let request = pending, request.id == event else { return }
        if let receipt = try? JSONDecoder().decode(WatchReceipt.self, from: reply), receipt.event == event {
            var next = journal
            next.acknowledgedPublication = max(next.acknowledgedPublication ?? 0, receipt.publication)
            if case let .finish(id, _, _) = request.action { close(id, in: &next) }
            next.queue.removeFirst()
            next.conflict = false
            guard save(next) else { return }
            WorkoutDiagnostics.transport.debug("Background operation acknowledged")
            if pending == nil { refresh() } else { retryPending() }
        } else if reply == Data([0]), !sending {
            var next = journal
            next.conflict = true
            if save(next) { refresh() }
        }
    }

    private func retryLater(_ request: WatchRequest, attempt: Int) {
        syncFailed = true
        enqueueBackground(request)
        guard reachable, attempt < 2 else { return }
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(attempt == 0 ? 2 : 6))
            guard let self, self.pending?.id == request.id, !self.conflict, self.syncFailed else { return }
            self.retryPending(attempt: attempt + 1)
        }
    }

    func retryPending(attempt: Int = 0) {
        guard connected, !sending, let request = pending else { return }
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        guard session.isReachable else { enqueueBackground(request); return }
        guard let data = try? JSONEncoder().encode(request) else { return }
        WorkoutDiagnostics.transport.debug("Sending operation \(request.id.uuidString, privacy: .private)")
        syncFailed = false
        sending = true
        // A suspended session can outlive the reply. Late callbacks must not unlock a newer send.
        let token = UUID()
        sendAttempt = token
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(15))
            guard let self, self.endSend(token) else { return }
            if self.pending?.id == request.id { self.retryLater(request, attempt: attempt) }
            else { self.retryPending() }
        }
        session.sendMessageData(data) { reply in
            Task { @MainActor in
                guard self.endSend(token) else { return }
                guard self.pending?.id == request.id else { self.retryPending(); return }
                var next = self.journal
                let receipt = try? JSONDecoder().decode(WatchReceipt.self, from: reply)
                if let receipt {
                    guard receipt.event == request.id else { self.retryLater(request, attempt: attempt); return }
                    next.acknowledgedPublication = max(next.acknowledgedPublication ?? 0, receipt.publication)
                }
                let published = receipt?.sentAt ?? (try? JSONDecoder().decode(Date.self, from: reply))
                if reply == Data([1]) || published != nil {
                    if let published {
                        self.newest = max(self.newest, published)
                        next.snapshot?.sentAt = self.newest
                    }
                    switch request.action {
                    case let .finish(id, _, _), let .cancelEmpty(id): self.close(id, in: &next)
                    default: break
                    }
                    WorkoutDiagnostics.transport.debug("Operation acknowledged")
                    next.queue.removeFirst()
                    next.conflict = false
                    guard self.save(next) else { return }
                    if self.pending != nil { self.retryPending() }
                    else { self.refresh() }
                } else {
                    next.conflict = reply == Data([0])
                    self.save(next)
                    if next.conflict { self.refresh() } else { self.retryLater(request, attempt: attempt) }
                }
            }
        } errorHandler: { _ in
            Task { @MainActor in
                guard self.endSend(token) else { return }
                guard self.pending?.id == request.id else { self.retryPending(); return }
                self.reachable = WCSession.default.isReachable
                self.retryLater(request, attempt: attempt)
            }
        }
    }

    private func endSend(_ token: UUID) -> Bool {
        guard sendAttempt == token else { return false }
        sendAttempt = nil
        sending = false
        return true
    }

    private func endRefresh(_ token: UUID) -> Bool {
        guard refreshAttempt == token else { return false }
        refreshAttempt = nil
        syncing = false
        return true
    }

    func refresh() {
        guard !syncing, pending == nil || conflict else { return }
        let session = WCSession.default
        reachable = session.activationState == .activated && session.isReachable
        guard reachable else {
            syncFailed = true
            return
        }
        syncing = true
        syncFailed = false
        let token = UUID()
        refreshAttempt = token
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(15))
            guard let self, self.endRefresh(token) else { return }
            self.syncFailed = true
        }
        session.sendMessageData(Data("refresh".utf8)) { data in
            Task { @MainActor in
                guard self.endRefresh(token) else { return }
                self.accept(data, refreshed: true)
            }
        } errorHandler: { _ in
            Task { @MainActor in
                guard self.endRefresh(token) else { return }
                self.syncFailed = true
            }
        }
    }

    private func restore() {
        guard let outbox, FileManager.default.fileExists(atPath: outbox.path) else { return }
        do {
            WorkoutDiagnostics.recovery.info("Restoring Watch journal")
            let data = try Data(contentsOf: outbox)
            if let saved = try? JSONDecoder().decode(Journal.self, from: data) {
                journal = saved
                snapshot = saved.snapshot
                newest = snapshot?.sentAt ?? .distantPast
                WorkoutDiagnostics.recovery.info("Journal restored")
            } else if let legacy = try? JSONDecoder().decode(WatchRequest.self, from: data) {
                journal.queue = [legacy]
            } else {
                throw CocoaError(.fileReadCorruptFile)
            }
        } catch {
            actionFailed = true
            WorkoutDiagnostics.recovery.error("Journal recovery failed")
            storageUnavailable = true
        }
    }

    private var storageUnavailable = false

    func connect() {
        guard !storageUnavailable, !connected, WCSession.isSupported() else { return }
        connected = true
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    func accept(_ data: Data?, cached: Bool = false, refreshed: Bool = false) {
        guard !storageUnavailable else { return }
        guard let data else { return }
        WorkoutDiagnostics.transport.debug("Snapshot received")
        guard let incoming = try? JSONDecoder().decode(TrainingSnapshot.self, from: data) else {
            syncFailed = true
            return
        }
        if let id = incoming.companion?.sessionID, journal.closed?.contains(id) == true { return }
        if let floor = journal.acknowledgedPublication, (incoming.publication ?? -1) < floor { return }
        if let last = snapshot?.publication {
            guard let publication = incoming.publication else { return }
            guard publication >= last else { WorkoutDiagnostics.transport.debug("Stale revision ignored"); return }
            if publication == last && incoming != snapshot { return }
        } else {
            guard (incoming.sentAt ?? .distantPast) >= newest else { return }
        }
        if incoming == snapshot && pending == nil {
            WorkoutDiagnostics.transport.debug("Duplicate snapshot ignored")
            syncFailed = false
            if !cached { receivedAt = Date() }
            return
        }
        guard incoming.companion != nil || snapshot?.companion == nil else { return }
        var next = journal
        if let head = pending, let detail = incoming.companion {
            let terminal = detail.sessionID == nil && detail.endedSessionID != nil &&
                detail.endedSessionID == (snapshot?.companion?.sessionID ?? snapshot?.companion?.endedSessionID)
            // A persisted event is a receipt even if the interactive reply was lost.
            // A phone log of the same stable set wins. Retain conflicting values for review.
            let sameSet = head.loggedSet.map { log in
                log.session == detail.sessionID && detail.completedSetIDs?.contains(log.step.id) == true
            } ?? false
            guard terminal || detail.lastEvent == head.id || sameSet || (conflict && refreshed) else {
                if reachable && !conflict && !sending && !syncFailed { retryPending() }
                return
            }
            if detail.lastEvent != head.id {
                WorkoutDiagnostics.transport.debug("Phone state accepted, pending action retained for review")
                next.review = (next.review ?? []) + [head]
            }
            next.queue.removeFirst()
            next.conflict = false
            if terminal {
                if let ended = detail.endedSessionID, snapshot?.companion?.sessionID == nil { close(ended, in: &next) }
                next.review = (next.review ?? []) + next.queue
                next.queue.removeAll()
            }
            if !next.queue.isEmpty {
                // Preserve the already projected tail until its own durable receipts arrive.
                next.acknowledgedPublication = max(next.acknowledgedPublication ?? 0, incoming.publication ?? 0)
                if save(next) { retryPending() }
                return
            }
        }
        newest = incoming.sentAt ?? .distantPast
        if snapshot?.companion?.step?.id != incoming.companion?.step?.id ||
            snapshot?.companion?.step?.revision != incoming.companion?.step?.revision ||
            snapshot?.companion?.unit != incoming.companion?.unit {
            next.edit = nil
        }
        if snapshot?.companion?.unit != incoming.companion?.unit { next.drafts = nil }
        if snapshot?.companion?.sessionID != incoming.companion?.sessionID {
            if let prior = snapshot?.companion?.sessionID { close(prior, in: &next) }
            WorkoutDiagnostics.state.debug("Workout session changed")
            next.completed = []
            next.drafts = nil
        }
        next.snapshot = incoming
        if incoming.companion?.paused == true { next.snapshot?.active = nil }
        guard save(next) else { return }
        // Keep a bounded receipt window across relaunches, including the previous single receipt.
        let defaults = UserDefaults.standard
        var receipts = defaults.stringArray(forKey: "recentAwardAlerts") ?? []
        if let last = defaults.string(forKey: "lastAwardAlert"), !receipts.contains(last) {
            receipts.append(last)
        }
        if let id = incoming.companion?.alertID, let text = incoming.companion?.alertText,
           !receipts.contains(id.uuidString) {
            receipts.append(id.uuidString)
            defaults.set(Array(receipts.suffix(32)), forKey: "recentAwardAlerts")
            defaults.set(id.uuidString, forKey: "lastAwardAlert")
            notice = text
            if !cached && incoming.companion?.sessionID == nil && incoming.companion?.haptics != false {
                WKInterfaceDevice.current().play(.success)
            }
        }
        WorkoutDiagnostics.recovery.debug("Reconciled revision \(incoming.publication ?? 0)")
        reconcile()
        syncFailed = false
        if !cached { receivedAt = Date() }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        guard let reply = userInfo["setReply"] as? Data, let key = userInfo["event"] as? String,
              let event = UUID(uuidString: key) else { return }
        Task { @MainActor in self.backgroundReply(reply, event: event) }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData messageData: Data,
                             replyHandler: @escaping (Data) -> Void) {
        guard (try? JSONDecoder().decode(TrainingSnapshot.self, from: messageData)) != nil else {
            replyHandler(Data([0]))
            return
        }
        Task { @MainActor in
            self.accept(messageData)
            let incoming = try? JSONDecoder().decode(TrainingSnapshot.self, from: messageData)
            replyHandler(self.pending == nil && self.snapshot == incoming ? Data([1]) : Data([2]))
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let online = session.isReachable
        Task { @MainActor in
            self.reachable = online
            if online { self.resumeSync() }
        }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        guard activationState == .activated else {
            Task { @MainActor in self.syncFailed = true; self.connected = false }
            return
        }
        let data = session.receivedApplicationContext[TrainingSnapshot.key] as? Data
        Task { @MainActor in
            self.reachable = session.isReachable
            self.accept(data, cached: true)
            if self.pending != nil && !self.conflict { self.retryPending() } else if session.isReachable { self.refresh() }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        let data = applicationContext[TrainingSnapshot.key] as? Data
        Task { @MainActor in self.accept(data) }
    }
}
