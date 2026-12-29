import SwiftUI
import SwiftData
import PhotosUI

struct AddEditExerciseView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    // nil = add mode, non-nil = edit mode
    var exercise: Exercise?

    @Query private var library: [Exercise]
    @State private var loaded = false
    @State private var duplicate: Exercise?
    @State private var saveFailed = false
    @State private var trackingConflict = false
    @State private var name = ""
    @State private var primaryMuscle = ""
    @State private var equipment = ""
    @State private var instructions = ""
    @State private var exerciseType: ExerciseType = .strength

    // Media
    @State private var mediaItems: [MediaDraft] = []
    @State private var photosPickerItems: [PhotosPickerItem] = []
    @State private var newRemoteImageURL = ""
    @State private var newVideoURL = ""
    @State private var showingAddImage = false
    @State private var showingAddVideo = false

    private var isEditing: Bool { exercise != nil }
    private var isValid: Bool { Self.validName(name) }

    static func validName(_ name: String) -> Bool {
        !ExerciseRegistry.key(name).isEmpty && name.count <= 160
    }

    var body: some View {
        NavigationStack {
            Form {
                // MARK: Basic info
                Section("Exercise Info") {
                    TextField("Exercise name", text: $name, axis: .vertical)
                        .performanceInput("Name", error: !name.isEmpty && !isValid ? Text("Use a name with letters or numbers, up to 160 characters.") : nil)
                    if let exercise, ExerciseType(rawValue: exercise.exerciseTypeRaw) == nil {
                        Text("Unknown legacy tracking. Review the exercise type before changing it.")
                    }
                    Picker("Type", selection: $exerciseType) {
                        ForEach(ExerciseType.allCases, id: \.self) { type in
                            Label(type.displayName, systemImage: type.systemImage)
                                .tag(type)
                        }
                    }
                    .performanceSegments()
                    if exerciseType == .strength {
                        Text("Track reps with optional external weight.").font(.footnote)
                    } else {
                        Text("Track duration with optional distance and effort.").font(.footnote)
                    }
                    ExerciseAttributePicker(
                        title: exerciseType == .strength ? "Primary muscle" : "Category",
                        symbol: exerciseType.systemImage, value: $primaryMuscle,
                        options: library.filter { $0.exerciseType == exerciseType }.map(\.primaryMuscle)
                            + (exerciseType == .strength ? MuscleGroup.allCases.filter { $0 != .cardio }.map(\.rawValue) : ["Cardio"])
                    )
                    ExerciseAttributePicker(title: "Equipment", symbol: "dumbbell", value: $equipment,
                                            options: library.map(\.equipment) + ["Bodyweight", "Barbell", "Dumbbell", "Machine", "Cable"])
                }
                .listRowBackground(Performance.Ink.surface)

                Section("Instructions") {
                    TextEditor(text: $instructions)
                        .frame(minHeight: 100)
                }

                // MARK: Images
                Section("Images") {
                    ForEach(mediaItems.filter { $0.type != .youtubeVideo }) { draft in
                        MediaDraftRow(draft: draft) {
                            mediaItems.removeAll { $0.id == draft.id }
                        }
                    }

                    PhotosPicker(selection: $photosPickerItems, matching: .images) {
                        Label("Add from Photos", systemImage: "photo.on.rectangle")
                    }
                    .onChange(of: photosPickerItems) { _, newItems in
                        Task { await importPhotos(newItems) }
                    }

                    Button {
                        showingAddImage = true
                    } label: {
                        Label("Add Image URL", systemImage: "link.badge.plus")
                    }
                }

                // MARK: Videos
                Section("YouTube Video") {
                    ForEach(mediaItems.filter { $0.type == .youtubeVideo }) { draft in
                        MediaDraftRow(draft: draft) {
                            mediaItems.removeAll { $0.id == draft.id }
                        }
                    }

                    Button {
                        showingAddVideo = true
                    } label: {
                        Label("Add YouTube URL", systemImage: "play.rectangle.fill")
                    }
                }
            }
            .performanceList()
            .navigationTitle(isEditing ? "Edit Exercise" : "Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!isValid)
                }
            }
            .alert("A similar exercise exists", isPresented: Binding(get: { duplicate != nil }, set: { if !$0 { duplicate = nil } })) {
                Button("Use Existing") { dismiss() }
                Button("Rename Variation") { duplicate = nil }
                Button("Cancel", role: .cancel) {}
            } message: {
                if let duplicate { Text("\(duplicate.name) · \(duplicate.equipment). Use the existing entry or add a distinguishing detail to the variation name.") }
            }
            .alert("Add Image URL", isPresented: $showingAddImage) {
                TextField("https://example.com/image.jpg", text: $newRemoteImageURL)
                Button("Add") {
                    let urlStr = newRemoteImageURL.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !urlStr.isEmpty {
                        mediaItems.append(MediaDraft(type: .remoteImage, value: urlStr))
                    }
                    newRemoteImageURL = ""
                }
                Button("Cancel", role: .cancel) { newRemoteImageURL = "" }
            } message: {
                Text("Paste an external image URL.")
            }
            .alert("Add YouTube URL", isPresented: $showingAddVideo) {
                TextField("https://youtube.com/watch?v=...", text: $newVideoURL)
                Button("Add") {
                    let input = newVideoURL.trimmingCharacters(in: .whitespacesAndNewlines)
                    if let videoId = YouTubeHelper.extractVideoId(from: input),
                       !mediaItems.contains(where: { $0.type == .youtubeVideo && $0.value == videoId }) {
                        mediaItems.append(MediaDraft(type: .youtubeVideo, value: videoId))
                    }
                    newVideoURL = ""
                }
                Button("Cancel", role: .cancel) { newVideoURL = "" }
            } message: {
                Text("Paste a YouTube URL or video ID.")
            }
            .alert("Keep the original tracking type", isPresented: $trackingConflict) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("This exercise has workout history. Create a distinctly named variation to track different measurements.")
            }
            .alert("Couldn’t save exercise. Try again.", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            }
            .onAppear {
                guard !loaded else { return }
                loaded = true
                populateFields()
            }
        }
    }

    // MARK: – Load existing data

    private func populateFields() {
        guard let ex = exercise else { return }
        name = ex.name
        primaryMuscle = ex.primaryMuscle
        equipment = ex.equipment
        instructions = ex.instructions
        exerciseType = ex.exerciseType
        mediaItems = ex.media.sorted { $0.order < $1.order }.map { m in
            MediaDraft(originalId: m.id, type: m.type, value: m.value)
        }
    }

    // MARK: – Photos import

    @MainActor
    private func importPhotos(_ items: [PhotosPickerItem]) async {
        for item in items {
            guard let data = try? await item.loadTransferable(type: Data.self) else { continue }
            if let fileName = MediaHelper.saveImageData(data) {
                mediaItems.append(MediaDraft(type: .localImage, value: fileName))
            }
        }
        photosPickerItems = []
    }

    // MARK: – Save

    private func save() {
        if exercise?.name != name,
           let match = library.first(where: { $0.id != exercise?.id && $0.redirectID == nil && ExerciseRegistry.key($0.name) == ExerciseRegistry.key(name) }) {
            duplicate = match
            return
        }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !ExerciseRegistry.key(trimmedName).isEmpty, trimmedName.count <= 160 else { return }

        var removedPhotos: [String] = []
        do {
            if let exercise, exercise.exerciseType != exerciseType {
                let id = exercise.id
                let links = FetchDescriptor<SessionExercise>(predicate: #Predicate { $0.exercise?.id == id })
                if try context.fetchCount(links) > 0 {
                    trackingConflict = true
                    return
                }
            }
            try LibraryWrite.save(in: context) {
                applyChanges(trimmedName: trimmedName, removedPhotos: &removedPhotos)
            }
            // Preserve the original files if SwiftData rolls the edit back.
            for file in removedPhotos { MediaHelper.deleteFile(named: file) }
            dismiss()
        } catch {
            saveFailed = true
        }
    }

    private func applyChanges(trimmedName: String, removedPhotos: inout [String]) {
        let ex: Exercise
        if let existing = exercise {
            ex = existing
            ex.name = trimmedName
            // Keep imported values verbatim when editing unrelated fields.
            if ex.primaryMuscle != primaryMuscle { ex.primaryMuscle = primaryMuscle }
            if ex.equipment != equipment { ex.equipment = equipment }
            ex.instructions = instructions.trimmingCharacters(in: .whitespaces)
            if ex.exerciseType != exerciseType { ex.exerciseType = exerciseType }

            // Remove old media that was deleted
            let keepIds = Set(mediaItems.compactMap { $0.originalId })
            for m in ex.media where !keepIds.contains(m.id) {
                if m.type == .localImage {
                    removedPhotos.append(m.value)
                }
                context.delete(m)
            }
        } else {
            ex = Exercise(
                name: trimmedName,
                primaryMuscle: primaryMuscle.trimmingCharacters(in: .whitespaces),
                equipment: equipment.trimmingCharacters(in: .whitespaces),
                instructions: instructions.trimmingCharacters(in: .whitespaces),
                isUserCreated: true,
                exerciseType: exerciseType
            )
            context.insert(ex)
        }

        // Upsert media
        for (index, draft) in mediaItems.enumerated() {
            if let existingId = draft.originalId,
               let existing = ex.media.first(where: { $0.id == existingId }) {
                existing.order = index
            } else {
                let m = ExerciseMedia(type: draft.type, value: draft.value, order: index)
                m.exercise = ex
                context.insert(m)
            }
        }
    }
}

