import SwiftUI
import SwiftData
import AudioToolbox

private enum WorkoutField: Hashable {
    case weight(UUID), reps(UUID), duration(UUID), distance(UUID)
}

struct ActiveSessionView: View {
    @Bindable var session: WorkoutSession
    var showExistingOptions = false
    var onClose: (() -> Void)?

    private func closeEditor() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }

    @State private var existingOptionsPresented = false
    @State private var didOpen = false
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalSize
    @FocusState private var focusedField: WorkoutField?
    @State private var now = Date()
    @State private var saveError: String?
    private var current: SessionExercise? {
        session.sessionExercises.first { $0.id == session.currentExerciseID }
    }

    private var remaining: Int {
        WorkoutLog.remaining(session, at: now)
    }

    private var timerStart: Date? {
        session.runningSince?.addingTimeInterval(-session.duration)
    }

    private var elapsedSeconds: Int { Int(session.elapsed(at: now)) }

    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject private var healthKit = HealthKitManager.shared
    private let watchConnectivity = WatchConnectivityManager.shared

    private var liveStatus: WorkoutStatus? {
        guard let timerStart, !session.isFinished else { return nil }
        let stats = sessionStats
        let unit = UserSettings.shared.weightUnit
        return WorkoutStatus(id: session.id, start: timerStart, exercises: stats.exerciseCount,
                             sets: stats.setCount, volume: WeightUnit.kg.convert(stats.totalVolume, to: unit),
                             unit: unit.rawValue)
    }

    @State private var showingAddExercise = false
    @State private var showingFinishConfirm = false
    @State private var showingCancelConfirm = false
    @State private var showingPlateCalculator = false
    @State private var previewExercise: Exercise?

    private var timeString: String {
        let h = elapsedSeconds / 3600
        let m = (elapsedSeconds % 3600) / 60
        let s = elapsedSeconds % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%d:%02d", m, s)
    }

    private var sessionStats: SessionStats {
        SessionStats(session: session)
    }

    private var estimatedCalories: Double {
        // Live estimate during the session using elapsed time + bodyweight
        let bwKg = CalorieBurnCalculator.bodyweightInKg(settings: UserSettings.shared)
        let bw = bwKg > 20 ? bwKg : 75.0
        return CalorieBurnCalculator.estimateFromDuration(TimeInterval(elapsedSeconds), bodyweightKg: bw)
    }

    var body: some View {
        ScrollViewReader { proxy in
            if session.isFinished && session.modelContext != nil {
                WorkoutRecap(session: session, close: closeEditor)
            } else if session.modelContext == nil {
                ContentUnavailableView("Workout closed", systemImage: "checkmark.circle")
            } else {
                VStack(spacing: 0) {
                    workoutList
                        .onChange(of: session.currentExerciseID) {
                            guard focusedField == nil else { return }
                            withAnimation(Performance.feedback(reduceMotion: reduceMotion)) { proxy.scrollTo("workoutSummary", anchor: .top) }
                        }
                        .onChange(of: current?.currentSet?.id) { old, next in
                            guard let old, let next, focusedField == nil,
                                  current?.sets.contains(where: { $0.id == old && $0.isLogged }) == true else { return }
                            withAnimation(Performance.feedback(reduceMotion: reduceMotion)) {
                                proxy.scrollTo(next, anchor: typeSize.isAccessibilitySize ? .top : .center)
                            }
                        }
                    if focusedField == nil && !inlineControls {
                        controls
                    }
                }
            }
        }
        .confirmationDialog("You already have an unfinished workout", isPresented: $existingOptionsPresented, titleVisibility: .visible) {
            Button("Resume workout") { resume() }
            if session.sessionExercises.contains(where: { $0.sets.contains(where: \.isLogged) }) {
                Button("Finish workout") { showingFinishConfirm = true }
            }
            Button("Discard workout", role: .destructive) { showingCancelConfirm = true }
            Button("Go back", role: .cancel) { closeEditor() }
        }
    }

    // A tall pinned control panel can otherwise cover the entire list.
    private var inlineControls: Bool {
        typeSize.isAccessibilitySize || verticalSize == .compact
    }

    private var workoutList: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: Performance.Space.sm) {
                    if let template = session.template {
                        Text(template.title).font(.headline)
                    }
                    let layout = typeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading))
                        : AnyLayout(HStackLayout(spacing: Performance.Space.xs))
                    layout {
                        Text(timeString)
                            .font(Performance.TypeStyle.statistic.monospacedDigit())
                            .accessibilityLabel("Workout duration")
                            .accessibilityValue(Text(Duration.seconds(elapsedSeconds), format: .units(width: .wide)))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button(session.isPaused ? "Resume" : "Pause",
                               systemImage: session.isPaused ? "play.fill" : "pause.fill") {
                            focusedField = nil
                            if session.isPaused { resume() } else { pause() }
                        }
                        .buttonStyle(PerformanceButtonStyle(kind: .secondary))
                    }
                    let count = session.sessionExercises.filter(\.isComplete).count
                    let total = session.sessionExercises.count
                    if total > 0 {
                        ProgressView(value: Double(count), total: Double(total)) {
                            WorkoutExerciseCount(completed: count, total: total)
                        } currentValueLabel: {
                            Text(Double(count) / Double(total), format: .percent.precision(.fractionLength(0)))
                        }
                    }
                    Label("Estimated energy · \(Int(estimatedCalories)) kcal", systemImage: "flame.fill")
                        .font(.footnote).foregroundStyle(Performance.Ink.secondary)
                }
                .padding(.vertical, Performance.Space.xs)
                .id("workoutSummary")
                .listRowBackground(Performance.Ink.surface)
            }
            if inlineControls && remaining > 0 && !session.isPaused {
                Section { restControls }
            }
            if session.isPaused {
                Section {
                    Label("Workout paused", systemImage: "pause.fill").foregroundStyle(Performance.Ink.accentText)
                    Button("Save and leave") {
                        save()
                        if saveError == nil { closeEditor() }
                    }
                }
            } else if let current {
                SessionExerciseSection(sessionExercise: current, previewExercise: $previewExercise, focus: $focusedField,
                    onRest: {
                        SmartLogging.afterLog(current, session: session, context: context)
                        if SmartLogging.autoRest { setRest(current.plannedRestSeconds ?? UserSettings.shared.restTimerDuration) }
                        else { clearRest() }
                        if saveError == nil { watchConnectivity.refreshWorkout() }
                    }, onStop: clearRest,
                    onRemove: { remove(current) }, onSave: save,
                    onError: { saveError = $0 })
                    .id(current.id)
            }
            if inlineControls { Section { workoutActions } }
            if healthKit.isAuthorized && HealthOptions.export {
                Section("Apple Health") {
                    Picker("Activity", selection: $session.healthCategory) {
                        Text("Suggested").tag(String?.none)
                        ForEach(WorkoutCategory.allCases, id: \.rawValue) { Text($0.rawValue).tag(Optional($0.rawValue)) }
                    }
                    Text(HealthOptions.category(session).rawValue)
                }
            }
            Section("Workout exercises") {
                ForEach(session.sortedExercises) { exercise in
                    Button { select(exercise) } label: {
                        ExerciseProgressRow(exercise: exercise, selected: current?.id == exercise.id)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(current?.id == exercise.id ? .isSelected : [])
                    .disabled(session.isPaused)
                    if exercise.isSkipped {
                        SkippedSets(exercise: exercise) { select(exercise) }
                            .disabled(session.isPaused)
                    }
                }
                Button("Add Exercise", systemImage: "plus.circle") { showingAddExercise = true }
                    .buttonStyle(PerformanceButtonStyle(kind: session.sessionExercises.isEmpty ? .primary : .secondary))
                    .disabled(session.isPaused)
            }
            // Health sync status banner
            Section("Health Sync") {
                LabeledContent {
                    Text(healthKit.isAuthorized ? "Connected" : "Not Connected")
                } label: {
                    Label("Apple Health", systemImage: "heart.fill")
                }
                LabeledContent {
                    Text(watchConnectivity.isReachable ? "Connected" : (watchConnectivity.installed ? "Background sync" : "Unavailable"))
                } label: {
                    Label("Apple Watch", systemImage: "applewatch")
                }

                if healthKit.isAvailable && !healthKit.isAuthorized {
                    Button("Connect Apple Health") {
                        Task { await healthKit.connect() }
                    }
                    .disabled(healthKit.isRequestingAccess)
                }

                if let error = healthKit.syncError {
                    HStack {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(Performance.Ink.achievement)
                        Text(error)
                            .font(.caption2)
                            .foregroundStyle(Performance.Ink.achievement)
                    }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .animation(Performance.feedback(reduceMotion: reduceMotion), value: session.currentExerciseID)
        .navigationBarTitleDisplayMode(.inline)
        .performanceList()
        .navigationTitle("Active Workout")
        .navigationBarBackButtonHidden(true)
        .preference(key: WorkoutEditorVisible.self, value: true)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                if case .weight(let id) = focusedField, let rules = current?.tracking {
                    if rules.supports("reps") {
                        Button("Next") { focusedField = .reps(id) }
                            .accessibilityLabel("Move to repetitions")
                    } else if rules.supports("distance") {
                        Button("Next") { focusedField = .distance(id) }
                            .accessibilityLabel("Move to distance")
                    } else if rules.duration {
                        Button("Next") { focusedField = .duration(id) }
                            .accessibilityLabel("Move to duration")
                    }
                }
                Spacer()
                Button("Done") {
                    focusedField = nil
                    save()
                }
            }
            ToolbarItem(placement: .topBarLeading) {
                Button("Minimize", systemImage: "chevron.down") {
                    save()
                    if saveError == nil { closeEditor() }
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    if !session.sessionExercises.isEmpty && !session.isPaused {
                        Menu("Go to exercise", systemImage: "list.number") {
                            ForEach(session.sortedExercises) { exercise in
                                Button {
                                    select(exercise)
                                } label: {
                                    let title = exercise.exercise?.name ?? String(localized: "Exercise")
                                    if exercise.id == session.currentExerciseID {
                                        Label(title, systemImage: "checkmark")
                                    } else {
                                        Text(title)
                                    }
                                }
                            }
                        }
                    }
                    Button("Plate calculator", systemImage: "scalemass.fill") { showingPlateCalculator = true }
                    Button("Discard workout", systemImage: "trash", role: .destructive) { showingCancelConfirm = true }
                } label: {
                    Label("Workout options", systemImage: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingAddExercise) {
            ExercisePickerForSession { exercise in
                addExercise(exercise)
                showingAddExercise = false
            }
        }
        .sheet(isPresented: $showingPlateCalculator) {
            PlateCalculatorView()
        }
        .sheet(item: $previewExercise) { exercise in
            ExercisePreviewSheet(exercise: exercise)
        }
        .alert("Finish Workout?", isPresented: $showingFinishConfirm) {
            Button("Finish") { finishSession() }
            Button("Cancel", role: .cancel) {}
        } message: {
            if session.sessionExercises.contains(where: { !$0.isComplete }) {
                Text("You have skipped or unfinished exercises. Only sets marked Done will be saved to history.")
            }
        }
        .alert("Discard Workout?", isPresented: $showingCancelConfirm) {
            Button("Discard", role: .destructive) { cancelSession() }
            Button("Keep Working", role: .cancel) {}
        } message: {
            Text("This removes the unfinished workout and its sets.")
        }
        .alert("Couldn’t save workout", isPresented: Binding(
            get: { saveError != nil }, set: { if !$0 { saveError = nil } }
        )) { Button("OK", role: .cancel) {} } message: { Text(saveError ?? "") }
        .interactiveDismissDisabled(!session.isPaused)
        .onAppear {
            guard !didOpen else { return }
            didOpen = true
            existingOptionsPresented = showExistingOptions
            if current == nil {
                session.currentExerciseID = session.sortedExercises.first { !$0.isComplete && !$0.isSkipped }?.id
            }
            SmartLogging.prepare(current, context: context)
            if !showExistingOptions { resume() }
        }
        .onChange(of: liveStatus, initial: true) { _, value in
            if let value { watchConnectivity.track(value) }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active {
                now = .now
                healthKit.refreshAuthorization()
            } else if phase == .background, session.modelContext != nil, !session.isFinished {
                save()
            }
        }
        .task {
            watchConnectivity.setup()
            while !Task.isCancelled {
                now = .now
                if let end = session.restDeadline, end <= now {
                    clearRest()
                    if UserSettings.shared.enableHapticFeedback {
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                    }
                    if UserSettings.shared.enableRestTimerSound { AudioServicesPlaySystemSound(1016) }
                }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private var controls: some View {
        VStack(spacing: Performance.Space.xs) {
            if remaining > 0 && !session.isPaused { restControls }
            workoutActions
        }
        .padding(.horizontal, Performance.Space.md)
        .padding(.vertical, Performance.Space.xs)
        .background(Performance.Ink.surface)
    }

    private var restControls: some View {
        VStack(alignment: .leading, spacing: Performance.Space.xxs) {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                Label(session.restManuallyPaused ? "Rest paused" : "Rest", systemImage: "timer")
                    .font(.headline)
                Text(Duration.seconds(remaining), format: .time(pattern: .minuteSecond))
                    .font(.title2.bold().monospacedDigit())
                    .foregroundStyle(Performance.Ink.accentText)
                    .accessibilityLabel("Rest remaining")
                    .accessibilityValue(Text(Duration.seconds(remaining), format: .units(width: .wide)))
                Spacer(minLength: 0)
                Button("Skip rest") { clearRest() }
                    .frame(minHeight: Performance.Size.target)
            }
            let buttons = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            buttons {
                Button("−15s") { setRest(remaining - 15, paused: session.restManuallyPaused) }
                    .accessibilityLabel("Subtract 15 seconds")
                Button {
                    setRest(remaining, paused: !session.restManuallyPaused)
                } label: {
                    Label(session.restManuallyPaused ? "Resume rest" : "Pause rest",
                          systemImage: session.restManuallyPaused ? "play.fill" : "pause.fill")
                        .labelStyle(.iconOnly)
                }
                Button("+15s") { setRest(remaining + 15, paused: session.restManuallyPaused) }
                    .accessibilityLabel("Add 15 seconds")
                Button("Reset") { startRest() }.accessibilityLabel("Reset rest timer")
            }
            .buttonStyle(PerformanceButtonStyle(kind: .icon))
        }
        .buttonStyle(.borderless)
        .tint(Performance.Ink.accentText)
    }

    private var workoutActions: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
        return layout {
            if let current, !session.isPaused {
                Button(current.isComplete ? "Next" : "Skip exercise") { advance(current) }
                    .buttonStyle(PerformanceButtonStyle(kind: .secondary))
            }
            Button("Finish workout") { showingFinishConfirm = true }
                .buttonStyle(PerformanceButtonStyle(kind: .primary))
                .disabled(!session.sessionExercises.contains { $0.sets.contains(where: \.isLogged) })
        }
    }

    private func save() {
        do {
            try context.save()
            saveError = nil
        } catch {
            saveError = error.localizedDescription
        }
    }

    private func select(_ item: SessionExercise?) {
        guard item?.id != session.currentExerciseID else { return }
        focusedField = nil
        clearRest()
        item?.isSkipped = false
        session.currentExerciseID = item?.id
        SmartLogging.prepare(item, context: context)
        save()
    }

    private func advance(_ item: SessionExercise) {
        item.isSkipped = !item.isComplete
        let pending = session.sortedExercises.filter { !$0.isComplete && !$0.isSkipped }
        select(pending.first { $0.order > item.order } ?? pending.first)
    }

    private func remove(_ item: SessionExercise) {
        advance(item)
        context.delete(item)
        save()
    }

    private func pause() {
        now = .now
        WorkoutLog.pause(session, at: now)
        NotificationManager.shared.cancelRestTimerNotification()
        watchConnectivity.finish()
        save()
    }

    private func resume() {
        guard !session.isFinished else { return }
        now = .now
        WorkoutLog.resume(session, at: now)
        if let liveStatus { watchConnectivity.track(liveStatus) }
        if session.frozenRest > 0 && !session.restManuallyPaused {
            setRest(session.frozenRest)
        } else if let current, let end = session.restDeadline {
            watchConnectivity.rest(owner: current.id, until: end)
        }
        save()
    }

    private func clearRest() { setRest(0) }

    private func startRest() {
        setRest(current?.plannedRestSeconds ?? UserSettings.shared.restTimerDuration)
    }

    private func setRest(_ seconds: Int, paused: Bool = false) {
        now = .now
        NotificationManager.shared.cancelRestTimerNotification()
        let next = current?.currentSet
        let duration = next == nil ? 0 : max(0, seconds)
        WorkoutLog.rest(session, duration: duration, paused: paused, at: now)
        if let current {
            watchConnectivity.rest(owner: current.id, until: session.restDeadline)
            if let next, session.restDeadline != nil {
                NotificationManager.shared.scheduleRestTimerNotification(
                    afterSeconds: duration, exerciseName: current.exercise?.name ?? "",
                    nextSetNumber: next.setNumber)
            }
        }
        save()
    }

    private func addExercise(_ exercise: Exercise) {
        let order = (session.sessionExercises.map(\.order).max() ?? -1) + 1
        let se = SessionExercise(order: order)
        se.session = session
        se.exercise = exercise
        context.insert(se)
        let entry = SetEntry(reps: exercise.tracking.supports("reps") ? 10 : 0,
                             durationSeconds: exercise.isCardio ? 600 : 0)
        entry.fillableFields = 15
        entry.sessionExercise = se
        context.insert(entry)
        select(se)
    }

    private func finishSession() {
        guard !session.isFinished, session.modelContext != nil,
              session.sessionExercises.contains(where: { $0.sets.contains(where: \.isLogged) }) else { return }
        do {
            try WorkoutLog.finish(session, at: .now, in: context)
            guard session.isFinished else { return }
        } catch {
            saveError = error.localizedDescription
            return
        }

        NotificationManager.shared.cancelRestTimerNotification()
        watchConnectivity.publishCompletion(session, context: context)
        NotificationManager.shared.scheduleInactivityReminder(afterDays: NotificationManager.shared.inactivityReminderDays)
        // Sync with Apple Health
        healthKit.saveWorkout(session)
    }

    private func cancelSession() {
        guard !session.isFinished, session.modelContext != nil else { return }
        let discardedID = session.id
        do { try WorkoutLog.discard(session, in: context) } catch {
            saveError = error.localizedDescription
            return
        }
        NotificationManager.shared.cancelRestTimerNotification()
        watchConnectivity.publishCancellation(discardedID, context: context)
        closeEditor()
    }
}


// Keep persisted transitions independent of presentation, notifications and device sync.
@MainActor
enum WorkoutLog {
    static func start(in context: ModelContext, populate: (WorkoutSession) -> Void) throws
        -> (session: WorkoutSession, existing: Bool) {
        if let existing = try WorkoutSession.unfinished(in: context) { return (existing, true) }
        let session = WorkoutSession()
        try LibraryWrite.save(in: context) {
            context.insert(session)
            populate(session)
            session.currentExerciseID = session.sortedExercises.first?.id
        }
        return (session, false)
    }

    static func remaining(_ session: WorkoutSession, at now: Date) -> Int {
        session.restDeadline.map { max(0, Int($0.timeIntervalSince(now).rounded(.up))) } ?? session.frozenRest
    }

    static func pause(_ session: WorkoutSession, at now: Date) {
        WorkoutIntervals.record(session, until: now)
        session.duration = session.elapsed(at: now)
        session.runningSince = nil
        session.isPaused = true
        session.frozenRest = remaining(session, at: now)
        session.restDeadline = nil
    }

    static func resume(_ session: WorkoutSession, at now: Date) {
        session.isPaused = false
        if session.runningSince == nil { session.runningSince = now }
    }

    static func rest(_ session: WorkoutSession, duration: Int, paused: Bool, at now: Date) {
        session.restManuallyPaused = paused && duration > 0
        session.frozenRest = paused ? duration : 0
        session.restDeadline = paused || duration == 0 ? nil : now.addingTimeInterval(Double(duration))
    }

    static func discard(_ session: WorkoutSession, in context: ModelContext) throws {
        guard !session.isFinished, session.modelContext === context else { return }
        let id = session.id
        try LibraryWrite.save(in: context) { context.delete(session) }
        try? FileManager.default.removeItem(at: WorkoutIntervals.file(id))
    }

    static func finish(_ session: WorkoutSession, at now: Date, in context: ModelContext,
                       watchEvent: UUID? = nil, beforeSave: () throws -> Void = {}) throws {
        guard !session.isFinished, session.modelContext === context,
              session.sessionExercises.contains(where: { $0.sets.contains(where: \.isLogged) }) else { return }
        // Flush logged work first. Only the terminal transition rolls back on failure.
        try LibraryWrite.save(in: context) {
            pause(session, at: now)
            rest(session, duration: 0, paused: false, at: now)
            if let watchEvent { session.lastWatchEvent = watchEvent }
            try finalize(session, at: now, in: context)
            try beforeSave()
        }
    }

    private static func finalize(_ session: WorkoutSession, at now: Date, in context: ModelContext) throws {
        for item in session.sessionExercises {
            let pending = item.sets.filter { !$0.isLogged }
            if pending.count == item.sets.count {
                session.sessionExercises.removeAll { $0.id == item.id }
                context.delete(item)
            } else {
                item.sets.removeAll { !$0.isLogged }
                for set in pending { context.delete(set) }
                item.isSkipped = false
            }
        }
        session.isPaused = false
        session.currentExerciseID = nil
        session.isFinished = true
        session.completedAt = now
        // Queue in the same save as completion, before starting asynchronous HealthKit work.
        if HealthOptions.export && HealthKitManager.shared.isAuthorized && HealthKitManager.shared.mirror == nil {
            session.healthPending = true
        }
        session.duration = TimeInterval(Int(session.elapsed(at: now)))

        // Persist accurate calorie burn (uses full set data now that session is complete)
        session.estimatedCaloriesBurned = CalorieBurnCalculator.totalCalories(for: session)

        let link = session.id.uuidString
        let linked = FetchDescriptor<AttendanceRecord>(predicate: #Predicate { $0.sessionId == link })
        guard try context.fetchCount(linked) == 0 else { return }
        let record = AttendanceRecord(
            date: session.date,
            isAttended: true,
            sessionId: session.id.uuidString,
            duration: session.duration
        )
        context.insert(record)
    }
}

private struct ExerciseProgressRow: View {
    let exercise: SessionExercise
    let selected: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text(exercise.exercise?.name ?? "Exercise").font(.headline).foregroundStyle(.primary)
                Group {
                    if exercise.isComplete {
                        Label("Completed", systemImage: "checkmark.circle.fill").foregroundStyle(Performance.Ink.accentText)
                    } else if exercise.isSkipped {
                        Label("Skipped · Resume", systemImage: "forward.fill").foregroundStyle(Performance.Ink.achievement)
                    } else if selected || exercise.sets.contains(where: \.isLogged) {
                        Label("In progress", systemImage: "play.circle.fill").foregroundStyle(Performance.Ink.analytics)
                    } else {
                        Label("Not started", systemImage: "circle").foregroundStyle(.secondary)
                    }
                }
                .font(.caption.bold())
            }
            Spacer()
            Text("\(exercise.sets.filter(\.isLogged).count)/\(exercise.sets.count)").monospacedDigit()
            Image(systemName: selected ? "chevron.up" : "chevron.right").font(.caption)
        }
        .frame(minHeight: Performance.Size.target)
        .padding(.vertical, Performance.Space.xs)
    }
}

// MARK: – Per-exercise section

private struct SkippedSets: View {
    let exercise: SessionExercise
    let restore: () -> Void

    var body: some View {
        ForEach(exercise.sortedSets.filter { !$0.isLogged }) { entry in
            Button(action: restore) {
                HStack {
                    Label("Set \(entry.setNumber) · Skipped", systemImage: "forward.fill")
                    Spacer()
                    Text("Restore exercise")
                }
                .frame(minHeight: Performance.Size.target)
                .foregroundStyle(Performance.Ink.destructive)
                .padding(.horizontal, Performance.Space.sm)
                .background(Performance.Ink.destructive.opacity(0.1), in: .rect(cornerRadius: 14))
            }
            .buttonStyle(.plain)
        }
    }
}

private struct SessionExerciseSection: View {
    @Bindable var sessionExercise: SessionExercise
    @Environment(\.modelContext) private var context
    @Binding var previewExercise: Exercise?
    let focus: FocusState<WorkoutField?>.Binding

    let onRest: () -> Void
    let onStop: () -> Void
    let onRemove: () -> Void
    let onSave: () -> Void
    let onError: (String) -> Void
    @State private var confirmingRemoval = false
    @Query(filter: #Predicate<WorkoutSession> { $0.isFinished }, sort: \WorkoutSession.date, order: .reverse)
    private var history: [WorkoutSession]

    private var previous: [SetEntry] {
        guard let exercise = sessionExercise.exercise else { return [] }
        for session in history {
            let sets = session.sortedExercises.filter { $0.exercise?.id == exercise.id }
                .flatMap(\.sortedSets).filter { $0.isLogged && (isCardio ? $0.durationSeconds > 0 : $0.reps > 0 || (sessionExercise.tracking.supports("distance") && $0.distanceMeters != nil)) }
            if !sets.isEmpty { return sets }
        }
        return []
    }

    private var exerciseName: String {
        sessionExercise.exercise?.name ?? "Exercise"
    }
    private var isCardio: Bool {
        sessionExercise.usesDuration
    }
    var body: some View {
        let sets = sessionExercise.sortedSets
        let prior = previous
        Section {
            VStack(alignment: .leading, spacing: Performance.Space.sm) {
                Text(exerciseName).font(Performance.TypeStyle.section)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let exercise = sessionExercise.exercise {
                    Button { previewExercise = exercise } label: {
                        HStack(spacing: Performance.Space.sm) {
                            ExerciseArtwork(exercise: exercise, size: 88)
                            VStack(alignment: .leading, spacing: Performance.Space.xxs) {
                                Label("How to do it", systemImage: "play.circle.fill")
                                    .font(.headline).foregroundStyle(Performance.Ink.accentText)
                                Text(exercise.exerciseType.displayName).font(.footnote)
                                    .foregroundStyle(Performance.Ink.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("How to do \(exercise.name)")
                }
                if !sessionExercise.exerciseNotes.isEmpty {
                    Text(sessionExercise.exerciseNotes).font(.subheadline)
                }
                if !isCardio {
                    let unit = UserSettings.shared.weightUnit
                    let best = WeightUnit.kg.convert(sessionExercise.sets.filter { $0.isLogged && $0.setType == .working }.map(\.estimatedOneRepMax).max() ?? 0, to: unit)
                    if best > 0 {
                        Text("Estimated 1RM · \(best, format: .number.precision(.fractionLength(0...1))) \(unit.rawValue)")
                            .font(.footnote).foregroundStyle(Performance.Ink.secondary)
                    }
                }
            }
            .padding(.vertical, Performance.Space.xs)
            if let exercise = sessionExercise.exercise {
                DisclosureGroup("History and suggestions") {
                    ExerciseHistoryCard(exercise: exercise, active: sessionExercise)
                }
                .frame(minHeight: Performance.Size.target)
            }
        }
        .listRowBackground(Performance.Ink.surface)

        Section {
            let completed = sessionExercise.completedSetCount
            let currentID = sessionExercise.currentSet?.id
            ProgressView(value: Double(completed), total: Double(max(1, sets.count))) {
                Text("Sets · \(completed) of \(sets.count) completed").font(.headline)
            }
            .tint(Performance.Ink.accent)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Sets · \(completed) of \(sets.count) completed")
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 6, trailing: 0))
            ForEach(sets) { setEntry in
                WorkoutSetCard(setEntry: setEntry, current: currentID == setEntry.id, focus: focus, isCardio: isCardio, exerciseName: exerciseName,
                            previous: SetInput.previous(for: setEntry, in: sets, history: prior),
                            onSetDone: onRest, onUndo: onStop, onSave: onSave, onError: onError)
                    .id(setEntry.id)
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
            }
            .onDelete { indices in
                onStop()
                sessionExercise.sets.removeAll { entry in indices.contains { sets[$0].id == entry.id } }
                for i in indices { context.delete(sets[i]) }
                SmartLogging.prepare(sessionExercise, context: context)
                onSave()
            }
            .onMove { indices, destination in
                var reordered = sets
                reordered.move(fromOffsets: indices, toOffset: destination)
                for (index, entry) in reordered.enumerated() { entry.setNumber = index + 1 }
                onStop()
                SmartLogging.prepare(sessionExercise, context: context)
                onSave()
            }
            Button("Add Set", systemImage: "plus.circle", action: addSet)
                .buttonStyle(PerformanceButtonStyle(kind: .secondary))
            Button("Remove exercise", systemImage: "trash", role: .destructive) {
                confirmingRemoval = true
            }
            .frame(minHeight: Performance.Size.target)
            .confirmationDialog("Remove \(exerciseName) and its sets?", isPresented: $confirmingRemoval, titleVisibility: .visible) {
                Button("Remove exercise", role: .destructive, action: onRemove)
                Button("Cancel", role: .cancel) {}
            }
        }
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private func addSet() {
        let nextNumber = (sessionExercise.sets.map { $0.setNumber }.max() ?? 0) + 1
        let entry = SetEntry(setNumber: nextNumber, reps: sessionExercise.tracking.supports("reps") ? 10 : 0, durationSeconds: sessionExercise.exercise?.isCardio == true ? 600 : 0)
        entry.fillableFields = 15
        entry.sessionExercise = sessionExercise
        context.insert(entry)
        SmartLogging.prepare(sessionExercise, context: context)
        onSave()
    }
}
// MARK: – Set entry row

@MainActor
enum SmartLogging {
    static let distanceEdited = 16
    static let load = 1, reps = 2, duration = 4, level = 8
    static var enabled: Bool { HealthOptions.enabled("smartFill") }
    static var autoRest: Bool { HealthOptions.enabled("smartRest") }
    static var advance: Bool { HealthOptions.enabled("smartAdvance", default: false) }

    static func history(_ item: SessionExercise, context: ModelContext) -> [SetEntry] {
        guard HealthOptions.enabled("smartHistory"), let id = item.exercise?.id else { return [] }
        let request = FetchDescriptor<SessionExercise>(predicate: #Predicate {
            $0.exercise?.id == id && $0.session?.isFinished == true
        })
        return (try? context.fetch(request))?.filter { $0.sets.contains(where: \.isLogged) }
            .max { ($0.session?.date ?? .distantPast) < ($1.session?.date ?? .distantPast) }?
            .sortedSets.filter(\.isLogged) ?? []
    }

    static func prepare(_ item: SessionExercise?, context: ModelContext) {
        guard enabled, let item, !item.isSkipped, item.session?.isFinished != true,
              let next = item.currentSet, let mask = next.fillableFields, mask & 15 != 0 else { return }
        let sets = item.sortedSets
        let prior = sets.prefix { $0.id != next.id }.last { $0.isLogged && $0.setType == next.setType }
        let previous = prior == nil ? history(item, context: context) : []
        guard let source = prior ?? SetInput.previous(for: next, in: sets, history: previous)
                ?? previous.last(where: { $0.setType == next.setType }) else { return }
        let rules = item.tracking
        if rules.supports("side") {
            guard next.side == 0 || next.side == source.side else { return }
            if next.side == 0 { next.side = source.side }
        }
        if rules.duration, mask & duration != 0, source.durationSeconds > 0 {
            next.durationSeconds = source.durationSeconds
        }
        if rules.supports("distance"), mask & distanceEdited == 0, next.distanceMeters == nil,
           let value = source.distanceMeters, (1...1000000).contains(value) { next.distanceMeters = value }
        if rules.supports("level"), mask & level != 0, (1...10).contains(source.cardioLevel) { next.cardioLevel = source.cardioLevel }
        if rules.load, mask & load != 0, source.weight.isFinite, source.weight >= 0 { next.weight = source.weight }
        if rules.supports("reps"), mask & reps != 0, source.reps > 0 { next.reps = source.reps }
    }

    static func afterLog(_ item: SessionExercise, session: WorkoutSession, context: ModelContext) {
        if advance, session.currentExerciseID == item.id {
            let pending = session.sortedExercises.filter { !$0.isSkipped && !$0.isComplete }
            let group = pending.filter { $0.id != item.id && item.isInSuperset && $0.supersetGroupID == item.supersetGroupID }
            let pool = group.isEmpty ? pending : group
            if item.isComplete || !group.isEmpty, let next = pool.first(where: { $0.order > item.order }) ?? pool.first {
                session.currentExerciseID = next.id
                prepare(next, context: context)
                return
            }
        }
        prepare(item, context: context)
    }
}

enum SetInput {
    // Match by ordinal within each type so a warm-up never displaces a working set.
    static func previous(for entry: SetEntry, in sets: [SetEntry], history: [SetEntry]) -> SetEntry? {
        let ordinal = sets.prefix { $0.id != entry.id }.filter { $0.setType == entry.setType }.count
        return history.lazy.filter { $0.setType == entry.setType }.dropFirst(ordinal).first
    }

    static func weight(_ text: String, locale: Locale) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return 0 }
        let separator = locale.decimalSeparator ?? "."
        let normalized = trimmed.replacingOccurrences(of: separator, with: ".")
        guard normalized.allSatisfy({ $0.isNumber || $0 == "." }),
              let value = Double(normalized), value.isFinite, value >= 0,
              value <= Double(Int32.max) else { return nil }
        return value
    }

    static func reps(_ text: String) -> Int? {
        guard let count = Int(text), count > 0, count <= Int32.max else { return nil }
        return count
    }

    static func meters(_ text: String, scale: Double, locale: Locale) -> Int? {
        guard let amount = weight(text, locale: locale), scale > 0 else { return nil }
        let meters = (amount * scale).rounded()
        guard (1...1_000_000).contains(meters) else { return nil }
        return Int(meters)
    }

    static func duration(_ text: String) -> Int? {
        let parts = text.split(separator: ":", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count), let minutes = Int(parts[0]),
              minutes >= 0, minutes <= Int32.max / 60 else { return nil }
        let seconds = parts.count == 1 ? 0 : Int(parts[1])
        guard let seconds, (0..<60).contains(seconds), minutes + seconds > 0 else { return nil }
        return minutes * 60 + seconds
    }
}

private struct WorkoutSetCard: View {
    @Bindable var setEntry: SetEntry
    let current: Bool
    @State private var editing = false
    private var accent: Color {
        if isDone { return Performance.Ink.completed }
        return current ? Performance.Ink.accentText : Performance.Ink.secondary
    }

    private var typeColor: Color {
        switch setEntry.setType {
        case .working: Performance.Ink.accentText
        case .warmup: Performance.Ink.achievement
        case .dropset: Performance.Ink.coach
        case .failure: Performance.Ink.destructive
        }
    }
    let focus: FocusState<WorkoutField?>.Binding
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale
    let isCardio: Bool
    let exerciseName: String
    let previous: SetEntry?
    let onSetDone: () -> Void
    let onUndo: () -> Void
    let onSave: () -> Void
    let onError: (String) -> Void
    @State private var weightDraft: String?
    @State private var repsDraft: String?
    @State private var durationDraft: String?
    @State private var distanceDraft: String?
    @State private var distanceScale = 1.0
    private var unit: WeightUnit { UserSettings.shared.weightUnit }
    private var isDone: Bool { setEntry.isLogged }
    private var rules: ExerciseTracking {
        setEntry.sessionExercise?.exercise?.tracking ?? (isCardio ? .legacyCardio : .legacyStrength)
    }

    private func weightString(_ kg: Double) -> String {
        WorkoutMeasurement.weight(WeightUnit.kg.convert(kg, to: unit), locale: locale)
    }

    private var weight: Binding<String> {
        Binding(get: { weightDraft ?? (setEntry.weight == 0 ? "" : weightString(setEntry.weight)) }, set: { text in
            weightDraft = text
            setEntry.fillableFields = (setEntry.fillableFields ?? 0) & ~SmartLogging.load
            if let value = SetInput.weight(text, locale: locale) {
                setEntry.weight = unit.convert(value, to: .kg)
            }
        })
    }

    private var repetitions: Binding<String> {
        Binding(get: { repsDraft ?? String(setEntry.reps) }, set: { text in
            repsDraft = text
            setEntry.fillableFields = (setEntry.fillableFields ?? 0) & ~SmartLogging.reps
            if let count = SetInput.reps(text) { setEntry.reps = count }
        })
    }

    private var duration: Binding<String> {
        Binding(get: { durationDraft ?? String(format: "%d:%02d", setEntry.durationSeconds / 60, setEntry.durationSeconds % 60) },
                set: { text in
            durationDraft = text
            setEntry.fillableFields = (setEntry.fillableFields ?? 0) & ~SmartLogging.duration
            if (text.isEmpty || text == "0:00") && !rules.timed { setEntry.durationSeconds = 0 }
            else if let seconds = SetInput.duration(text) { setEntry.durationSeconds = seconds }
        })
    }

    private var error: Text? {
        if rules.duration && (rules.timed || (durationDraft != nil && durationDraft != "" && durationDraft != "0:00")),
           SetInput.duration(duration.wrappedValue) == nil { return Text("Enter minutes or m:ss with seconds below 60.") }
        if rules.supports("distance"), let distanceDraft, !distanceDraft.isEmpty,
           SetInput.meters(distanceDraft, scale: distanceScale, locale: locale) == nil {
            return Text("Enter a distance between 1 and 1,000,000 metres.")
        }
        if rules.required.contains("distance") && (setEntry.distanceMeters ?? 0) <= 0 { return Text("Enter a distance.") }
        if rules.load && SetInput.weight(weight.wrappedValue, locale: locale) == nil { return Text("Enter a nonnegative weight.") }
        if rules.requiresLoad && setEntry.weight <= 0 { return Text("Enter a positive load.") }
        if rules.supports("reps") && SetInput.reps(repetitions.wrappedValue) == nil { return Text("Enter a positive whole number of reps.") }
        return nil
    }

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Performance.Space.xs))
            : AnyLayout(HStackLayout(spacing: Performance.Space.sm))
        VStack(alignment: .leading, spacing: Performance.Space.xs) {
            layout {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Set \(setEntry.setNumber)").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                    Label(isDone ? "Completed" : current ? "Current set" : "Upcoming",
                          systemImage: isDone ? "checkmark.circle.fill" : current ? "play.circle.fill" : "circle")
                        .font(.footnote.bold()).foregroundStyle(accent)
                }
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                if !isCardio && isDone {
                    HStack(spacing: 5) {
                        Circle().fill(typeColor).frame(width: 8, height: 8)
                        Text(LocalizedStringKey(setEntry.setType.displayName)).font(.subheadline.weight(.medium))
                    }
                    .accessibilityElement(children: .combine)
                } else if !isCardio {
                    Menu {
                        Picker("Set type", selection: $setEntry.setType) {
                            ForEach(SetType.allCases, id: \.self) { type in Text(LocalizedStringKey(type.displayName)).tag(type) }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Circle().fill(typeColor).frame(width: 8, height: 8)
                            Text(LocalizedStringKey(setEntry.setType.displayName)).font(.subheadline.weight(.medium))
                            Image(systemName: "chevron.down").font(.caption2)
                        }
                        .frame(minHeight: Performance.Size.target)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Set \(setEntry.setNumber) type")
                    .accessibilityValue(Text(LocalizedStringKey(setEntry.setType.displayName)))
                    .onChange(of: setEntry.setType) {
                        if !setEntry.isLogged, let fields = setEntry.fillableFields {
                            if fields & SmartLogging.load != 0 { setEntry.weight = 0 }
                            if rules.supports("reps") && fields & SmartLogging.reps != 0 { setEntry.reps = 10 }
                            SmartLogging.prepare(setEntry.sessionExercise, context: context)
                        }
                        onSave()
                    }
                }
            }
            if let previous, !isDone {
                Text("Previous · \(previous.measurementSummary(unit, includeLegacy: false))")
            }
            if isDone {
                layout {
                    VStack(alignment: .leading) {
                        Text(setEntry.measurementSummary(unit))
                    }
                    .font(.headline.monospacedDigit())
                    .frame(maxWidth: .infinity, alignment: .leading)
                    HStack {
                        Group {
                            Button { editing = true } label: {
                                Image(systemName: "pencil").frame(width: 44, height: 44)
                            }
                            .accessibilityLabel("Edit \(exerciseName) set \(setEntry.setNumber)")
                        }
                        Button {
                            guard setEntry.isLogged else { return }
                            setEntry.editToken = UUID()
                            setEntry.isLogged = false
                            onUndo()
                        } label: {
                            Image(systemName: "arrow.uturn.left").frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Undo \(exerciseName) set \(setEntry.setNumber)")
                    }
                    .buttonStyle(.borderless)
                    .tint(Performance.Ink.text)
                }
            } else {
                let fields = rules.duration || rules.supports("side") ? AnyLayout(VStackLayout(alignment: .leading)) : layout
                fields {
                    if rules.supports("side") {
                        Picker("Side", selection: $setEntry.side) {
                            Text("Unspecified").tag(0)
                            Text("Left").tag(1)
                            Text("Right").tag(2)
                            Text("Both · per side").tag(3)
                        }
                        .accessibilityIdentifier("tracking.side.\(setEntry.setNumber)")
                        .onChange(of: setEntry.side) { onSave() }
                    }
                    if rules.supports("distance") {
                        Picker("Distance unit", selection: $distanceScale) {
                            Text("m").tag(1.0)
                            Text("km").tag(WorkoutMeasurement.Distance.kilometers.scale)
                            Text("mi").tag(WorkoutMeasurement.Distance.miles.scale)
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: distanceScale) { distanceDraft = nil }
                        TextField("Distance", text: Binding(get: {
                            distanceDraft ?? setEntry.distanceMeters.map {
                                (Double($0) / distanceScale).formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...5)))
                            } ?? ""
                        }, set: { text in
                            distanceDraft = text
                            setEntry.fillableFields = (setEntry.fillableFields ?? 0) | SmartLogging.distanceEdited
                            if text.isEmpty { setEntry.distanceMeters = nil }
                            else if let meters = SetInput.meters(text, scale: distanceScale, locale: locale) { setEntry.distanceMeters = meters }
                        }))
                        .focused(focus, equals: .distance(setEntry.id))
                        .keyboardType(.decimalPad)
                        .performanceInput(distanceScale == 1 ? "Distance (m)" : distanceScale == 1000 ? "Distance (km)" : "Distance (mi)")
                        .onChange(of: setEntry.distanceMeters) { onSave() }
                    }
                    if rules.duration {
                        TextField("0:00", text: duration)
                            .keyboardType(.numbersAndPunctuation)
                            .focused(focus, equals: .duration(setEntry.id))
                            .font(.title3.weight(.semibold))
                            .performanceInput(rules.supports("hold") ? "Hold (m:ss)" : rules.timed ? "Time (m:ss)" : "Optional time (m:ss)", isFocused: focus.wrappedValue == .duration(setEntry.id),
                                              spokenLabel: "\(exerciseName), set \(setEntry.setNumber), duration in minutes and seconds")
                    }
                    if rules.supports("level") {
                        Picker("Level", selection: Binding(get: { setEntry.cardioLevel }, set: {
                            setEntry.fillableFields = (setEntry.fillableFields ?? 0) & ~SmartLogging.level
                            setEntry.cardioLevel = $0
                        })) {
                            ForEach(1...10, id: \.self) { level in Text("Level \(level)").tag(level) }
                        }
                        .pickerStyle(.menu).frame(minHeight: Performance.Size.input)
                        .accessibilityLabel("\(exerciseName), set \(setEntry.setNumber), cardio level")
                        .onChange(of: setEntry.cardioLevel) { onSave() }
                    }
                    if rules.load {
                        TextField("0", text: weight)
                            .keyboardType(.decimalPad)
                            .focused(focus, equals: .weight(setEntry.id))
                            .font(.title3.weight(.semibold))
                            .performanceInput("\(rules.loadLabel) (\(unit.rawValue))", isFocused: focus.wrappedValue == .weight(setEntry.id),
                                              spokenLabel: "\(exerciseName), set \(setEntry.setNumber), \(rules.loadLabel) in \(unit.rawValue)")
                    }
                    if rules.supports("reps") {
                        TextField("0", text: repetitions)
                            .keyboardType(.numberPad)
                            .focused(focus, equals: .reps(setEntry.id))
                            .font(.title3.weight(.semibold))
                            .performanceInput(rules.supports("side") ? "Reps per side" : "Reps", isFocused: focus.wrappedValue == .reps(setEntry.id),
                                              spokenLabel: "\(exerciseName), set \(setEntry.setNumber), repetitions")
                    }
                }
                .monospacedDigit()
                if let error {
                    Label { error } icon: { Image(systemName: "exclamationmark.circle") }
                        .foregroundStyle(Performance.Ink.destructive)
                }
                Button("Done", systemImage: "checkmark", action: markDone)
                    .buttonStyle(PerformanceButtonStyle(kind: current ? .primary : .secondary))
                    .disabled(error != nil)
                    .accessibilityLabel("Complete \(exerciseName) set \(setEntry.setNumber)")
            }
        }
        .padding(Performance.Space.sm)
        .background(accent.opacity(isDone || current ? 0.065 : 0))
        .background(Performance.Ink.surface)
        .clipShape(.rect(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(accent.opacity(current && !isDone ? 1 : 0.4))
                .allowsHitTesting(false)
        }
        .sheet(isPresented: $editing) {
            RecordedSetEditor(entry: setEntry, onSave: onSave)
        }
        .onChange(of: isDone) {
            weightDraft = nil
            repsDraft = nil
            durationDraft = nil
            distanceDraft = nil
            editing = false
        }
        .font(.subheadline)
        .foregroundStyle(Performance.Ink.text)
        .onChange(of: setEntry.weight) {
            if let draft = weightDraft, let number = SetInput.weight(draft, locale: locale),
               unit.convert(number, to: .kg) != setEntry.weight { weightDraft = nil }
            onSave()
        }
        .onChange(of: setEntry.reps) {
            if let draft = repsDraft, SetInput.reps(draft) != setEntry.reps { repsDraft = nil }
            onSave()
        }
        .onChange(of: setEntry.durationSeconds) { onSave() }
        .onChange(of: unit) { weightDraft = nil }
        .onDisappear {
            switch focus.wrappedValue {
            case .weight(let id), .reps(let id), .duration(let id), .distance(let id):
                if id == setEntry.id { focus.wrappedValue = nil }
            case nil: break
            }
        }
    }

    private func markDone() {
        guard !isDone, error == nil else { return }
        focus.wrappedValue = nil
        let previousFields = setEntry.fillableFields
        let previousDate = setEntry.completedAt
        setEntry.completedAt = Date()
        setEntry.fillableFields = (setEntry.fillableFields ?? 0) & 96
        setEntry.isLogged = true
        do {
            try context.save()
        } catch {
            setEntry.isLogged = false
            setEntry.fillableFields = previousFields
            setEntry.completedAt = previousDate
            onError(error.localizedDescription)
            return
        }

        // Haptic feedback
        if UserSettings.shared.enableHapticFeedback {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }

        // Set-completion notification
        if setEntry.sessionExercise?.session != nil && rules.volume && UserSettings.shared.setCompletionNotificationsEnabled {
            NotificationManager.shared.scheduleSetCompletionNotification(
                setNumber: setEntry.setNumber,
                exerciseName: exerciseName,
                reps: setEntry.reps,
                weight: WeightUnit.kg.convert(setEntry.weight, to: UserSettings.shared.weightUnit),
                weightUnit: UserSettings.shared.weightUnit.rawValue
            )
        }

        onSetDone()
    }
}

