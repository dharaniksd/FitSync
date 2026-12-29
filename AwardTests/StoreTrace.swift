import Foundation
import SwiftData

// Compiled only into the temporary host package. Never log model descriptions or user fields.
enum StoreTrace {
    static let root = ProcessInfo.processInfo.environment["FITSYNC_CAPTURE_ROOT"].map {
        URL(fileURLWithPath: $0, isDirectory: true)
    }

    static func folder() -> URL {
        (root ?? FileManager.default.temporaryDirectory).appendingPathComponent(UUID().uuidString)
    }

    static func finish(_ folder: URL) throws {
        if root == nil {
            try FileManager.default.removeItem(at: folder)
        } else {
            event("fixture scope ending \(folder.lastPathComponent)")
        }
    }

    static func event(_ details: @autoclosure () -> String) {
        guard root != nil else { return }
        let prefix = "STORE pid=\(ProcessInfo.processInfo.processIdentifier) t=\(DispatchTime.now().uptimeNanoseconds)"
        FileHandle.standardError.write(Data("\(prefix) \(details())\n".utf8))
    }

    static func identity(_ context: ModelContext) -> String {
        let container = context.container
        let folder = container.configurations.first?.url.deletingLastPathComponent().lastPathComponent ?? "memory"
        return "store=\(folder) container=\(ObjectIdentifier(container)) context=\(ObjectIdentifier(context))"
    }

    @MainActor static func opened(_ container: ModelContainer, test: String) {
        guard root != nil else { return }
        let edges = container.schema.entities.flatMap { entity in
            entity.relationships.map { "\(entity.name).\($0.name)=\($0.inverseName ?? "-")" }
        }.sorted()
        event("open \(identity(container.mainContext)) autosave=\(container.mainContext.autosaveEnabled) test=\(test) inverses=\(edges)")
    }

    static func inspect(_ context: ModelContext, _ stage: String) {
        guard root != nil else { return }
        do {
            let parents = try context.fetch(FetchDescriptor<WorkoutSession>())
            let movements = try context.fetch(FetchDescriptor<SessionExercise>())
            let sets = try context.fetch(FetchDescriptor<SetEntry>())
            event("\(stage) \(identity(context)) parents=\(parents.count) children=\(movements.count) sets=\(sets.count)")
            for row in parents {
                event("parent=\(row.id) finished=\(row.isFinished) movements=\(row.sortedExercises.map(\.id))")
            }
            // Compare references against live rows only. The historical probe crashed
            // when it read the ID through an invalidated child.session after discard.
            for child in movements {
                let liveParent = parents.first { $0 === child.session }?.id
                event("inverse=\(String(describing: liveParent)) child=\(child.id) exercise=\(String(describing: child.exercise?.id)) sets=\(child.sortedSets.map(\.id))")
            }
        } catch {
            event("\(stage) fetch error=\((error as NSError).code)")
        }
    }
}

extension ModelContext {
    func tracedSave(file: String = #fileID, line: Int = #line) throws {
        let tag = "\(file):\(line) \(StoreTrace.identity(self))"
        StoreTrace.event("save start \(tag) inserted=\(insertedModelsArray.count) deleted=\(deletedModelsArray.count)")
        do {
            try save()
            StoreTrace.event("save complete \(tag)")
        } catch {
            StoreTrace.event("save failed \(tag) code=\((error as NSError).code)")
            throw error
        }
    }
}
