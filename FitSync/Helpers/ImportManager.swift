import Foundation
import SwiftData
import SwiftUI

@MainActor
final class ImportManager: ObservableObject {
    static let shared = ImportManager()

    enum ImportError: Error, LocalizedError {
        case invalidURL
        case network(Error)
        case decoding(Error)
        case missingData

        var errorDescription: String? {
            switch self {
            case .invalidURL: return "Invalid URL"
            case .network(let e): return "Network error: \(e.localizedDescription)"
            case .decoding(let e): return "Decoding error: \(e.localizedDescription)"
            case .missingData: return "Remote data was missing or empty"
            }
        }
    }

    struct RemoteExercise: Codable {
        var name: String
        var primaryMuscle: String?
        var equipment: String?
        var instructions: String?
        var defaultSets: Int?
        var defaultReps: Int?
        var durationSeconds: Int?
        var restSeconds: Int?
    }

    struct RemotePlan: Codable {
        var title: String
        var notes: String?
        var exercises: [RemoteExercise]
    }

    // Simple preset plans (including the user's 5-day program)
    lazy var presets: [RemotePlan] = [
        RemotePlan(
            title: "5-Day Split: Chest/Back/Legs/Shoulders/Cardio",
            notes: "Imported preset — 5-day program",
            exercises: [
                RemoteExercise(name: "Bench Press", primaryMuscle: "Chest", equipment: "Barbell", instructions: "3x10" , defaultSets: 3, defaultReps: 10),
                RemoteExercise(name: "Incline Dumbbell Press", primaryMuscle: "Chest", equipment: "Dumbbell", instructions: "3x10", defaultSets: 3, defaultReps: 10),
                RemoteExercise(name: "Chest Fly", primaryMuscle: "Chest", equipment: "Dumbbell", instructions: "3x12", defaultSets: 3, defaultReps: 12),
                RemoteExercise(name: "Tricep Pushdown", primaryMuscle: "Triceps", equipment: "Cable", instructions: "3x12", defaultSets: 3, defaultReps: 12),
                RemoteExercise(name: "Dips", primaryMuscle: "Triceps", equipment: "Bodyweight", instructions: "3x8", defaultSets: 3, defaultReps: 8),

                RemoteExercise(name: "Lat Pulldown", primaryMuscle: "Back", equipment: "Cable", instructions: "3x10", defaultSets: 3, defaultReps: 10),
                RemoteExercise(name: "Seated Row", primaryMuscle: "Back", equipment: "Cable", instructions: "3x10", defaultSets: 3, defaultReps: 10),
                RemoteExercise(name: "Deadlift", primaryMuscle: "Hamstrings", equipment: "Barbell", instructions: "3x8", defaultSets: 3, defaultReps: 8),
                RemoteExercise(name: "Barbell Curl", primaryMuscle: "Biceps", equipment: "Barbell", instructions: "3x10", defaultSets: 3, defaultReps: 10),
                RemoteExercise(name: "Hammer Curl", primaryMuscle: "Biceps", equipment: "Dumbbell", instructions: "3x12", defaultSets: 3, defaultReps: 12),

                RemoteExercise(name: "Treadmill (Cardio)", primaryMuscle: "Cardio", equipment: "Cardio", instructions: "20-30 minutes", defaultSets: 1, durationSeconds: 1200),
                RemoteExercise(name: "Cycling (Cardio)", primaryMuscle: "Cardio", equipment: "Cardio", instructions: "10 minutes", defaultSets: 1, durationSeconds: 600),
                RemoteExercise(name: "Plank", primaryMuscle: "Core", equipment: "Bodyweight", instructions: "3x30-60s", defaultSets: 3, durationSeconds: 30),
                RemoteExercise(name: "Leg Raises", primaryMuscle: "Core", equipment: "Bodyweight", instructions: "3x12", defaultSets: 3, defaultReps: 12),
                RemoteExercise(name: "Russian Twist", primaryMuscle: "Core", equipment: "Bodyweight", instructions: "3x20", defaultSets: 3, defaultReps: 20),

                RemoteExercise(name: "Barbell Back Squat", primaryMuscle: "Quadriceps", equipment: "Barbell", instructions: "3x10", defaultSets: 3, defaultReps: 10),
                RemoteExercise(name: "Leg Press", primaryMuscle: "Quadriceps", equipment: "Machine", instructions: "3x12", defaultSets: 3, defaultReps: 12),
                RemoteExercise(name: "Lunges", primaryMuscle: "Quadriceps", equipment: "Bodyweight", instructions: "3x10 each leg", defaultSets: 3, defaultReps: 10),
                RemoteExercise(name: "Leg Curl", primaryMuscle: "Hamstrings", equipment: "Machine", instructions: "3x12", defaultSets: 3, defaultReps: 12),
                RemoteExercise(name: "Calf Raises", primaryMuscle: "Calves", equipment: "Bodyweight", instructions: "3x15", defaultSets: 3, defaultReps: 15),

                RemoteExercise(name: "Overhead Press", primaryMuscle: "Shoulders", equipment: "Barbell", instructions: "3x10", defaultSets: 3, defaultReps: 10),
                RemoteExercise(name: "Lateral Raise", primaryMuscle: "Shoulders", equipment: "Dumbbell", instructions: "3x12", defaultSets: 3, defaultReps: 12),
                RemoteExercise(name: "Front Raise", primaryMuscle: "Shoulders", equipment: "Dumbbell", instructions: "3x12", defaultSets: 3, defaultReps: 12),
                RemoteExercise(name: "Shrugs", primaryMuscle: "Traps", equipment: "Barbell", instructions: "3x12", defaultSets: 3, defaultReps: 12),
                RemoteExercise(name: "Bicycle Crunch", primaryMuscle: "Core", equipment: "Bodyweight", instructions: "3x20", defaultSets: 3, defaultReps: 20)
            ]
        )
    ]

