import SwiftUI
import SwiftData

// MARK: - Goals & Achievements View

struct GoalsAndAchievementsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutGoal.createdAt, order: .reverse) private var goals: [WorkoutGoal]
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]

    @State private var showingAddGoal = false
    @State private var editing: WorkoutGoal?
    @State private var saveFailed = false
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            Picker("Section", selection: $selectedTab) {
                Text("Goals").tag(0)
                Text("Trophy Room").tag(1)
            }
            .performanceSegments()
            .padding()

            if selectedTab == 0 {
                goalsTab
            } else {
                AwardGallery()
            }
        }
        .background(Performance.Ink.background)
        .tint(Performance.Ink.accentText)
        .navigationTitle(selectedTab == 0 ? "Goals & Achievements" : "Trophy Room")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if selectedTab == 0 {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAddGoal = true } label: {
                        Label("Create goal", systemImage: "plus")
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddGoal, onDismiss: updateGoalProgress) {
            AddGoalView()
        }
        .sheet(item: $editing, onDismiss: updateGoalProgress) { goal in
            AddGoalView(goal: goal)
        }
        .alert("Couldn’t save goal changes", isPresented: $saveFailed) {
            Button("Retry") { updateGoalProgress() }
            Button("Close", role: .cancel) {}
        }
        .task {
            updateGoalProgress()
        }
    }

    // MARK: - Goals Tab

    private var goalsTab: some View {
        List {
            if goals.isEmpty {
                VStack(spacing: Performance.Space.md) {
                    Label("Your first goal", systemImage: "target").font(Performance.TypeStyle.section)
                    Text("Choose a weekly routine, a lift or another milestone to track.")
                    Button("Create goal") { showingAddGoal = true }
                        .buttonStyle(PerformanceButtonStyle(kind: .primary))
                }.performanceCard()
                .listRowBackground(Color.clear)
            } else {
                Section("Active") {
                    ForEach(goals.filter { $0.status == .active }) { goal in
                        goalButton(goal)
                    }
                    .onDelete { indices in
                        let activeGoals = goals.filter { $0.status == .active }
                        let deleted = indices.map { activeGoals[$0] }
                        let ids = deleted.map(\.id)
                        for item in deleted { context.delete(item) }
                        do {
                            try context.save()
                            for id in ids {
                                UserDefaults.standard.removeObject(forKey: "goalWeight.\(id)")
                            }
                        } catch { saveFailed = true }
                    }
                }

                let completed = goals.filter { $0.status == .completed }
                if !completed.isEmpty {
                    Section("Completed") {
                        ForEach(completed) { goal in
                            goalButton(goal)
                        }
                    }
                }
            }
        }
        .performanceList()
    }

    private func goalButton(_ goal: WorkoutGoal) -> some View {
        Button { editing = goal } label: {
            GoalRowView(goal: goal)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Edit goal")
        .listRowBackground(Performance.Ink.surface)
    }

    private func updateGoalProgress() {
        let finished = sessions.filter { $0.isFinished }
        for goal in goals where goal.status == .active {
            var newValue = goal.currentValue
            switch goal.goalType {
            case .weeklyFrequency:
                let cal = Calendar.current
                let weekStart = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
                newValue = Double(Set(finished
                    .filter { $0.date >= weekStart }
                    .map { cal.startOfDay(for: $0.date) }).count)
            case .totalVolume:
                newValue = finished.reduce(0) { $0 + $1.totalVolume() }
            case .exerciseWeight, .exerciseReps:
                let key = ExerciseRegistry.key(goal.exerciseName)
                let movements = finished.flatMap(\.sessionExercises).filter { row in
                    guard let move = row.exercise, !row.isSkipped else { return false }
                    return move.isUserCreated ? move.name == goal.exerciseName : ExerciseRegistry.key(move.name) == key
                }
                // Legacy goals store names only. Avoid merging ambiguous variations.
                guard Set(movements.compactMap { $0.exercise?.id }).count <= 1 else { continue }
                let sets = movements.filter { goal.goalType == .exerciseWeight ? $0.tracking.volume : $0.tracking.supports("reps") }
                    .flatMap(\.measuredSets)
                newValue = goal.goalType == .exerciseWeight ? (sets.map(\.weight).max() ?? 0) : Double(sets.map(\.totalRepetitions).max() ?? 0)
            case .streak:
                let cal = Calendar.current
                var streak = 0
                var day = cal.startOfDay(for: Date())
                for _ in 0..<365 {
                    if finished.contains(where: { cal.startOfDay(for: $0.date) == day }) {
                        streak += 1
                        day = cal.date(byAdding: .day, value: -1, to: day) ?? day
                    } else { break }
                }
                newValue = Double(streak)
            case .bodyweight:
                let settings = UserSettings.shared
                newValue = settings.weightUnit.convert(settings.userBodyweight, to: GoalDraft.storageUnit(goal, display: settings.weightUnit))
            case .caloriesBurned:
                // Weekly calories burned
                let cal = Calendar.current
                let weekStart = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
                newValue = finished
                    .filter { $0.date >= weekStart }
                    .reduce(0) { $0 + $1.activeKcal }
            }
            goal.currentValue = newValue
            if goal.progress >= 1.0 && goal.status == .active {
                goal.status = .completed
                goal.completedAt = Date()
            }
        }
        do { try context.save() } catch { saveFailed = true }
    }

}

