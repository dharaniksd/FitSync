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
    }

    private func importJSON(_ text: String) {
        guard let data = text.data(using: .utf8) else {
            resultMessage = "Could not read input."; return
        }
        do {
            let items = try JSONDecoder().decode([ExerciseJSON].self, from: data)
            let existing = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
            let byName = Dictionary(uniqueKeysWithValues: existing.map { ($0.name.lowercased(), $0) })
            var count = 0
            for item in items {
                let key = item.name.lowercased()
                guard byName[key] == nil else { continue } // skip duplicates
                let ex = Exercise(
                    name: item.name,
                    primaryMuscle: item.muscle ?? item.primaryMuscle ?? "",
                    equipment: item.equipment ?? "",
                    instructions: item.instructions ?? "",
                    isUserCreated: true
                )
                context.insert(ex)
                count += 1
            }
            try? context.save()
            importedCount = count
            resultMessage = count > 0 ? "Imported \(count) exercise(s) successfully." : "No new exercises to import (all already exist)."
            if count > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { dismiss() } }
        } catch {
            resultMessage = "JSON parse error: \(error.localizedDescription)"
        }
    }

    private func importPlainText(_ text: String) {
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let existing = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        let byName = Dictionary(uniqueKeysWithValues: existing.map { ($0.name.lowercased(), $0) })
        var count = 0
        for line in lines {
            let parts = line.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            let name = parts.first ?? ""
            guard !name.isEmpty, byName[name.lowercased()] == nil else { continue }
            let muscle = parts.count > 1 ? parts[1] : ""
            let equipment = parts.count > 2 ? parts[2] : ""
            let instructions = parts.count > 3 ? parts[3...].joined(separator: ",") : ""
            let ex = Exercise(
                name: name,
                primaryMuscle: muscle,
                equipment: equipment,
                instructions: instructions,
                isUserCreated: true
            )
            context.insert(ex)
            count += 1
        }
        try? context.save()
        importedCount = count
        resultMessage = count > 0 ? "Imported \(count) exercise(s) successfully." : "No new exercises to import (all already exist or format invalid)."
        if count > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { dismiss() } }
    }
}
