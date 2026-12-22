import SwiftUI

private enum WatchStyle {
    static let lime = Color(red: 197/255, green: 248/255, blue: 42/255)
    static let surface = Color(red: 23/255, green: 27/255, blue: 34/255)
    static let blue = Color(red: 56/255, green: 189/255, blue: 248/255)
    static let number = Font.system(.title2, design: .rounded, weight: .bold).monospacedDigit()
}

struct ContentView: View {
    @Environment(WatchHealthWorkout.self) private var live
    @Bindable var receiver: TrainingReceiver
    @State private var choosing = false
    @State private var finish = false
    @State private var discard = false
    @State private var lastDeadline: Date?
    @Environment(\.scenePhase) private var phase

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1)) { clock in
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        if let notice = receiver.notice { Text(notice).foregroundStyle(WatchStyle.lime) }
                        if let pending = receiver.pending {
                            Text(receiver.conflict ? "Phone workout changed. Check the saved set before discarding." : "Set saved on Watch. Waiting for iPhone.")
                            switch pending.action {
                            case let .log(_, step, weight, reps, unit): Text("Set \(step.number) · \(weight.formatted()) \(unit) × \(reps)")
                            case let .measured(_, step, seconds, _, meters): Text("Set \(step.number) · \(seconds) s · \(meters) m")
                            case let .timed(_, step, seconds, level): Text("Set \(step.number) · \(seconds) s · Level \(level)")
                            default: EmptyView()
                            }
                            Button("Retry set") { receiver.retryPending() }.disabled(!receiver.reachable || receiver.sending)
                            Button("Discard pending set", role: .destructive) { discard = true }.disabled(receiver.sending)
                        }
                        if live.session != nil {
                            WatchHealthPanel(miles: receiver.snapshot?.companion?.miles == true)
                        } else if let snapshot = receiver.snapshot?.current(at: clock.date) {
                            if !receiver.reachable {
                                Label("Offline · Saved data", systemImage: "iphone.slash")
                                    .font(.caption).foregroundStyle(.orange)
                            }
                            workout(snapshot, now: clock.date)
                                .disabled(receiver.pending != nil)
                                .onChange(of: snapshot.active?.restEnd, initial: true) { _, value in
                                    if let value, value > clock.date { lastDeadline = value }
                                    else if value == nil { lastDeadline = nil }
                                }
                                .onChange(of: clock.date) { _, date in
                                    if let end = lastDeadline, end <= date {
                                        lastDeadline = nil
                                        if phase == .active && date.timeIntervalSince(end) < 2 && snapshot.companion?.haptics != false {
                                            WKInterfaceDevice.current().play(.notification)
                                        }
                                    }
                                }
                            weekly(snapshot)
                        } else {
                            Label("Connect iPhone", systemImage: "iphone")
                                .foregroundStyle(WatchStyle.lime)
                            Text("Open FitSync on your iPhone to sync your workouts.")
                        }
                        if live.session == nil && receiver.snapshot?.companion?.sessionID == nil && receiver.pending == nil {
                            WatchHealthPanel(miles: receiver.snapshot?.companion?.miles == true)
                        }
                        sync
                    }
                    .padding(.horizontal, 4)
                }
            }
            .navigationTitle("FitSync")
            .sheet(isPresented: $choosing) {
                NavigationStack {
                    List(receiver.snapshot?.companion?.choices ?? []) { choice in
                        Button {
                            choosing = false
                            receiver.send(.start(template: choice.id, workout: UUID()))
                        } label: {
                            Label(choice.title, systemImage: "play.fill")
                                .fixedSize(horizontal: false, vertical: true).frame(minHeight: 44)
                        }
                        .disabled(!receiver.reachable || receiver.sending)
                    }
                    .navigationTitle("Templates")
                }
            }
            .confirmationDialog("Discard the unsent set?", isPresented: $discard) {
                Button("Discard", role: .destructive) { receiver.discardPending() }
            }
            .confirmationDialog("Finish and save only logged sets?", isPresented: $finish, titleVisibility: .visible) {
                Button("Finish workout") {
                    if let active = receiver.snapshot?.active, let start = receiver.snapshot?.companion?.startedAt {
                        receiver.send(.finish(session: active.id, running: start, count: active.sets))
                    }
                }
            }
            .alert("Check workout", isPresented: $receiver.actionFailed) {
                Button("Sync now") { receiver.refresh() }
                Button("Close", role: .cancel) {}
            } message: {
                Text("Couldn’t confirm this change. Sync with your iPhone before trying again.")
            }
            .onChange(of: phase) { _, value in
                if value == .active && receiver.reachable { receiver.refresh() }
            }
        }
    }

    @ViewBuilder
    private func workout(_ snapshot: TrainingSnapshot, now: Date) -> some View {
        let detail = snapshot.companion
        if let active = snapshot.active {
            if let end = active.restEnd, end > now {
                Label("Rest", systemImage: "timer").foregroundStyle(WatchStyle.blue)
                Text(timerInterval: now...end, countsDown: true)
                    .font(WatchStyle.number).accessibilityLabel("Rest remaining")
                    .accessibilityValue(Text(Duration.seconds(Int(end.timeIntervalSince(now).rounded(.up))), format: .units(width: .wide)))
                if let start = active.restStart, start < end {
                    ProgressView(timerInterval: start...end, countsDown: true)
                        .labelsHidden().tint(WatchStyle.blue).accessibilityHidden(true)
                }
                if detail?.sessionID == active.id {
                    HStack {
                        ForEach([-15, 15], id: \.self) { delta in
                            Button(delta > 0 ? "+15 s" : "−15 s") {
                                receiver.send(.adjust(session: active.id, deadline: end, seconds: delta))
                            }
                        }
                    }.disabled(!receiver.reachable || receiver.sending)
                    Button("Skip rest") { receiver.send(.skipRest(session: active.id, deadline: end)) }
                        .frame(minHeight: 44).disabled(!receiver.reachable || receiver.sending)
                }
            } else if let frozen = detail?.frozenRest, frozen > 0 {
                Text("Rest paused · \(frozen) s").foregroundStyle(WatchStyle.blue)
            }
            Label("Workout", systemImage: "figure.strengthtraining.traditional")
                .font(.headline).foregroundStyle(WatchStyle.lime)
            Text(active.start, style: .timer).font(WatchStyle.number)
                .accessibilityLabel("Workout duration")
                .accessibilityValue(Text(Duration.seconds(Int(max(0, now.timeIntervalSince(active.start)))), format: .units(width: .wide)))
            if let detail, detail.sessionID == active.id, !detail.paused {
                if let name = detail.exerciseName {
                    Text(name).font(.headline).fixedSize(horizontal: false, vertical: true)
                }
                if let step = detail.step {
                    Text("Set \(step.number) of \(detail.totalSets ?? step.number) · \(step.kind)").font(.caption).foregroundStyle(.secondary)
                    if let seconds = step.seconds {
                        if seconds > 0 { Text(Duration.seconds(seconds), format: .time(pattern: .minuteSecond)) }
                        TimedControls(step: step, receiver: receiver, session: active.id).id(step)
                    } else {
                        StrengthControls(step: step, increment: detail.increment, unit: detail.unit,
                                         enabled: !receiver.sending) { weight, reps in
                            receiver.send(.log(session: active.id, original: step, weight: weight, reps: reps, unit: detail.unit))
                        }.id(step).id(detail.unit)
                    }
                } else if detail.hasNext, let exercise = detail.exerciseID {
                    Button("Next exercise") { receiver.send(.next(session: active.id, exercise: exercise)) }
                        .frame(minHeight: 44).disabled(!receiver.reachable || receiver.sending)
                } else {
                    Text("Review completed sets below.").font(.footnote)
                }
            }
            if let detail, detail.sessionID == active.id {
                WatchActions(detail: detail, active: active, receiver: receiver, finish: $finish)
                    .disabled(!receiver.reachable || receiver.sending)
            }
            VStack {
                LabeledContent("Exercises", value: "\(detail?.completedExercises ?? 0)/\(active.exercises)")
                LabeledContent("Reps", value: (detail?.repetitions ?? 0).formatted())
                LabeledContent("Sets", value: active.sets.formatted())
                volume(active.volume, unit: active.unit)
            }.watchCard()
        } else if let detail, detail.sessionID != nil {
            Label(detail.paused ? "Workout paused" : "Workout on iPhone", systemImage: "iphone")
            if let name = detail.exerciseName { Text(name).font(.headline) }
            if detail.paused, let id = detail.sessionID, let elapsed = detail.elapsed {
                Button("Resume") { receiver.send(.resume(session: id, elapsed: elapsed)) }
                    .disabled(!receiver.reachable || receiver.sending)
            } else { Text("Open FitSync on iPhone to continue.").font(.footnote) }
        } else if let detail {
            if !detail.choices.isEmpty {
                Button { choosing = true } label: {
                    Label("Start workout", systemImage: "play.fill").frame(minHeight: 44)
                }.tint(WatchStyle.lime).foregroundStyle(.black).buttonStyle(.borderedProminent).disabled(live.session != nil || live.busy)
                    .disabled(!receiver.reachable || receiver.sending)
            } else {
                Text("Create a template or start a workout on iPhone.").font(.footnote)
            }
            if let recap = detail.recap {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Last workout", systemImage: "checkmark.circle.fill").foregroundStyle(WatchStyle.lime)
                    Text(recap.date, style: .date).font(.caption)
                    Text(Duration.seconds(Int(recap.duration)), format: .time(pattern: .hourMinuteSecond))
                        .font(WatchStyle.number)
                    LabeledContent("Sets", value: recap.sets.formatted())
                    LabeledContent("Reps", value: recap.reps.formatted())
                    volume(recap.volume, unit: detail.unit)
                }.watchCard()
            }
        }
    }

    private func volume(_ value: Double, unit: String) -> some View {
        LabeledContent("Volume", value: "\(value.formatted(.number.precision(.fractionLength(0...1)))) \(unit)")
    }

    private func weekly(_ snapshot: TrainingSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("This week", systemImage: "calendar").foregroundStyle(WatchStyle.blue)
            ProgressView(value: Double(min(snapshot.days, snapshot.goal)), total: Double(max(1, snapshot.goal)))
                .tint(WatchStyle.lime).accessibilityLabel("Weekly progress")
            Text("\(snapshot.days) of \(snapshot.goal) training days").font(.footnote)
            LabeledContent("Workouts", value: snapshot.workouts.formatted())
            LabeledContent("Minutes", value: snapshot.minutes.formatted())
        }.watchCard()
    }

    private var sync: some View {
        VStack(alignment: .leading) {
            if let sent = receiver.snapshot?.sentAt ?? receiver.receivedAt {
                Text("Updated \(sent, style: .relative) ago").font(.caption2).foregroundStyle(.secondary)
            }
            if receiver.syncFailed { Text("Open FitSync on your nearby iPhone and try again.").font(.caption) }
            Button { receiver.refresh() } label: {
                Label(receiver.syncing || receiver.sending ? "Syncing…" : "Sync now", systemImage: "arrow.clockwise")
                    .frame(minHeight: 44)
            }.disabled(receiver.syncing || receiver.sending)
        }
    }
}

