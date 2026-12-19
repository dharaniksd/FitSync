import SwiftUI
import SwiftData

// MARK: - WorkoutPlansView

struct WorkoutPlansView: View {
    @Query private var allPlans: [WorkoutPlan]
    @Environment(\.modelContext) private var modelContext

    @State private var showingNewPlan = false
    @State private var selectedGoalFilter: FitnessGoal? = nil
    @State private var selectedExpertiseFilter: ExpertiseLevel? = nil

    private var activePlan: WorkoutPlan? {
        allPlans.first { $0.isActive }
    }

    private var filteredDefaultPlans: [WorkoutPlan] {
        allPlans
            .filter { $0.isDefaultPlan && !$0.isActive }
            .filter { selectedGoalFilter == nil || $0.goal == selectedGoalFilter }
            .filter { selectedExpertiseFilter == nil || $0.expertise == selectedExpertiseFilter }
            .sorted { $0.createdAt < $1.createdAt }
    }

    private var myCustomPlans: [WorkoutPlan] {
        allPlans
            .filter { !$0.isDefaultPlan && !$0.isActive }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        List {
            // Active Plan Banner
            if let plan = activePlan {
                Section {
                    ActivePlanBannerView(plan: plan)
                } header: {
                    Label("Active Plan", systemImage: "play.circle.fill")
                        .foregroundStyle(.green)
                        .textCase(.none)
                        .font(.subheadline.weight(.semibold))
                }
            }

            // Filter Bar
            Section {
                VStack(spacing: 8) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            PlanFilterChip(title: "All Goals", isSelected: selectedGoalFilter == nil) {
                                selectedGoalFilter = nil
                            }
                            ForEach(FitnessGoal.allCases, id: \.self) { goal in
                                PlanFilterChip(title: goal.rawValue, icon: goal.icon, isSelected: selectedGoalFilter == goal) {
                                    selectedGoalFilter = selectedGoalFilter == goal ? nil : goal
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            PlanFilterChip(title: "All Levels", isSelected: selectedExpertiseFilter == nil) {
                                selectedExpertiseFilter = nil
                            }
                            ForEach(ExpertiseLevel.allCases, id: \.self) { level in
                                PlanFilterChip(title: level.rawValue, icon: level.icon, isSelected: selectedExpertiseFilter == level) {
                                    selectedExpertiseFilter = selectedExpertiseFilter == level ? nil : level
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))

            // Default / Recommended Plans
            if !filteredDefaultPlans.isEmpty {
                Section {
                    ForEach(filteredDefaultPlans) { plan in
                        NavigationLink {
                            PlanDetailView(plan: plan)
                        } label: {
                            PlanRowView(plan: plan)
                        }
                    }
                } header: {
                    Label("Recommended Plans", systemImage: "star.fill")
                        .textCase(.none)
                        .font(.subheadline.weight(.semibold))
                }
            }

            // My Custom Plans
            if !myCustomPlans.isEmpty {
                Section {
                    ForEach(myCustomPlans) { plan in
                        NavigationLink {
                            PlanDetailView(plan: plan)
                        } label: {
                            PlanRowView(plan: plan)
                        }
                    }
                } header: {
                    Label("My Plans", systemImage: "person.fill")
                        .textCase(.none)
                        .font(.subheadline.weight(.semibold))
                }
            }

            if filteredDefaultPlans.isEmpty && myCustomPlans.isEmpty && activePlan == nil {
                Section {
                    ContentUnavailableView("No Plans Found", systemImage: "calendar.badge.exclamationmark", description: Text("Try adjusting your filters or create a custom plan."))
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Workout Plans")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingNewPlan = true
                } label: {
                    Label("New Plan", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingNewPlan) {
            NewPlanView()
        }
        .onAppear {
            seedDefaultPlansIfNeeded()
        }
    }

    private func seedDefaultPlansIfNeeded() {
        if !allPlans.contains(where: { $0.isDefaultPlan }) {
            for plan in DefaultPlansBuilder.allDefaultPlans() {
                modelContext.insert(plan)
            }
        } else if !allPlans.contains(where: { $0.isDefaultPlan && $0.title == DefaultPlansBuilder.phaseThreeTitle }) {
            modelContext.insert(DefaultPlansBuilder.phaseThree())
        } else {
            return
        }
        try? modelContext.save()
    }
}

// MARK: - Active Plan Banner

struct ActivePlanBannerView: View {
    @Query private var sessions: [WorkoutSession]
    let plan: WorkoutPlan

    var body: some View {
        let progress = PlanProgress(plan: plan, sessions: sessions)
        NavigationLink {
            PlanDetailView(plan: plan)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: plan.goal.icon)
                        .font(.title3)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 10))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(plan.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        HStack(spacing: 6) {
                            Text(plan.goal.rawValue)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("•")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(plan.expertise.rawValue)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        if let week = progress.currentWeek {
                            Text("Week \(plan.displayWeek(week))").font(.headline)
                            Text(progress.summary(week)).font(.caption)
                        }
                    }
                }

                ProgressView(value: progress.fraction)
                    .tint(.green)

                HStack {
                    if let today = progress.next {
                        Image(systemName: today.isRestDay ? "moon.zzz.fill" : "figure.strengthtraining.traditional")
                            .foregroundStyle(today.isRestDay ? .secondary : Color.accentColor)
                            .font(.subheadline)
                        Text("Up Next · \(today.label)")
                            .font(.subheadline)
                            .foregroundStyle(today.isRestDay ? .secondary : .primary)
                    } else {
                        Image(systemName: "calendar")
                            .foregroundStyle(.secondary)
                        Text(progress.activeDayID == nil ? "No pending workouts" : "Workout in progress")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(Int(progress.fraction * 100))%")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 6)
        }
    }
}

// MARK: - Plan Row View

struct PlanRowView: View {
    let plan: WorkoutPlan

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: plan.goal.icon)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Color.accentColor.opacity(0.85), in: RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(plan.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)

                HStack(spacing: 6) {
                    PlanBadge(text: plan.duration.rawValue)
                    PlanBadge(text: plan.expertise.rawValue)
                    PlanBadge(text: plan.goal.rawValue)
                }
            }
            Spacer()
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Plan Badge

struct PlanBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Color.secondary.opacity(0.15), in: Capsule())
            .foregroundStyle(.secondary)
    }
}

// MARK: - Filter Chip

struct PlanFilterChip: View {
    let title: String
    var icon: String? = nil
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let icon {
                    Image(systemName: icon)
                        .font(.caption2)
                }
                Text(title)
                    .font(.caption.weight(.medium))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isSelected ? Color.accentColor : Color.secondary.opacity(0.15), in: Capsule())
            .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}
