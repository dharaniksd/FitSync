import SwiftUI
import SwiftData

struct ExerciseFilter {
    var query = ""
    var muscle: String?
    var equipment: String?

    var secondary: String?
    var category: String?
    var level: Int?
    var custom = false
    var favorite = false
    var recent = false
    var assisted = false
    var bodyweight = false
    var location: String?

    var active: Bool {
        muscle != nil || equipment != nil || secondary != nil || category != nil || level != nil ||
        custom || favorite || recent || assisted || bodyweight || location != nil
    }

    func matches(_ exercise: Exercise) -> Bool {
        guard exercise.redirectID == nil, !custom || exercise.isUserCreated,
              muscle == nil || muscle == exercise.primaryMuscle,
              equipment == nil || equipment == exercise.equipment,
              !bodyweight || ExerciseRegistry.equipmentKey(exercise.equipment) == "bodyweight"
        else { return false }
        let movement = BundledLibrary.movements[exercise.id]
        if let location {
            // Apply the bundled program location exclusions only to known catalogue gear.
            guard !exercise.isUserCreated, !exercise.equipment.isEmpty,
                  !["Walking", "Brisk Walking", "Running", "Jogging", "Hill Running"].contains(exercise.name)
            else { return false }
            if location == "Home" {
                guard let gear = movement?.gear ?? (exercise.equipment == "Bodyweight" ? ["Bodyweight"] : nil),
                      Set(gear).isDisjoint(with: ["Machines", "Cables"]) else { return false }
            } else if movement == nil && !["Bodyweight", "Barbell", "Dumbbell", "Machine", "Cable"].contains(exercise.equipment) {
                return false
            }
        }
        if let secondary, movement?.secondary.contains(secondary) != true { return false }
        if let level, movement?.level != level { return false }
        if let category, exercise.tracking.category != category { return false }
        if assisted && !exercise.tracking.supports("assistance") { return false }
        if query.isEmpty { return true }
        let tracking = exercise.tracking
        let fields = [exercise.primaryMuscle, exercise.equipment, exercise.familyID, tracking.category]
            + (movement?.secondary ?? []) + tracking.required + tracking.optional
        return ExerciseRegistry.matchesSearch(query, name: exercise.name, fields: fields, custom: exercise.isUserCreated)
    }

    func results(_ exercises: [Exercise], favorites: Set<UUID>, dates: [UUID: Date]) -> [Exercise] {
        let rows = exercises.filter {
            (!favorite || favorites.contains($0.id)) && (!recent || dates[$0.id] != nil) && matches($0)
        }
        if recent {
            return rows.sorted { dates[$0.id, default: .distantPast] > dates[$1.id, default: .distantPast] }
        }
        guard !query.isEmpty else { return rows }
        let key = ExerciseRegistry.key(query)
        return rows.sorted { ExerciseRegistry.key($0.name) == key && ExerciseRegistry.key($1.name) != key }
    }