private extension View {
    func watchCard() -> some View {
        font(.footnote).padding(9).frame(maxWidth: .infinity, alignment: .leading)
            .background(WatchStyle.surface, in: RoundedRectangle(cornerRadius: 15))
    }
}

private struct StrengthControls: View {
    let step: WatchWorkout.Step
    let increment: Double
    let unit: String
    let enabled: Bool
    let log: (Double, Int) -> Void
    @State private var weight: Double?
    @State private var reps: Int?
    @State private var field: Field?
    private enum Field: String, Identifiable {
        case weight, reps
        var id: String { rawValue }
    }

    var body: some View {
        let load = weight ?? step.weight
        let count = reps ?? step.reps
        VStack(spacing: 6) {
            Button { field = .weight } label: {
                LabeledContent("Weight", value: "\(load.formatted(.number.precision(.fractionLength(0...2)))) \(unit)")
                    .frame(minHeight: 44)
            }
            Button { field = .reps } label: {
                LabeledContent("Reps", value: count.formatted()).frame(minHeight: 44)
            }
            Button { log(load, count) } label: {
                Label("Log set", systemImage: "checkmark").frame(minHeight: 44)
            }.buttonStyle(.borderedProminent).tint(WatchStyle.lime).foregroundStyle(.black)
                .disabled(count <= 0)
        }
        .disabled(!enabled)
        .sheet(item: $field) { selected in
            CrownEditor(title: selected == .weight ? unit : String(localized: "Reps"),
                        initial: selected == .weight ? load : Double(count),
                        step: selected == .weight ? increment : 1,
                        minimum: selected == .weight ? 0 : 1) { value in
                if selected == .weight { weight = value } else { reps = Int(value) }
            }
        }
    }
}

