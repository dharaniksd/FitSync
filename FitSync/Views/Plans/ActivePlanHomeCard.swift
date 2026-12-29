import SwiftUI
import SwiftData

struct ActivePlanHomeCard: View {
    let plan: WorkoutPlan?
    let active: WorkoutSession?
    let sessions: [WorkoutSession]
    let suggestedRoutine: String?
    let start: (PlanDay) -> Void
    let quickStart: () -> Void
    let templates: (() -> Void)?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let progress = plan.map { PlanProgress(plan: $0, sessions: sessions) }
        let upcoming = plan.map { $0.startDate > Date() && !Calendar.current.isDateInToday($0.startDate) } ?? false
        let next = upcoming ? nil : progress?.next
        let finished = sessions.first { $0.isFinished && Calendar.current.isDateInToday($0.date) }
        VStack(alignment: .leading, spacing: Performance.Space.md) {
            if let active {
                Label(active.isPaused ? "Paused" : "In progress", systemImage: "timer")
                    .font(.headline).foregroundStyle(Performance.Ink.accentText)
                WorkoutName(session: active).font(Performance.TypeStyle.section)
                WorkoutClock(session: active).font(Performance.TypeStyle.statistic)
                let total = active.sessionExercises.count
                if total > 0 {
                    let count = active.sessionExercises.filter(\.isComplete).count
                    ProgressView(value: Double(count), total: Double(total)) {
                        WorkoutExerciseCount(completed: count, total: total)
                            .font(.subheadline)
                    }
                }
                NavigationLink(value: TodayView.ExistingWorkout(prompt: false, session: active)) {
                    Label("Resume Workout", systemImage: "play.fill")
                }
                .buttonStyle(PerformanceButtonStyle(kind: .primary))
                if let next {
                    Text("Up next: \(next.label)").foregroundStyle(Performance.Ink.secondary)
                }
            } else {
                if let next {
                    Label("Up next", systemImage: "dumbbell.fill")
                        .font(.headline).foregroundStyle(Performance.Ink.accentText)
                    Text(next.label).font(Performance.TypeStyle.section)
                    let seconds = next.exercises.reduce(0) {
                        $0 + max(1, $1.sets) * 45 + max(0, $1.sets - 1) * $1.restSeconds
                    }
                    if !next.exercises.isEmpty {
                        let minutes = max(1, (seconds + 30) / 60)
                        Text(next.exercises.count == 1
                             ? LocalizedStringKey("1 exercise · About \(minutes) min")
                             : "\(next.exercises.count) exercises · About \(minutes) min")
                            .foregroundStyle(Performance.Ink.secondary)
                    }
                } else if upcoming, let plan {
                    Text("Plan starts \(plan.startDate, format: .dateTime.month(.wide).day().year())")
                        .font(Performance.TypeStyle.section)
                    Text("Start a separate workout today.").foregroundStyle(Performance.Ink.secondary)
                } else if let progress {
                    Text(progress.total > 0 ? "Plan complete" : "No workouts scheduled")
                        .font(Performance.TypeStyle.section)
                } else if let finished {
                    Label("Workout complete", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(Performance.Ink.accentText)
                    WorkoutName(session: finished).font(Performance.TypeStyle.section)
                    let sets = finished.sessionExercises.reduce(0) { $0 + $1.sets.filter(\.isLogged).count }
                    let duration = WorkoutSession.formattedDuration(finished.duration)
                    Text(sets == 1 ? LocalizedStringKey("\(duration) · 1 set") : "\(duration) · \(sets) sets")
                        .foregroundStyle(Performance.Ink.secondary)
                    NavigationLink("View Summary", value: finished).frame(minHeight: Performance.Size.target)
                } else {
                    Label("Today’s workout", systemImage: "dumbbell.fill")
                        .font(.headline).foregroundStyle(Performance.Ink.accentText)
                    Text(sessions.isEmpty ? "Start your first workout" : "Ready to train?")
                        .font(Performance.TypeStyle.section)
                    if let suggestedRoutine {
                        Text("Quick Start suggestion: \(suggestedRoutine)").foregroundStyle(Performance.Ink.secondary)
                    } else {
                        Text("Choose a routine or start an empty workout.").foregroundStyle(Performance.Ink.secondary)
                    }
                }

                Button {
                    if let next { start(next) } else { quickStart() }
                } label: {
                    Label("Start Workout", systemImage: "play.fill")
                }
                .buttonStyle(PerformanceButtonStyle(kind: .primary))
                let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
                layout {
                    if next != nil {
                        Button("Quick Start", action: quickStart)
                    } else if plan == nil && finished == nil {
                        NavigationLink("Browse Plans") { WorkoutPlansView().tint(.indigo) }
                    }
                    if let templates { Button("Templates", action: templates) }
                }
                .buttonStyle(PerformanceButtonStyle(kind: .secondary))
            }
            if let plan, let progress {
                Divider()
                NavigationLink(value: plan.persistentModelID) {
                    VStack(alignment: .leading, spacing: Performance.Space.xxs) {
                        Text(plan.title).font(.headline).foregroundStyle(Performance.Ink.text)
                        Label("View Full Schedule", systemImage: "calendar").font(.subheadline)
                    }
                    .frame(maxWidth: .infinity, minHeight: Performance.Size.target, alignment: .leading)
                    Image(systemName: "chevron.right")
                }
                if let week = progress.currentWeek {
                    Text("Week \(plan.displayWeek(week)) · \(progress.summary(week))").font(.subheadline)
                    let days = week.trainingDays
                    let done = days.filter { progress.completion($0) != nil || $0.skippedAt != nil }
                    ProgressView(value: Double(done.count), total: Double(max(1, days.count)))
                        .accessibilityLabel("Plan week progress")
                    ForEach(days) { day in
                        if let date = progress.completion(day) {
                            Label("\(day.label) · \(date, format: .dateTime.month().day())", systemImage: "checkmark.circle.fill")
                                .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                        }
                    }
                }
            }
        }
        .performanceCard()
    }
}

