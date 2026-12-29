import SwiftUI
import SwiftData

struct TemplatesView: View {
    @Query(sort: \LibrarySeed.key) private var receipts: [LibrarySeed]
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutTemplate.createdAt, order: .reverse) private var templates: [WorkoutTemplate]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var copyFailed = false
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
    @AppStorage("library.favorites") private var favorites = ""
    @State private var favoritesOnly = false

    private var filtered: [WorkoutTemplate] {
        let results = templates.filter { !favoritesOnly || favorites.contains($0.id.uuidString) }
        return searchText.isEmpty ? results : results.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.notes.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        Group {
            ScrollView {
                VStack(spacing: 20) {
                    let pending = receipts.filter { $0.key.contains(".pending.") }
                    if !pending.isEmpty {
                        DisclosureGroup("Library items pending (\(pending.count))") {
                            Text("A name or ID is in use, or a required item is missing. Resolve any name conflict and reopen FitSync to retry.")
                            ForEach(pending) { receipt in
                                Text(String(receipt.key.split(separator: ".").dropFirst(4).joined(separator: ".")))
                            }
                        }
                    }
                    Toggle("Favorites only", isOn: $favoritesOnly)
                    if templates.isEmpty {
                        emptyState
                    } else if filtered.isEmpty {
                        ContentUnavailableView.search(text: searchText)
                    } else {
                        templateGrid
                    }
                }
                .padding(.horizontal, Performance.Space.lg)
                .padding(.bottom, 28)
            }
            .background(Performance.Ink.background)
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
                        Label("Import or export templates", systemImage: "ellipsis.circle").labelStyle(.iconOnly)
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
            .buttonStyle(PerformanceButtonStyle(kind: .primary))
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
                .alert("Couldn’t duplicate this template.", isPresented: $copyFailed) {}
                .contextMenu {
                    LibraryFavorite(id: template.id)
                    Button("Duplicate", systemImage: "plus.square.on.square") {
                        var taken = Set(templates.map { FitExchange.key($0.title) })
                        let title = FitExchange.nextTitle(template.title, taken: &taken)
                        do {
                            try LibraryWrite.save(in: context) {
                                context.insert(template.duplicate(title: title))
                            }
                        } catch { copyFailed = true }
                    }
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
                return "  - \(ex.name): \(item.defaultSets) sets × \(item.targetLabel)"
            }.joined(separator: "\n")
            return "📋 \(t.title)\n\(t.notes.isEmpty ? "" : "  Notes: \(t.notes)\n")\(exercises)"
        }.joined(separator: "\n\n")
        let export = "FitSync Templates Export\n\(Date().formatted())\n\n\(text)"
        shareItems = [export]
        showingShare = true
    }

    private func startWorkout(from template: WorkoutTemplate) {
        do {
            let result = try WorkoutLog.start(in: context) { session in
                TemplateWorkout.populate(session, from: template, in: context)
            }
            existingWorkout = result.existing
            activeSession = result.session
            navigateToSession = true
        } catch {
            startFailed = true
        }
    }
}

// MARK: - Template Card

private struct TemplateCard: View {
    let template: WorkoutTemplate
    let onStart: () -> Void

