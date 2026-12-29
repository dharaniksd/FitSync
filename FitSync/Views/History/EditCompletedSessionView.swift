import SwiftUI
import SwiftData

struct EditCompletedSessionView: View {
    let session: WorkoutSession
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var original: HistoryDraft
    @State private var draft: HistoryDraft
    @State private var showingAddExercise = false
    @State private var discard = false
    @State private var saving = false
    @State private var failure: String?

    init(session: WorkoutSession) {
        self.session = session
        let snapshot = HistoryDraft(session)
        _original = State(initialValue: snapshot)
        _draft = State(initialValue: snapshot)
    }

    var body: some View {
        List {
            // Edit window info
            if let remaining = session.editTimeRemaining {
                Section {
                    HStack {
                        Image(systemName: "clock.badge.exclamationmark")
                            .foregroundStyle(.orange)
                        Text("Edit window: \(remaining)")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                    }
                }
            }

            // Session info
            Section("Session Info") {
                LabeledContent("Date", value: Self.dateFormatter.string(from: session.date))
                if let template = session.template {
                    LabeledContent("Template", value: template.title)
                }
                if session.duration > 0 {
                    LabeledContent("Duration", value: session.formattedDuration())
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Notes")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("Add notes...", text: $draft.notes, axis: .vertical)
                        .lineLimit(3...6)
                        .textFieldStyle(.roundedBorder)
                }
            }

            // Exercises
            Section {
                LabeledContent("Volume (kg)", value: draft.volume.formatted())
            }
            ForEach($draft.movements) { $movement in
                EditableExerciseSection(movement: $movement) {
                    let id = movement.id
                    draft.movements.removeAll { $0.id == id }
                }
            }

            // Add exercise button
            Section {
                Button {
                    showingAddExercise = true
                } label: {
                    Label("Add Exercise", systemImage: "plus.circle.fill")
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Edit Workout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    saveChanges()
                }
                .disabled(saving)
                .fontWeight(.semibold)
            }
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    if draft == original { dismiss() } else { discard = true }
                }
            }
        }
        .sheet(isPresented: $showingAddExercise) {
            EditSessionExercisePicker { exercise in
                draft.add(exercise)
                showingAddExercise = false
            }
        }
        .interactiveDismissDisabled(draft != original)
        .confirmationDialog("Discard changes?", isPresented: $discard, titleVisibility: .visible) {
            Button("Discard Changes", role: .destructive) { dismiss() }
            Button("Keep Editing", role: .cancel) {}
        }
        .alert("Couldn’t save workout", isPresented: Binding(
            get: { failure != nil }, set: { if !$0 { failure = nil } }
        )) { Button("OK", role: .cancel) {} } message: { Text(failure ?? "") }
    }

    private func saveChanges() {
        guard !saving else { return }
        saving = true
        do {
            try draft.save(over: original, to: session, in: context)
            dismiss()
        } catch {
            saving = false
            failure = error.localizedDescription
        }
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .long
        f.timeStyle = .short
        return f
    }()
}

// MARK: – Editable exercise section

private struct EditableExerciseSection: View {
    @Binding var movement: HistoryDraft.Movement
    let remove: () -> Void

    var body: some View {
        Section {
            ForEach($movement.rows) { $row in
                EditableSetRow(setEntry: $row, rules: movement.tracking)
            }
            .onDelete { indices in
                movement.rows.remove(atOffsets: indices)
                for index in movement.rows.indices { movement.rows[index].number = index + 1 }
            }
            Button("Add Set", systemImage: "plus.circle") { movement.appendSet() }
        } header: {
            HStack {
                Text(movement.name).textCase(.none)
                if movement.tracking.category == "cardio" { Image(systemName: "heart.fill").foregroundStyle(.pink) }
                Spacer()
                Button("Remove Exercise", systemImage: "trash", role: .destructive, action: remove)
                    .labelStyle(.iconOnly)
            }
        }
    }
}

