import SwiftUI
import SwiftData

// MARK: - NewPlanView

struct NewPlanView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var submitting = false
    @State private var saveFailed = false
    @State private var title = ""
    @State private var planDescription = ""
    @State private var selectedGoal = UserSettings.shared.profile?.goal ?? FitnessGoal.overallFitness
    @State private var selectedExpertise = UserSettings.shared.profile?.experience ?? ExpertiseLevel.beginner
    @State private var selectedDuration: PlanDuration = .twelveWeeks

    var body: some View {
        NavigationStack {
            Form {
                // Plan Info
                Section {
                    TextField("Plan Title", text: $title)
                    TextField("Description (optional)", text: $planDescription, axis: .vertical)
                        .lineLimit(3...6)
                } header: {
                    Text("Plan Info")
                }

                // Goal Selection
                Section {
                    ForEach(FitnessGoal.allCases, id: \.self) { goal in
                        GoalSelectionRow(
                            goal: goal,
                            isSelected: selectedGoal == goal,
                            onTap: { selectedGoal = goal }
                        )
                    }
                } header: {
                    Text("Fitness Goal")
                } footer: {
                    Text(selectedGoal.goalDescription)
                        .font(.caption)
                }

                // Experience Level
                Section {
                    ForEach(ExpertiseLevel.allCases, id: \.self) { level in
                        HStack(spacing: 12) {
                            Image(systemName: level.icon)
                                .font(.title3)
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 30)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(level.rawValue)
                                    .font(.subheadline.weight(.medium))
                                Text(level.levelDescription)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if selectedExpertise == level {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { selectedExpertise = level }
                    }
                } header: {
                    Text("Experience Level")
                }

                // Duration
                Section {
                    Picker("Duration", selection: $selectedDuration) {
                        ForEach(PlanDuration.allCases, id: \.self) { d in
                            Text(d.rawValue).tag(d)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 120)

                    LabeledContent("Total Weeks", value: "\(selectedDuration.totalWeeks)")
                } header: {
                    Text("Plan Duration")
                }
            }
            .navigationTitle("New Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { createPlan() }
                        .disabled(submitting || title.trimmingCharacters(in: .whitespaces).isEmpty)
                        .fontWeight(.semibold)
                }
            }
        }
        .alert("Couldn’t save the plan. Please try again.", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    private func createPlan() {
        guard !submitting else { return }
        submitting = true
        let plan = WorkoutPlan(
            title: title.trimmingCharacters(in: .whitespaces),
            description: planDescription.trimmingCharacters(in: .whitespaces),
            goal: selectedGoal,
            expertise: selectedExpertise,
            duration: selectedDuration,
            isDefaultPlan: false
        )
        for w in 1...selectedDuration.totalWeeks {
            plan.weeks.append(PlanWeek(weekNumber: w, focus: "Week \(w)"))
        }
        do {
            try LibraryWrite.save(in: modelContext) { modelContext.insert(plan) }
            dismiss()
        } catch {
            submitting = false
            saveFailed = true
        }
    }
}

// MARK: - GoalSelectionRow

struct GoalSelectionRow: View {
    let goal: FitnessGoal
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: goal.icon)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(isSelected ? Color.accentColor : Color.secondary.opacity(0.3), in: RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                Text(goal.rawValue)
                    .font(.subheadline.weight(.medium))
            }
            Spacer()
            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.accentColor)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}
