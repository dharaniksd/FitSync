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
    @State private var copy: WorkoutPlan?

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
                    PlanRowView(plan: plan)
                    if !plan.planDescription.isEmpty {
                        Text(plan.planDescription)
                            .font(.body).foregroundStyle(Performance.Ink.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let first = progress.weeks.first {
                        Label(first.trainingDays.count == 1 ? LocalizedStringKey("1 workout in the first week")
                              : "\(first.trainingDays.count) workouts in the first week", systemImage: "calendar")
                            .font(.subheadline)
                    }
                    LabeledContent("Total weeks", value: plan.duration.totalWeeks.formatted())
                    LibraryFavorite(id: plan.id)
                }
            }
            .listRowBackground(Performance.Ink.surface)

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
                                .foregroundStyle(Performance.Ink.accentText)
                        }

                        ProgressView(value: progress.fraction)
                            .tint(Performance.Ink.accentText)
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
                                    .foregroundStyle(today.isRestDay ? .secondary : Performance.Ink.accentText)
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
                                }
                                .buttonStyle(PerformanceButtonStyle(kind: .primary))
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
                            VStack(alignment: .leading, spacing: Performance.Space.xs) {
                                Text("Week \(plan.displayWeek(week))")
                                    .font(.headline).foregroundStyle(Performance.Ink.accentText)
                                if !week.focus.isEmpty { Text(week.focus).font(.body.weight(.medium)) }
                                Text(progress.summary(week)).font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                                if !week.weekNotes.isEmpty {
                                    Text(week.weekNotes).font(.footnote).foregroundStyle(Performance.Ink.secondary)
                                }
                                if !week.trainingDays.isEmpty && week.trainingDays.allSatisfy({ progress.completion($0) != nil || $0.skippedAt != nil }) {
                                    Label("Finished", systemImage: "checkmark.circle.fill").font(.subheadline)
                                } else if plan.isActive, progress.currentWeek?.id == week.id {
                                    Label("Current week", systemImage: "calendar").font(.subheadline.bold())
                                }
                            }
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.vertical, Performance.Space.xs)
                        }
                        .listRowBackground(Performance.Ink.surface)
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
                            .foregroundStyle(Performance.Ink.accentText)
                        }
                    }
                } header: {
                    Label("Schedule", systemImage: "calendar")
                        .textCase(.none)
                        .font(.subheadline.weight(.semibold))
                }
            }

            Section {
                Button("Duplicate as personal plan", systemImage: "doc.on.doc") {
                    let personal = plan.personalCopy()
                    do {
                        try LibraryWrite.save(in: modelContext) { modelContext.insert(personal) }
                        copy = personal
                    } catch { saveFailed = true }
                }
                if !plan.isDefaultPlan {
                    NavigationLink("Customize schedule") { PersonalSchedule(plan: plan) }
                }
                if progress.total > 0 && progress.weeks.flatMap(\.trainingDays).allSatisfy({ progress.completion($0) != nil }) {
                    if plan.isActive {
                        Button("Complete plan") { setActive(false) }
                    }
                    Label("Schedule finished", systemImage: "checkmark.circle")
                    NavigationLink("Choose your next plan") { LibraryDiscovery() }
                }
                if plan.isActive {
                    Button("Pause plan") { plan.pausedAt = .now; setActive(false) }
                } else if plan.pausedAt != nil || progress.logs.count > 0 || plan.weeks.flatMap(\.days).contains(where: { $0.manuallyCompletedAt != nil }) {
                    Button("Resume plan") {
                        startDate = plan.startDate.addingTimeInterval(plan.pausedAt.map { Date.now.timeIntervalSince($0) } ?? 0)
                        setActive(true)
                    }
                }
            }
            .sheet(item: $copy) { personal in
                NavigationStack { PersonalSchedule(plan: personal) }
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
                    .buttonStyle(PerformanceButtonStyle(kind: .primary))
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
            }
        }
        .performanceList()
        .navigationTitle("Plan Details")
        .navigationBarTitleDisplayMode(.inline)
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

    private func setActive(_ active: Bool) {
        do {
            try LibraryWrite.save(in: modelContext) {
                if active {
                    allPlans.filter { $0.isActive }.forEach { $0.isActive = false }
                    plan.pausedAt = nil
                    plan.startDate = startDate
                }
                plan.isActive = active
            }
        } catch {
            saveFailed = true
        }
    }
}