struct EditableSetRow: View {
    @Binding var setEntry: HistoryDraft.Row
    let rules: ExerciseTracking
    @State private var settings = UserSettings.shared
    @Environment(\.locale) private var locale
    @State private var durationText: String?
    @State private var weightText: String?
    @State private var repsText: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Set \(setEntry.number)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 48, alignment: .leading)

            if rules.supports("side") {
                Picker("Side", selection: $setEntry.side) {
                    Text("Unspecified").tag(0)
                    Text("Left").tag(1)
                    Text("Right").tag(2)
                    Text("Both · per side").tag(3)
                }
            }
            if rules.supports("distance") {
                TextField("Distance (m)", value: $setEntry.distance, format: .number).keyboardType(.numberPad)
            } else if let distance = setEntry.distance { Text("Recorded distance · \(distance) m") }
            if rules.duration {
                // Duration (MM:SS)
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("10:00", text: Binding(
                        get: { durationText ?? formatDuration(setEntry.seconds) },
                        set: {
                            durationText = $0
                            setEntry.seconds = ($0.isEmpty || $0 == "0:00") && !rules.timed ? 0 : SetInput.duration($0) ?? -1
                        }
                    ))
                        .keyboardType(.numbersAndPunctuation)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 60)
                        .textFieldStyle(.roundedBorder)
                    Text("min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

            }
            if rules.supports("level") {
                HStack(spacing: 4) {
                    Image(systemName: "speedometer")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Stepper(value: $setEntry.level, in: 1...10) {
                        Text("Lvl \(setEntry.level)")
                            .font(.caption.bold())
                            .frame(width: 44, alignment: .trailing)
                    }
                }
            }
            if rules.load {
                Text(rules.loadLabel)
                HStack(spacing: 4) {
                    TextField("Weight", text: Binding(
                        get: {
                            weightText ?? WeightUnit.kg.convert(setEntry.weight, to: settings.weightUnit)
                                .formatted(.number.grouping(.never).precision(.fractionLength(0...2)).locale(locale))
                        },
                        set: {
                            weightText = $0
                            setEntry.weight = SetInput.weight($0, locale: locale).map {
                                settings.weightUnit.convert($0, to: .kg)
                            } ?? -1
                        }
                    ))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 60)
                        .textFieldStyle(.roundedBorder)
                    Text(settings.weightUnit.rawValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

            }
            if rules.supports("reps") {
                HStack(spacing: 4) {
                    TextField("Reps", text: Binding(
                        get: { repsText ?? String(setEntry.reps) },
                        set: {
                            repsText = $0
                            setEntry.reps = SetInput.reps($0) ?? -1
                        }
                    ))
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 50)
                        .textFieldStyle(.roundedBorder)
                    Text(rules.supports("side") ? "reps per side" : "reps")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func formatDuration(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }

}

// MARK: – Exercise picker for editing

private struct EditSessionExercisePicker: View {
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    let onSelect: (Exercise) -> Void
    @State private var search = ""
    @Environment(\.dismiss) private var dismiss

    private var filtered: [Exercise] {
        let available = exercises.filter { $0.redirectID == nil }
        return search.isEmpty ? available : available.filter {
            $0.name.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { ex in
                Button {
                    onSelect(ex)
                } label: {
                    ExerciseRowView(exercise: ex)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .listStyle(.insetGrouped)
            .searchable(text: $search)
            .navigationTitle("Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

#if DEBUG
struct HistoryDraftFixture: View {
    @Environment(\.modelContext) private var context
    @Query private var rows: [WorkoutSession]
    @State private var prepared = false

    var body: some View {
        NavigationStack {
            if let row = rows.first {
                SessionDetailView(session: row)
            } else if prepared {
                Text("No synthetic workouts")
            } else {
                ProgressView().task {
                    let session = WorkoutSession(isFinished: true, completedAt: .now)
                    session.savedWorkoutName = "Synthetic workout"
                    session.healthWorkoutID = UUID()
                    context.insert(session)
                    do {
                        try context.save()
                        prepared = true
                    } catch {
                        assertionFailure("Unable to prepare synthetic history")
                    }
                }
            }
        }
    }
}
#endif
