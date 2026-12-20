import SwiftUI
import SwiftData

struct ActivePlanHomeCard: View {
    let plan: WorkoutPlan?
    let active: WorkoutSession?
    let sessions: [WorkoutSession]
    let start: (PlanDay) -> Void
    let quickStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            let progress = plan.map { PlanProgress(plan: $0, sessions: sessions) }
            if let plan, let progress {
                NavigationLink(value: plan.persistentModelID) {
                    Label("View Full Schedule", systemImage: "calendar")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .buttonStyle(.borderless)
                Text(plan.title).font(.headline)
                if let week = progress.currentWeek {
                    Text("Week \(plan.displayWeek(week)) · \(progress.summary(week))")
                    ProgressView(value: Double(week.trainingDays.count - week.trainingDays.filter { day in
                        progress.completion(day) == nil && day.skippedAt == nil
                    }.count), total: Double(week.trainingDays.count))
                    ForEach(week.trainingDays) { day in
                        if let date = progress.completion(day) {
                            HStack {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                                Text(day.label)
                                Spacer()
                                Text(date, format: .dateTime.month().day()).foregroundStyle(.secondary)
                            }
                            .font(.subheadline)
                        }
                    }
                }
            }
            if let active {
                Label(active.isPaused ? "Paused" : "In progress", systemImage: "circle.fill")
                    .foregroundStyle(.green)
                WorkoutName(session: active).font(.headline)
                WorkoutClock(session: active)
                let count = active.sessionExercises.filter(\.isComplete).count
                let total = active.sessionExercises.count
                if total > 0 {
                    ProgressView(value: Double(count), total: Double(total))
                    Text("\(count) of \(total) exercises").foregroundStyle(.secondary)
                }
                NavigationLink(value: TodayView.ExistingWorkout(prompt: false, session: active)) {
                    Label("Resume Workout", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                if let day = progress?.next {
                    Text("Up next: \(day.label)").foregroundStyle(.secondary)
                }
            } else if let plan, plan.startDate > Date(), !Calendar.current.isDateInToday(plan.startDate) {
                Text("Starts \(plan.startDate.formatted(date: .long, time: .omitted))")
            } else if let day = progress?.next {
                Label("Up Next", systemImage: "dumbbell.fill")
                Text(day.label).font(.headline)
                let seconds = day.exercises.reduce(0) { $0 + max(1, $1.sets) * 45 + max(0, $1.sets - 1) * $1.restSeconds }
                Text("\(day.exercises.count) exercises · About \(max(1, (seconds + 30) / 60)) min")
                    .foregroundStyle(.secondary)
                Button {
                    start(day)
                } label: {
                    Label("Start Workout", systemImage: "play.fill").frame(maxWidth: .infinity)
                }
            } else if let progress {
                if progress.total > 0 {
                    Label("Plan complete", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                } else {
                    Text("No workouts scheduled")
                }
            } else if let session = sessions.first(where: { $0.isFinished && Calendar.current.isDateInToday($0.date) }) {
                Label("Workout complete", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                WorkoutName(session: session).font(.headline)
                let sets = session.sessionExercises.reduce(0) { $0 + $1.sets.filter(\.isLogged).count }
                let duration = WorkoutSession.formattedDuration(session.duration)
                Text(sets == 1 ? LocalizedStringKey("\(duration) · 1 set") : "\(duration) · \(sets) sets")
                    .foregroundStyle(.secondary)
                NavigationLink(value: session) {
                    Text("View Summary").frame(maxWidth: .infinity)
                }
            } else {
                Label("Today’s workout", systemImage: "dumbbell.fill")
                Text("Ready to train?").font(.headline)
                Text("Choose a routine or start an empty workout.").foregroundStyle(.secondary)
                Button(action: quickStart) {
                    Label("Start Workout", systemImage: "play.fill").frame(maxWidth: .infinity)
                }
                NavigationLink("Browse Plans") { WorkoutPlansView() }
                    .buttonStyle(.borderless)
                    .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .padding(20)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }
}

private struct WorkoutName: View {
    let session: WorkoutSession
    @Query private var days: [PlanDay]

    var body: some View {
        Text(session.displayName(planDays: days)).lineLimit(2)
    }
}

struct HomeWeek: View {
    private var attendance = TrainingAttendance()
    let dates: [Date]
    let sessions: [WorkoutSession]

    var body: some View {
        let calendar = Calendar.current
        let trained = attendance.days(including: sessions)
        HStack(spacing: 4) {
            ForEach(dates, id: \.self) { date in
                let today = calendar.isDateInToday(date)
                VStack(spacing: 4) {
                    Text(date, format: .dateTime.weekday(.narrow)).font(.caption)
                    Text(date, format: .dateTime.day()).font(.headline)
                    Circle().fill(trained.contains(date) ? (today ? Color.white : .green) : .clear)
                        .frame(width: 5, height: 5)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .foregroundStyle(today ? Color.white : .primary)
                .background(today ? Color.indigo : .clear, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityElement(children: .combine)
                .accessibilityValue(trained.contains(date) ? "Workout completed" : "")
            }
        }
    }
}

struct WeeklySummary: View {
    let dates: [Date]
    let sessions: [WorkoutSession]
    let goal: Int
    @Environment(\.dynamicTypeSize) private var typeSize

    private var attendance = TrainingAttendance()

    var body: some View {
        let week = sessions.filter { $0.isFinished && dates.contains(Calendar.current.startOfDay(for: $0.date)) }
        let trained = attendance.days(including: sessions)
        let days = trained.intersection(dates)
        let streak = TrainingAttendance.streak(trained)
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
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

    private func metric(_ value: Text, _ label: LocalizedStringKey) -> some View {
        VStack {
            value.font(.headline)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct RecentActivity: View {
    let sessions: [WorkoutSession]

    var body: some View {
        if !sessions.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
            Text("Recent Activity").font(.headline)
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
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
