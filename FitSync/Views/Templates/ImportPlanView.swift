import SwiftUI
import SwiftData

struct ImportPlanView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @ObservedObject private var manager = ImportManager.shared

    @State private var urlString = ""
    @State private var isImporting = false
    @State private var errorMessage: String?
    @State private var showingPresetPicker = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Import from URL") {
                    TextField("https://example.com/plan.json", text: $urlString)
                        .keyboardType(.URL)
                    Button("Import") {
                        Task {
                            await importFromUrl()
                        }
                    }
                    .disabled(urlString.trimmingCharacters(in: .whitespaces).isEmpty || isImporting)
                }

                Section("Or choose a preset") {
                    Button("Choose Preset") { showingPresetPicker = true }
                }

                if let e = errorMessage {
                    Section("Error") { Text(e).foregroundColor(.red) }
                }

                if isImporting { ProgressView() }
            }
            .navigationTitle("Import Plan")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showingPresetPicker) {
                PresetPickerView(onSelect: { plan in
                    Task {
                        isImporting = true
                        let result = await manager.importPreset(plan, into: context)
                        isImporting = false
                        switch result {
                        case .success: dismiss()
                        case .failure(let err): errorMessage = err.localizedDescription
                        }
                    }
                })
            }
        }
    }

    private func importFromUrl() async {
        isImporting = true
        let result = await manager.importPlan(from: urlString, into: context)
        isImporting = false
        switch result {
        case .success: dismiss()
        case .failure(let err): errorMessage = err.localizedDescription
        }
    }
}

struct PresetPickerView: View {
    let onSelect: (ImportManager.RemotePlan) -> Void
    @Environment(\.dismiss) private var dismiss
    private var presets = ImportManager.shared.presets

    // Explicit initializer so callers can construct PresetPickerView with only onSelect
    init(onSelect: @escaping (ImportManager.RemotePlan) -> Void) {
        self.onSelect = onSelect
        // presets uses default value from ImportManager
        self.presets = ImportManager.shared.presets
    }

    var body: some View {
        NavigationStack {
            List(presets, id: \.title) { plan in
                Button(plan.title) {
                    onSelect(plan)
                    dismiss()
                }
            }
            .navigationTitle("Presets")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
    }
}