// MARK: - Goal Row

struct GoalRowView: View {
    let goal: WorkoutGoal

    var body: some View {
        let unit = UserSettings.shared.weightUnit
        let source = GoalDraft.storageUnit(goal, display: unit)
        let current = source.convert(goal.currentValue, to: unit)
        let target = source.convert(goal.targetValue, to: unit)
        VStack(alignment: .leading, spacing: Performance.Space.sm) {
            HStack {
                Label(goal.title, systemImage: goal.goalType.systemImage).font(Performance.TypeStyle.card)
                Spacer()
                Image(systemName: goal.isCompleted ? "checkmark.seal.fill" : "pencil")
                    .foregroundStyle(Performance.Ink.accentText).accessibilityHidden(true)
            }
            if !goal.exerciseName.isEmpty { Text(goal.exerciseName) }
            PerformanceProgressIndicator(title: LocalizedStringKey(goal.goalType.displayName), value: goal.progress, kind: .bar)
            Text("\(current, format: .number) / \(target, format: .number) \(goal.goalType.unit)")
                .monospacedDigit()
            if let date = goal.deadline {
                let overdue = !goal.isCompleted && date < Calendar.current.startOfDay(for: .now)
                Label {
                    if overdue { Text("Overdue · \(date, style: .date)") }
                    else { Text("Deadline · \(date, style: .date)") }
                } icon: { Image(systemName: overdue ? "exclamationmark.circle" : "calendar") }
                .foregroundStyle(overdue ? Performance.Ink.destructive : Performance.Ink.secondary)
            }
        }
        .padding(.vertical, Performance.Space.xs)
        .contentShape(Rectangle())
    }
}

struct GoalDraft {
    var title = ""
    var type = GoalType.weeklyFrequency
    var amount = "4"
    var exercise = ""
    var notes = ""
    var hasDeadline = false
    var deadline = Calendar.current.date(byAdding: .day, value: 30, to: .now) ?? .now
    private let displayUnit: WeightUnit
    private var originalText: String?
    private var originalValue: Double?

    // Set weights and volume use kg. Legacy bodyweight goals used the display unit.
    static func storageUnit(_ goal: WorkoutGoal, display: WeightUnit, defaults: UserDefaults = .standard) -> WeightUnit {
        switch goal.goalType {
        case .exerciseWeight, .totalVolume: return .kg
        case .bodyweight: return defaults.string(forKey: "goalWeight.\(goal.id)").flatMap(WeightUnit.init(rawValue:)) ?? display
        default: return display
        }
    }

    init(goal: WorkoutGoal? = nil, unit: WeightUnit, locale: Locale, defaults: UserDefaults = .standard) {
        displayUnit = unit
        guard let goal else { return }
        title = goal.title
        type = goal.goalType
        exercise = goal.exerciseName
        notes = goal.notes
        hasDeadline = goal.deadline != nil
        deadline = goal.deadline ?? deadline
        let value = Self.storageUnit(goal, display: unit, defaults: defaults).convert(goal.targetValue, to: unit)
        amount = value.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...(type == .bodyweight ? 2 : 6))))
        originalText = amount
        originalValue = goal.targetValue
    }

    var needsExercise: Bool { type == .exerciseWeight || type == .exerciseReps }

    func error(locale: Locale) -> LocalizedStringKey? {
        guard let number = ProfileInput.positive(amount, locale: locale, precision: type == .bodyweight ? 2 : 6) else { return "Enter a target greater than zero." }
        if type == .bodyweight && ProfileLimits.kilograms(number, unit: displayUnit) == nil {
            return "Enter a bodyweight equivalent to 20–300 kg."
        }
        if [.weeklyFrequency, .exerciseReps, .streak].contains(type), number.rounded() != number {
            return "Enter a whole number."
        }
        if type == .weeklyFrequency && number > 7 { return "Choose between 1 and 7 training days." }
        if needsExercise && exercise.isEmpty { return "Select an exercise to track." }
        return nil
    }

    @discardableResult
    func save(editing goal: WorkoutGoal?, context: ModelContext, unit: WeightUnit, locale: Locale,
              defaults: UserDefaults = .standard) throws -> WorkoutGoal {
        guard error(locale: locale) == nil, let value = ProfileInput.positive(amount, locale: locale, precision: type == .bodyweight ? 2 : 6) else {
            throw CocoaError(.validationMissingMandatoryProperty)
        }
        let item = goal ?? WorkoutGoal(title: "", goalType: type, targetValue: value)
        let previous = (item.title, item.targetValue, item.exerciseName, item.deadline, item.notes)
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        item.title = name.isEmpty ? type.displayName : name
        let storage = Self.storageUnit(item, display: unit, defaults: defaults)
        let converted = unit.convert(value, to: storage)
        item.targetValue = amount == originalText ? (originalValue ?? converted) : converted
        item.exerciseName = needsExercise ? exercise : ""
        item.deadline = hasDeadline ? deadline : nil
        item.notes = notes
        if goal == nil { context.insert(item) }
        do {
            try context.save()
        } catch {
            if goal == nil { context.delete(item) }
            else { (item.title, item.targetValue, item.exerciseName, item.deadline, item.notes) = previous }
            throw error
        }
        if type == .bodyweight { defaults.set(storage.rawValue, forKey: "goalWeight.\(item.id)") }
        return item
    }
}

