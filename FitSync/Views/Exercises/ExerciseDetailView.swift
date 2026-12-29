import SwiftUI
import SwiftData

struct ExerciseDetailView: View {
    @Query private var library: [Exercise]
    @Bindable var exercise: Exercise
    @Environment(\.modelContext) private var context
    @State private var showingEdit = false
    @Environment(\.dismiss) private var dismiss
    @State private var mergeTarget: Exercise?
    @State private var failed = false

    private var compatible: [Exercise] {
        guard exercise.isUserCreated, exercise.redirectID == nil else { return [] }
        return library.filter {
            !$0.isUserCreated && $0.redirectID == nil && $0.exerciseType == exercise.exerciseType &&
            ExerciseRegistry.key($0.name) == ExerciseRegistry.key(exercise.name) &&
            ExerciseRegistry.equipmentKey($0.equipment) == ExerciseRegistry.equipmentKey(exercise.equipment)
        }
    }

    private var imageMedia: [ExerciseMedia] {
        exercise.instructionalMedia
            .filter { $0.type == .remoteImage || $0.type == .localImage }
            .sorted { $0.order < $1.order }
    }

    private var videoMedia: [ExerciseMedia] {
        exercise.instructionalMedia
            .filter { $0.type == .youtubeVideo }
            .sorted { $0.order < $1.order }
    }

