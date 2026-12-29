import SwiftUI
import SwiftData

// MARK: - ImportExercisesView
// Lets the user import exercises by:
//  1. Pasting plain text  (one exercise per line: Name, Muscle, Equipment)
//  2. Pasting JSON array  [{"name":"...","muscle":"...","equipment":"...","instructions":"..."}]

struct ImportExercisesView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var inputText = ""
    @State private var isImporting = false
    @State private var resultMessage: String?
    @State private var importedCount = 0
    @State private var showResult = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Paste exercise data below.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("**Plain text** — one per line:\nName, Muscle, Equipment\n\n**JSON** — array of objects:\n[{\"name\":\"…\",\"muscle\":\"…\",\"equipment\":\"…\",\"instructions\":\"…\"}]")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Paste Data") {
                    TextEditor(text: $inputText)
                        .font(.system(.body, design: .monospaced))
                        .frame(minHeight: 200)
                }

                if let msg = resultMessage {
                    Section {
                        Label(msg, systemImage: importedCount > 0 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(importedCount > 0 ? .green : .orange)
                    }
                }

                Section {
                    Button {
                        importData()
                    } label: {
                        if isImporting {
                            HStack {
                                ProgressView()
                                Text("Importing…")
                            }
                        } else {
                            Label("Import Exercises", systemImage: "square.and.arrow.down")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isImporting)
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Import Exercises")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    // MARK: - Import logic
    private func importData() {
        isImporting = true
        resultMessage = nil
        importedCount = 0

        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)

        // Try JSON first
        if trimmed.hasPrefix("[") {
            importJSON(trimmed)
        } else {
            importPlainText(trimmed)
        }
        isImporting = false
    }

    private struct ExerciseJSON: Codable {
        var name: String
        var muscle: String?
        var primaryMuscle: String?
        var equipment: String?
        var instructions: String?
        var type: String?
        var aliases: [String]?
    }

    private func importJSON(_ text: String) {
        do {
            let items = try JSONDecoder().decode([ExerciseJSON].self, from: Data(text.utf8))
            try insert(items)
        } catch {
            resultMessage = error.localizedDescription
        }
    }

    private func importPlainText(_ text: String) {
        let items = text.split(whereSeparator: \.isNewline).compactMap { line -> ExerciseJSON? in
            let parts = line.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            guard let name = parts.first, !name.isEmpty else { return nil }
            return ExerciseJSON(name: name, muscle: parts.dropFirst().first, equipment: parts.dropFirst(2).first,
                                instructions: parts.dropFirst(3).joined(separator: ","))
        }
        do { try insert(items) } catch { resultMessage = error.localizedDescription }
    }

    private func insert(_ items: [ExerciseJSON]) throws {
        let store = ModelContext(context.container)
        store.autosaveEnabled = false
        let existing = try store.fetch(FetchDescriptor<Exercise>())
        var groups = Dictionary(grouping: existing.filter { $0.redirectID == nil }) { ExerciseRegistry.key($0.name) }
        var count = 0
        for item in items {
            let key = ExerciseRegistry.key(item.name)
            guard item.aliases?.isEmpty != false else {
                throw ExchangeError("Custom aliases are unsupported. Use one distinct name per exercise.")
            }
            guard let type = ExerciseType(rawValue: item.type ?? "strength"),
                  !key.isEmpty, item.name.count <= 160 else { throw ExchangeError("Invalid exercise name.") }
            if let matches = groups[key] {
                guard matches.count == 1, let match = matches.first,
                      item.type == nil || match.exerciseType == type,
                      ExerciseRegistry.compatibleEquipment(item.equipment ?? "", with: match.equipment) else {
                    throw ExchangeError("Review the equipment or give \(item.name) a distinct variation name before importing.")
                }
                continue
            }
            let exercise = Exercise(name: item.name, primaryMuscle: item.muscle ?? item.primaryMuscle ?? "",
                                    equipment: item.equipment ?? "", instructions: item.instructions ?? "", isUserCreated: true, exerciseType: type)
            store.insert(exercise)
            groups[key] = [exercise]
            count += 1
        }
        try store.save()
        importedCount = count
        resultMessage = count > 0 ? String(localized: "Imported \(count) exercises.") : String(localized: "No new exercises to import.")
    }
}
