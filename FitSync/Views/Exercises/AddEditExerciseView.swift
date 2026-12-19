import SwiftUI
import SwiftData
import PhotosUI

struct AddEditExerciseView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    // nil = add mode, non-nil = edit mode
    var exercise: Exercise?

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
    private var isValid: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                // MARK: Basic info
                Section("Exercise Info") {
                    TextField("Name", text: $name)
                    Picker("Type", selection: $exerciseType) {
                        ForEach(ExerciseType.allCases, id: \.self) { type in
                            Label(type.displayName, systemImage: type.systemImage)
                                .tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    if exerciseType == .strength {
                        TextField("Primary Muscle (e.g. Chest)", text: $primaryMuscle)
                        TextField("Equipment (e.g. Barbell)", text: $equipment)
                    } else {
                        TextField("Category (e.g. Cardio)", text: $primaryMuscle)
                        TextField("Equipment (e.g. Treadmill)", text: $equipment)
                    }
                }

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
            .navigationTitle(isEditing ? "Edit Exercise" : "New Exercise")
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
                    if let videoId = YouTubeHelper.extractVideoId(from: input) {
                        mediaItems.append(MediaDraft(type: .youtubeVideo, value: videoId))
                    }
                    newVideoURL = ""
                }
                Button("Cancel", role: .cancel) { newVideoURL = "" }
            } message: {
                Text("Paste a YouTube URL or video ID.")
            }
            .onAppear { populateFields() }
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
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        guard !trimmedName.isEmpty else { return }

        let ex: Exercise
        if let existing = exercise {
            ex = existing
            ex.name = trimmedName
            ex.primaryMuscle = primaryMuscle.trimmingCharacters(in: .whitespaces)
            ex.equipment = equipment.trimmingCharacters(in: .whitespaces)
            ex.instructions = instructions.trimmingCharacters(in: .whitespaces)
            ex.exerciseType = exerciseType

            // Remove old media that was deleted
            let keepIds = Set(mediaItems.compactMap { $0.originalId })
            for m in ex.media where !keepIds.contains(m.id) {
                if m.type == .localImage {
                    MediaHelper.deleteFile(named: m.value)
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

        try? context.save()
        dismiss()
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
