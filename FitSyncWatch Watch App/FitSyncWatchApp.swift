import SwiftUI
import WatchConnectivity

@main
struct FitSyncWatchApp: App {
    @State private var receiver = TrainingReceiver()

    var body: some Scene {
        WindowGroup {
            ContentView(receiver: receiver)
                .task { receiver.connect() }
        }
    }
}

@MainActor
@Observable
final class TrainingReceiver: NSObject, WCSessionDelegate {
    private(set) var snapshot: TrainingSnapshot?

    private(set) var syncing = false
    private(set) var syncFailed = false
    private(set) var receivedAt: Date?

    func refresh() {
        guard !syncing else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable else {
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
        session.delegate = self
        session.activate()
    }

    private func accept(_ data: Data?, cached: Bool = false) {
        guard let data else { return }
        guard let incoming = try? JSONDecoder().decode(TrainingSnapshot.self, from: data) else {
            syncFailed = true
            return
        }
        guard (incoming.sentAt ?? .distantPast) >= (snapshot?.sentAt ?? .distantPast) else { return }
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
        if session.isReachable { Task { @MainActor in self.refresh() } }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        guard activationState == .activated else {
            Task { @MainActor in self.syncFailed = true }
            return
        }
        let data = session.receivedApplicationContext[TrainingSnapshot.key] as? Data
        Task { @MainActor in
            self.accept(data, cached: true)
            if session.isReachable { self.refresh() }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        let data = applicationContext[TrainingSnapshot.key] as? Data
        Task { @MainActor in self.accept(data) }
    }
}
