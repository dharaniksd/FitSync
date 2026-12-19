import SwiftUI

struct ContentView: View {
    let receiver: TrainingReceiver

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { clock in
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if let snapshot = receiver.snapshot?.current(at: clock.date) {
                        if let active = snapshot.active {
                            if let end = active.restEnd, end > clock.date {
                                Label("Rest", systemImage: "timer").foregroundStyle(.orange)
                                Text(timerInterval: clock.date...end, countsDown: true)
                                    .font(.largeTitle.bold()).monospacedDigit()
                            }
                            Label("Workout", systemImage: "figure.strengthtraining.traditional")
                                .foregroundStyle(.mint)
                            Text(active.start, style: .timer)
                                .font(.title.bold()).monospacedDigit()
                            LabeledContent("Exercises", value: active.exercises.formatted())
                            LabeledContent("Sets", value: active.sets.formatted())
                            LabeledContent("Volume", value: "\(active.volume.formatted(.number.precision(.fractionLength(0)))) \(active.unit)")
                            Divider()
                        }
                        Label("This week", systemImage: "calendar").foregroundStyle(.cyan)
                        ProgressView(value: Double(min(snapshot.days, snapshot.goal)), total: Double(max(1, snapshot.goal)))
                            .tint(.mint)
                        Text("\(snapshot.days) of \(snapshot.goal) training days").font(.footnote)
                        LabeledContent("Workouts", value: snapshot.workouts.formatted())
                        LabeledContent("Minutes", value: snapshot.minutes.formatted())
                    } else {
                        Image(systemName: "iphone.and.arrow.forward").font(.title)
                        Text("Open FitSync on your iPhone to sync your workouts.")
                    }
                    if let received = receiver.receivedAt {
                        Text("Synced \(received, style: .time)")
                            .font(.caption2).foregroundStyle(.secondary)
                    } else if let sent = receiver.snapshot?.sentAt {
                        Text("Saved \(sent, style: .relative) ago")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    if receiver.syncFailed {
                        Text("Open FitSync on your nearby iPhone and try again.")
                            .font(.caption).foregroundStyle(.orange)
                    }
                    Button {
                        receiver.refresh()
                    } label: {
                        if receiver.syncing { ProgressView() }
                        else { Label("Sync now", systemImage: "arrow.clockwise") }
                    }
                    .disabled(receiver.syncing)
                }
                .padding(.horizontal, 4)
            }
        }
    }
}
