import Foundation

/// Centralized error type for the app with user-facing messages
enum AppError: LocalizedError, Identifiable {
    case modelContainerFailure(String)
    case imageSaveFailed(String)
    case imageLoadFailed(String)
    case importFailed(String)
    case exportFailed(String)
    case mediaDirectoryError(String)
    case unknown(String)

    var id: String {
        UUID().uuidString
    }

    var errorDescription: String? {
        switch self {
        case .modelContainerFailure(let details):
            return "Unable to initialize database: \(details)"
        case .imageSaveFailed(let details):
            return "Failed to save image: \(details)"
        case .imageLoadFailed(let details):
            return "Failed to load image: \(details)"
        case .importFailed(let details):
            return "Import failed: \(details)"
        case .exportFailed(let details):
            return "Export failed: \(details)"
        case .mediaDirectoryError(let details):
            return "Media directory error: \(details)"
        case .unknown(let details):
            return "An error occurred: \(details)"
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .modelContainerFailure:
            return "Please restart the app. If the problem persists, try deleting and reinstalling."
        case .imageSaveFailed:
            return "Check if you have enough storage space available."
        case .imageLoadFailed:
            return "The image may be corrupted or the URL may be invalid."
        case .importFailed:
            return "Please check the file format and try again."
        case .exportFailed:
            return "Please try again or check your storage space."
        case .mediaDirectoryError:
            return "Please ensure you have storage permissions."
        case .unknown:
            return "Please try again or restart the app."
        }
    }
}

/// Centralized error manager for handling and logging errors
actor ErrorManager {
    static let shared = ErrorManager()

    private(set) var lastError: AppError?
    private var errorHistory: [AppError] = []

    func capture(_ error: AppError) {
        lastError = error
        errorHistory.append(error)
        // Keep only last 50 errors in history
        if errorHistory.count > 50 {
            errorHistory.removeFirst()
        }
        Task {
            await AppLogger.shared.log("Error captured: \(error.errorDescription ?? "Unknown")", level: .error)
        }
    }

    func clear() {
        lastError = nil
    }

    func getHistory() -> [AppError] {
        errorHistory
    }
}
