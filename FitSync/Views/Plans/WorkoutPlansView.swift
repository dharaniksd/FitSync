import SwiftUI
import SwiftData

// MARK: - WorkoutPlansView

struct WorkoutPlansView: View {
    @Query private var allPlans: [WorkoutPlan]
    @Environment(\.modelContext) private var modelContext

    @State private var deletion: LibraryDeletion?
    @State private var seedFailed = false
    @State private var showingNewPlan = false
    @State private var length = 0
    @State private var search = ""
    @State private var favoritesOnly = false
    @AppStorage("library.favorites") private var favorites = ""

    private func matches(_ plan: WorkoutPlan) -> Bool {
        (length == 0 || plan.duration.totalWeeks == length) &&
        (!favoritesOnly || favorites.contains(plan.id.uuidString)) &&
        (search.isEmpty || plan.title.localizedStandardContains(search))
    }
    @State private var selectedGoalFilter: FitnessGoal? = nil
    @State private var selectedExpertiseFilter: ExpertiseLevel? = nil

    private var activePlan: WorkoutPlan? {
        allPlans.first { $0.isActive }
    }

    private var filteredDefaultPlans: [WorkoutPlan] {
        allPlans
            .filter { $0.isDefaultPlan && !$0.isActive && matches($0) }
            .filter { BundledLibrary.matchesGoal(selectedGoalFilter, for: $0) }
            .filter { selectedExpertiseFilter == nil || $0.expertise == selectedExpertiseFilter }
            .sorted { $0.createdAt < $1.createdAt }
    }

    private var myCustomPlans: [WorkoutPlan] {
        allPlans
            .filter { !$0.isDefaultPlan && !$0.isActive && matches($0) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        List {
            NavigationLink { LibraryDiscovery() } label: { Label("Recommended for You", systemImage: "sparkles") }
            DisclosureGroup("Find a plan") {
                TextField("Search titles", text: $search)
                Toggle("Favorites only", isOn: $favoritesOnly)
                Picker("Plan length", selection: $length) {
                    Text("Any").tag(0)
                    ForEach(Set(allPlans.map { $0.duration.totalWeeks }).sorted(), id: \.self) { weeks in
                        Text("\(weeks) weeks").tag(weeks)
                    }
                }
            }
            // Active Plan Banner
            if let plan = activePlan {
                Section {
                    ActivePlanBannerView(plan: plan)
                        .planDeletion(plan, selection: $deletion)
                        .listRowBackground(Performance.Ink.surface)
                } header: {
                    Label("Active Plan", systemImage: "play.circle.fill")
                        .foregroundStyle(Performance.Ink.accentText)
                        .textCase(.none)
                        .font(Performance.TypeStyle.card)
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
                        .listRowBackground(Performance.Ink.surface)
                    }
                } header: {
                    Label("All Built-In Plans", systemImage: "star.fill")
                        .textCase(.none)
                        .font(Performance.TypeStyle.card)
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
                        .listRowBackground(Performance.Ink.surface)
                    }
                } header: {
                    Label("My Plans", systemImage: "person.fill")
                        .textCase(.none)
                        .font(Performance.TypeStyle.card)
                }
            }

            if filteredDefaultPlans.isEmpty && myCustomPlans.isEmpty && activePlan == nil {
                Section {
                    ContentUnavailableView("No Plans Found", systemImage: "calendar.badge.exclamationmark", description: Text("Try adjusting your filters or create a custom plan."))
                }
            }
        }
        .performanceList()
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
            VStack(alignment: .leading, spacing: Performance.Space.sm) {
                PlanRowView(plan: plan)
                if let week = progress.currentWeek {
                    Text("Week \(plan.displayWeek(week)) · \(progress.summary(week))").font(.subheadline)
                }
                ProgressView(value: progress.fraction)
                    .accessibilityLabel("Plan progress")
                Text(progress.fraction, format: .percent.precision(.fractionLength(0)))
                    .font(.footnote.weight(.semibold)).foregroundStyle(Performance.Ink.accentText)
                if let next = progress.next {
                    Label("Up next · \(next.label)", systemImage: "figure.strengthtraining.traditional")
                } else {
                    Text(progress.activeDayID == nil ? "No pending workouts" : "Workout in progress")
                }
            }
            .padding(.vertical, Performance.Space.xs)
        }
    }
}

struct PlanRowView: View {
    let plan: WorkoutPlan

    var body: some View {
        VStack(alignment: .leading, spacing: Performance.Space.xs) {
            Label(plan.goal.rawValue, systemImage: plan.goal.icon)
                .font(.subheadline.weight(.semibold)).foregroundStyle(Performance.Ink.accentText)
            Text(plan.title)
                .font(Performance.TypeStyle.section)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(Performance.Ink.text)
            Text("\(plan.duration.rawValue) · \(plan.expertise.rawValue)")
                .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Performance.Space.xs)
        .accessibilityElement(children: .combine)
    }
}

private struct PlanFilterChip: View {
    let title: String
    var icon: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Toggle(isOn: Binding(get: { isSelected }, set: { _ in action() })) {
            if let icon { Label(title, systemImage: icon) }
            else { Text(title) }
        }
        .toggleStyle(PerformanceSelectionStyle(kind: .chip))
    }
}
