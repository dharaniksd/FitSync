import Foundation
import SwiftData

@Model
final class WorkoutTemplate {
    var id: UUID
    var title: String
    var notes: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade) var items: [TemplateItem]

    init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.createdAt = createdAt
        self.items = []
    }

    var sortedItems: [TemplateItem] {
        items.sorted { $0.order < $1.order }
    }
}
