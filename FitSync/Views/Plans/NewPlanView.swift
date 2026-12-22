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
                    TextField("Plan Title", text: $title, axis: .vertical).performanceInput("Plan title")
                    TextField("Description (optional)", text: $planDescription, axis: .vertical)
                        .lineLimit(3...6)
                } header: {
                    Text("Plan Info")
                }

                // Goal Selection
                Section {
                    ForEach(FitnessGoal.allCases, id: \.self) { goal in
                        Toggle(isOn: Binding(get: { selectedGoal == goal }, set: { _ in selectedGoal = goal })) {
                            Label(goal.rawValue, systemImage: goal.icon)
                        }
                        .toggleStyle(PerformanceSelectionStyle(kind: .card))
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
                        Toggle(isOn: Binding(get: { selectedExpertise == level }, set: { _ in selectedExpertise = level })) {
                            VStack(alignment: .leading, spacing: Performance.Space.xxs) {
                                Label(level.rawValue, systemImage: level.icon)
                                Text(level.levelDescription).font(.footnote)
                            }
                        }
                        .toggleStyle(PerformanceSelectionStyle(kind: .card))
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
                    .pickerStyle(.menu)

                    LabeledContent("Total Weeks", value: "\(selectedDuration.totalWeeks)")
                } header: {
                    Text("Plan Duration")
                }
            }
            .performanceList()
            .navigationTitle("New Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { createPlan() }
                        .disabled(submitting || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .fontWeight(.semibold)
                }
            }
        }
        .alert("Couldn’t save the plan. Please try again.", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        }
    }

    private func createPlan() {
        guard !submitting, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        submitting = true
        let plan = WorkoutPlan(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            description: planDescription.trimmingCharacters(in: .whitespacesAndNewlines),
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
