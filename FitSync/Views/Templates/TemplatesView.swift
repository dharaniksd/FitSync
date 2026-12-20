import SwiftUI
import SwiftData

struct TemplatesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutTemplate.createdAt, order: .reverse) private var templates: [WorkoutTemplate]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showingAdd = false
    @State private var deletion: LibraryDeletion?
    @State private var existingWorkout = false
    @State private var startFailed = false
    @State private var navigateToSession = false
    @State private var activeSession: WorkoutSession?
    @State private var showingImport = false
    @State private var shareItems: [Any] = []
    @State private var showingShare = false
    @State private var searchText = ""

    private var filtered: [WorkoutTemplate] {
        searchText.isEmpty ? templates : templates.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.notes.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        Group {
            ScrollView {
                VStack(spacing: 20) {
                    if templates.isEmpty {
                        emptyState
                    } else if filtered.isEmpty {
                        ContentUnavailableView.search(text: searchText)
                    } else {
                        templateGrid
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .background(Color(.systemGroupedBackground))
            .modifier(LibraryDeletionDialog(selection: $deletion))
            .navigationTitle("Templates")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search templates")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button {
                            exportTemplates()
                        } label: {
                            Label("Export", systemImage: "square.and.arrow.up")
                        }
                        Button {
                            showingImport = true
                        } label: {
                            Label("Import", systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAdd = true
                    } label: {
                        Label("New Template", systemImage: "plus.circle.fill")
                            .labelStyle(.iconOnly)
                            .font(.title3)
                    }
                }
            }
            .navigationDestination(for: PersistentIdentifier.self) { id in
                if let template = templates.first(where: { $0.persistentModelID == id }) {
                    TemplateDetailView(template: template)
                }
            }
            .alert("Couldn’t check for an existing workout. Please try again.", isPresented: $startFailed) {
                Button("OK", role: .cancel) {}
            }
            .navigationDestination(isPresented: $navigateToSession) {
                if let s = activeSession { ActiveSessionView(session: s, showExistingOptions: existingWorkout) }
            }
            .sheet(isPresented: $showingAdd) {
                AddEditTemplateView(template: nil)
            }
            .sheet(isPresented: $showingImport) {
                ImportPlanView()
            }
            .sheet(isPresented: $showingShare) {
                ShareSheet(items: shareItems)
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "square.grid.2x2")
                .font(.system(size: 52))
                .foregroundStyle(.tertiary)
            Text("No Templates Yet")
                .font(.title3.bold())
            Text("Create a template to quickly start your favourite workouts.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                showingAdd = true
            } label: {
                Label("Create Template", systemImage: "plus")
                    .font(.subheadline.bold())
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Template Grid

    private var templateGrid: some View {
        let columns = dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.adaptive(minimum: 280), spacing: 16)]
        return LazyVGrid(columns: columns, spacing: 16) {
            ForEach(filtered) { template in
                TemplateCard(template: template) {
                    startWorkout(from: template)
                }
                .contextMenu {
                    Button {
                        startWorkout(from: template)
                    } label: {
                        Label("Start Workout", systemImage: "play.fill")
                    }
                    Divider()
                    Button(role: .destructive) {
                        deletion = .template(template)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
    }

    // MARK: - Export

    private func exportTemplates() {
        let text = templates.map { t in
            let exercises = t.sortedItems.compactMap { item -> String? in
                guard let ex = item.exercise else { return nil }
                return "  - \(ex.name): \(item.defaultSets) sets × \(item.defaultReps) reps"
            }.joined(separator: "\n")
            return "📋 \(t.title)\n\(t.notes.isEmpty ? "" : "  Notes: \(t.notes)\n")\(exercises)"
        }.joined(separator: "\n\n")
        let export = "FitSync Templates Export\n\(Date().formatted())\n\n\(text)"
        shareItems = [export]
        showingShare = true
    }

    private func startWorkout(from template: WorkoutTemplate) {
        do {
            if let existing = try WorkoutSession.unfinished(in: context) {
                existingWorkout = true
                activeSession = existing
                navigateToSession = true
                return
            }
        } catch {
            startFailed = true
            return
        }
        let session = WorkoutSession()
        session.template = template
        context.insert(session)
        for item in template.sortedItems {
            guard let exercise = item.exercise else { continue }
            let se = SessionExercise(order: item.order)
            se.session = session
            se.exercise = exercise
            context.insert(se)
            guard item.defaultSets > 0 else { continue }
            for i in 1...item.defaultSets {
                let entry = SetEntry(setNumber: i, reps: item.defaultReps, weight: 0)
                entry.sessionExercise = se
                context.insert(entry)
            }
        }
        try? context.save()
        existingWorkout = false
        activeSession = session
        navigateToSession = true
    }
}

// MARK: - Template Card

extension WorkoutTemplate {
    var cardTint: Color {
        let palette: [Color] = [.indigo, .teal, .blue, .purple, .pink]
        let index = title.utf8.reduce(0) { ($0 + Int($1)) % palette.count }
        return palette[index]
    }
}

private struct TemplateCard: View {
    let template: WorkoutTemplate
    let onStart: () -> Void

    private var tint: Color { template.cardTint }

    private var muscleGroups: [String] {
        var seen = Set<String>()
        return template.sortedItems.compactMap { item in
            guard let muscle = item.exercise?.primaryMuscle,
                  !muscle.isEmpty, seen.insert(muscle).inserted else { return nil }
            return muscle
        }
    }

    var body: some View {
        let groups = muscleGroups
        let sets = template.items.reduce(0) { $0 + max(0, $1.defaultSets) }

        VStack(spacing: 14) {
            NavigationLink(value: template.persistentModelID) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: "dumbbell.fill")
                            .font(.title3)
                            .foregroundStyle(.white)
                            .frame(width: 46, height: 46)
                            .background(tint.gradient, in: RoundedRectangle(cornerRadius: 15))
                            .accessibilityHidden(true)
                        Text(template.title)
                            .font(.title3.bold())
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                    if !template.notes.isEmpty {
                        Text(template.notes)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    if !groups.isEmpty {
                        Text(groups.prefix(3).joined(separator: " · "))
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Divider()

            ViewThatFits(in: .horizontal) {
                HStack {
                    summary(sets: sets)
                    Spacer()
                    startButton
                }
                VStack(alignment: .leading, spacing: 12) {
                    summary(sets: sets)
                    startButton
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        .background {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(LinearGradient(colors: [tint.opacity(0.10), .clear],
                                             startPoint: .topLeading, endPoint: .center))
                }
                .shadow(color: .black.opacity(0.05), radius: 8, y: 4)
        }
    }

    private func summary(sets: Int) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(template.items.count == 1 ? LocalizedStringKey("1 exercise") : "\(template.items.count) exercises")
                .font(.subheadline.bold())
            Text(sets == 1 ? LocalizedStringKey("1 set") : "\(sets) sets")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var startButton: some View {
        Button(action: onStart) {
            Label("Start", systemImage: "play.fill")
                .font(.subheadline.bold())
                .padding(.horizontal, 6)
                .frame(minHeight: 30)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(tint)
        .accessibilityLabel("Start \(template.title)")
    }
}

// MARK: – Template row (kept for compatibility)

struct TemplateRowView: View {
    let template: WorkoutTemplate

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(template.title).font(.headline)
            if !template.notes.isEmpty {
                Text(template.notes)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text("\(template.items.count) exercises")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

// MARK: – Template detail

struct TemplateDetailView: View {
    @Bindable var template: WorkoutTemplate
    @Environment(\.dismiss) private var dismiss
    @State private var deletion: LibraryDeletion?
    @Environment(\.modelContext) private var context
    @State private var showingEdit = false
    @State private var activeSession: WorkoutSession?
    @State private var existingWorkout = false
    @State private var startFailed = false
    @State private var navigateToSession = false

    private let cardColors: [Color] = [.blue, .purple, .orange, .green, .cyan, .pink, .indigo]
    private var accentColor: Color {
        cardColors[abs(template.title.hashValue) % cardColors.count]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header card
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(accentColor.opacity(0.15))
                                .frame(width: 52, height: 52)
                            Image(systemName: "square.grid.2x2.fill")
                                .font(.title2)
                                .foregroundStyle(accentColor)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(template.title)
                                .font(.title3.bold())
                            Text("\(template.items.count) exercises")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    if !template.notes.isEmpty {
                        Text(template.notes)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Button {
                        startWorkout()
                    } label: {
                        Label("Start Workout", systemImage: "play.fill")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accentColor)
                    .controlSize(.large)
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                // Exercises
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Exercises", systemImage: "dumbbell.fill")
                            .font(.headline)
                        Spacer()
                        Text("\(template.items.count)")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(accentColor, in: Capsule())
                    }
                    VStack(spacing: 0) {
                        ForEach(Array(template.sortedItems.enumerated()), id: \.element.id) { idx, item in
                            if let ex = item.exercise {
                                HStack(spacing: 12) {
                                    Text("\(idx + 1)")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                        .frame(width: 26, height: 26)
                                        .background(accentColor.opacity(0.7), in: Circle())

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(ex.name)
                                            .font(.subheadline.bold())
                                        Text("\(item.defaultSets) sets × \(item.defaultReps) reps")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if !ex.primaryMuscle.isEmpty {
                                        Text(ex.primaryMuscle)
                                            .font(.caption2.bold())
                                            .foregroundStyle(accentColor)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3)
                                            .background(accentColor.opacity(0.12), in: Capsule())
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                                ExerciseHistoryCard(exercise: ex, target: item.defaultReps).padding(.horizontal, 14).padding(.bottom, 10)

                                if idx < template.sortedItems.count - 1 {
                                    Divider().padding(.leading, 52)
                                }
                            }
                        }
                    }
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .background(Color(.systemGroupedBackground))
        .modifier(LibraryDeletionDialog(selection: $deletion, onSuccess: { dismiss() }))
        .navigationTitle(template.title)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { showingEdit = true }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    deletion = .template(template)
                } label: {
                    Label("Delete Template", systemImage: "trash")
                }
            }
        }
        .sheet(isPresented: $showingEdit) {
            AddEditTemplateView(template: template)
        }
        .alert("Couldn’t check for an existing workout. Please try again.", isPresented: $startFailed) {
                Button("OK", role: .cancel) {}
            }
            .navigationDestination(isPresented: $navigateToSession) {
            if let s = activeSession { ActiveSessionView(session: s, showExistingOptions: existingWorkout) }
        }
    }

    private func startWorkout() {
        do {
            if let existing = try WorkoutSession.unfinished(in: context) {
                existingWorkout = true
                activeSession = existing
                navigateToSession = true
                return
            }
        } catch {
            startFailed = true
            return
        }
        let session = WorkoutSession()
        session.template = template
        context.insert(session)
        for item in template.sortedItems {
            guard let exercise = item.exercise else { continue }
            let se = SessionExercise(order: item.order)
            se.session = session
            se.exercise = exercise
            context.insert(se)
            guard item.defaultSets > 0 else { continue }
            for i in 1...item.defaultSets {
                let entry = SetEntry(setNumber: i, reps: item.defaultReps, weight: 0)
                entry.sessionExercise = se
                context.insert(entry)
            }
        }
        try? context.save()
        existingWorkout = false
        activeSession = session
        navigateToSession = true
    }
}

// MARK: – Add/Edit template

struct AddEditTemplateView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var allExercises: [Exercise]

    @State private var submitting = false
    @State private var saveFailed = false
    var template: WorkoutTemplate?

    @State private var title = ""
    @State private var notes = ""
    @State private var items: [TemplateDraftItem] = []
    @State private var showingAddExercise = false

    private var isEditing: Bool { template != nil }
    private var isValid: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section("Template Info") {
                    TextField("Title (e.g. Push Day)", text: $title)
                    TextField("Notes (optional)", text: $notes)
                }

                Section("Exercises") {
                    ForEach($items) { $item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.exercise?.name ?? "Unknown").font(.body)
                                HStack {
                                    Text("Sets:")
                                    TextField("3", value: $item.defaultSets, format: .number)
                                        .keyboardType(.numberPad)
                                        .frame(width: 36)
                                    Text("Reps:")
                                    TextField("10", value: $item.defaultReps, format: .number)
                                        .keyboardType(.numberPad)
                                        .frame(width: 36)
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onDelete { indices in items.remove(atOffsets: indices) }
                    .onMove { from, to in items.move(fromOffsets: from, toOffset: to) }

                    Button {
                        showingAddExercise = true
                    } label: {
                        Label("Add Exercise", systemImage: "plus")
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Template" : "New Template")
            .navigationBarTitleDisplayMode(.inline)
            .environment(\.editMode, .constant(.active))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(submitting || !isValid)
                }
            }
            .alert("Couldn’t save the template. Please try again.", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            }
            .onAppear { populateFields() }
            .sheet(isPresented: $showingAddExercise) {
                ExercisePickerSheet { exercise in
                    items.append(TemplateDraftItem(exercise: exercise, defaultSets: 3, defaultReps: 10))
                    showingAddExercise = false
                }
            }
        }
    }

    private func populateFields() {
        guard let t = template else { return }
        title = t.title
        notes = t.notes
        items = t.sortedItems.map { item in
            TemplateDraftItem(exercise: item.exercise, defaultSets: item.defaultSets, defaultReps: item.defaultReps)
        }
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !submitting, !trimmed.isEmpty else { return }
        submitting = true
        do {
            try LibraryWrite.save(in: context) { applyChanges(title: trimmed) }
            dismiss()
        } catch {
            submitting = false
            saveFailed = true
        }
    }

    private func applyChanges(title trimmed: String) {
        let t: WorkoutTemplate
        if let existing = template {
            t = existing
            t.title = trimmed
            t.notes = notes.trimmingCharacters(in: .whitespaces)
            for item in t.items { context.delete(item) }
        } else {
            t = WorkoutTemplate(title: trimmed, notes: notes.trimmingCharacters(in: .whitespaces))
            context.insert(t)
        }

        for (index, draft) in items.enumerated() {
            guard let exercise = draft.exercise else { continue }
            let item = TemplateItem(order: index, defaultSets: draft.defaultSets, defaultReps: draft.defaultReps)
            item.template = t
            item.exercise = exercise
            context.insert(item)
        }
    }
}

// MARK: – Draft model

private struct TemplateDraftItem: Identifiable {
    let id = UUID()
    var exercise: Exercise?
    var defaultSets: Int
    var defaultReps: Int
}

// MARK: – Exercise picker sheet

private struct ExercisePickerSheet: View {
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    let onSelect: (Exercise) -> Void
    @State private var search = ""
    @Environment(\.dismiss) private var dismiss

    private var filtered: [Exercise] {
        search.isEmpty ? exercises : exercises.filter {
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