extension SetEntry {
    func measurementSummary(_ unit: WeightUnit, includeLegacy: Bool = true) -> String {
        let rules = sessionExercise?.tracking ?? .legacyStrength
        var parts: [String] = []
        if weight != 0 && (rules.load || includeLegacy) {
            let value = WorkoutMeasurement.weight(WeightUnit.kg.convert(weight, to: unit))
            parts.append("\(rules.loadLabel) \(value) \(unit.rawValue)")
        }
        if reps > 0 && (rules.supports("reps") || includeLegacy) { parts.append(String(localized: "\(reps) reps")) }
        if durationSeconds > 0 && (rules.duration || includeLegacy) { parts.append(WorkoutMeasurement.clock(durationSeconds)) }
        if let distanceMeters, rules.supports("distance") || includeLegacy { parts.append("\(distanceMeters.formatted()) m") }
        if rules.supports("level") || (includeLegacy && durationSeconds > 0 && reps == 0 && cardioLevel != 5) {
            parts.append(String(localized: "Level \(cardioLevel)"))
        }
        if side != 0 { parts.append(["", String(localized: "Left"), String(localized: "Right"), String(localized: "Each side")][side]) }
        return parts.joined(separator: " · ")
    }
}

private struct RecordedSetEditor: View {
    let entry: SetEntry
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var draft: HistoryDraft.Row

