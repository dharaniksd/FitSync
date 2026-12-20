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

                RemoteExercise(name: "Treadmill (Cardio)", primaryMuscle: "Cardio", equipment: "Cardio", instructions: "20-30 minutes", defaultSets: 1, defaultReps: 20),
                RemoteExercise(name: "Cycling (Cardio)", primaryMuscle: "Cardio", equipment: "Cardio", instructions: "10 minutes", defaultSets: 1, defaultReps: 10),
                RemoteExercise(name: "Plank", primaryMuscle: "Core", equipment: "Bodyweight", instructions: "3x30-60s", defaultSets: 3, defaultReps: 30),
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
    func importPlan(from urlString: String, into context: ModelContext) async -> Result<Void, ImportError> {
        guard let url = URL(string: urlString) else { return .failure(.invalidURL) }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard !data.isEmpty else { return .failure(.missingData) }
            let decoder = JSONDecoder()
            let plan = try decoder.decode(RemotePlan.self, from: data)
            try await insert(plan: plan, into: context)
            return .success(())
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
        await MainActor.run {
            // Create template
            let template = WorkoutTemplate(title: plan.title, notes: plan.notes ?? "")
            context.insert(template)

            // For each exercise, either find existing or create new Exercise
            let existing = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
            func find(_ name: String) -> Exercise? { existing.first { $0.name == name } }

            for (index, re) in plan.exercises.enumerated() {
                let exercise: Exercise
                if let found = find(re.name) {
                    exercise = found
                } else {
                    exercise = Exercise(name: re.name, primaryMuscle: re.primaryMuscle ?? "", equipment: re.equipment ?? "", instructions: re.instructions ?? "", isUserCreated: false)
                    context.insert(exercise)
                }

                let item = TemplateItem(order: index, defaultSets: re.defaultSets ?? 3, defaultReps: re.defaultReps ?? 10)
                item.template = template
                item.exercise = exercise
                context.insert(item)
            }

            try? context.save()
        }
    }
}