private struct WorkoutName: View {
    let session: WorkoutSession
    @Query private var days: [PlanDay]

    var body: some View {
        Text(session.displayName(planDays: days)).fixedSize(horizontal: false, vertical: true)
    }
}

struct HomeWeek: View {
    let dates: [Date]
    let trained: Set<Date>
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Performance.Space.xxs))
            : AnyLayout(HStackLayout(spacing: Performance.Space.xxs))
        layout {
            ForEach(dates, id: \.self) { date in
                let today = Calendar.current.isDateInToday(date)
                let completed = trained.contains(date)
                let cell = typeSize.isAccessibilitySize ? AnyLayout(HStackLayout()) : AnyLayout(VStackLayout(spacing: Performance.Space.xxs))
                cell {
                    if typeSize.isAccessibilitySize {
                        Text(date, format: .dateTime.weekday(.abbreviated).day())
                    } else {
                        Text(date, format: .dateTime.weekday(.narrow)).font(.caption)
                        Text(date, format: .dateTime.day()).font(.headline)
                    }
                    Image(systemName: completed ? "checkmark.circle.fill" : "circle")
                        .font(.caption)
                }
                .frame(maxWidth: .infinity, alignment: typeSize.isAccessibilitySize ? .leading : .center)
                .padding(.vertical, Performance.Space.xs)
                .foregroundStyle(today ? Performance.Ink.onAccent : completed ? Performance.Ink.accentText : Performance.Ink.secondary)
                .background(today ? Performance.Ink.accent : .clear, in: .rect(cornerRadius: Performance.Radius.input))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).month().day()))
                .accessibilityValue(completed ? "Training recorded" : "No training recorded")
                .accessibilityAddTraits(today ? .isSelected : [])
            }
        }
    }
}

struct WeeklySummary: View {
    let dates: [Date]
    let sessions: [WorkoutSession]
    let goal: Int
    var dashboard = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var attendance = TrainingAttendance()

    var body: some View {
        let week = sessions.filter { $0.isFinished && dates.contains(Calendar.current.startOfDay(for: $0.date)) }
        let trained = attendance.days(including: sessions)
        let days = trained.intersection(dates)
        let streak = TrainingAttendance.streak(trained)
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
        if dashboard {
            VStack(alignment: .leading, spacing: Performance.Space.md) {
                Text("This week").font(Performance.TypeStyle.section).accessibilityAddTraits(.isHeader)
                if goal > 0 {
                    ProgressView(value: Double(min(days.count, goal)), total: Double(goal)) {
                        Text("\(days.count) of \(goal) training days").font(.subheadline.weight(.medium))
                    }
                }
                if typeSize.isAccessibilitySize {
                    DisclosureGroup("Daily activity") { HomeWeek(dates: dates, trained: days) }
                } else {
                    HomeWeek(dates: dates, trained: days)
                }
                if week.isEmpty && trained.isEmpty {
                    Text("Finish a workout to see your weekly totals here.")
                        .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                } else {
                    Divider()
                    layout {
                        metric(Text(week.count, format: .number), "Workouts")
                        metric(Text(WorkoutSession.formattedDuration(week.reduce(0) { $0 + $1.duration })), "Time")
                        metric(Text(streak, format: .number), "Day streak")
                    }
                }
            }
            .performanceCard()
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text("This Week").font(.subheadline.bold())
                layout {
                    metric(Text("\(week.count)"), "Workouts")
                    Divider()
                    metric(Text(WorkoutSession.formattedDuration(week.reduce(0) { $0 + $1.duration })), "Time")
                    Divider()
                    metric(Text("\(streak)"), "Day streak")
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
                Text("\(days.count) of \(goal) training days").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func metric(_ value: Text, _ label: LocalizedStringKey) -> some View {
        VStack {
            value.font(dashboard ? .system(.title3, design: .rounded, weight: .bold) : .headline).monospacedDigit()
            Text(label).font(.caption).foregroundStyle(dashboard ? AnyShapeStyle(Performance.Ink.secondary) : AnyShapeStyle(.secondary))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct RecentActivity: View {
    let sessions: [WorkoutSession]
    var dashboard = false

    var body: some View {
        if !sessions.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Recent Activity").font(dashboard ? Performance.TypeStyle.section : .headline).accessibilityAddTraits(.isHeader)
                ForEach(sessions) { session in
                    NavigationLink(value: session) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                WorkoutName(session: session).font(.headline)
                                Text("\(session.date, format: .dateTime.month().day()) · \(WorkoutSession.formattedDuration(session.duration))")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(dashboard ? Performance.Ink.surface : Color(.secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: dashboard ? Performance.Radius.card : 16))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
