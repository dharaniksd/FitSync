import SwiftUI
import SwiftData
import AudioToolbox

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
    @State private var now = Date()
    @State private var saveError: String?
    private var current: SessionExercise? {
        session.sessionExercises.first { $0.id == session.currentExerciseID }
    }

    private var remaining: Int {
        session.restDeadline.map { max(0, Int($0.timeIntervalSince(now).rounded(.up))) } ?? session.frozenRest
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
                            withAnimation { proxy.scrollTo("workoutSummary", anchor: .top) }
                        }
                    Divider()
                    controls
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

    private var workoutList: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label(timeString, systemImage: session.isPaused ? "pause.circle.fill" : "timer")
                            .font(.title2.bold().monospacedDigit())
                        Spacer()
                        Button(session.isPaused ? "Resume" : "Pause") {
                            if session.isPaused { resume() } else { pause() }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    let count = session.sessionExercises.filter(\.isComplete).count
                    let total = session.sessionExercises.count
                    let fraction = Double(count) / Double(max(total, 1))
                    ProgressView(value: fraction).tint(.green)
                    HStack {
                        Text("\(count)/\(total) exercises · \(fraction, format: .percent.precision(.fractionLength(0)))")
                        Spacer()
                        Label("\(Int(estimatedCalories)) kcal", systemImage: "flame.fill")
                    }
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                    if let template = session.template { Text(template.title).font(.headline) }
                }
                .padding(.vertical, 6)
                .id("workoutSummary")
                .listRowBackground(Color.accentColor.opacity(0.09))
            }
            if session.isPaused {
                Section {
                    Label("Workout paused", systemImage: "pause.fill").foregroundStyle(.yellow)
                    Button("Save and leave") {
                        save()
                        if saveError == nil { closeEditor() }
                    }
                }
            } else if let current {
                SessionExerciseSection(sessionExercise: current, previewExercise: $previewExercise,
                    onRest: startRest, onStop: clearRest,
                    onRemove: { remove(current) })
                    .id(current.id)
            }
            Section("Workout exercises") {
                ForEach(session.sortedExercises) { exercise in
                    Button { select(exercise) } label: {
                        ExerciseProgressRow(exercise: exercise, selected: current?.id == exercise.id)
                    }
                    .disabled(session.isPaused)
                }
                Button("Add Exercise", systemImage: "plus.circle") { showingAddExercise = true }
                    .disabled(session.isPaused)
            }
            // Health sync status banner
            Section("Health Sync") {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: "heart.fill")
                                .font(.caption)
                            Text("Apple Health")
                                .font(.caption)
                            Spacer()
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(healthKit.isAuthorized ? Color.green : Color.gray)
                                    .frame(width: 8, height: 8)
                                Text(healthKit.isAuthorized ? "Connected" : "Not Connected")
                                    .font(.caption2)
                                    .foregroundStyle(healthKit.isAuthorized ? .green : .gray)
                            }
                        }
                        
                        HStack {
                            Image(systemName: "applewatch")
                                .font(.caption)
                            Text("Apple Watch")
                                .font(.caption)
                            Spacer()
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(watchConnectivity.isReachable ? Color.green : Color.gray)
                                    .frame(width: 8, height: 8)
                                Text(watchConnectivity.isReachable ? "Connected" : (watchConnectivity.installed ? "Background sync" : "Unavailable"))
                                    .font(.caption2)
                                    .foregroundStyle(watchConnectivity.isReachable ? .green : .gray)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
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
                            .foregroundStyle(.orange)
                        Text(error)
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .animation(.snappy, value: session.currentExerciseID)
        .navigationBarTitleDisplayMode(.inline)
        .listStyle(.insetGrouped)
        .navigationTitle("Active Workout")
        .navigationBarBackButtonHidden(true)
        .preference(key: WorkoutEditorVisible.self, value: true)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Minimize", systemImage: "chevron.down") {
                    save()
                    if saveError == nil { closeEditor() }
                }
            }
            ToolbarItem(placement: .cancellationAction) {
                Button("Discard") {
                    if session.sessionExercises.isEmpty {
                        cancelSession()
                    } else {
                        showingCancelConfirm = true
                    }
                }
                    .foregroundStyle(.red)
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingPlateCalculator = true
                } label: {
                    Image(systemName: "scalemass.fill")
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
            Text("You have logged exercises in this workout. Are you sure you want to discard all your progress?")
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
            if !showExistingOptions { resume() }
        }
        .onChange(of: liveStatus, initial: true) { _, value in
            if let value { watchConnectivity.track(value) }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { healthKit.refreshAuthorization() }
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
        VStack(spacing: 10) {
            if remaining > 0 && !session.isPaused {
                HStack {
                    Text("Rest · \(Duration.seconds(remaining), format: .time(pattern: .minuteSecond))")
                        .font(.headline.monospacedDigit())
                    Spacer()
                    Button("Skip rest") { clearRest() }
                }
                HStack {
                    Button("−15s") { setRest(remaining - 15, paused: session.restManuallyPaused) }
                    Button(session.restManuallyPaused ? "Resume" : "Pause") {
                        setRest(remaining, paused: !session.restManuallyPaused)
                    }
                    Button("+15s") { setRest(remaining + 15, paused: session.restManuallyPaused) }
                    Button("Reset") { startRest() }
                }
                .buttonStyle(.bordered)
            }
            HStack {
                if let current, !session.isPaused {
                    Button(current.isComplete ? "Next" : "Skip exercise") { advance(current) }
                        .buttonStyle(.bordered)
                }
                Button("Finish workout") { showingFinishConfirm = true }
                    .buttonStyle(.borderedProminent)
                    .disabled(!session.sessionExercises.contains { $0.sets.contains(where: \.isLogged) })
            }
            .controlSize(.large)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.regularMaterial)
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
        clearRest()
        item?.isSkipped = false
        session.currentExerciseID = item?.id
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
        session.duration = session.elapsed(at: now)
        session.runningSince = nil
        session.isPaused = true
        session.frozenRest = remaining
        session.restDeadline = nil
        NotificationManager.shared.cancelRestTimerNotification()
        watchConnectivity.finish()
        save()
    }

    private func resume() {
        guard !session.isFinished else { return }
        now = .now
        session.isPaused = false
        if session.runningSince == nil { session.runningSince = now }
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
        setRest(UserSettings.shared.restTimerDuration)
    }

    private func setRest(_ seconds: Int, paused: Bool = false) {
        now = .now
        NotificationManager.shared.cancelRestTimerNotification()
        let next = current?.sortedSets.first { !$0.isLogged }
        let duration = next == nil ? 0 : max(0, seconds)
        session.restManuallyPaused = paused && duration > 0
        session.frozenRest = paused ? duration : 0
        session.restDeadline = paused || duration == 0 ? nil : now.addingTimeInterval(Double(duration))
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
        // Add one default set (cardio: 10 min level 5; strength: 10 reps 0 kg)
        let entry: SetEntry
        if exercise.isCardio {
            entry = SetEntry(setNumber: 1, reps: 0, weight: 0, durationSeconds: 600, cardioLevel: 5)
        } else {
            entry = SetEntry(setNumber: 1, reps: 10, weight: 0)
        }
        entry.sessionExercise = se
        context.insert(entry)
        select(se)
    }

    private func finishSession() {
        guard !session.isFinished, session.modelContext != nil else { return }
        clearRest()
        pause()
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
        session.completedAt = Date()
        session.duration = TimeInterval(elapsedSeconds)

        // Persist accurate calorie burn (uses full set data now that session is complete)
        session.estimatedCaloriesBurned = CalorieBurnCalculator.totalCalories(for: session)
        
        // Create attendance record
        let record = AttendanceRecord(
            date: session.date,
            isAttended: true,
            sessionId: session.id.uuidString,
            duration: TimeInterval(elapsedSeconds)
        )
        context.insert(record)
        do {
            try context.save()
        } catch {
            context.rollback()
            saveError = error.localizedDescription
            return
        }
        
        NotificationManager.shared.scheduleInactivityReminder(afterDays: NotificationManager.shared.inactivityReminderDays)
        // Sync with Apple Health
        if healthKit.isAuthorized {
            healthKit.saveWorkout(session)
        }
    }

    private func cancelSession() {
        guard !session.isFinished, session.modelContext != nil else { return }
        clearRest()
        watchConnectivity.finish()
        // Delete unfinished session
        context.delete(session)
        do { try context.save() } catch {
            context.rollback()
            saveError = error.localizedDescription
            return
        }
        closeEditor()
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
                        Label("Completed", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    } else if exercise.isSkipped {
                        Label("Skipped · Resume", systemImage: "forward.fill").foregroundStyle(.orange)
                    } else if selected || exercise.sets.contains(where: \.isLogged) {
                        Label("In progress", systemImage: "play.circle.fill").foregroundStyle(.blue)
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
        .padding(.vertical, 5)
    }
}