    var body: some View {
        List {
            if let metadata = BundledLibrary.movements[exercise.id] {
                Section("Movement") {
                    Text("\(metadata.family.capitalized) · \(metadata.impact) impact · Level \(metadata.level) of 3")
                    if !metadata.secondary.isEmpty {
                        Text("Also works \(metadata.secondary.joined(separator: ", "))")
                    }
                    Text("Pending fitness-professional review")
                }
            }
            let related = library.filter { $0.id != exercise.id && $0.redirectID == nil && $0.familyID == exercise.familyID }
            if !related.isEmpty {
                DisclosureGroup("Related movements") {
                    ForEach(related.sorted { $0.name < $1.name }) { move in
                        NavigationLink { ExerciseDetailView(exercise: move) } label: {
                            VStack(alignment: .leading) {
                                Text(move.name)
                                Text(move.equipment).font(.footnote)
                                if move.tracking != exercise.tracking {
                                    Text("Different tracking · Review measurements").font(.caption)
                                } else if move.primaryMuscle == exercise.primaryMuscle && move.equipment != exercise.equipment {
                                    Text("Equipment alternative").font(.caption)
                                } else if let current = BundledLibrary.movements[exercise.id],
                                          let alternative = BundledLibrary.movements[move.id],
                                          current.level != alternative.level {
                                    Text(alternative.level < current.level ? "Lower difficulty" : "Higher difficulty").font(.caption)
                                } else {
                                    Text("Related variation").font(.caption)
                                }
                            }
                        }
                    }
                }
            }
            Section {
                VStack(alignment: .leading, spacing: Performance.Space.xs) {
                    Text(exercise.name).font(Performance.TypeStyle.title)
                        .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                    Label(exercise.tracking.category.capitalized, systemImage: exercise.isCardio ? "timer" : exercise.exerciseType.systemImage)
                        .font(.headline).foregroundStyle(Performance.Ink.accentText)
                }
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))

            // MARK: Hero — images or animated illustration
            Section {
                let demonstrations = exercise.demonstrationURLs
                if !demonstrations.isEmpty || !imageMedia.isEmpty {
                    DemonstrationPager(name: exercise.name, urls: demonstrations,
                                       images: imageMedia, height: 300) { media in
                        ExerciseDetailImageView(media: media)
                    }
                } else {
                    Text("General illustration · No demonstration attached").font(.caption)
                    ExerciseAnimationDetailView(exercise: exercise, height: 300)
                        .listRowInsets(EdgeInsets())
                }
            }
            .listRowInsets(EdgeInsets())

            Section("Tracking") {
                FavoriteExerciseButton(id: exercise.id)
                if exercise.isUserCreated {
                    Label("Custom exercise", systemImage: "person")
                }
                if exercise.tracking.supports("assistance") {
                    Text("Record the amount of assistance provided.")
                }
                if exercise.tracking.supports("perHand") {
                    Text("Record the weight in one hand.")
                }
            }
            Section("Training history") { ExerciseHistoryCard(exercise: exercise) }

            // MARK: Info
            if !exercise.primaryMuscle.isEmpty || !exercise.equipment.isEmpty || exercise.isCardio {
                Section("Details") {
                    if !exercise.primaryMuscle.isEmpty {
                        LabeledContent("Muscle Group", value: exercise.primaryMuscle)
                    }
                    if !exercise.equipment.isEmpty {
                        LabeledContent("Equipment", value: exercise.equipment)
                    }
                    LabeledContent("Tracked As") {
                        Text(exercise.tracking.required.map { field in
                            switch field {
                            case "external", "assistance", "perHand": exercise.tracking.loadLabel
                            case "reps": String(localized: "Repetitions")
                            case "duration": String(localized: "Duration")
                            case "hold": String(localized: "Hold")
                            case "distance": String(localized: "Distance")
                            default: field
                            }
                        }.joined(separator: " · "))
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

            if !exercise.isUserCreated && exercise.name != "Standing Hamstring Hinge" {
                if exercise.tracking.supports("hold") {
                    Text("Breathe steadily during the hold. End the interval when you can no longer maintain the starting position.")
                } else if exercise.tracking.category == "strength" && exercise.tracking.supports("reps") {
                    Text("Use a range you can control. Avoid using momentum to finish a repetition.")
                }
            }

            if compatible.count == 1, let target = compatible.first {
                Button("Merge history into \(target.name)") { mergeTarget = target }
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
                        DemonstrationVideo(media: media)
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    }
                }
            }
        }
        .performanceList()
        .navigationTitle("Exercise")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { showingEdit = true }
            }
        }
        .confirmationDialog("Confirm both entries use the same technique, equipment and tracking. The custom entry will be hidden and its history linked to the existing exercise.", isPresented: Binding(get: { mergeTarget != nil }, set: { if !$0 { mergeTarget = nil } }), titleVisibility: .visible, presenting: mergeTarget) { target in
            Button("Merge compatible records", role: .destructive) {
                do {
                    try SeedData.mergePersonal(exercise, into: target, context: context)
                    dismiss()
                } catch { failed = true }
            }
            Button("Keep Separate", role: .cancel) {}
        }
        .alert("Couldn’t merge exercises", isPresented: $failed) { Button("OK") {} }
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
                            img.resizable().scaledToFit()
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
                Image(uiImage: img).resizable().scaledToFit().clipped()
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
                .flatMap(\.sortedSets).filter { $0.isLogged && ($0.durationSeconds > 0 || $0.reps > 0) }
            return sets.isEmpty ? nil : (session.date, sets)
        }
        VStack(alignment: .leading, spacing: 9) {
            if let (date, sets) = records.first {
                Label("Last trained \(date, format: .dateTime.month().day().year())", systemImage: "clock.arrow.circlepath")
                    .font(.subheadline.bold())
                if !exercise.tracking.volume || exercise.tracking.supports("side") {
                    ForEach(sets) { set in Text(set.measurementSummary(unit)) }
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
            guard let mask = row.fillableFields, let rules = row.sessionExercise?.tracking,
                  !rules.supports("side") else { continue }
            if rules.volume && mask & SmartLogging.load != 0 { row.weight = weights[index] }
            if rules.supports("reps"), mask & SmartLogging.reps != 0, let reps, reps.indices.contains(index) { row.reps = reps[index] }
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

struct DemonstrationPager<MediaImage: View>: View {
    let name: String
    let urls: [URL]
    let images: [ExerciseMedia]
    let height: CGFloat
    let image: (ExerciseMedia) -> MediaImage
    @State private var selection = 0
    @State private var visible = false

    private var requiresDisclosure: Bool {
        if urls.indices.contains(selection) {
            return MediaProvenance.lookup("bundled:" + urls[selection].lastPathComponent).requiresDisclosure
        }
        let index = selection - urls.count
        guard images.indices.contains(index) else { return false }
        let media = images[index]
        return media.provenance.requiresDisclosure
    }

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $selection) {
                ForEach(Array(urls.enumerated()), id: \.element) { index, url in
                    GIFImageView(url: url, canvasColor: .white, contentMode: .scaleAspectFit,
                                 isThumbnail: !visible || selection != index)
                        .accessibilityLabel("Demonstration of \(name)")
                        .tag(index)
                }
                ForEach(Array(images.enumerated()), id: \.element.id) { index, media in
                    ZStack {
                        if visible && selection == urls.count + index { image(media) }
                    }
                    .tag(urls.count + index)
                }
            }
            .onAppear { visible = true }
            .onDisappear { visible = false }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .frame(height: height)
            .background(.white)
            .environment(\.colorScheme, .light)
            .onChange(of: urls.count + images.count) { _, count in
                if selection >= count { selection = 0 }
            }
            if requiresDisclosure { DemonstrationDisclosure() }
        }
    }
}

struct DemonstrationVideo: View {
    let media: ExerciseMedia

    var body: some View {
        VStack(spacing: 0) {
            YouTubePlayerView(videoId: media.value)
            if media.provenance.requiresDisclosure { DemonstrationDisclosure() }
        }
    }
}

private struct DemonstrationDisclosure: View {
    @State private var showingDisclosure = false

    var body: some View {
        HStack(spacing: 4) {
            Label("AI-generated demonstration", systemImage: "sparkles")
                .fixedSize(horizontal: false, vertical: true)
            Button {
                showingDisclosure = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.body)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Show AI Content Disclosure")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 8)
        .sheet(isPresented: $showingDisclosure) {
            NavigationStack {
                AIContentDisclosureView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showingDisclosure = false }
                        }
                    }
            }
        }
    }
}

struct AIContentDisclosureView: View {
    var body: some View {
        ScrollView {
            Text("Some exercise demonstrations in FitSync are AI-generated. They are intended for illustrative fitness guidance and may not perfectly represent correct exercise technique. Always use appropriate form and seek professional guidance when necessary.")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Performance.Space.md)
        }
        .navigationTitle("AI Content Disclosure")
        .navigationBarTitleDisplayMode(.inline)
    }
}
