import Foundation
import os.log

/// Centralized logging service for the app
actor AppLogger {
    static let shared = AppLogger()

    enum LogLevel: String {
        case debug = "🔵 DEBUG"
        case info = "🟢 INFO"
        case warning = "🟡 WARNING"
        case error = "🔴 ERROR"

        var osLogType: OSLogType {
            switch self {
            case .debug: return .debug
            case .info: return .info
            case .warning: return .default
            case .error: return .error
            }
        }
    }

    private let osLog = OSLog(subsystem: "com.dharani.gym", category: "App")
    private var logEntries: [(timestamp: Date, level: LogLevel, message: String)] = []

    func log(
        _ message: String,
        level: LogLevel = .info,
        file: String = #fileID,
        function: String = #function,
        line: Int = #line
    ) {
        let timestamp = Date()
        let formattedMessage = "[\(file):\(line)] \(function) - \(message)"

        // Log to os_log
        os_log("%{public}@", log: osLog, type: level.osLogType, formattedMessage)

        // Store in memory (keep last 200 entries)
        let entry = (timestamp: timestamp, level: level, message: formattedMessage)
        logEntries.append(entry)
        if logEntries.count > 200 {
            logEntries.removeFirst()
        }

        // Also print in debug builds
        #if DEBUG
        print("\(level.rawValue) \(timestamp.formatted()) \(formattedMessage)")
        #endif
    }

    func getLogHistory() -> [(timestamp: Date, level: LogLevel, message: String)] {
        logEntries
    }

    func clearHistory() {
        logEntries.removeAll()
    }
}