// MARK: – Per-exercise section

private struct SessionExerciseSection: View {
    @Bindable var sessionExercise: SessionExercise
    @Environment(\.modelContext) private var context
    @Binding var previewExercise: Exercise?

    let onRest: () -> Void
    let onStop: () -> Void
    let onRemove: () -> Void
    private var exerciseName: String {
        sessionExercise.exercise?.name ?? "Exercise"
    }
    private var isCardio: Bool {
        sessionExercise.exercise?.isCardio ?? false
    }
    var body: some View {
        Section {
            if let exercise = sessionExercise.exercise {
                Button {
                    previewExercise = exercise
                } label: {
                    Label("How to do it", systemImage: "play.rectangle")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .listRowBackground(Color.accentColor.opacity(0.08))
                .accessibilityLabel("How to do \(exercise.name)")
            }
            if !sessionExercise.exerciseNotes.isEmpty {
                Text(sessionExercise.exerciseNotes)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let exercise = sessionExercise.exercise {
                ExerciseHistoryCard(exercise: exercise, active: sessionExercise)
            }
            ForEach(sessionExercise.sortedSets) { setEntry in
                SetEntryRow(
                    setEntry: setEntry,
                    isCardio: isCardio,
                    exerciseName: exerciseName,
                    onSetDone: onRest, onUndo: onStop
                )
            }
            .onDelete { indices in
                onStop()
                let sets = sessionExercise.sortedSets
                for i in indices { context.delete(sets[i]) }
                try? context.save()
            }

            Button {
                addSet()
            } label: {
                Label("Add Set", systemImage: "plus.circle")
                    .font(.subheadline)
            }
            .foregroundStyle(Color.accentColor)
        } header: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(exerciseName).font(.title3.bold()).foregroundStyle(.primary)
                        .textCase(.none)
                    if isCardio {
                        Image(systemName: "heart.fill")
                            .font(.caption2)
                            .foregroundStyle(.pink)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.pink.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    Spacer()
                    Button(role: .destructive) {
                        onRemove()
                        try? context.save()
                    } label: {
                        Image(systemName: "trash")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    .buttonStyle(.plain)
                }

                // 1RM hint (strength only)
                if !isCardio {
                    let best1RM = WeightUnit.kg.convert(sessionExercise.bestEstimated1RM(), to: UserSettings.shared.weightUnit)
                    if best1RM > 0 {
                        HStack(spacing: 6) {
                            Image(systemName: "trophy.fill")
                                .font(.caption2)
                                .foregroundStyle(.yellow)
                            Text(String(format: "Est. 1RM: %.1f %@", best1RM, UserSettings.shared.weightUnit.rawValue))
                                .font(.caption2)
                                .foregroundStyle(.secondary)

                        }
                        .textCase(.none)
                    }
                }
            }
        }
    }

    private func addSet() {
        let nextNumber = (sessionExercise.sets.map { $0.setNumber }.max() ?? 0) + 1
        let entry: SetEntry
        if isCardio {
            let prevDuration = sessionExercise.sortedSets.last?.durationSeconds ?? 600
            let prevLevel    = sessionExercise.sortedSets.last?.cardioLevel ?? 5
            entry = SetEntry(setNumber: nextNumber, durationSeconds: prevDuration, cardioLevel: prevLevel)
        } else {
            let prevWeight = sessionExercise.sortedSets.last?.weight ?? 0
            let prevReps   = sessionExercise.sortedSets.last?.reps ?? 10
            entry = SetEntry(setNumber: nextNumber, reps: prevReps, weight: prevWeight)
        }
        entry.sessionExercise = sessionExercise
        context.insert(entry)
        try? context.save()
    }
}
// MARK: – Set entry row

private struct SetEntryRow: View {
    @Bindable var setEntry: SetEntry
    @Environment(\.modelContext) private var context