    init(entry: SetEntry, onSave: @escaping () -> Void) {
        self.entry = entry
        self.onSave = onSave
        _draft = State(initialValue: .init(id: entry.id, number: entry.setNumber, weight: entry.weight,
                                           reps: entry.reps, seconds: entry.durationSeconds, level: entry.cardioLevel,
                                           distance: entry.distanceMeters, notes: entry.notes, side: entry.side))
    }

    var body: some View {
        let rules = entry.sessionExercise?.tracking ?? .legacyStrength
        NavigationStack {
            Form { EditableSetRow(setEntry: $draft, rules: rules) }
            .multilineTextAlignment(.trailing)
            .navigationTitle("Edit set \(entry.setNumber)")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard draft.valid(for: rules), entry.isLogged, entry.sessionExercise?.session?.isFinished != true else { return }
                        entry.weight = draft.weight
                        entry.reps = draft.reps
                        entry.durationSeconds = draft.seconds
                        entry.distanceMeters = draft.distance
                        entry.cardioLevel = draft.level
                        entry.side = draft.side
                        entry.editToken = UUID()
                        SmartLogging.prepare(entry.sessionExercise, context: context)
                        onSave()
                        dismiss()
                    }
                    .disabled(!draft.valid(for: rules))
                }
            }
        }
    }
}