    @Environment(\.dynamicTypeSize) private var size
    private let tint = Performance.Ink.accentText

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
                    let layout = size.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: Performance.Space.xs))
                        : AnyLayout(HStackLayout(spacing: Performance.Space.sm))
                    layout {
                        if let exercise = template.sortedItems.first?.exercise {
                            ExerciseArtwork(exercise: exercise, size: 64)
                        } else {
                            Image(systemName: "dumbbell.fill").font(.title2)
                                .foregroundStyle(tint).accessibilityHidden(true)
                        }
                        Text(template.title)
                            .font(.title3.bold())
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if !size.isAccessibilitySize {
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(Performance.Ink.secondary)
                                .accessibilityHidden(true)
                        }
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

            summary(sets: sets)
                .frame(maxWidth: .infinity, alignment: .leading)
            startButton
        }
        .performanceCard()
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
            Label("Start Workout", systemImage: "play.fill")
                .font(.subheadline.bold())
                .padding(.horizontal, 6)
                .frame(minHeight: 30)
        }
        .buttonStyle(PerformanceButtonStyle(kind: .primary))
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

    private let accentColor = Performance.Ink.accentText

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                LibraryFavorite(id: template.id)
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
                            Text(template.items.count == 1 ? LocalizedStringKey("1 exercise") : "\(template.items.count) exercises")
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
                    }
                    .buttonStyle(PerformanceButtonStyle(kind: .primary))
                }
                .performanceCard()

                // Exercises
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Exercises", systemImage: "dumbbell.fill")
                            .font(.headline)
                        Spacer()
                        Text("\(template.items.count)")
                            .font(.caption.bold())
                            .foregroundStyle(Performance.Ink.onAccent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Performance.Ink.accent, in: Capsule())
                    }
                    VStack(spacing: 0) {
                        ForEach(Array(template.sortedItems.enumerated()), id: \.element.id) { idx, item in
                            if let ex = item.exercise {
                                NavigationLink {
                                    ExerciseDetailView(exercise: ex)
                                } label: {
                                    VStack(alignment: .leading, spacing: Performance.Space.xxs) {
                                        ExerciseRowView(exercise: ex, thumbnailSize: 64)
                                        Text("\(item.defaultSets) sets × \(item.targetLabel)")
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(Performance.Ink.accentText)
                                    }
                                    .padding(.vertical, Performance.Space.xs)
                                }
                                .buttonStyle(.plain)
                                ExerciseHistoryCard(exercise: ex, target: item.defaultReps).padding(.horizontal, 14).padding(.bottom, 10)

                                if idx < template.sortedItems.count - 1 {
                                    Divider().padding(.leading, 52)
                                }
                            }
                        }
                    }
                }
                .performanceCard()
            }
            .padding(.horizontal, Performance.Space.lg)
            .padding(.bottom, 28)
        }
        .background(Performance.Ink.background)
        .modifier(LibraryDeletionDialog(selection: $deletion, onSuccess: { dismiss() }))
        .navigationTitle("Template")
        .navigationBarTitleDisplayMode(.inline)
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
            let result = try WorkoutLog.start(in: context) { session in
                TemplateWorkout.populate(session, from: template, in: context)
            }
            existingWorkout = result.existing
            activeSession = result.session
            navigateToSession = true
        } catch {
            startFailed = true
        }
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
    @State private var loaded = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showingAddExercise = false

    private var isEditing: Bool { template != nil }
    private var isValid: Bool { !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section("Template Info") {
                    TextField("Push Day", text: $title, axis: .vertical).performanceInput("Title")
                    TextField("Optional", text: $notes, axis: .vertical).performanceInput("Notes")
                }

                Section("Exercises") {
                    ForEach($items) { $item in
                        VStack(alignment: .leading, spacing: Performance.Space.sm) {
                            Text(item.exercise?.name ?? String(localized: "Unknown")).font(.headline)
                            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
                            layout {
                                TextField("3", value: $item.defaultSets, format: .number)
                                    .keyboardType(.numberPad).performanceInput("Sets")
                                TextField("10", value: $item.defaultReps, format: .number)
                                    .keyboardType(.numberPad).performanceInput(item.timed ? "Seconds" : "Reps")
                                TextField("60", value: $item.rest, format: .number)
                                    .keyboardType(.numberPad).performanceInput("Rest (s)")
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
            .performanceList()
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
            .onAppear {
                guard !loaded else { return }
                loaded = true
                populateFields()
            }
            .sheet(isPresented: $showingAddExercise) {
                ExercisePickerSheet { exercise in
                    items.append(TemplateDraftItem(exercise: exercise, defaultSets: 3, defaultReps: exercise.tracking.timed ? 60 : 10, timed: exercise.tracking.timed, perSide: exercise.tracking.supports("side")))
                    showingAddExercise = false
                }
            }
        }
    }

    private func populateFields() {
        guard let t = template else { return }
        title = BundledLibrary.sessions[t.id] == nil ? t.title : t.title + " (Personal)"
        notes = t.notes
        items = t.sortedItems.map { item in
            TemplateDraftItem(exercise: item.exercise, defaultSets: item.defaultSets, defaultReps: item.targetSeconds ?? item.defaultReps, timed: item.targetSeconds != nil, perSide: item.perSide == true, rest: item.restSeconds ?? 60)
        }
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !submitting, !trimmed.isEmpty else { return }
        guard !items.isEmpty, items.allSatisfy({ (1...100).contains($0.defaultSets) && (1...($0.timed ? 43200 : 1000)).contains($0.defaultReps) && (0...7200).contains($0.rest) }) else {
            saveFailed = true
            return
        }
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
        if let existing = template, BundledLibrary.sessions[existing.id] == nil {
            t = existing
            t.title = trimmed
            t.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
            for item in t.items { context.delete(item) }
        } else {
            t = WorkoutTemplate(title: trimmed, notes: notes.trimmingCharacters(in: .whitespacesAndNewlines))
            context.insert(t)
        }

        for (index, draft) in items.enumerated() {
            guard let exercise = draft.exercise else { continue }
            let item = TemplateItem(order: index, defaultSets: draft.defaultSets, defaultReps: draft.timed ? 0 : draft.defaultReps)
            item.targetSeconds = draft.timed ? draft.defaultReps : nil
            item.restSeconds = draft.rest
            item.perSide = draft.perSide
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
    var timed = false
    var perSide = false
    var rest = 60
}

// MARK: – Exercise picker sheet

private struct ExercisePickerSheet: View {
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    let onSelect: (Exercise) -> Void
    @State private var filter = ExerciseFilter()
    @State private var dates: [UUID: Date] = [:]
    private var preferences = ExercisePreferences()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ExerciseFilters(dates: $dates, exercises: exercises, filter: $filter)
                let results = filter.results(exercises, favorites: preferences.ids, dates: dates)
                if results.isEmpty {
                    Button("Clear search and filters") { filter = ExerciseFilter() }
                }
                ForEach(results) { ex in
                    Button {
                        onSelect(ex)
                    } label: {
                        ExerciseRowView(exercise: ex, thumbnailSize: 64)
                    }
                    .buttonStyle(.plain)
                }
            }
            .performanceList()
            .searchable(text: $filter.query, prompt: "Name, muscle or equipment")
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
