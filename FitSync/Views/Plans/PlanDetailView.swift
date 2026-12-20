import SwiftUI
import SwiftData

// MARK: - PlanDetailView

struct PlanDetailView: View {
    let id: PersistentIdentifier
    @Environment(\.dismiss) private var dismiss
    @Query private var allPlans: [WorkoutPlan]

    var body: some View {
        if let plan = allPlans.first(where: { $0.persistentModelID == id }) {
            PlanDetailContent(plan: plan, allPlans: allPlans)
        } else {
            // Another tab may have deleted the plan while this destination was hidden.
            Color.clear.onAppear { dismiss() }
        }
    }
}

private struct PlanDetailContent: View {
    let plan: WorkoutPlan
    @Environment(\.modelContext) private var modelContext
    @Query private var sessions: [WorkoutSession]
    let allPlans: [WorkoutPlan]
    @State private var saveFailed = false

    @State private var showingStartConfirm = false
    @State private var showingStopConfirm = false
    @State private var startDate = Date()
    @State private var showAllWeeks = false
    @State private var logDay: PlanDay? = nil   // non-nil → sheet opens

    var body: some View {
        let progress = PlanProgress(plan: plan, sessions: sessions)
        List {
            // Goal Overview
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        Image(systemName: plan.goal.icon)
                            .font(.largeTitle)
                            .foregroundStyle(Color.accentColor)
                            .frame(width: 56, height: 56)
                            .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(plan.goal.rawValue)
                                .font(.title3.weight(.semibold))
                            HStack(spacing: 8) {
                                Label(plan.expertise.rawValue, systemImage: plan.expertise.icon)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("•")
                                    .foregroundStyle(.secondary)
                                Label(plan.duration.rawValue, systemImage: "calendar")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Text(plan.planDescription)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    // Stats row
                    HStack(spacing: 0) {
                        PlanStatPill(value: "\(plan.duration.totalWeeks)", label: "Weeks")
                        Divider().frame(height: 30)
                        PlanStatPill(value: weeksPerDay, label: "Days/Wk")
                        Divider().frame(height: 30)
                        PlanStatPill(value: plan.expertise.rawValue, label: "Level")
                    }
                    .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                }
                .padding(.vertical, 6)
            }

            // Active Progress
            if plan.isActive {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                if let week = progress.currentWeek {
                                    Text("Week \(plan.displayWeek(week))").font(.headline)
                                } else if progress.total > 0 {
                                    Text("Plan complete").font(.headline)
                                }
                                Text("Started \(plan.startDate.formatted(date: .abbreviated, time: .omitted))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(Int(progress.fraction * 100))% done")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Color.accentColor)
                        }

                        ProgressView(value: progress.fraction)
                            .tint(Color.accentColor)
                            .scaleEffect(x: 1, y: 1.5)

