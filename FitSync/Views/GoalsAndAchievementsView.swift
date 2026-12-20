import SwiftUI
import SwiftData

// MARK: - Goals & Achievements View

struct GoalsAndAchievementsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \WorkoutGoal.createdAt, order: .reverse) private var goals: [WorkoutGoal]
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]

    @State private var showingAddGoal = false
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: 0) {
            Picker("Section", selection: $selectedTab) {
                Text("Goals").tag(0)
                Text("Achievements").tag(1)
            }
            .pickerStyle(.segmented)
            .padding()

            if selectedTab == 0 {
                goalsTab
            } else {
                AwardGallery()
            }
        }
        .navigationTitle("Goals & Achievements")
        .toolbar {
            if selectedTab == 0 {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAddGoal = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddGoal) {
            AddGoalView()
        }
        .task {
            updateGoalProgress()
        }
    }

    // MARK: - Goals Tab

    private var goalsTab: some View {
        List {
            if goals.isEmpty {
                ContentUnavailableView(
                    "No Goals Yet",
                    systemImage: "target",
                    description: Text("Tap + to add your first fitness goal")
                )
                .listRowBackground(Color.clear)
            } else {
                Section("Active") {
                    ForEach(goals.filter { $0.status == .active }) { goal in
                        GoalRowView(goal: goal)
                    }
                    .onDelete { indices in
                        let activeGoals = goals.filter { $0.status == .active }
                        for i in indices { context.delete(activeGoals[i]) }
                        try? context.save()
                    }
                }

                let completed = goals.filter { $0.status == .completed }
                if !completed.isEmpty {
                    Section("Completed") {
                        ForEach(completed) { goal in
                            GoalRowView(goal: goal)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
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
            case .exerciseWeight:
                newValue = finished
                    .flatMap { $0.sessionExercises }
                    .filter { $0.exercise?.name == goal.exerciseName }
                    .flatMap { $0.sets }
                    .map { $0.weight }.max() ?? 0
            case .exerciseReps:
                newValue = Double(finished
                    .flatMap { $0.sessionExercises }
                    .filter { $0.exercise?.name == goal.exerciseName }
                    .flatMap { $0.sets }
                    .map { $0.reps }.max() ?? 0)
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
                newValue = UserSettings.shared.userBodyweight
            case .caloriesBurned:
                // Weekly calories burned
                let cal = Calendar.current
                let weekStart = cal.date(from: cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
                newValue = finished
                    .filter { $0.date >= weekStart }
                    .reduce(0) { $0 + $1.estimatedCaloriesBurned }
            }
            goal.currentValue = newValue
            if goal.progress >= 1.0 && goal.status == .active {
                goal.status = .completed
                goal.completedAt = Date()
            }
        }
        try? context.save()
    }

}

// MARK: - Goal Row

struct GoalRowView: View {
    @Bindable var goal: WorkoutGoal
    @Environment(\.modelContext) private var context

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: goal.goalType.systemImage)
                    .foregroundStyle(goal.isCompleted ? .green : .accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text(goal.title)
                        .font(.headline)
                    Text(goal.goalType.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if goal.isCompleted {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                }
            }

            ProgressView(value: goal.progress)
                .tint(goal.isCompleted ? .green : .accentColor)

            HStack {
                Text("\(goal.currentValue.formatted(.number)) / \(goal.targetValue.formatted(.number)) \(goal.goalType.unit)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(goal.progressPercent)%")
                    .font(.caption.bold())
                    .foregroundStyle(goal.isCompleted ? .green : .accentColor)
            }

            if let deadline = goal.deadline {
                let remaining = deadline.timeIntervalSince(Date())
                let isOverdue = remaining < 0
                HStack {
                    Image(systemName: isOverdue ? "exclamationmark.circle.fill" : "clock.fill")
                        .font(.caption)
                        .foregroundStyle(isOverdue ? .red : .secondary)
                    Text(isOverdue ? "Overdue" : "Deadline: \(deadline.formatted(date: .abbreviated, time: .omitted))")
                        .font(.caption)
                        .foregroundStyle(isOverdue ? .red : .secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Add Goal View

struct AddGoalView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Exercise.name) private var exercises: [Exercise]

    @State private var title = ""
    @State private var goalType: GoalType = .weeklyFrequency
    @State private var targetValue: Double = 4
    @State private var exerciseName = ""
    @State private var hasDeadline = false
    @State private var deadline = Date().addingTimeInterval(30 * 24 * 3600)
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Goal Details") {
                    TextField("Goal Title", text: $title)

                    Picker("Goal Type", selection: $goalType) {
                        ForEach(GoalType.allCases, id: \.self) { type in
                            Label(type.displayName, systemImage: type.systemImage).tag(type)
                        }
                    }
                }

                Section("Target") {
                    HStack {
                        Text("Target")
                        Spacer()
                        TextField("0", value: $targetValue, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                        Text(goalType.unit)
                            .foregroundStyle(.secondary)
                    }

                    if goalType == .exerciseWeight || goalType == .exerciseReps {
                        Picker("Exercise", selection: $exerciseName) {
                            Text("Select Exercise").tag("")
                            ForEach(exercises) { ex in
                                Text(ex.name).tag(ex.name)
                            }
                        }
                    }
                }

                Section("Deadline") {
                    Toggle("Set Deadline", isOn: $hasDeadline)
                    if hasDeadline {
                        DatePicker("Deadline", selection: $deadline, in: Date()..., displayedComponents: .date)
                    }
                }

                Section("Notes") {
                    TextField("Optional notes...", text: $notes, axis: .vertical)
                        .lineLimit(3...5)
                }
            }
            .navigationTitle("New Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveGoal() }
                        .disabled(title.isEmpty || targetValue <= 0)
                }
            }
        }
    }

    private func saveGoal() {
        let goal = WorkoutGoal(
            title: title.isEmpty ? goalType.displayName : title,
            goalType: goalType,
            targetValue: targetValue,
            exerciseName: exerciseName,
            deadline: hasDeadline ? deadline : nil,
            notes: notes
        )
        context.insert(goal)
        try? context.save()
        dismiss()
    }
}