    private init() {}

    // Import a remote JSON plan by URL. The JSON must match the RemotePlan structure.
    private final class DirectDownload: NSObject, URLSessionTaskDelegate {
        nonisolated func urlSession(_ session: URLSession, task: URLSessionTask,
                                    willPerformHTTPRedirection response: HTTPURLResponse,
                                    newRequest request: URLRequest,
                                    completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }

    func preview(from urlString: String) async -> Result<RemotePlan, ImportError> {
        guard let url = URL(string: urlString), url.scheme?.lowercased() == "https", url.host != nil,
              url.user == nil, url.password == nil else { return .failure(.invalidURL) }

        do {
            let session = URLSession(configuration: .ephemeral, delegate: DirectDownload(), delegateQueue: nil)
            defer { session.invalidateAndCancel() }
            let (bytes, response) = try await session.bytes(from: url)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  response.expectedContentLength <= FitExchange.Limits.bytes else { throw URLError(.badServerResponse) }
            var data = Data()
            for try await byte in bytes {
                if data.count >= FitExchange.Limits.bytes { throw URLError(.dataLengthExceedsMaximum) }
                data.append(byte)
            }
            try Task.checkCancellation()
            guard !data.isEmpty else { return .failure(.missingData) }
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  Set(object.keys).isSubset(of: ["title", "notes", "exercises"]),
                  let entries = object["exercises"] as? [[String: Any]],
                  entries.allSatisfy({ Set($0.keys).isSubset(of: ["name", "primaryMuscle", "equipment", "instructions",
                                                                 "defaultSets", "defaultReps", "durationSeconds", "restSeconds"]) }) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            let plan = try JSONDecoder().decode(RemotePlan.self, from: data)
            guard (1...100).contains(plan.exercises.count), (1...160).contains(plan.title.count),
                  plan.exercises.allSatisfy({ (1...160).contains($0.name.count) }) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            return .success(plan)
        } catch let e as DecodingError {
            return .failure(.decoding(e))
        } catch {
            return .failure(.network(error))
        }
    }

    // Use a preset plan and insert into the context
    func importPreset(_ plan: RemotePlan, into context: ModelContext) async -> Result<Void, ImportError> {
        do {
            try await insert(plan: plan, into: context)
            return .success(())
        } catch {
            return .failure(.network(error))
        }
    }

    // Insert helper
    private func insert(plan: RemotePlan, into context: ModelContext) async throws {
        // Ensure on main actor and model context is available
        try await MainActor.run {
            let context = ModelContext(context.container)
            context.autosaveEnabled = false
            let templates = try context.fetch(FetchDescriptor<WorkoutTemplate>())
            guard (1...100).contains(plan.exercises.count), !ExerciseRegistry.normalize(plan.title).isEmpty,
                  !templates.contains(where: { ExerciseRegistry.normalize($0.title) == ExerciseRegistry.normalize(plan.title) }) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            // Create template
            let template = WorkoutTemplate(title: plan.title, notes: plan.notes ?? "")
            context.insert(template)

            // For each exercise, either find existing or create new Exercise
            var existing = try context.fetch(FetchDescriptor<Exercise>())
            func find(_ name: String) -> Exercise? { ExerciseRegistry.resolve(name, in: existing) }

            for (index, re) in plan.exercises.enumerated() {
                let exercise: Exercise
                guard !ExerciseRegistry.key(re.name).isEmpty, (1...50).contains(re.defaultSets ?? 3),
                      (1...10000).contains(re.defaultReps ?? 10) else { throw CocoaError(.fileReadCorruptFile) }
                if let found = find(re.name) {
                    if let hint = re.equipment, !hint.isEmpty, !ExerciseRegistry.compatibleEquipment(hint, with: found.equipment) {
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    exercise = found
                } else {
                    guard !existing.contains(where: { ExerciseRegistry.key($0.name) == ExerciseRegistry.key(re.name) }) else { throw CocoaError(.fileReadCorruptFile) }
                    exercise = Exercise(name: re.name, primaryMuscle: re.primaryMuscle ?? "", equipment: re.equipment ?? "", instructions: re.instructions ?? "", isUserCreated: true)
                    existing.append(exercise)
                    context.insert(exercise)
                }

                guard exercise.tracking.timed == (re.durationSeconds != nil),
                      (1...43200).contains(re.durationSeconds ?? 1), (0...7200).contains(re.restSeconds ?? 0),
                      re.durationSeconds == nil || re.defaultReps == nil else { throw CocoaError(.fileReadCorruptFile) }
                let item = TemplateItem(order: index, defaultSets: re.defaultSets ?? 3, defaultReps: re.durationSeconds == nil ? re.defaultReps ?? 10 : 0)
                item.targetSeconds = re.durationSeconds
                item.restSeconds = re.restSeconds
                item.template = template
                item.exercise = exercise
                context.insert(item)
            }

            try context.save()
        }
    }
}
