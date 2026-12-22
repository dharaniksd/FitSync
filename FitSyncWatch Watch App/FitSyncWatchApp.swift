import SwiftUI
import WatchConnectivity
import WatchKit

@MainActor
final class WatchRecoveryDelegate: NSObject, WKApplicationDelegate {
    func handleActiveWorkoutRecovery() {
        Task { await WatchHealthWorkout.shared.recover() }
    }
}

@main
struct FitSyncWatchApp: App {
    @State private var receiver = TrainingReceiver()
    @WKApplicationDelegateAdaptor(WatchRecoveryDelegate.self) private var recovery
    @State private var live = WatchHealthWorkout.shared

    var body: some Scene {
        WindowGroup {
            ContentView(receiver: receiver)
                .environment(live)
                .task { receiver.connect(); await live.recover() }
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
        let result = TrainingReceiver()
        result.snapshot = snapshot
        result.reachable = online
        return result
    }
    #endif

    private static var outbox: URL {
        URL.documentsDirectory.appendingPathComponent("pending-set.json")
    }
    private(set) var pending: WatchRequest?
    private(set) var conflict = false
    private(set) var notice: String?

    func discardPending() {
        do {
            if FileManager.default.fileExists(atPath: Self.outbox.path) { try FileManager.default.removeItem(at: Self.outbox) }
            pending = nil
            conflict = false
        } catch { actionFailed = true }
    }

    func send(_ action: WatchAction) {
        guard !sending, pending == nil else { return }
        let request = WatchRequest(id: UUID(), created: .now, action: action)
        switch action {
        case .log, .timed, .measured:
            do {
                try JSONEncoder().encode(request).write(to: Self.outbox, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
                pending = request
            } catch { actionFailed = true; return }
        default: break
        }
        deliver(request)
    }

    func retryPending() {
        guard let pending else { return }
        deliver(pending)
    }

    private func deliver(_ request: WatchRequest) {
        guard !sending else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable,
              let data = try? JSONEncoder().encode(request) else {
            reachable = false
            actionFailed = pending == nil
            return
        }
        sending = true
        session.sendMessageData(data) { reply in
            Task { @MainActor in
                self.sending = false
                if reply == Data([1]) {
                    if self.pending?.id == request.id { self.discardPending() }
                    if self.snapshot?.companion?.haptics != false {
                        switch request.action {
                        case .finish: WKInterfaceDevice.current().play(.success)
                        case .log, .timed, .measured:
                            WKInterfaceDevice.current().play(self.snapshot?.companion?.step?.number == self.snapshot?.companion?.totalSets ? .success : .click)
                        default: break
                        }
                    }
                } else if self.pending != nil {
                    self.conflict = reply == Data([0])
                } else { self.actionFailed = true }
                self.refresh()
            }
        } errorHandler: { _ in
            Task { @MainActor in
                self.sending = false
                self.actionFailed = self.pending == nil
                self.reachable = WCSession.default.isReachable
            }
        }
    }

    func refresh() {
        guard !syncing else { return }
        let session = WCSession.default
        reachable = session.activationState == .activated && session.isReachable
        guard reachable else {
            syncFailed = true
            return
        }
        syncing = true
        syncFailed = false
        session.sendMessageData(Data("refresh".utf8)) { data in
            Task { @MainActor in
                self.syncing = false
                self.accept(data)
            }
        } errorHandler: { _ in
            Task { @MainActor in
                self.syncing = false
                self.syncFailed = true
            }
        }
    }

    func connect() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        if let data = try? Data(contentsOf: Self.outbox) {
            pending = try? JSONDecoder().decode(WatchRequest.self, from: data)
            if pending == nil { actionFailed = true }
        }
        session.delegate = self
        session.activate()
    }

    func accept(_ data: Data?, cached: Bool = false) {
        guard let data else { return }
        guard let incoming = try? JSONDecoder().decode(TrainingSnapshot.self, from: data) else {
            syncFailed = true
            return
        }
        guard (incoming.sentAt ?? .distantPast) >= (snapshot?.sentAt ?? .distantPast) else { return }
        if let id = incoming.companion?.alertID, let text = incoming.companion?.alertText,
           UserDefaults.standard.string(forKey: "lastAwardAlert") != id.uuidString {
            UserDefaults.standard.set(id.uuidString, forKey: "lastAwardAlert")
            notice = text
            if !cached && incoming.companion?.haptics != false { WKInterfaceDevice.current().play(.success) }
        }
        snapshot = incoming
        syncFailed = false
        if !cached { receivedAt = Date() }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessageData messageData: Data,
                             replyHandler: @escaping (Data) -> Void) {
        guard (try? JSONDecoder().decode(TrainingSnapshot.self, from: messageData)) != nil else {
            replyHandler(Data([0]))
            return
        }
        Task { @MainActor in self.accept(messageData) }
        replyHandler(Data([1]))
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let online = session.isReachable
        Task { @MainActor in
            self.reachable = online
            if online { self.retryPending(); self.refresh() }
        }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        guard activationState == .activated else {
            Task { @MainActor in self.syncFailed = true }
            return
        }
        let data = session.receivedApplicationContext[TrainingSnapshot.key] as? Data
        Task { @MainActor in
            self.reachable = session.isReachable
            self.accept(data, cached: true)
            if session.isReachable { self.retryPending(); self.refresh() }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        let data = applicationContext[TrainingSnapshot.key] as? Data
        Task { @MainActor in self.accept(data) }
    }
}
