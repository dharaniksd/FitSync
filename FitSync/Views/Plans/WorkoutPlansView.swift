import SwiftUI
import SwiftData

// MARK: - WorkoutPlansView

struct WorkoutPlansView: View {
    @Query private var allPlans: [WorkoutPlan]
    @Environment(\.modelContext) private var modelContext

    @State private var deletion: LibraryDeletion?
    @State private var seedFailed = false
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
                        .planDeletion(plan, selection: $deletion)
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
                            PlanDetailView(id: plan.persistentModelID)
                        } label: {
                            PlanRowView(plan: plan)
                        }
                        .planDeletion(plan, selection: $deletion)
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
                            PlanDetailView(id: plan.persistentModelID)
                        } label: {
                            PlanRowView(plan: plan)
                        }
                        .planDeletion(plan, selection: $deletion)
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
        .modifier(LibraryDeletionDialog(selection: $deletion))
        .onAppear {
            do {
                try SeedData.seedPlansIfNeeded(in: modelContext)
            } catch {
                seedFailed = true
            }
        }
        .alert("Couldn’t load recommended plans. Reopen Plans to try again.", isPresented: $seedFailed) {
            Button("OK", role: .cancel) {}
        }
    }
}

private extension View {
    func planDeletion(_ plan: WorkoutPlan, selection: Binding<LibraryDeletion?>) -> some View {
        // A destructive swipe role removes the row visually before confirmation.
        let button = Button {
            selection.wrappedValue = .plan(plan)
        } label: {
            Label("Delete", systemImage: "trash")
        }
        return swipeActions(allowsFullSwipe: false) { button.tint(.red) }
            .contextMenu { button }
    }
}

struct LibraryDeletionDialog: ViewModifier {
    @Environment(\.modelContext) private var context
    @Binding var selection: LibraryDeletion?
    var onSuccess: () -> Void = {}
    @State private var failed = false

    func body(content: Content) -> some View {
        content
            .alert("Delete “\(selection?.title ?? "")”?", isPresented: Binding(
                get: { selection != nil },
                set: { if !$0 { selection = nil } }
            ), presenting: selection) { item in
                Button("Delete", role: .destructive) {
                    do {
                        selection = nil
                        try item.perform(in: context)
                        onSuccess()
                    } catch {
                        failed = true
                    }
                }
                Button("Cancel", role: .cancel) { item.cancel() }
            } message: { item in
                if item.isActive {
                    Text("This permanently deletes your active plan. Your current workout and history will be kept.")
                } else {
                    Text("This can’t be undone. Your current workout and history will be kept.")
                }
            }
            .alert("Couldn’t delete this item. Please try again.", isPresented: $failed) {
                Button("OK", role: .cancel) {}
            }
    }
}

// MARK: - Active Plan Banner

struct ActivePlanBannerView: View {
    @Query private var sessions: [WorkoutSession]
    let plan: WorkoutPlan

    var body: some View {
        let progress = PlanProgress(plan: plan, sessions: sessions)
        NavigationLink {
            PlanDetailView(id: plan.persistentModelID)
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