// MARK: – Exercise picker

private struct ExercisePickerForSession: View {
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    let onSelect: (Exercise) -> Void
    @State private var filter = ExerciseFilter()
    @State private var dates: [UUID: Date] = [:]
    private var preferences = ExercisePreferences()
    @State private var previewExercise: Exercise?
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
                    HStack {
                        Button {
                            onSelect(ex)
                        } label: {
                            ExerciseRowView(exercise: ex, thumbnailSize: 64)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Button {
                            previewExercise = ex
                        } label: {
                            Image(systemName: "eye").frame(width: 44, height: 44)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Preview \(ex.name)")
                    }
                }
            }
            .sheet(item: $previewExercise) { exercise in
                ExercisePreviewSheet(exercise: exercise)
            }
            .performanceList()
            .searchable(text: $filter.query)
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

// MARK: – Session Stats Model

struct SessionStats {
    let session: WorkoutSession
    let totalVolume: Double
    let setCount: Int
    let exerciseCount: Int
    let totalReps: Int
    let avgRepsPerSet: Double

    init(session: WorkoutSession) {
        self.session = session
        let sets = session.sessionExercises.flatMap(\.measuredSets)
        self.setCount = sets.count
        self.exerciseCount = session.sessionExercises.count

        self.totalVolume = sets.reduce(0) { $0 + $1.trainingVolume }
        self.totalReps = sets.reduce(0) { $0 + $1.totalRepetitions }
        let repSets = sets.count { $0.totalRepetitions > 0 }
        self.avgRepsPerSet = repSets > 0 ? Double(totalReps) / Double(repSets) : 0
    }
}

private struct WorkoutRecap: View {
    let session: WorkoutSession
    let close: () -> Void
    @ObservedObject private var health = HealthKitManager.shared
    @Environment(AwardCenter.self) private var awards
    private var unit: WeightUnit { UserSettings.shared.weightUnit }

