import SwiftUI

struct ExercisePreviewSheet: View {
    let exercise: Exercise
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Performance.Space.md) {
                    Text(exercise.name).font(Performance.TypeStyle.section)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.horizontal, Performance.Space.md)
                    ExerciseGuide(exercise: exercise)
                    ExerciseHistoryCard(exercise: exercise)
                        .performanceCard().padding(.horizontal, Performance.Space.md)
                }
                .padding(.vertical, Performance.Space.md)
            }
            .background(Performance.Ink.background)
            .navigationTitle("Exercise guide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDragIndicator(.visible)
    }
}

private struct ExerciseGuide: View {
    let exercise: Exercise

    private var videos: [ExerciseMedia] {
        exercise.media.filter { $0.type == .youtubeVideo }.sorted { $0.order < $1.order }
    }

    private var imageMedia: [ExerciseMedia] {
        exercise.media
            .filter { $0.type == .remoteImage || $0.type == .localImage }
            .sorted { lhs, rhs in
                let firstGIF = URL(string: lhs.value)?.isGIF == true
                let secondGIF = URL(string: rhs.value)?.isGIF == true
                return firstGIF == secondGIF ? lhs.order < rhs.order : firstGIF
            }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            heroSection
            infoChips
            if !exercise.instructions.isEmpty {
                instructionsSection
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Hero

    @ViewBuilder
    private var heroSection: some View {
        let demonstrations = exercise.demonstrationURLs
        if !demonstrations.isEmpty || !imageMedia.isEmpty {
            TabView {
                ForEach(demonstrations, id: \.self) { url in
                    GIFImageView(url: url, canvasColor: .white, contentMode: .scaleAspectFit)
                }
                ForEach(imageMedia) { media in
                    PreviewImageView(media: media)
                }
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .frame(height: 220)
            .background(.white)
            .environment(\.colorScheme, .light)
        } else if videos.isEmpty {
            ExerciseAnimationDetailView(exercise: exercise, height: 220)
            Text("General illustration · No demonstration attached")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        ForEach(videos) { video in
            YouTubePlayerView(videoId: video.value)
        }
    }

    // MARK: - Info chips

    private var infoChips: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) { chips }.fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading, spacing: 8) { chips }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var chips: some View {
        // Type
        Label(exercise.exerciseType.displayName, systemImage: exercise.exerciseType.systemImage)
            .font(.caption.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(exercise.isCardio ? Color.pink.opacity(0.15) : Color.blue.opacity(0.15))
            .foregroundStyle(exercise.isCardio ? .pink : .blue)
            .clipShape(Capsule())

        // Muscle group
        if !exercise.primaryMuscle.isEmpty {
            Label(exercise.primaryMuscle, systemImage: "figure.arms.open")
                .font(.caption.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.orange.opacity(0.12))
                .foregroundStyle(.orange)
                .clipShape(Capsule())
        }

        // Equipment
        if !exercise.equipment.isEmpty {
            Label(exercise.equipment, systemImage: "dumbbell")
                .font(.caption.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.purple.opacity(0.12))
                .foregroundStyle(.purple)
                .clipShape(Capsule())
        }
    }

    // MARK: - Instructions

    private var instructionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("How to perform", systemImage: "list.bullet.rectangle.portrait")
                .font(.subheadline.bold())
                .foregroundStyle(.primary)

            let steps = exercise.instructions
                .components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }

            if steps.count > 1 {
                // Numbered step-by-step
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(index + 1)")
                                .font(.caption.bold())
                                .frame(width: 22, height: 22)
                                .background(Color.accentColor.opacity(0.15))
                                .foregroundStyle(Color.accentColor)
                                .clipShape(Circle())
                            Text(step)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            } else {
                // Plain paragraph
                Text(exercise.instructions)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Preview image helper

private struct PreviewImageView: View {
    let media: ExerciseMedia

    var body: some View {
        Group {
            if media.type == .localImage, let uiImage = MediaHelper.loadImage(named: media.value) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .clipped()
            } else if media.type == .remoteImage, let url = URL(string: media.value) {
                if url.isGIF {
                    GIFImageView(url: url, canvasColor: .white, contentMode: .scaleAspectFit)
                } else {
                    CachedAsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let img):
                            img.resizable().scaledToFit().clipped()
                        case .empty:
                            ProgressView()
                        default:
                            Label("Image unavailable", systemImage: "photo")
                        }
                    }
                }
            } else {
                Color(.systemGray5)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 220)
        .clipped()
    }
}
