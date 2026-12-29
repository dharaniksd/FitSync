import Foundation
import SwiftData

@MainActor
class ExercisesViewModel: ObservableObject {
    @Published var searchText = ""
    @Published var selectedMuscle: String = "All"
    @Published var isEditing = false
    @Published var exportText: String?
    @Published var appError: AppError?

    private let modelContext: ModelContext
    private var exercises: [Exercise]

    init(modelContext: ModelContext, exercises: [Exercise]) {
        self.modelContext = modelContext
        self.exercises = exercises
    }

    // MARK: - Computed Properties

    var muscles: [String] {
        let all = exercises.map { $0.primaryMuscle }.filter { !$0.isEmpty }
        return ["All"] + Array(Set(all)).sorted()
    }

    var filtered: [Exercise] {
        exercises.filter { ex in
            let matchesMuscle = selectedMuscle == "All" || ex.primaryMuscle == selectedMuscle
            let matchesSearch = searchText.isEmpty
                || ex.name.localizedCaseInsensitiveContains(searchText)
                || ex.primaryMuscle.localizedCaseInsensitiveContains(searchText)
            return matchesMuscle && matchesSearch
        }
    }

    // MARK: - Actions

    func updateExercises(_ newExercises: [Exercise]) {
        self.exercises = newExercises
    }

    func deleteExercise(_ exercise: Exercise) {
        let id = exercise.id
        do {
            try ExerciseRegistry.removeCustom(exercise, in: modelContext)
            exercises.removeAll { $0.id == id }
        } catch {
            appError = .unknown(error.localizedDescription)
        }
    }

    func exportExercises() {
        let list = filtered.map { ex in
            "• \(ex.name) [\(ex.primaryMuscle)] – \(ex.equipment)\n  \(ex.instructions)"
        }.joined(separator: "\n\n")
        let text = "The Fit Forge - Exercises Export\n\(Date().formatted())\n\n\(list)"
        self.exportText = text
        Task {
            await AppLogger.shared.log(.exerciseExported, level: .info)
        }
    }

    func addExercise(_ exercise: Exercise) {
        exercises.append(exercise)
        Task {
            await AppLogger.shared.log(.exerciseAdded, level: .info)
        }
    }
}
