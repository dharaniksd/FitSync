import SwiftUI
import OSLog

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
    @State private var cancelEmpty = false
    @State private var discard = false
    @Environment(\.isLuminanceReduced) private var dimmed
    @Environment(\.scenePhase) private var phase

    private var refreshInterval: TimeInterval {
        if dimmed { return 60 }
        if live.standalone || (receiver.snapshot?.active?.restEnd ?? .distantPast) > Date.now { return 1 }
        return 60
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: refreshInterval)) { clock in
                if dimmed, let detail = receiver.snapshot?.companion, detail.sessionID != nil {
                    VStack(alignment: .leading) {
                        Text(detail.exerciseName ?? "").font(.footnote.bold()).fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("watch.exerciseName")
                        if detail.paused { Text("Paused") }
                        else if let end = receiver.snapshot?.active?.restEnd, end > clock.date {
                            Text("Rest")
                            Text(timerInterval: clock.date...end, countsDown: true).monospacedDigit()
                        } else if let step = detail.step {
                            Text("Set \(step.number) of \(detail.totalSets ?? step.number)")
                            if let seconds = (receiver.edit ?? step).seconds {
                                Text(WorkoutMeasurement.clock(seconds)).monospacedDigit()
                            } else {
                                let draft = receiver.edit ?? step
                                if draft.hasLoad { Text("\(WorkoutMeasurement.weight(draft.weight)) \(detail.unit)") }
                                if draft.supports("reps") { Text("\(draft.reps) reps") }
                            }
                        }
                    }.privacySensitive()
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: receiver.snapshot?.companion?.sessionID == nil ? 10 : 4) {
                            if let notice = receiver.notice, receiver.snapshot?.companion?.sessionID == nil { Text(notice).foregroundStyle(WatchStyle.lime) }
                            if receiver.pending != nil && (receiver.conflict || receiver.awaitingPhone) {
                                Text(receiver.conflict ? "Phone workout changed. Check the saved action before discarding." : "Saved on Watch. Waiting for iPhone.")
                                ForEach(receiver.queued, id: \.id) { pending in
                                    switch pending.action {
                                    case .finish: Text("Workout completion pending")
                                    case let .log(_, step, weight, reps, unit):
                                        if step.carry {
                                            Text("Set \(step.number) · \(WorkoutMeasurement.weight(weight)) \(unit) · \(pending.carryMeters ?? 0) m")
                                        } else if step.hasLoad {
                                            Text("Set \(step.number) · \(WorkoutMeasurement.weight(weight)) \(unit) × \(reps)")
                                        } else {
                                            Text("Set \(step.number) · \(reps) reps")
                                        }
                                    case let .measured(_, step, seconds, _, meters): Text("Set \(step.number) · \(WorkoutMeasurement.clock(seconds)) · \(meters) m")
                                    case let .timed(_, step, seconds, level):
                                        if step.supports("level") { Text("Set \(step.number) · \(WorkoutMeasurement.clock(seconds)) · Level \(level)") }
                                        else { Text("Set \(step.number) · \(WorkoutMeasurement.clock(seconds))") }
                                    default: EmptyView()
                                    }
                                }
                                Button("Retry sync") { receiver.retryPending() }.disabled(!receiver.reachable || receiver.sending)
                                Button("Discard all pending changes", role: .destructive) { discard = true }.disabled(receiver.sending)
                            }
                            if live.standalone {
                                WatchHealthPanel(miles: receiver.snapshot?.companion?.miles == true)
                            } else if let snapshot = receiver.snapshot {
                                workout(snapshot, now: clock.date)
                                    .disabled(receiver.conflict || receiver.awaitingPhone)
                                if receiver.pending != nil {
                                    Text("\(receiver.count) changes saved on Watch").font(.caption)
                                }
                                if !receiver.reachable {
                                    Label("Offline", systemImage: "iphone.slash").font(.caption).foregroundStyle(.orange)
                                }
                                if snapshot.companion?.sessionID != nil {
                                    if live.busy { ProgressView("Starting live tracking") }
                                    if !live.message.isEmpty { Text(live.message).font(.caption) }
                                    if live.session == nil && !live.busy {
                                        Button("Retry live tracking") { live.retryTracking() }
                                    }
                                } else { weekly(snapshot.current(at: clock.date)) }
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
                    .safeAreaPadding(.top, 2)
                    .id(receiver.snapshot?.companion?.step?.id)
                }
            }
            .task(id: receiver.snapshot?.active?.restEnd) {
                guard let end = receiver.snapshot?.active?.restEnd, end > Date.now else { return }
                do { try await Task.sleep(for: .seconds(max(0, end.timeIntervalSinceNow))) } catch { return }
                guard !Task.isCancelled, receiver.snapshot?.active?.restEnd == end,
                      end.timeIntervalSinceNow > -3, receiver.snapshot?.companion?.haptics != false else { return }
                guard receiver.claimRestAlert(end) else { return }
                WKInterfaceDevice.current().play(.notification)
            }
            .navigationTitle(receiver.snapshot?.companion?.sessionID == nil ? "FitSync" : "")
            .toolbar(receiver.snapshot?.companion?.sessionID == nil ? .visible : .hidden, for: .navigationBar)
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
                        .disabled((!receiver.reachable && choice.plan == nil) || receiver.sending)
                    }
                    .navigationTitle("Templates")
                }
            }
            .confirmationDialog("Discard all unsent changes?", isPresented: $discard) {
                Button("Discard", role: .destructive) { receiver.discardPending() }
            }
            .confirmationDialog("End this empty workout?", isPresented: $cancelEmpty, titleVisibility: .visible) {
                Button("End without saving", role: .destructive) {
                    if let active = receiver.snapshot?.active, active.sets == 0 {
                        receiver.send(.cancelEmpty(session: active.id))
                    }
                }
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
                Text("Couldn’t save or confirm this change. Check Watch storage and sync with your iPhone.")
            }
            .onChange(of: phase) { _, value in
                guard value == .active else { return }
                receiver.resumeSync()
            }
        }
    }

    @ViewBuilder
    private func workout(_ snapshot: TrainingSnapshot, now: Date) -> some View {
        let detail = snapshot.companion
        if detail?.paused == true, let id = detail?.sessionID, let elapsed = detail?.elapsed {
            Text("Workout paused").font(.headline)
            Text(detail?.exerciseName ?? "")
            Text(Duration.seconds(elapsed), format: .time(pattern: .hourMinuteSecond))
            if let rest = detail?.frozenRest, rest > 0 { Text("Rest paused · \(WorkoutMeasurement.clock(rest))") }
            Button("Resume") { receiver.send(.resume(session: id, elapsed: elapsed)) }
        } else if let active = snapshot.active {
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
                    }
                    Button("Pause rest") {
                        receiver.send(.rest(session: active.id, previous: end, frozen: 0,
                                            seconds: max(0, Int(ceil(end.timeIntervalSinceNow))), pause: true))
                    }
                    Button("Skip rest") { receiver.send(.skipRest(session: active.id, deadline: end)) }
                        .frame(minHeight: 44)
                }
            } else if let frozen = detail?.frozenRest, frozen > 0 {
                Text("Rest paused · \(WorkoutMeasurement.clock(frozen))").foregroundStyle(WatchStyle.blue)
                Button("Resume rest") { receiver.send(.rest(session: active.id, previous: nil, frozen: frozen, seconds: frozen, pause: false)) }
                Button("Cancel rest") { receiver.send(.rest(session: active.id, previous: nil, frozen: frozen, seconds: 0, pause: false)) }
            }
            if let detail, detail.sessionID == active.id, !detail.paused {
                if let name = detail.exerciseName {
                    Text(name).font(.headline).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true)
                }
                if let step = detail.step {
                    if let position = detail.position {
                        Text("Exercise \(position)/\(active.exercises) · Set \(step.number)/\(detail.totalSets ?? step.number)")
                            .font(.caption2).foregroundStyle(.secondary)
                    } else {
                        Text("Set \(step.number) of \(detail.totalSets ?? step.number)").font(.caption)
                    }
                    if step.kind != "Working" { Text(step.kind).font(.caption) }
                    SetControls(step: step, detail: detail, receiver: receiver, session: active.id)
                        .id(step.id).id(step.revision).id(detail.unit).id(active.id)
                } else if detail.hasNext, let exercise = detail.exerciseID {
                    Button("Next exercise") { receiver.send(.next(session: active.id, exercise: exercise)) }
                        .frame(minHeight: 44)
                } else {
                    Text("Review completed sets below.").font(.footnote)
                }
            }
            ViewThatFits(in: .horizontal) {
                HStack { liveMetrics(active) }.fixedSize()
                VStack(alignment: .leading) { liveMetrics(active) }
            }.font(.caption).monospacedDigit()

            if let distance = live.meters, distance > 0 {
                let meters = Int(distance.rounded())
                Text("Live · \(WorkoutMeasurement.Distance.preferred(meters, miles: detail?.miles == true).display(meters))")
                    .font(.caption).privacySensitive()
            }
            if let detail, detail.sessionID == active.id {
                WatchActions(detail: detail, active: active, receiver: receiver, finish: $finish, cancelEmpty: $cancelEmpty)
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
                    .disabled(receiver.sending)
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

    @ViewBuilder
    private func liveMetrics(_ active: WorkoutStatus) -> some View {
        Text(active.start, style: .timer)
        if let pulse = live.pulse { Text("\(Int(pulse)) bpm").foregroundStyle(.pink).privacySensitive() }
        if let energy = live.kcal { Text("\(Int(energy)) kcal").privacySensitive() }
    }

    private var sync: some View {
        VStack(alignment: .leading) {
            if let sent = receiver.snapshot?.sentAt ?? receiver.receivedAt {
                Text("Updated \(sent, style: .relative) ago").font(.caption2).foregroundStyle(.secondary)
            }
            if receiver.reachable && receiver.pending == nil && !receiver.syncFailed { Label("Connected to iPhone", systemImage: "iphone").font(.caption) }
            if receiver.syncFailed { Text("Open FitSync on your nearby iPhone and try again.").font(.caption) }
            if !receiver.review.isEmpty {
                NavigationLink("Review unsynced changes (\(receiver.review.count))") {
                    List {
                        ForEach(receiver.review, id: \.id) { change in
                            VStack(alignment: .leading) {
                                if let name = change.exerciseName { Text(name).bold() }
                                Text(change.created, format: .dateTime.month().day().hour().minute())
                                if let step = change.loggedSet?.step {
                                    Text("Set \(step.number)")
                                    switch change.action {
                                    case let .log(_, _, weight, reps, unit):
                                        if step.hasLoad { Text("\(WorkoutMeasurement.weight(weight)) \(unit)") }
                                        if step.supports("reps") { Text("\(reps) reps") }
                                        if let meters = change.carryMeters { Text("\(meters) m") }
                                    case let .timed(_, _, seconds, level), let .measured(_, _, seconds, level, _):
                                        Text(WorkoutMeasurement.clock(seconds))
                                        if step.supports("level") { Text("Level \(level)") }
                                        if case let .measured(_, _, _, _, meters) = change.action { Text("\(meters) m") }
                                        if step.hasLoad, let load = change.holdWeight {
                                            Text("\(WorkoutMeasurement.weight(load)) \(change.holdUnit ?? "")")
                                        }
                                    default: EmptyView()
                                    }
                                } else {
                                    Text("Workout control superseded by iPhone")
                                }
                            }
                        }
                    }
                }
            }
            Button { receiver.resumeSync() } label: {
                Label(receiver.syncing || receiver.sending ? "Syncing…" : "Refresh workout", systemImage: "arrow.clockwise")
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

private enum MeasurementField: String, Identifiable {
    case duration, distance, weight, reps, level
    var id: String { rawValue }
}

private struct SetControls: View {
    let step: WatchWorkout.Step
    let detail: WatchWorkout
    let receiver: TrainingReceiver
    let session: UUID
    @State private var field: MeasurementField?
    @Environment(\.dynamicTypeSize) private var typeSize

    private var draft: WatchWorkout.Step { receiver.edit ?? step }
    private var miles: Bool { detail.miles == true }
    private var seconds: Int { draft.seconds ?? draft.interval ?? 0 }
    private var meters: Int { draft.distanceMeters ?? 0 }

    private func title(_ field: MeasurementField) -> String {
        switch field {
        case .duration:
            if step.supports("hold") { return String(localized: "Hold") }
            return step.seconds == nil ? String(localized: "Optional time") : String(localized: "Duration")
        case .distance: return String(localized: "Distance")
        case .weight:
            if step.supports("perHand") { return String(localized: "Per hand") }
            if step.supports("added") { return String(localized: "Added") }
            if step.supports("assistance") { return String(localized: "Assistance") }
            return String(localized: "Weight")
        case .reps: return step.supports("side") ? String(localized: "Reps / side") : String(localized: "Reps")
        case .level: return String(localized: "Level")
        }
    }

    private func row(_ item: MeasurementField, _ value: String) -> some View {
        Button { field = item } label: {
            ViewThatFits(in: .horizontal) {
                HStack {
                    Text(title(item)).fixedSize()
                    Spacer(minLength: 3)
                    Text(value).bold().fixedSize()
                }
                VStack(alignment: .leading) {
                    Text(title(item))
                    Text(value).bold().lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            .font(.footnote).monospacedDigit()
            .padding(.horizontal, 7)
            .frame(maxWidth: .infinity, minHeight: typeSize.isAccessibilitySize ? 44 : 36, alignment: .leading)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title(item))
        .accessibilityValue(value)
    }

    private var missing: String? {
        if step.seconds != nil && seconds <= 0 { return String(localized: "Enter duration") }
        if step.carry && meters <= 0 { return String(localized: "Enter distance") }
        if step.supports("reps") && draft.reps <= 0 { return String(localized: "Enter reps") }
        if step.requiredLoad == true && draft.weight <= 0 { return String(localized: "Enter a load") }
        return nil
    }

    var body: some View {
        VStack(spacing: 3) {
            if step.seconds != nil { row(.duration, WorkoutMeasurement.clock(seconds)) }
            if step.hasLoad { row(.weight, WorkoutMeasurement.weight(draft.weight) + " " + detail.unit) }
            if step.supports("reps") { row(.reps, draft.reps.formatted()) }
            if step.supports("distance") {
                row(.distance, meters > 0 ? WorkoutMeasurement.Distance.preferred(meters, miles: miles).display(meters) : "—")
            }
            if step.supports("level") { row(.level, (draft.level ?? 5).formatted()) }
            if step.seconds == nil && step.supports("duration") { row(.duration, WorkoutMeasurement.clock(seconds)) }
            if step.supports("side") {
                WatchSidePicker(step: draft, side: Binding(get: { draft.side }, set: { selection in
                    receiver.edit(step) { $0.fill = (($0.fill ?? 0) & ~96) | ((selection ?? 0) << 5) }
                }))
            }
            if let missing { Text(missing).font(.caption) }
            Button(action: log) {
                Label("Log set", systemImage: "checkmark").frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain).background(WatchStyle.lime, in: Capsule()).foregroundStyle(.black)
            .accessibilityIdentifier("watch.logSet")
            .disabled(missing != nil)
            if !step.carry, step.supports("distance"),
               let result = WorkoutMeasurement.averages(meters: meters, seconds: seconds, miles: miles) {
                Text("Avg \(result.speed, format: .number.precision(.fractionLength(1))) \(miles ? "mph" : "km/h")")
                Text("Pace \(WorkoutMeasurement.clock(result.pace)) / \(miles ? "mi" : "km")")
            }
        }
        .font(.caption)
        .sheet(item: $field) { selected in
            let config = configuration(selected)
            CrownEditor(title: title(selected), initial: config.value, step: config.stride,
                        minimum: selected == .level ? 1 : 0, maximum: config.maximum, field: selected, miles: miles, unit: detail.unit) { value in
                guard receiver.snapshot?.companion?.sessionID == session,
                      receiver.snapshot?.companion?.unit == detail.unit else { return }
                receiver.edit(step) { edit in
                    switch selected {
                    case .duration:
                        if step.seconds != nil { edit.seconds = Int(value) } else { edit.interval = Int(value) }
                    case .distance: edit.distanceMeters = Int(value)
                    case .weight: edit.weight = value
                    case .reps: edit.reps = Int(value)
                    case .level: edit.level = max(1, Int(value))
                    }
                }
            }
        }
    }

    private func configuration(_ field: MeasurementField) -> (value: Double, stride: Double, maximum: Double) {
        switch field {
        case .duration: (Double(seconds), step.supports("hold") || step.seconds == nil ? 5 : 15, 86400)
        case .distance: (Double(meters), step.carry ? 5 : 100, 1000000)
        case .weight: (draft.weight, detail.increment, Double(Int32.max))
        case .reps: (Double(draft.reps), 1, Double(Int32.max))
        case .level: (Double(draft.level ?? 5), 1, 10)
        }
    }

    private func log() {
        guard receiver.snapshot?.companion?.step == step, missing == nil else { return }
        if step.seconds == nil {
            receiver.send(.log(session: session, original: step, weight: draft.weight, reps: step.carry ? 0 : draft.reps,
                               unit: detail.unit), side: draft.side, interval: draft.interval, meters: draft.distanceMeters)
        } else if step.supports("distance") && meters > 0 {
            receiver.send(.measured(session: session, original: step, seconds: seconds, level: draft.level ?? 5, meters: meters), side: draft.side)
        } else {
            receiver.send(.timed(session: session, original: step, seconds: seconds, level: draft.level ?? 5),
                          side: draft.side, holdWeight: draft.weight, holdUnit: detail.unit)
        }
    }
}

private struct CrownEditor: View {
    let title: String
    let step: Double
    let minimum: Double
    var maximum = Double(Int32.max)
    var field = MeasurementField.weight
    var miles = false
    var unit = ""
    let apply: (Double) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var draft: WorkoutMeasurement.CrownDraft
    @State private var confirmed = false

    init(title: String, initial: Double, step: Double, minimum: Double,
         maximum: Double = Double(Int32.max), field: MeasurementField = .weight,
         miles: Bool = false, unit: String = "", apply: @escaping (Double) -> Void) {
        self.title = title
        self.step = step
        self.minimum = minimum
        self.maximum = maximum
        self.field = field
        self.miles = miles
        self.unit = unit
        self.apply = apply
        _draft = State(initialValue: .init(initial: initial, minimum: minimum, maximum: maximum))
    }

    @State private var fine = false
    @State private var distanceUnit: WorkoutMeasurement.Distance?
    @FocusState private var focused: Bool

    private func display(_ value: Double) -> String {
        switch field {
        case .duration: WorkoutMeasurement.clock(Int(value))
        case .distance: (distanceUnit ?? .preferred(Int(value), miles: miles)).display(Int(value))
        case .weight: WorkoutMeasurement.weight(value) + " " + unit
        default: value.formatted()
        }
    }

    var body: some View {
        let stride = !fine && step > 0 && step.isFinite ? step : 1
        let value = draft.value
        ScrollView {
            VStack(spacing: 4) {
                Text(title).font(.caption)
                Text(display(value)).font(.headline).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .overlay { if focused { RoundedRectangle(cornerRadius: 8).stroke(WatchStyle.lime) } }
                    .focusable().focused($focused)
                    .digitalCrownRotation(Binding(
                        get: { draft.position },
                        set: { draft.rotate(to: $0, stride: stride) }
                    ))
                HStack {
                    Button("Decrease", systemImage: "minus") { draft.advance(-1, stride: stride) }.disabled(value <= minimum)
                    Button("Increase", systemImage: "plus") { draft.advance(1, stride: stride) }.disabled(value >= maximum)
                }.labelStyle(.iconOnly)
                Button("Done") {
                    confirmed = true
                    WorkoutDiagnostics.progression.debug("Editor confirmed")
                    apply(draft.value)
                    dismiss()
                }.tint(WatchStyle.lime)
                if field == .duration || field == .distance {
                    HStack {
                        ForEach([-1, 1], id: \.self) { sign in
                            let amount = field == .duration ? 60 : step == 5 ? 1 : 10
                            Button(sign > 0 ? "+\(amount)" : "−\(amount)") {
                                draft.advance(Double(sign * amount), stride: 1)
                                focused = true
                            }
                            .accessibilityLabel(field == .duration ? String(localized: "\(sign * amount) seconds") : String(localized: "\(sign * amount) metres"))
                        }
                    }
                    Text(field == .duration ? "Seconds" : "Metres").font(.caption2)
                    Button(fine ? "Use larger steps" : "Adjust by one") {
                        fine.toggle()
                        focused = true
                    }
                }
                if field == .distance {
                    Picker("Display unit", selection: Binding(get: { distanceUnit ?? .preferred(Int(value), miles: miles) },
                                                            set: { distanceUnit = $0 })) {
                        ForEach(WorkoutMeasurement.Distance.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                }
                Button("Cancel", role: .cancel) { dismiss() }
            }
        }
        .onAppear {
            WorkoutDiagnostics.progression.debug("Editor opened")
            focused = true
        }
        .onDisappear {
            if !confirmed { WorkoutDiagnostics.progression.debug("Editor cancelled") }
        }
    }
}

#if DEBUG
private struct WatchSample: View {
    var treadmill = false
    var resting = false
    var complete = false
    var online = true
    var body: some View {
        let now = Date.now
        let id = UUID()
        let status = WorkoutStatus(id: id, start: now.addingTimeInterval(-650), exercises: 3, sets: 2,
                                   volume: 210, unit: "kg", restEnd: resting ? now.addingTimeInterval(45) : nil,
                                   restStart: resting ? now.addingTimeInterval(-15) : nil)
        var detail = complete ? WatchWorkout(choices: [.init(id: UUID(), title: "Push")],
            recap: .init(date: now, duration: 650, sets: 2, reps: 14, volume: 210)) :
            WatchWorkout(movements: [.init(id: id, exercise: nil, name: "Dumbbell press", total: 4, rest: 60, drafts: [])],
                         sessionID: id, exerciseID: id, exerciseName: "Dumbbell press",
                         step: .init(id: UUID(), number: 3, kind: "Working", weight: 15, reps: 7, seconds: nil), totalSets: 4, startedAt: status.start)
        if treadmill {
            detail.exerciseName = "Treadmill"
            detail.totalSets = 1
            detail.step = .init(id: UUID(), number: 1, kind: "Working", weight: 0, reps: 0,
                                seconds: 1200, distanceMeters: 1500, fields: ["duration", "distance"])
        }
        let data = TrainingSnapshot(weekStart: now.addingTimeInterval(-3600), weekEnd: now.addingTimeInterval(3600),
                                    days: 1, goal: 3, minutes: 10, workouts: 1, active: complete ? nil : status,
                                    sentAt: now, companion: detail)
        return ContentView(receiver: .preview(data, online: online)).environment(WatchHealthWorkout())
    }
}
#Preview("Watch · Treadmill") { WatchSample(treadmill: true) }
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
    @Binding var cancelEmpty: Bool

    var body: some View {
        if let previous = detail.previous, receiver.reachable, receiver.pending == nil {
            Text("Last set · \(reference(previous))").font(.caption)
            Button("Undo & edit last set") {
                receiver.send(.undo(session: active.id, original: previous, unit: detail.unit))
            }
        }
        if let prior = detail.history { Text("Last workout · \(reference(prior))").font(.caption) }
        if let item = detail.exerciseID {
            HStack {
                Button("Previous", systemImage: "backward.end") { receiver.send(.move(session: active.id, exercise: item, direction: -1)) }.disabled(detail.position == 1)
                Button("Next", systemImage: "forward.end") { receiver.send(.move(session: active.id, exercise: item, direction: 1)) }.disabled(detail.position == active.exercises)
            }.labelStyle(.iconOnly)
            if detail.step != nil && detail.position != active.exercises { Button("Skip exercise") { receiver.send(.move(session: active.id, exercise: item, direction: 0)) } }
        }
        if detail.frozenRest == 0, (active.restEnd ?? .distantPast) <= Date.now {
            let planned = detail.movements?.first { $0.id == detail.exerciseID }?.rest ?? 0
            Button("Start rest") {
                receiver.send(.rest(session: active.id, previous: active.restEnd, frozen: 0,
                                    seconds: planned > 0 ? planned : max(1, detail.defaultRest ?? 60), pause: false))
            }
        }
        if let movements = detail.movements {
            NavigationLink("Exercises") {
                List(movements, id: \.id) { movement in
                    Text("\(movement.name) · \(movement.total - movement.drafts.count)/\(movement.total)")
                        .font(.caption)
                }
            }
        }
        if let start = detail.startedAt {
            Button("Pause") { receiver.send(.pause(session: active.id, running: start)) }
            Button("End workout") {
                if active.sets == 0 { cancelEmpty = true } else { finish = true }
            }
        }
    }

    private func reference(_ step: WatchWorkout.Step) -> String {
        var values: [String] = []
        if step.hasLoad {
            let label = step.supports("assistance") ? String(localized: "Assistance") : step.supports("perHand") ? String(localized: "Per hand") : ""
            values.append("\(label) \(WorkoutMeasurement.weight(step.weight)) \(detail.unit)")
        }
        if step.supports("reps") { values.append(String(localized: "\(step.reps) reps")) }
        if let seconds = step.seconds ?? step.interval, seconds > 0 { values.append(WorkoutMeasurement.clock(seconds)) }
        if let meters = step.distanceMeters { values.append("\(meters) m") }
        if step.side > 0 { values.append(["", String(localized: "Left"), String(localized: "Right"), String(localized: "Each side")][step.side]) }
        return values.joined(separator: " · ")
    }
}

private struct WatchSidePicker: View {
    let step: WatchWorkout.Step
    @Binding var side: Int?
    var body: some View {
        Picker("Side", selection: Binding(get: { side ?? step.side }, set: { side = $0 })) {
            Text("Unspecified").tag(0)
            Text("Left").tag(1)
            Text("Right").tag(2)
            Text("Both · per side").tag(3)
        }
    }
}
