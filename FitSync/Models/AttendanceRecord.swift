import Foundation
import SwiftData

@Model
final class AttendanceRecord {
    var date: Date
    var isAttended: Bool
    var sessionId: String?
    var notes: String = ""
    var duration: TimeInterval = 0
    
    init(
        date: Date,
        isAttended: Bool,
        sessionId: String? = nil,
        notes: String = "",
        duration: TimeInterval = 0
    ) {
        self.date = date
        self.isAttended = isAttended
        self.sessionId = sessionId
        self.notes = notes
        self.duration = duration
    }
}