    var body: some View {
        let stats = SessionStats(session: session)
        let volume = WeightUnit.kg.convert(stats.totalVolume, to: unit).formatted(.number.precision(.fractionLength(0...1)))
        let duration = session.formattedDuration()
        ScrollView {
            VStack(alignment: .leading, spacing: Performance.Space.md) {
                Label("Workout complete", systemImage: "checkmark.seal.fill")
                    .font(Performance.TypeStyle.title)
                    .foregroundStyle(Performance.Ink.accentText)
                    .accessibilityAddTraits(.isHeader)
                Text(session.date, format: .dateTime.weekday(.wide).month().day().year())
                    .foregroundStyle(Performance.Ink.secondary)
                VStack(alignment: .leading, spacing: Performance.Space.sm) {
                    Label(duration, systemImage: "timer")
                        .font(Performance.TypeStyle.statistic.monospacedDigit())
                        .accessibilityLabel("Workout duration")
                        .accessibilityValue(Text(Duration.seconds(session.duration), format: .units(width: .wide)))
                    Divider()
                    LabeledContent("Exercises", value: stats.exerciseCount.formatted())
                    LabeledContent("Sets", value: stats.setCount.formatted())
                    LabeledContent("Reps", value: stats.totalReps.formatted())
                    LabeledContent("Volume", value: "\(volume) \(unit.rawValue)")
                    LabeledContent("Estimated energy") {
                        Text("\(session.estimatedCaloriesBurned, format: .number.precision(.fractionLength(0))) kcal")
                    }
                }
                .monospacedDigit()
                .performanceCard()
                if let error = health.syncError {
                    Text(error).foregroundStyle(.secondary)
                } else if health.savingSession == session.id {
                    ProgressView("Saving to Apple Health")
                } else if health.savedSession == session.id {
                    Label("Saved to Apple Health", systemImage: "heart.fill").foregroundStyle(.pink)
                }
                ForEach(session.sortedExercises) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.exercise?.name ?? String(localized: "Exercise")).font(.headline)
                        if let exercise = item.exercise, let ledger = awards.snapshot?.ledger {
                            // Use the evaluator's actual grants for this workout, including its comparison rules.
                            let key = "\(session.id)/\(exercise.id)/"
                            if ledger.records.contains(key + "load") {
                                Label("Personal record · More weight at the same reps", systemImage: "trophy.fill")
                                    .foregroundStyle(Performance.Ink.achievement)
                            }
                            if ledger.records.contains(key + "reps") {
                                Label("Personal record · More reps at the same weight", systemImage: "trophy.fill")
                                    .foregroundStyle(Performance.Ink.achievement)
                            }
                        }
                        ForEach(item.sortedSets) { set in
                            Text(set.measurementSummary(unit))
                        }
                        .foregroundStyle(.secondary)
                    }
                    .performanceCard()
                }
                ShareLink(item: String(localized: "FitSync · \(duration) · \(stats.exerciseCount) exercises · \(stats.setCount) sets · \(volume) \(unit.rawValue) lifted")) {
                    Label("Share summary", systemImage: "square.and.arrow.up")
                }
            }
            .padding(.vertical, Performance.Space.md)
        }
        .performanceScreen()
        .navigationBarBackButtonHidden()
        .safeAreaInset(edge: .bottom) {
            Button("Done", action: close)
                .buttonStyle(PerformanceButtonStyle(kind: .primary))
                .padding(.horizontal, Performance.Space.lg)
                .padding(.vertical, Performance.Space.xs)
                .background(Performance.Ink.surface)
        }
    }
}

