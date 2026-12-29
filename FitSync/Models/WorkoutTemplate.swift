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

    func duplicate(title: String) -> WorkoutTemplate {
        let copy = WorkoutTemplate(title: title, notes: notes)
        for source in sortedItems {
            let item = TemplateItem(order: source.order, defaultSets: source.defaultSets, defaultReps: source.defaultReps)
            item.targetSeconds = source.targetSeconds
            item.restSeconds = source.restSeconds
            item.perSide = source.perSide
            item.exercise = source.exercise
            copy.items.append(item)
        }
        return copy
    }

    var sortedItems: [TemplateItem] {
        items.sorted { $0.order < $1.order }
    }
}

// Keep seed state in the same store and transaction as the starter library.
@Model
final class LibrarySeed {
    var key: String

    init(_ key: String) {
        self.key = key
    }

    static func contains(_ key: String, in context: ModelContext) throws -> Bool {
        try context.fetchCount(FetchDescriptor<LibrarySeed>(predicate: #Predicate { $0.key == key })) > 0
    }
}

@MainActor
enum LibraryWrite {
    static func save(in context: ModelContext, changes: () throws -> Void) throws {
        // Keep unrelated edits outside the rollback boundary.
        if context.hasChanges { try context.save() }
        do {
            try changes()
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}

// Snapshot presentation data so a dismissed alert never reads a deleted model.
@MainActor
final class LibraryDeletion {
    private enum Target {
        case plan(PersistentIdentifier)
        case template(PersistentIdentifier)
    }

    private let target: Target
    let title: String
    let isActive: Bool
    private var pending = true

    private init(_ target: Target, title: String, isActive: Bool = false) {
        self.target = target
        self.title = title
        self.isActive = isActive
    }

    static func plan(_ plan: WorkoutPlan) -> LibraryDeletion {
        LibraryDeletion(.plan(plan.persistentModelID), title: plan.title, isActive: plan.isActive)
    }

    static func template(_ template: WorkoutTemplate) -> LibraryDeletion {
        LibraryDeletion(.template(template.persistentModelID), title: template.title)
    }

    func cancel() {
        pending = false
    }

    func perform(in context: ModelContext) throws {
        guard pending else { return }
        pending = false
        try LibraryWrite.save(in: context) {
            switch target {
            case .template(let id):
                let query = FetchDescriptor<WorkoutTemplate>(predicate: #Predicate { $0.persistentModelID == id })
                guard let template = try context.fetch(query).first else { return }
                let sessions = FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.template?.persistentModelID == id })
                for session in try context.fetch(sessions) {
                    session.savedWorkoutName = title
                    session.template = nil
                }
                context.delete(template)
            case .plan(let id):
                let query = FetchDescriptor<WorkoutPlan>(predicate: #Predicate { $0.persistentModelID == id })
                guard let plan = try context.fetch(query).first else { return }
                let planID = plan.id
                let sessions = FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.sourcePlanId == planID })
                let days = plan.weeks.flatMap(\.days)
                for session in try context.fetch(sessions) {
                    // Retain source IDs for history, awards and backup matching.
                    session.savedWorkoutName = days.first { $0.id == session.sourcePlanDayId }?.label ?? title
                }
                context.delete(plan)
            }
        }
    }
}
