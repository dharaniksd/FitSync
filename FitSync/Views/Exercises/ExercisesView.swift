import SwiftUI
import SwiftData

struct ExerciseFilter {
    var query = ""
    var muscle: String?
    var equipment: String?

    func matches(_ exercise: Exercise) -> Bool {
        guard muscle == nil || muscle == exercise.primaryMuscle,
              equipment == nil || equipment == exercise.equipment else { return false }
        guard exercise.redirectID == nil else { return false }
        if !query.isEmpty && ExerciseRegistry.key(query) == ExerciseRegistry.key(exercise.name) { return true }
        let fields = [exercise.name, exercise.primaryMuscle, exercise.equipment]
        return query.split(whereSeparator: \.isWhitespace).allSatisfy { word in
            fields.contains { $0.localizedStandardContains(String(word)) }
        }
    }

    static func options(_ values: [String]) -> [String] {
        Set(values.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}

struct ExerciseFilters: View {
    let exercises: [Exercise]
    @Binding var filter: ExerciseFilter
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size.isAccessibilitySize || filter.muscle != nil || filter.equipment != nil
            ? AnyLayout(VStackLayout(spacing: Performance.Space.xs))
            : AnyLayout(HStackLayout(spacing: Performance.Space.xs))
        layout {
            ExerciseFilterButton(title: "Muscle", symbol: "figure.strengthtraining.traditional",
                                 values: exercises.map(\.primaryMuscle), selection: $filter.muscle)
            ExerciseFilterButton(title: "Equipment", symbol: "dumbbell", values: exercises.map(\.equipment), selection: $filter.equipment)
        }
    }

}

private struct ExerciseFilterButton: View {
    let title: LocalizedStringKey
    let symbol: String
    let values: [String]
    @Binding var selection: String?
    @State private var presented = false