private struct CrownEditor: View {
    let title: String
    let initial: Double
    let step: Double
    let minimum: Double
    let apply: (Double) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var ticks = 0.0

    var body: some View {
        let stride = step > 0 && step.isFinite ? step : 1
        let base = max(minimum, initial)
        let lower = -ceil((base - minimum) / stride)
        let value = max(minimum, min(Double(Int32.max), base + ticks.rounded() * stride))
        VStack(spacing: 6) {
            Text("\(value, format: .number.precision(.fractionLength(0...2))) \(title)")
                .font(WatchStyle.number).minimumScaleFactor(0.65)
                .focusable()
                .digitalCrownRotation($ticks, from: lower, through: 10000, by: 1, sensitivity: .low, isContinuous: false)
            HStack {
                Button { ticks = max(lower, ticks.rounded() - 1) } label: {
                    Label("Decrease", systemImage: "minus").frame(minWidth: 44, minHeight: 44)
                }.disabled(value <= minimum)
                Button { ticks = min(10000, ticks.rounded() + 1) } label: {
                    Label("Increase", systemImage: "plus").frame(minWidth: 44, minHeight: 44)
                }.disabled(ticks >= 10000)
            }.labelStyle(.iconOnly)
            Button {
                apply(value)
                dismiss()
            } label: {
                Text("Done").frame(minHeight: 44)
            }.tint(WatchStyle.lime)
        }
    }
}

