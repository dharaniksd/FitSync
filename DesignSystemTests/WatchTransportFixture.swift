import OSLog
// Compiled only inside run-watch.sh's disposable macOS package.
import Foundation
import Observation

protocol WCSessionDelegate {}
enum WCSessionActivationState { case activated }

@MainActor final class WCSession {
    static let `default` = WCSession()
    static func isSupported() -> Bool { true }
    weak var delegate: TrainingReceiver?
    let activationState = WCSessionActivationState.activated
    var isReachable = false
    struct Transfer { let userInfo: [String: Any] }
    var outstandingUserInfoTransfers: [Transfer] = []
    var receivedApplicationContext: [String: Any] = [:]
    func transferUserInfo(_ info: [String: Any]) { outstandingUserInfoTransfers.append(Transfer(userInfo: info)) }
    var requests: [WatchRequest] = []
    var reply: ((Data) -> Void)?
    func activate() {}
    func sendMessageData(_ data: Data, replyHandler: @escaping (Data) -> Void, errorHandler: @escaping (Error) -> Void) {
        guard let request = try? JSONDecoder().decode(WatchRequest.self, from: data) else { return }
        requests.append(request)
        reply = replyHandler
    }
}

@MainActor struct WKInterfaceDevice {
    static var feedbackCount = 0
    enum Feedback { case success }
    static func current() -> Self { Self() }
    func play(_ feedback: Feedback) { Self.feedbackCount += 1 }
}