    static func options(_ values: [String]) -> [String] {
        Set(values.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}

struct ExercisePreferences: DynamicProperty {
    @AppStorage("exercise.favoriteIDs") private var storage = ""

    var ids: Set<UUID> {
        Set(storage.split(separator: ",").compactMap { UUID(uuidString: String($0)) })
    }

    func toggle(_ id: UUID) {
        var updated = ids
        if !updated.insert(id).inserted { updated.remove(id) }
        storage = updated.map(\.uuidString).sorted().joined(separator: ",")
    }
}

struct ExerciseFilters: View {
    @Environment(\.modelContext) private var context
    @Binding var dates: [UUID: Date]
    @State private var failed = false
    let exercises: [Exercise]
    @Binding var filter: ExerciseFilter
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size.isAccessibilitySize || filter.muscle != nil || filter.equipment != nil
            ? AnyLayout(VStackLayout(spacing: Performance.Space.xs))
            : AnyLayout(HStackLayout(spacing: Performance.Space.xs))
        VStack {
            layout {
                ExerciseFilterButton(title: "Muscle", symbol: "figure.strengthtraining.traditional",
                                 values: exercises.map(\.primaryMuscle), selection: $filter.muscle)
                ExerciseFilterButton(title: "Equipment", symbol: "dumbbell", values: exercises.map(\.equipment), selection: $filter.equipment)
            }
            DisclosureGroup(filter.active ? "More filters · Active" : "More filters") {
                ExerciseFilterButton(title: "Secondary muscle", symbol: "figure",
                    values: exercises.flatMap { BundledLibrary.movements[$0.id]?.secondary ?? [] },
                    selection: $filter.secondary)
                ExerciseFilterButton(title: "Classification", symbol: "list.bullet",
                    values: exercises.map { $0.tracking.category }, selection: $filter.category)
                Picker("Difficulty", selection: $filter.level) {
                    Text("All levels").tag(nil as Int?)
                    ForEach(1...3, id: \.self) { Text("Level \($0)").tag(Optional($0)) }
                }
                Picker("Workout setting", selection: $filter.location) {
                    Text("Any setting").tag(nil as String?)
                    Text("Home").tag(Optional("Home"))
                    Text("Gym").tag(Optional("Gym"))
                }
                Toggle("Bodyweight only", isOn: $filter.bodyweight)
                Toggle("Assisted strength", isOn: $filter.assisted)
                Toggle("Custom exercises", isOn: $filter.custom)
                Toggle("Favorites", isOn: $filter.favorite)
                Toggle("Recently used", isOn: $filter.recent)
                if failed { Text("Couldn’t load recent exercises.") }
                Button("Reset filters") { filter = ExerciseFilter() }
            }
        }
        .task(id: filter.recent) {
            guard filter.recent else { return }
            do {
                let logged = FetchDescriptor<SetEntry>(predicate: #Predicate { $0.isLogged },
                    sortBy: [SortDescriptor(\.completedAt, order: .reverse)])
                var latest: [UUID: Date] = [:]
                try context.enumerate(logged) { entry in
                    if let id = entry.sessionExercise?.exercise?.id, latest[id] == nil {
                        latest[id] = entry.completedAt
                    }
                }
                dates = latest
                failed = false
            } catch { failed = true }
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
    @State private var deletionError: String?
    @State private var shareItems: [Any] = []
    @State private var showingShare = false
    @State private var showingImport = false

    private var preferences = ExercisePreferences()
    @State private var dates: [UUID: Date] = [:]
    private var filtered: [Exercise] { filter.results(exercises, favorites: preferences.ids, dates: dates) }

    private func grouped(_ filtered: [Exercise]) -> [(key: String, exercises: [Exercise])] {
        if filter.recent || !filter.query.isEmpty { return [(String(localized: "Results"), filtered)] }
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
            let filtered = self.filtered
            List {
                VStack(alignment: .leading, spacing: Performance.Space.sm) {
                    PerformanceSearchField(label: "Search exercises", query: $filter.query)
                    ExerciseFilters(dates: $dates, exercises: exercises, filter: $filter)
                    let custom = exercises.filter(\.isUserCreated).count
                    let cardio = exercises.filter(\.isCardio).count
                    Text("\(filtered.count) of \(exercises.count) · \(custom) custom · \(cardio) cardio")
                        .font(.footnote).foregroundStyle(Performance.Ink.secondary)
                    if !filter.query.isEmpty || filter.active {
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
                ForEach(grouped(filtered), id: \.key) { section in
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
                                FavoriteExerciseButton(id: exercise.id)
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
                        try ExerciseRegistry.removeCustom(exercise, in: context)
                    } catch {
                        deletionError = error.localizedDescription
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Couldn’t delete exercise", isPresented: Binding(
                get: { deletionError != nil }, set: { if !$0 { deletionError = nil } }
            )) { Button("OK", role: .cancel) {} } message: { Text(deletionError ?? "") }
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
                Image(systemName: exercise.exerciseType.systemImage).font(.title2)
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

struct FavoriteExerciseButton: View {
    let id: UUID
    private var preferences = ExercisePreferences()

    var body: some View {
        let selected = preferences.ids.contains(id)
        Button {
            preferences.toggle(id)
        } label: {
            Label(selected ? "Remove from favorites" : "Add to favorites", systemImage: selected ? "star.fill" : "star")
        }
    }
}

#if DEBUG
struct LibraryFixture: View {
    @Environment(\.modelContext) private var context

    var body: some View {
        ExercisesView()
            .task {
                guard (try? context.fetchCount(FetchDescriptor<Exercise>())) == 0 else { return }
                context.insert(Exercise(name: "Bench Press", primaryMuscle: "Chest", equipment: "Barbell"))
                context.insert(Exercise(name: "High Plank", primaryMuscle: "Core"))
                context.insert(Exercise(name: "Long custom exercise without a demonstration", isUserCreated: true))
                try? context.save()
            }
    }
}
#endif