#if DEBUG
private struct WatchSample: View {
    var resting = false
    var complete = false
    var online = true
    var body: some View {
        let now = Date.now
        let id = UUID()
        let status = WorkoutStatus(id: id, start: now.addingTimeInterval(-650), exercises: 3, sets: 2,
                                   volume: 210, unit: "kg", restEnd: resting ? now.addingTimeInterval(45) : nil,
                                   restStart: resting ? now.addingTimeInterval(-15) : nil)
        let detail = complete ? WatchWorkout(choices: [.init(id: UUID(), title: "Push")],
            recap: .init(date: now, duration: 650, sets: 2, reps: 14, volume: 210)) :
            WatchWorkout(sessionID: id, exerciseID: UUID(), exerciseName: "Dumbbell press",
                         step: .init(id: UUID(), number: 3, kind: "Working", weight: 15, reps: 7, seconds: nil))
        let data = TrainingSnapshot(weekStart: now.addingTimeInterval(-3600), weekEnd: now.addingTimeInterval(3600),
                                    days: 1, goal: 3, minutes: 10, workouts: 1, active: complete ? nil : status,
                                    sentAt: now, companion: detail)
        ContentView(receiver: .preview(data, online: online)).environment(WatchHealthWorkout())
    }
}
#Preview("Watch · Active") { WatchSample() }
#Preview("Watch · Rest") { WatchSample(resting: true) }
#Preview("Watch · Recap") { WatchSample(complete: true) }
#Preview("Watch · Offline") { WatchSample(online: false).dynamicTypeSize(.accessibility1) }
#Preview("Watch · Crown") { CrownEditor(title: "kg", initial: 22.5, step: 2.5, minimum: 0) { _ in } }
#endif

private struct WatchActions: View {
    let detail: WatchWorkout
    let active: WorkoutStatus
    let receiver: TrainingReceiver
    @Binding var finish: Bool

    var body: some View {
        if let previous = detail.previous {
            Text("Last set · \(reference(previous))").font(.caption)
            Button("Undo & edit last set") {
                receiver.send(.undo(session: active.id, original: previous, unit: detail.unit))
            }
        }
        if let prior = detail.history { Text("Last workout · \(reference(prior))").font(.caption) }
        if let item = detail.exerciseID {
            HStack {
                Button("Previous", systemImage: "backward.end") { receiver.send(.move(session: active.id, exercise: item, direction: -1)) }
                Button("Next", systemImage: "forward.end") { receiver.send(.move(session: active.id, exercise: item, direction: 1)) }
            }.labelStyle(.iconOnly)
            if detail.step != nil { Button("Skip exercise") { receiver.send(.move(session: active.id, exercise: item, direction: 0)) } }
        }
        if let start = detail.startedAt {
            Button("Pause") { receiver.send(.pause(session: active.id, running: start)) }
            Button("Finish workout") { finish = true }.disabled(active.sets == 0)
        }
    }

    private func reference(_ step: WatchWorkout.Step) -> String {
        if let seconds = step.seconds { return Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond)) }
        return "\(step.weight.formatted(.number.precision(.fractionLength(0...2)))) \(detail.unit) × \(step.reps)"
    }
}

private struct TimedControls: View {
    let step: WatchWorkout.Step
    let receiver: TrainingReceiver
    let session: UUID
    @State private var meters: Int?
    @State private var seconds: Int?
    @State private var level: Int?

    var body: some View {
        let amount = seconds ?? step.seconds ?? 0
        let effort = level ?? step.level ?? 5
        Stepper("\(amount) s", value: Binding(get: { amount }, set: { seconds = $0 }), in: 0...86400, step: 15)
        Stepper("Level \(effort)", value: Binding(get: { effort }, set: { level = $0 }), in: 1...10)
        let distance = meters ?? step.distanceMeters ?? 0
        Stepper("\(distance) m", value: Binding(get: { distance }, set: { meters = $0 }), in: 0...1000000, step: 10)
        Button("Log set") {
            if distance > 0 {
                receiver.send(.measured(session: session, original: step, seconds: amount, level: effort, meters: distance))
            } else {
                receiver.send(.timed(session: session, original: step, seconds: amount, level: effort))
            }
        }
            .buttonStyle(.borderedProminent).disabled(amount <= 0 || receiver.sending)
    }
}
