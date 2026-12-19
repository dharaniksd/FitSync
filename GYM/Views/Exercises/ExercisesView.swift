import SwiftUI
import SwiftData

struct ExercisesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var searchText = ""
    @State private var showingAddExercise = false
    @State private var selectedMuscle: String = "All"
    @State private var shareItems: [Any] = []
    @State private var showingShare = false
    @State private var showingImport = false

    private var muscles: [String] {
        let all = exercises.map { $0.primaryMuscle }.filter { !$0.isEmpty }
        return ["All"] + Array(Set(all)).sorted()
    }

    private var filtered: [Exercise] {
        exercises.filter { ex in
            let matchesMuscle = selectedMuscle == "All" || ex.primaryMuscle == selectedMuscle
            let matchesSearch = searchText.isEmpty
                || ex.name.localizedCaseInsensitiveContains(searchText)
                || ex.primaryMuscle.localizedCaseInsensitiveContains(searchText)
                || ex.equipment.localizedCaseInsensitiveContains(searchText)
            return matchesMuscle && matchesSearch
        }
    }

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
            ScrollView {
                VStack(spacing: 20) {
                    statsBar
                    if muscles.count > 2 { muscleFilterBar }
                    if filtered.isEmpty {
                        emptyState
                    } else {
                        exerciseList
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Exercises")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search exercises")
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
                        Image(systemName: "ellipsis.circle")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddExercise = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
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

    // MARK: Stats Bar

    private var statsBar: some View {
        HStack(spacing: 10) {
            ExerciseStatPill(value: "\(exercises.count)",
                             label: "Total",
                             icon: "dumbbell.fill",
                             color: .blue)
            ExerciseStatPill(value: "\(exercises.filter { $0.isUserCreated }.count)",
                             label: "Custom",
                             icon: "person.fill",
                             color: .purple)
            ExerciseStatPill(value: "\(exercises.filter { $0.isCardio }.count)",
                             label: "Cardio",
                             icon: "heart.fill",
                             color: .pink)
        }
    }

    // MARK: Muscle Filter Bar

    private var muscleFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(muscles, id: \.self) { muscle in
                    Button {
                        withAnimation { selectedMuscle = muscle }
                    } label: {
                        HStack(spacing: 5) {
                            if muscle != "All" {
                                Circle()
                                    .fill(muscleColor(muscle))
                                    .frame(width: 6, height: 6)
                            }
                            Text(muscle)
                                .font(.subheadline.bold())
                        }
                        .foregroundStyle(selectedMuscle == muscle ? .white : .primary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 7)
                        .background(
                            selectedMuscle == muscle
                            ? (muscle == "All" ? Color.accentColor : muscleColor(muscle))
                            : Color(.secondarySystemGroupedBackground),
                            in: Capsule()
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Empty State

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "dumbbell")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)
            Text("No Exercises Found")
                .font(.title3.bold())
            if !searchText.isEmpty || selectedMuscle != "All" {
                Text("Try adjusting your search or filter.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Button {
                    showingAddExercise = true
                } label: {
                    Label("Add Exercise", systemImage: "plus")
                        .font(.subheadline.bold())
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(36)
        .frame(maxWidth: .infinity)
    }

    // MARK: Exercise List

    private var exerciseList: some View {
        VStack(spacing: 20) {
            let sections = selectedMuscle == "All" ? grouped : [(key: selectedMuscle, exercises: filtered)]
            ForEach(sections, id: \.key) { section in
                VStack(alignment: .leading, spacing: 10) {
                    if selectedMuscle == "All" {
                        HStack {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(muscleColor(section.key))
                                    .frame(width: 8, height: 8)
                                Text(section.key)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(section.exercises.count)")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(muscleColor(section.key), in: Capsule())
                        }
                        .padding(.leading, 4)
                    }

                    VStack(spacing: 0) {
                        ForEach(Array(section.exercises.enumerated()), id: \.element.id) { idx, exercise in
                            NavigationLink(value: exercise) {
                                ModernExerciseRow(exercise: exercise, muscleColor: muscleColor(exercise.primaryMuscle))
                            }
                            .buttonStyle(.plain)
                            .contentShape(Rectangle())
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                if exercise.isUserCreated {
                                    Button(role: .destructive) {
                                        context.delete(exercise)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                            }

                            if idx < section.exercises.count - 1 {
                                Divider().padding(.leading, 64)
                            }
                        }
                    }
                    .background(Color(.secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
    }

    // MARK: - Helpers

    private func muscleColor(_ muscle: String) -> Color {
        let colors: [Color] = [.blue, .green, .orange, .purple, .red, .cyan, .pink, .indigo, .mint, .yellow]
        guard !muscle.isEmpty else { return .gray }
        return colors[abs(muscle.hashValue) % colors.count]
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

// MARK: - Exercise Stat Pill

private struct ExerciseStatPill: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(color, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.title3.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Modern Exercise Row

private struct ModernExerciseRow: View {
    let exercise: Exercise
    let muscleColor: Color

    var body: some View {
        HStack(spacing: 12) {
            // Thumbnail / icon
            Group {
                if let url = exercise.demonstrationURLs.first {
                    GIFImageView(url: url, canvasColor: .white, contentMode: .scaleAspectFit, isThumbnail: true)
                        .frame(width: 48, height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                } else if let first = exercise.bestThumbnailMedia {
                    ExerciseThumbnailView(media: first)
                } else {
                    ExerciseAnimationView(exercise: exercise, size: 48)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(exercise.name)
                        .font(.subheadline.bold())
                    if exercise.isUserCreated {
                        Image(systemName: "person.fill")
                            .font(.caption2)
                            .foregroundStyle(.purple)
                    }
                    if exercise.isCardio {
                        Text("Cardio")
                            .font(.caption2.bold())
                            .foregroundStyle(.pink)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.pink.opacity(0.12), in: Capsule())
                    }
                }
                HStack(spacing: 6) {
                    if !exercise.primaryMuscle.isEmpty {
                        Text(exercise.primaryMuscle)
                            .font(.caption.bold())
                            .foregroundStyle(muscleColor)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(muscleColor.opacity(0.1), in: Capsule())
                    }
                    if !exercise.equipment.isEmpty {
                        Text(exercise.equipment)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

// MARK: – Filter chip (kept for compatibility)

private struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    isSelected ? Color.accentColor : Color(.secondarySystemFill),
                    in: Capsule()
                )
                .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}

// MARK: – Exercise row (public, used by templates picker)

struct ExerciseRowView: View {
    let exercise: Exercise

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let url = exercise.demonstrationURLs.first {
                    GIFImageView(url: url, canvasColor: .white, contentMode: .scaleAspectFit, isThumbnail: true)
                        .frame(width: 48, height: 48)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                } else if let first = exercise.bestThumbnailMedia {
                    ExerciseThumbnailView(media: first)
                } else {
                    ExerciseAnimationView(exercise: exercise, size: 48)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(exercise.name)
                        .font(.headline)
                    if exercise.isCardio {
                        Image(systemName: "heart.fill")
                            .font(.caption2)
                            .foregroundStyle(.pink)
                    }
                }
                HStack(spacing: 6) {
                    if !exercise.primaryMuscle.isEmpty {
                        Text(exercise.primaryMuscle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    if !exercise.equipment.isEmpty {
                        Text("·")
                            .foregroundStyle(.secondary)
                        Text(exercise.equipment)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()
            if exercise.isUserCreated {
                Image(systemName: "person.fill")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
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
        .frame(width: 48, height: 48)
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