#if DEBUG
struct WorkoutInputPreview: View {
    @FocusState private var focus: WorkoutField?
    @State private var item = SessionExercise()
    @Environment(\.modelContext) private var context
    var completed = 1
    var upcoming = false
    var skipped = false
    var bodyweight = false
    var timed = false

    var body: some View {
        List {
            if item.isSkipped {
                SkippedSets(exercise: item) { item.isSkipped = false }
            } else {
                ForEach(item.sortedSets) { entry in
                    WorkoutSetCard(setEntry: entry, current: !upcoming && item.currentSet?.id == entry.id,
                                   focus: $focus, isCardio: timed, exerciseName: "Preview",
                                   previous: nil, onSetDone: {
                        SmartLogging.prepare(item, context: context)
                    }, onUndo: {}, onSave: {}, onError: { _ in })
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
            }
        }
        .performanceList()
        .onAppear {
            guard item.sets.isEmpty else { return }
            item.isSkipped = skipped
            if let raw = ProcessInfo.processInfo.environment["FITSYNC_TEST_MOVEMENT"],
               let id = UUID(uuidString: raw), let move = BundledLibrary.movements[id] {
                item.exercise = Exercise(id: id, name: move.name, exerciseType: .cardio)
            }
            item.sets = (1...3).map { number in
                let entry = SetEntry(setNumber: number, reps: timed || !item.tracking.supports("reps") ? 0 : 10,
                                     weight: bodyweight || timed || !item.tracking.load ? 0 : 25,
                                     setType: number == 1 ? .warmup : number == 3 ? .dropset : .working,
                                     durationSeconds: timed || item.tracking.timed ? 600 : 0)
                entry.isLogged = number <= completed
                entry.fillableFields = entry.isLogged ? 0 : 15
                return entry
            }
            context.insert(item)
        }
    }
}

private extension WorkoutInputPreview {
    var isolated: some View { modelContainer(for: WorkoutSession.self, inMemory: true) }
}

#Preview("Mixed · Light") { WorkoutInputPreview().isolated.preferredColorScheme(.light) }
#Preview("Warm-up and drop · Dark") { WorkoutInputPreview().isolated.preferredColorScheme(.dark) }
#Preview("First active") { WorkoutInputPreview(completed: 0).isolated }
#Preview("All upcoming") { WorkoutInputPreview(completed: 0, upcoming: true).isolated }
#Preview("Completed") { WorkoutInputPreview(completed: 3).isolated }
#Preview("Skipped") { WorkoutInputPreview(completed: 0, skipped: true).isolated }
#Preview("Bodyweight") { WorkoutInputPreview(bodyweight: true).isolated }
#Preview("Duration") { WorkoutInputPreview(timed: true).isolated }
#Preview("AX3") { WorkoutInputPreview().isolated.dynamicTypeSize(.accessibility3) }
#endif