                        if let week = progress.currentWeek {
                            Text(progress.summary(week)).font(.subheadline)
                        }
                    }
                    .padding(.vertical, 4)

                    if let today = progress.next {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Image(systemName: today.isRestDay ? "moon.zzz.fill" : "figure.strengthtraining.traditional")
                                    .foregroundStyle(today.isRestDay ? .secondary : Color.accentColor)
                                Text("Up Next — \(today.label)")
                                    .font(.subheadline.weight(.medium))
                            }
                            if !today.isRestDay && !today.exercises.isEmpty {
                                ForEach(today.exercises.sorted { $0.order < $1.order }.prefix(5)) { ex in
                                    HStack {
                                        Text("• \(ex.exerciseName)")
                                            .font(.subheadline)
                                        Spacer()
                                        Text("\(ex.sets)×\(ex.reps)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                if today.exercises.count > 5 {
                                    Text("+ \(today.exercises.count - 5) more exercises")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Button {
                                    logDay = today
                                } label: {
                                    Label("Start Workout", systemImage: "play.circle.fill")
                                        .frame(maxWidth: .infinity)
                                        .foregroundStyle(.white)
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(sessions.contains { !$0.isFinished })
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } header: {
                    Label("Your Progress", systemImage: "chart.line.uptrend.xyaxis")
                        .textCase(.none)
                        .font(.subheadline.weight(.semibold))
                }
            }

            // Schedule Start Date (if not active)
            if !plan.isActive {
                Section {
                    DatePicker("Start Date", selection: $startDate, displayedComponents: .date)
                } header: {
                    Text("When do you want to start?")
                        .textCase(.none)
                }
            }

            // Weekly Schedule
            if !plan.weeks.isEmpty {
                Section {
                    let sortedWeeks = progress.weeks
                    let weeksToShow = showAllWeeks ? sortedWeeks : sortedWeeks.filter { week in
                        week.weekNumber <= 8 || week.id == progress.currentWeek?.id
                    }
                    ForEach(weeksToShow) { week in
                        NavigationLink {
                            PlanWeekDetailView(plan: plan, week: week)
                        } label: {
                            HStack(spacing: 12) {
                                Text("W\(plan.displayWeek(week))")
                                    .font(.caption.weight(.bold))
                                    .frame(width: 34, height: 34)
                                    .background(weekNumberColor(week.weekNumber), in: RoundedRectangle(cornerRadius: 8))
                                    .foregroundStyle(.white)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(week.focus)
                                        .font(.subheadline)
                                        .lineLimit(1)
                                    Text(progress.summary(week))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if !week.weekNotes.isEmpty {
                                        Text(week.weekNotes)
                                            .font(.caption)
                                            .foregroundStyle(.orange)
                                            .lineLimit(1)
                                    }
                                }

                                Spacer()

                                if !week.trainingDays.isEmpty && week.trainingDays.allSatisfy({ progress.completion($0) != nil || $0.skippedAt != nil }) {
                                    Label("Finished", systemImage: "checkmark.circle.fill")
                                        .labelStyle(.iconOnly)
                                        .foregroundStyle(.green)
                                } else if plan.isActive, progress.currentWeek?.id == week.id {
                                    Text("NOW")
                                        .font(.caption2.weight(.bold))
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(Color.accentColor, in: Capsule())
                                        .foregroundStyle(.white)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    if plan.weeks.count > 8 {
                        Button {
                            showAllWeeks.toggle()
                        } label: {
                            HStack {
                                Spacer()
                                Text(showAllWeeks ? "Show Less" : "Show All \(plan.weeks.count) Weeks")
                                    .font(.subheadline)
                                Image(systemName: showAllWeeks ? "chevron.up" : "chevron.down")
                                    .font(.caption)
                                Spacer()
                            }
                            .foregroundStyle(Color.accentColor)
                        }
                    }
                } header: {
                    Label("Schedule", systemImage: "calendar")
                        .textCase(.none)
                        .font(.subheadline.weight(.semibold))
                }
            }

            // Action Button
            Section {
                if plan.isActive {
                    Button(role: .destructive) {
                        showingStopConfirm = true
                    } label: {
                        Label("Stop This Plan", systemImage: "stop.circle")
                            .frame(maxWidth: .infinity)
                    }
                } else {
                    Button {
                        showingStartConfirm = true
                    } label: {
                        Label("Start This Plan", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(plan.title)
        .navigationBarTitleDisplayMode(.large)
        .confirmationDialog(
            "Start \"\(plan.title)\"?",
            isPresented: $showingStartConfirm,
            titleVisibility: .visible
        ) {
            Button("Start Plan") { setActive(true) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Any currently active plan will be deactivated. You can stop this plan at any time.")
        }
        .confirmationDialog(
            "Stop this plan?",
            isPresented: $showingStopConfirm,
            titleVisibility: .visible
        ) {
            Button("Stop Plan", role: .destructive) { setActive(false) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your progress will be kept. You can resume this plan later.")
        }
        .alert("Couldn’t update the active plan. Please try again.", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        }
        .sheet(item: $logDay) { day in
            PlanWorkoutLogView(plan: plan, planDay: day)
        }
    }

    // MARK: - Helpers

    private var weeksPerDay: String {
        guard let firstWeek = plan.weeks.first else { return "3" }
        let trainingDays = firstWeek.days.filter { !$0.isRestDay }.count
        return "\(trainingDays)"
    }

    private func weekNumberColor(_ num: Int) -> Color {
        if num % 4 == 0 { return .orange }   // deload
        switch num % 3 {
        case 0: return .purple
        case 1: return .accentColor
        default: return .teal
        }
    }

    private func setActive(_ active: Bool) {
        do {
            try LibraryWrite.save(in: modelContext) {
                if active {
                    allPlans.filter { $0.isActive }.forEach { $0.isActive = false }
                    plan.startDate = startDate
                }
                plan.isActive = active
            }
        } catch {
            saveFailed = true
        }
    }
}

// MARK: - PlanStatPill

struct PlanStatPill: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.subheadline.weight(.bold))
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}