    var body: some View {
        Button {
            presented = true
        } label: {
            HStack(spacing: Performance.Space.xs) {
                Image(systemName: symbol).accessibilityHidden(true)
                if let selection { Text(selection).fontWeight(.semibold) }
                else { Text(title) }
                Image(systemName: "chevron.down").font(.caption).accessibilityHidden(true)
            }
            .font(.subheadline)
            .padding(.horizontal, Performance.Space.xs)
            .frame(maxWidth: .infinity, minHeight: Performance.Size.target)
            .foregroundStyle(selection == nil ? Performance.Ink.text : Performance.Ink.onAccent)
            .background(selection == nil ? Performance.Ink.elevated : Performance.Ink.accent,
                        in: .rect(cornerRadius: Performance.Radius.input))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
        .accessibilityValue(selection.map { Text($0) } ?? Text("All"))
        .sheet(isPresented: $presented) {
            ExerciseChoices(title: title, options: ExerciseFilter.options(values), current: selection,
                            allowsCustom: false) { selection = $0 }
        }
    }
}

struct ExerciseChoices: View {
    let title: LocalizedStringKey
    let options: [String]
    let current: String?
    let allowsCustom: Bool
    let select: (String?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var custom = ""
    @State private var editing = false

    var body: some View {
        NavigationStack {
            List {
                choice(nil)
                if allowsCustom {
                    Button("Enter custom value", systemImage: "pencil") {
                        custom = current ?? ""
                        editing = true
                    }
                    .frame(minHeight: Performance.Size.target)
                }
                ForEach(options.filter { search.isEmpty || $0.localizedStandardContains(search) }, id: \.self) { option in
                    choice(option)
                }
            }
            .performanceList()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .alert(title, isPresented: $editing) {
                TextField(title, text: $custom)
                Button("Use value") {
                    select(custom.trimmingCharacters(in: .whitespacesAndNewlines))
                    dismiss()
                }
                .disabled(custom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func choice(_ option: String?) -> some View {
        Button {
            select(option)
            dismiss()
        } label: {
            HStack {
                if let option { Text(option) }
                else { Text(allowsCustom ? "Unspecified" : "All") }
                Spacer()
                if current == option { Image(systemName: "checkmark").foregroundStyle(Performance.Ink.accentText) }
            }
            .foregroundStyle(Performance.Ink.text)
            .frame(minHeight: Performance.Size.target)
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(current == option ? .isSelected : [])
    }
}

struct ExercisesView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Exercise> { $0.redirectID == nil }, sort: \Exercise.name) private var exercises: [Exercise]
    @State private var filter = ExerciseFilter()
    @State private var showingAddExercise = false
    @State private var pendingDelete: UUID?
    @State private var deleteFailed = false
    @State private var shareItems: [Any] = []
    @State private var showingShare = false
    @State private var showingImport = false

    private var filtered: [Exercise] { exercises.filter(filter.matches) }

    private var grouped: [(key: String, exercises: [Exercise])] {
        var groups: [String: [Exercise]] = [:]
        for ex in filtered {
            let key = ex.primaryMuscle.isEmpty ? "Other" : ex.primaryMuscle
            groups[key, default: []].append(ex)
        }
        return groups.sorted { $0.key < $1.key }
                     .map { (key: $0.key, exercises: $0.value) }
    }

    var body: some View {
        Group {
            List {
                VStack(alignment: .leading, spacing: Performance.Space.sm) {
                    PerformanceSearchField(label: "Search exercises", query: $filter.query)
                    ExerciseFilters(exercises: exercises, filter: $filter)
                    let custom = exercises.filter(\.isUserCreated).count
                    let cardio = exercises.filter(\.isCardio).count
                    Text("\(filtered.count) of \(exercises.count) · \(custom) custom · \(cardio) cardio")
                        .font(.footnote).foregroundStyle(Performance.Ink.secondary)
                    if !filter.query.isEmpty || filter.muscle != nil || filter.equipment != nil {
                        Button {
                            filter = ExerciseFilter()
                        } label: {
                            Label("Clear filters", systemImage: "xmark.circle")
                                .frame(minHeight: Performance.Size.target)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.borderless)
                    }
                }
                .listRowInsets(EdgeInsets(top: Performance.Space.sm, leading: Performance.Space.md,
                                         bottom: Performance.Space.sm, trailing: Performance.Space.md))
                .listRowBackground(Performance.Ink.surface)
                .listRowSeparator(.hidden)
                if exercises.isEmpty {
                    PerformanceState(kind: .empty(symbol: "dumbbell"), title: "No exercises yet",
                                     actionTitle: "Add Exercise", action: { showingAddExercise = true })
                } else if filtered.isEmpty {
                    ContentUnavailableView("No matches", systemImage: "magnifyingglass",
                                           description: Text("Try another name, muscle or equipment filter."))
                }
                ForEach(grouped, id: \.key) { section in
                    Section {
                        ForEach(section.exercises) { exercise in
                            NavigationLink(value: exercise) {
                                ExerciseRowView(exercise: exercise, thumbnailSize: 80)
                            }
                            .listRowBackground(Performance.Ink.surface)
                            .swipeActions(allowsFullSwipe: false) {
                                if exercise.isUserCreated {
                                    Button("Delete", systemImage: "trash") { pendingDelete = exercise.id }.tint(.red)
                                }
                            }
                            .contextMenu {
                                if exercise.isUserCreated {
                                    Button("Delete", systemImage: "trash", role: .destructive) { pendingDelete = exercise.id }
                                }
                            }
                        }
                    } header: {
                        Text(section.key).font(.headline).textCase(.none).foregroundStyle(Performance.Ink.text)
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .performanceList()
            .confirmationDialog("Delete this exercise?", isPresented: Binding(
                get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }
            ), titleVisibility: .visible, presenting: pendingDelete) { id in
                Button("Delete", role: .destructive) {
                    guard let exercise = exercises.first(where: { $0.id == id && $0.isUserCreated }) else { return }
                    do {
                        try LibraryWrite.save(in: context) { context.delete(exercise) }
                    } catch {
                        deleteFailed = true
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Couldn’t delete exercise", isPresented: $deleteFailed) { Button("OK", role: .cancel) {} }
            .navigationTitle("Exercises")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Exercise.self) { exercise in
                ExerciseDetailView(exercise: exercise)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button {
                            exportExercises()
                        } label: {
                            Label("Export", systemImage: "square.and.arrow.up")
                        }
                        Button {
                            showingImport = true
                        } label: {
                            Label("Import", systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Label("Import or export exercises", systemImage: "ellipsis.circle").labelStyle(.iconOnly)
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddExercise = true
                    } label: {
                        Label("Add Exercise", systemImage: "plus.circle.fill").labelStyle(.iconOnly)
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showingAddExercise) {
                AddEditExerciseView(exercise: nil)
            }
            .sheet(isPresented: $showingImport) {
                ImportExercisesView()
            }
            .sheet(isPresented: $showingShare) {
                ShareSheet(items: shareItems)
            }
        }
    }

    private func exportExercises() {
        let list = filtered.map { ex in
            "• \(ex.name) [\(ex.primaryMuscle)] – \(ex.equipment)\n  \(ex.instructions)"
        }.joined(separator: "\n\n")
        let text = "FitSync Exercises Export\n\(Date().formatted())\n\n\(list)"
        shareItems = [text]
        showingShare = true
    }
}

struct ExerciseArtwork: View {
    let exercise: Exercise
    let size: CGFloat

    var body: some View {
        Group {
            if let url = exercise.demonstrationURLs.first {
                GIFImageView(url: url, canvasColor: .white, contentMode: .scaleAspectFit, isThumbnail: true)
            } else if let first = exercise.bestThumbnailMedia {
                ExerciseThumbnailView(media: first, size: size)
            } else {
                ExerciseAnimationView(exercise: exercise, size: size)
            }
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: Performance.Radius.input))
        .accessibilityHidden(true)
    }
}

struct ExerciseRowView: View {
    let exercise: Exercise
    var thumbnailSize: CGFloat = 48
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Performance.Space.xs))
            : AnyLayout(HStackLayout(spacing: Performance.Space.sm))
        layout {
            ExerciseArtwork(exercise: exercise, size: thumbnailSize)
            VStack(alignment: .leading, spacing: Performance.Space.xxs) {
                Text(exercise.name).font(.headline).fixedSize(horizontal: false, vertical: true)
                let details = [exercise.primaryMuscle, exercise.equipment].filter { !$0.isEmpty }
                if !details.isEmpty {
                    Text(details.joined(separator: " · ")).font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                }
                if exercise.isCardio || exercise.isUserCreated {
                    HStack {
                        if exercise.isCardio { Label("Timed", systemImage: "timer") }
                        if exercise.isUserCreated { Label("Custom", systemImage: "person.fill") }
                    }
                    .font(.footnote).foregroundStyle(Performance.Ink.accentText)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Performance.Space.xxs)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

// MARK: – Share sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: – Thumbnail helper

struct ExerciseThumbnailView: View {
    let media: ExerciseMedia
    var size: CGFloat = 48

    var body: some View {
        Group {
            switch media.type {
            case .remoteImage:
                if let url = URL(string: media.value) {
                    if url.isGIF {
                        GIFImageView(url: url, canvasColor: .white, contentMode: .scaleAspectFit, isThumbnail: true)
                    } else {
                        CachedAsyncImage(url: url) { phase in
                            switch phase {
                            case .success(let img):
                                img.resizable()
                                    .scaledToFill()
                            case .failure:
                                placeholderIcon
                            default:
                                ProgressView()
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                            }
                        }
                    }
                } else {
                    placeholderIcon
                }
            case .localImage:
                if let img = MediaHelper.loadImage(named: media.value) {
                    Image(uiImage: img).resizable().scaledToFill()
                } else {
                    placeholderIcon
                }
            case .youtubeVideo:
                Image(systemName: "play.rectangle.fill")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(width: size, height: size)
        .background(Color(.secondarySystemFill))
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var placeholderIcon: some View {
        Image(systemName: "photo")
            .font(.title2)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.secondarySystemFill))
    }
}