struct AddGoalView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    let goal: WorkoutGoal?
    @State private var draft = GoalDraft(unit: .kg, locale: .current)
    @State private var loaded = false
    @State private var failed = false
    private var unit: WeightUnit { UserSettings.shared.weightUnit }

    init(goal: WorkoutGoal? = nil) { self.goal = goal }

    var body: some View {
        NavigationStack {
            List {
                Section("Goal") {
                    TextField(draft.type.displayName, text: $draft.title)
                        .performanceInput("Title (optional)", symbol: "target")
                    if goal == nil {
                        ForEach(GoalType.allCases, id: \.self) { type in
                            Toggle(isOn: Binding(get: { draft.type == type }, set: { _ in
                                guard draft.type != type else { return }
                                draft.type = type
                                draft.amount = type == .weeklyFrequency ? "4" : ""
                            })) {
                                Label(LocalizedStringKey(type.displayName), systemImage: type.systemImage)
                            }.toggleStyle(PerformanceSelectionStyle(kind: .card))
                        }
                    } else {
                        Label(LocalizedStringKey(draft.type.displayName), systemImage: draft.type.systemImage)
                    }
                }
                Section("Target") {
                    if draft.needsExercise {
                        Picker("Exercise", selection: $draft.exercise) {
                            Text("Select exercise").tag("")
                            if !draft.exercise.isEmpty && !exercises.contains(where: { $0.name == draft.exercise }) {
                                Text(draft.exercise).tag(draft.exercise)
                            }
                            ForEach(exercises) { exercise in Text(exercise.name).tag(exercise.name) }
                        }.pickerStyle(.navigationLink)
                    }
                    TextField("Target", text: $draft.amount)
                        .keyboardType(.decimalPad)
                        .performanceInput("Target (\(draft.type.unit))", error: draft.error(locale: locale).map { Text($0) })
                    if draft.type == .weeklyFrequency {
                        Stepper("Training days per week", value: Binding(
                            get: { min(7, max(1, Int(draft.amount) ?? 1)) },
                            set: { draft.amount = String($0) }
                        ), in: 1...7)
                    }
                    if draft.type == .bodyweight {
                        Text("This goal is reached when your recorded weight meets or exceeds the target.").font(.footnote)
                    }
                }.disabled(goal?.status == .completed)
                Section("Details") {
                    Toggle("Set deadline", isOn: $draft.hasDeadline)
                    if draft.hasDeadline {
                        let earliest = Calendar.current.startOfDay(for: .now)
                        DatePicker("Deadline", selection: $draft.deadline, in: min(goal?.deadline ?? earliest, earliest)..., displayedComponents: .date)
                    }
                    TextField("Optional notes", text: $draft.notes, axis: .vertical)
                        .lineLimit(2...6).performanceInput("Notes")
                }
            }
            .performanceList()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(goal == nil ? "New goal" : "Edit goal")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                guard !loaded else { return }
                draft = GoalDraft(goal: goal, unit: unit, locale: locale)
                loaded = true
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            try draft.save(editing: goal, context: context, unit: unit, locale: locale)
                            dismiss()
                        } catch { failed = true }
                    }.disabled(!loaded || draft.error(locale: locale) != nil)
                }
            }
            .alert("Couldn’t save goal", isPresented: $failed) {
                Button("OK") {}
            } message: { Text("Your edits are still here. Check available storage and try again.") }
        }
    }
}

#if DEBUG
#Preview("Goal · Light") {
    AddGoalView().modelContainer(for: [WorkoutGoal.self, Exercise.self], inMemory: true).preferredColorScheme(.light)
}
#Preview("Goal · Larger text") {
    AddGoalView().modelContainer(for: [WorkoutGoal.self, Exercise.self], inMemory: true)
        .dynamicTypeSize(.accessibility2).preferredColorScheme(.dark)
}
#endif