private struct ExerciseAttributePicker: View {
    let title: LocalizedStringKey
    let symbol: String
    @Binding var value: String
    let options: [String]
    @State private var presented = false

    var body: some View {
        Button {
            presented = true
        } label: {
            VStack(alignment: .leading, spacing: Performance.Space.xxs) {
                Label(title, systemImage: symbol).font(.footnote).foregroundStyle(Performance.Ink.secondary)
                HStack {
                    if value.isEmpty { Text("Choose").foregroundStyle(Performance.Ink.accentText) }
                    else { Text(value).foregroundStyle(Performance.Ink.text) }
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").accessibilityHidden(true)
                }
            }
            .frame(minHeight: Performance.Size.input)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $presented) {
            ExerciseChoices(title: title, options: ExerciseFilter.options(options + [value]),
                            current: value.isEmpty ? nil : value, allowsCustom: true) { value = $0 ?? "" }
        }
    }
}

// MARK: – Draft model

private struct MediaDraft: Identifiable {
    /// Stable identity for SwiftUI list diffing.
    let id: UUID
    /// Original SwiftData record UUID (nil for newly added items).
    let originalId: UUID?
    let type: MediaType
    let value: String

    init(originalId: UUID? = nil, type: MediaType, value: String) {
        self.id = UUID()
        self.originalId = originalId
        self.type = type
        self.value = value
    }
}

// MARK: – Draft row

private struct MediaDraftRow: View {
    let draft: MediaDraft
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            switch draft.type {
            case .localImage:
                if let img = MediaHelper.loadImage(named: draft.value) {
                    Image(uiImage: img)
                        .resizable().scaledToFill()
                        .frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            case .remoteImage:
                AsyncImage(url: URL(string: draft.value)) { phase in
                    if let img = phase.image {
                        img.resizable().scaledToFill()
                    } else {
                        Image(systemName: "photo")
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            case .youtubeVideo:
                Image(systemName: "play.rectangle.fill")
                    .font(.title2)
                    .foregroundStyle(.red)
                    .frame(width: 44, height: 44)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(draft.type == .youtubeVideo ? "YouTube Video" :
                     draft.type == .localImage ? "Local Image" : "Remote Image")
                    .font(.subheadline)
                Text(draft.value)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Button(role: .destructive, action: onDelete) {
                Image(systemName: "minus.circle.fill")
                    .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
        }
    }
}