    let isCardio: Bool
    let exerciseName: String
    let onSetDone: () -> Void
    let onUndo: () -> Void
    private var isDone: Bool { setEntry.isLogged }
    @State private var settings = UserSettings.shared

    // Formatted duration for display/editing (MM:SS)
    @State private var durationText: String = ""

    var body: some View {
        HStack(spacing: 6) {
            // Set number + done indicator
            ZStack {
                Circle()
                    .fill(isDone ? Color.green : setTypeColor(setEntry.setType).opacity(0.15))
                    .frame(width: 28, height: 28)
                if isDone {
                    Image(systemName: "checkmark")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                } else {
                    Text(setEntry.setType == .working ? "\(setEntry.setNumber)" : setEntry.setType.shortName)
                        .font(.caption.bold())
                        .foregroundStyle(setTypeColor(setEntry.setType))
                }
            }

            if isCardio {
                // ── Cardio: Duration + Level ────────────────────────────
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("10:00", text: $durationText)
                        .keyboardType(.numbersAndPunctuation)
                        .multilineTextAlignment(.trailing)
                        .frame(minWidth: 56, minHeight: 44)
                        .textFieldStyle(.roundedBorder)
                        .disabled(isDone)
                        .onAppear { durationText = formatDuration(setEntry.durationSeconds) }
                        .onChange(of: durationText) { _, v in
                            setEntry.durationSeconds = parseDuration(v)
                            try? context.save()
                        }
                    Text("min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Picker("Level", selection: $setEntry.cardioLevel) {
                    ForEach(1...10, id: \.self) { level in
                        Text("Lvl \(level)").tag(level)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .disabled(isDone)
                .onChange(of: setEntry.cardioLevel) { _, _ in try? context.save() }
            } else {
                // ── Strength: Set type menu + Weight + Reps ────────────
                Menu {
                    ForEach(SetType.allCases, id: \.self) { type in
                        Button {
                            setEntry.setType = type
                            try? context.save()
                        } label: {
                            Label(type.displayName, systemImage: type == setEntry.setType ? "checkmark" : "")
                        }
                    }
                } label: {
                    Text(setEntry.setType.shortName)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(setTypeColor(setEntry.setType).opacity(0.12))
                        .foregroundStyle(setTypeColor(setEntry.setType))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                // Weight
                HStack(spacing: 4) {
                    TextField("0", value: Binding(
                        get: { () -> Double? in
                            guard setEntry.weight != 0 else { return nil }
                            return WeightUnit.kg.convert(setEntry.weight, to: settings.weightUnit)
                        },
                        set: { setEntry.weight = settings.weightUnit.convert($0 ?? 0, to: .kg) }
                    ), format: .number.precision(.fractionLength(0...2)))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(minWidth: 56, minHeight: 44)
                        .textFieldStyle(.roundedBorder)
                        .disabled(isDone)
                    Text(settings.weightUnit.rawValue)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // Reps
                HStack(spacing: 4) {
                    TextField("0", value: $setEntry.reps, format: .number)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(minWidth: 42, minHeight: 44)
                        .textFieldStyle(.roundedBorder)
                        .disabled(isDone)
                    Text("reps")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Group {
                if isDone {
                    Button {
                        setEntry.isLogged = false
                        onUndo()
                    } label: {
                        Image(systemName: "arrow.uturn.left.circle")
                            .accessibilityLabel("Undo set completion")
                            .frame(width: 44, height: 44)
                            .foregroundStyle(.orange)
                    }
                    .buttonStyle(.plain)
                } else {
                    Button {
                        markDone()
                    } label: {
                        Text("Done")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 12)
                            .background(Color.green)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .font(.headline)
        .opacity(isDone ? 0.6 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isDone)
        .onChange(of: setEntry.weight) { _, _ in try? context.save() }
        .onChange(of: setEntry.reps) { _, _ in try? context.save() }
    }

    // MARK: Helpers

    private func setTypeColor(_ type: SetType) -> Color {
        switch type {
        case .warmup:  return .orange
        case .working: return .blue
        case .dropset: return .purple
        case .failure: return .red
        }
    }

    /// Format seconds to "MM:SS"
    private func formatDuration(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }

    /// Parse "MM:SS" or plain minutes into seconds
    private func parseDuration(_ text: String) -> Int {
        let parts = text.split(separator: ":").map { Int($0) ?? 0 }
        if parts.count == 2 {
            return parts[0] * 60 + parts[1]
        } else if parts.count == 1 {
            return parts[0] * 60
        }
        return 0
    }

    private func markDone() {
        setEntry.completedAt = Date()
        setEntry.isLogged = true
        try? context.save()

        // Haptic feedback
        if UserSettings.shared.enableHapticFeedback {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        }

        // Set-completion notification
        if !isCardio && UserSettings.shared.setCompletionNotificationsEnabled {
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

// MARK: – Exercise picker

private struct ExercisePickerForSession: View {
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    let onSelect: (Exercise) -> Void
    @State private var search = ""
    @State private var previewExercise: Exercise?
    @Environment(\.dismiss) private var dismiss

    private var filtered: [Exercise] {
        search.isEmpty ? exercises : exercises.filter {
            $0.name.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { ex in
                HStack {
                    Button {
                        onSelect(ex)
                    } label: {
                        ExerciseRowView(exercise: ex)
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
            .sheet(item: $previewExercise) { exercise in
                ExercisePreviewSheet(exercise: exercise)
            }
            .listStyle(.insetGrouped)
            .searchable(text: $search)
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

private struct SessionStats {
    let session: WorkoutSession
    let totalVolume: Double
    let setCount: Int
    let exerciseCount: Int
    let totalReps: Int
    let avgRepsPerSet: Double

    init(session: WorkoutSession) {
        self.session = session
        self.setCount = session.sessionExercises.flatMap { $0.sets }.filter(\.isLogged).count
        self.exerciseCount = session.sessionExercises.count

        let sets = session.sessionExercises.flatMap { $0.sets }.filter(\.isLogged)
        self.totalVolume = sets.reduce(0) { $0 + Double($1.weight) * Double($1.reps) }
        self.totalReps = sets.reduce(0) { $0 + $1.reps }
        self.avgRepsPerSet = setCount > 0 ? Double(totalReps) / Double(setCount) : 0
    }
}

private struct WorkoutRecap: View {
    let session: WorkoutSession
    let close: () -> Void
    @ObservedObject private var health = HealthKitManager.shared
    private var unit: WeightUnit { UserSettings.shared.weightUnit }

    var body: some View {
        let stats = SessionStats(session: session)
        let volume = WeightUnit.kg.convert(stats.totalVolume, to: unit).formatted(.number.precision(.fractionLength(0...1)))
        let duration = session.formattedDuration()
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.seal.fill").font(.system(size: 54))
                    Text("Workout complete").font(.largeTitle.bold())
                    Text(session.date, format: .dateTime.weekday(.wide).month().day())
                    Text(duration).font(.largeTitle.bold().monospacedDigit())
                    Divider().overlay(.white.opacity(0.4))
                    HStack {
                        Label(stats.setCount == 1 ? LocalizedStringKey("1 set") : "\(stats.setCount) sets", systemImage: "checkmark.circle")
                        Spacer()
                        Label("\(volume) \(unit.rawValue)", systemImage: "dumbbell.fill")
                    }
                    Text("Estimated energy · \(session.estimatedCaloriesBurned, format: .number.precision(.fractionLength(0))) kcal")
                }
                .foregroundStyle(.white)
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(LinearGradient(colors: [.indigo, Color(red: 0.08, green: 0.14, blue: 0.33)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 26))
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
                        ForEach(item.sortedSets) { set in
                            if item.exercise?.isCardio == true {
                                Text("\(Duration.seconds(set.durationSeconds), format: .time(pattern: .minuteSecond)) · Level \(set.cardioLevel)")
                            } else {
                                Text("\(WeightUnit.kg.convert(set.weight, to: unit), format: .number.precision(.fractionLength(0...2))) \(unit.rawValue) × \(set.reps)")
                            }
                        }
                        .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Divider()
                }
                ShareLink(item: String(localized: "FitSync · \(duration) · \(stats.exerciseCount) exercises · \(stats.setCount) sets · \(volume) \(unit.rawValue) lifted")) {
                    Label("Share summary", systemImage: "square.and.arrow.up")
                }
            }
            .padding()
        }
        .navigationBarBackButtonHidden()
        .safeAreaInset(edge: .bottom) {
            Button("Done", action: close).buttonStyle(.borderedProminent).controlSize(.large).padding()
        }
    }
}
