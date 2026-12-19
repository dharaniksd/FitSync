import SwiftUI
import SwiftData

struct ExerciseDetailView: View {
    @Bindable var exercise: Exercise
    @Environment(\.modelContext) private var context
    @State private var showingEdit = false

    private var imageMedia: [ExerciseMedia] {
        exercise.media
            .filter { $0.type == .remoteImage || $0.type == .localImage }
            .sorted { $0.order < $1.order }
    }

    private var videoMedia: [ExerciseMedia] {
        exercise.media
            .filter { $0.type == .youtubeVideo }
            .sorted { $0.order < $1.order }
    }

    var body: some View {
        List {
            // MARK: Hero — images or animated illustration
            Section {
                let demonstrations = exercise.demonstrationURLs
                if !demonstrations.isEmpty || !imageMedia.isEmpty {
                    TabView {
                        ForEach(demonstrations, id: \.self) { url in
                            GIFImageView(url: url, canvasColor: .white, contentMode: .scaleAspectFit)
                        }
                        ForEach(imageMedia) { media in
                            ExerciseDetailImageView(media: media)
                        }
                    }
                    .tabViewStyle(.page)
                    .indexViewStyle(.page(backgroundDisplayMode: .always))
                    .frame(height: 240)
                    .background(.white)
                    .environment(\.colorScheme, .light)
                } else {
                    ExerciseAnimationDetailView(exercise: exercise, height: 240)
                        .listRowInsets(EdgeInsets())
                }
            }
            .listRowInsets(EdgeInsets())

            Section("Training history") { ExerciseHistoryCard(exercise: exercise) }

            // MARK: Info
            Section("Details") {
                LabeledContent("Type") {
                    HStack(spacing: 6) {
                        Image(systemName: exercise.exerciseType.systemImage)
                            .accessibilityHidden(true)
                        Text(exercise.exerciseType.displayName)
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(exercise.isCardio ? .pink : .blue)
                }
                .fixedSize(horizontal: false, vertical: true)
                if !exercise.primaryMuscle.isEmpty {
                    LabeledContent("Muscle Group", value: exercise.primaryMuscle)
                }
                if !exercise.equipment.isEmpty {
                    LabeledContent("Equipment", value: exercise.equipment)
                }
                if exercise.isCardio {
                    LabeledContent("Tracked As") {
                        Text("Duration + Level")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            // MARK: Instructions
            if !exercise.instructions.isEmpty {
                Section("Instructions") {
                    Text(exercise.instructions)
                        .font(.body)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            // MARK: Muscle Map
            Section("Muscle Map") {
                AnimatedMuscleMapView(exercise: exercise)
                    .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
            }

            // MARK: Video demos
            if !videoMedia.isEmpty {
                Section("Video Demo") {
                    ForEach(videoMedia) { media in
                        YouTubePlayerView(videoId: media.value)
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { showingEdit = true }
            }
        }
        .sheet(isPresented: $showingEdit) {
            AddEditExerciseView(exercise: exercise)
        }
    }
}

// MARK: – Full-size image

private struct ExerciseDetailImageView: View {
    let media: ExerciseMedia

    var body: some View {
        switch media.type {
        case .remoteImage:
            if let url = URL(string: media.value) {
                if url.isGIF {
                    GIFImageView(url: url, canvasColor: .white, contentMode: .scaleAspectFit)
                        .frame(maxWidth: .infinity)
                } else {
                    CachedAsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let img):
                            img.resizable().scaledToFill()
                        case .failure:
                            brokenImageView
                        default:
                            ProgressView()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                    .clipped()
                }
            } else {
                brokenImageView
            }
        case .localImage:
            if let img = MediaHelper.loadImage(named: media.value) {
                Image(uiImage: img).resizable().scaledToFill().clipped()
            } else {
                brokenImageView
            }
        case .youtubeVideo:
            EmptyView()
        }
    }

    private var brokenImageView: some View {
        Image(systemName: "photo.slash")
            .font(.largeTitle)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.secondarySystemFill))
    }
}

// Finished sessions retain only completed sets, including legacy sets from before isLogged.
struct ExerciseHistoryCard: View {
    let exercise: Exercise
    var active: SessionExercise?
    var target: Int?
    @Query(filter: #Predicate<WorkoutSession> { $0.isFinished }, sort: \WorkoutSession.date, order: .reverse)
    private var sessions: [WorkoutSession]
    @Environment(\.modelContext) private var context
    @State private var saveFailed = false
    private var unit: WeightUnit { UserSettings.shared.weightUnit }

    private var canSuggest: Bool {
        guard let profile = UserSettings.shared.profile,
              profile.limitations.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        if let day = profile.checkInDate, Calendar.current.isDateInToday(day) {
            return profile.energy != .low && (profile.sleepHours ?? 8) >= 6
        }
        return true
    }

    private func display(_ kg: Double) -> String {
        WeightUnit.kg.convert(kg, to: unit).formatted(.number.precision(.fractionLength(0...2)))
    }

    var body: some View {
        let records = sessions.compactMap { session -> (Date, [SetEntry])? in
            let sets = session.sortedExercises.filter { $0.exercise?.id == exercise.id }
                .flatMap(\.sortedSets).filter { exercise.isCardio ? $0.durationSeconds > 0 : $0.reps > 0 }
            return sets.isEmpty ? nil : (session.date, sets)
        }
        VStack(alignment: .leading, spacing: 9) {
            if let (date, sets) = records.first {
                Label("Last trained \(date, format: .dateTime.month().day().year())", systemImage: "clock.arrow.circlepath")
                    .font(.subheadline.bold())
                if exercise.isCardio {
                    ForEach(sets) { set in
                        Text("\(Duration.seconds(set.durationSeconds), format: .time(pattern: .minuteSecond)) · Level \(set.cardioLevel)")
                    }
                } else {
                    let working = sets.filter { $0.setType == .working }
                    let prior = records.dropFirst().first?.1.filter { $0.setType == .working } ?? []
                    let destinations = active?.sortedSets.filter { $0.setType == .working } ?? []
                    let recommendations = working.enumerated().map { index, set in
                        let goal = destinations.indices.contains(index) ? destinations[index].reps : target ?? 12
                        return LoadProgression.next(set, prior: prior.indices.contains(index) ? prior[index] : nil,
                                                    goal: goal, date: date, unit: unit)
                    }
                    ForEach(sets) { set in
                        HStack {
                            Text("\(set.setType.shortName)\(set.setNumber) · \(display(set.weight)) \(unit.rawValue) × \(set.reps)")
                            Spacer()
                            if canSuggest, let i = working.firstIndex(where: { $0.id == set.id }), set.weight > 0 {
                                Text("Next \(display(recommendations[i])) \(unit.rawValue) × \(destinations.indices.contains(i) ? destinations[i].reps : target ?? 12)").foregroundStyle(.indigo)
                            }
                        }
                    }
                    if let best = records.flatMap({ $0.1 }).filter({ $0.setType != .warmup }).map(\.weight).max(), best > 0 {
                        Label("Heaviest lift · \(display(best)) \(unit.rawValue)", systemImage: "trophy.fill")
                            .foregroundStyle(.secondary)
                    }
                    if !canSuggest {
                        Text("Load suggestions paused. Review your profile and daily check-in.")
                    } else if working.contains(where: { $0.weight > 0 }) {
                        Text("Repeat the load until you meet the rep target twice with good form. After a two-week break, start lighter.")
                            .foregroundStyle(.secondary)
                    }
                    if zip(destinations, working).contains(where: { !$0.0.isLogged }) {
                        ViewThatFits {
                            HStack { actions(destinations, working, recommendations) }
                            VStack { actions(destinations, working, recommendations) }
                        }
                        .buttonStyle(.bordered)
                    }
                }
            } else {
                Label("Finish a workout to see your previous sets here.", systemImage: "clock")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.footnote.monospacedDigit())
        .alert("Couldn’t save weights", isPresented: $saveFailed) { Button("OK") {} }
    }

    @ViewBuilder
    private func actions(_ rows: [SetEntry], _ last: [SetEntry], _ next: [Double]) -> some View {
        Button("Use previous") { apply(rows, weights: last.map(\.weight), reps: last.map(\.reps)) }
        if canSuggest && last.contains(where: { $0.weight > 0 }) {
            Button("Apply suggestions") { apply(rows, weights: next) }
        }
    }

    private func apply(_ rows: [SetEntry], weights: [Double], reps: [Int]? = nil) {
        for (index, row) in rows.enumerated() where !row.isLogged && weights.indices.contains(index) {
            row.weight = weights[index]
            if let reps { row.reps = reps[index] }
        }
        do { try context.save() } catch { saveFailed = true }
    }
}

enum LoadProgression {
    static func next(_ set: SetEntry, prior: SetEntry?, goal: Int, date: Date, unit: WeightUnit) -> Double {
        let kg = set.weight
        guard kg > 0 else { return 0 }
        if Date.now.timeIntervalSince(date) >= 14 * 86400 { return kg * 0.9 }
        guard goal > 0, let prior, abs(prior.weight - kg) < 0.01 else { return kg }
        if set.reps < goal && prior.reps < goal && set.reps < prior.reps { return kg * 0.95 }
        let step = unit == .kg ? 2.5 : WeightUnit.lb.convert(5, to: .kg)
        guard min(set.reps, prior.reps) >= goal, max(set.rpe, prior.rpe) < 9,
              step <= kg * 0.1 else { return kg }
        return kg + step
    }
}
