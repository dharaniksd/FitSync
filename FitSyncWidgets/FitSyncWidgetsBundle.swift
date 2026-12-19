import ActivityKit
import SwiftUI
import WidgetKit

@main
struct FitSyncWidgetsBundle: WidgetBundle {
    var body: some Widget {
        WeeklyTrainingWidget()
        WorkoutLiveActivity()
    }
}

struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FitSyncActivity.self) { context in
            let workout = context.state
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("FitSync", systemImage: "figure.strengthtraining.traditional")
                        .foregroundStyle(.indigo)
                    Spacer()
                    Text(workout.start, style: .timer).monospacedDigit().multilineTextAlignment(.trailing)
                }
                .font(.title3.bold())
                HStack {
                    Text("Exercises: \(workout.exercises)")
                    Spacer()
                    Text("Sets: \(workout.sets)")
                    Spacer()
                    Text("\(workout.volume.formatted(.number.precision(.fractionLength(0)))) \(workout.unit)")
                }
                .font(.subheadline.weight(.medium))
                if let end = workout.restEnd, !context.isStale, end > Date() {
                    HStack {
                        Label("Rest", systemImage: "timer")
                        Text(timerInterval: min(workout.start, end)...end, countsDown: true)
                            .multilineTextAlignment(.trailing).monospacedDigit()
                    }
                    .foregroundStyle(.orange).bold()
                }
            }
            .padding()
            .privacySensitive()
        } dynamicIsland: { context in
            let workout = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("FitSync", systemImage: "figure.strengthtraining.traditional").foregroundStyle(.mint)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(workout.start, style: .timer).monospacedDigit().frame(width: 90)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text("Sets: \(workout.sets)")
                        Spacer()
                        if let end = workout.restEnd, !context.isStale, end > Date() {
                            Label("Rest", systemImage: "timer").foregroundStyle(.orange)
                            Text(timerInterval: min(workout.start, end)...end, countsDown: true)
                                .monospacedDigit().frame(width: 66)
                        } else {
                            Text("\(workout.volume.formatted(.number.precision(.fractionLength(0)))) \(workout.unit)")
                        }
                    }
                }
            } compactLeading: {
                if let end = workout.restEnd, !context.isStale, end > Date() {
                    ProgressView(timerInterval: min(workout.restStart ?? workout.start, end)...end, countsDown: true)
                        .progressViewStyle(.circular).labelsHidden().tint(.orange)
                        .accessibilityLabel("Rest remaining")
                } else {
                    Image(systemName: "figure.strengthtraining.traditional").foregroundStyle(.mint)
                }
            } compactTrailing: {
                if let end = workout.restEnd, !context.isStale, end > Date() {
                    Text(timerInterval: min(workout.start, end)...end, countsDown: true)
                        .foregroundStyle(.orange).monospacedDigit().frame(width: 52)
                } else {
                    Text(workout.start, style: .timer).monospacedDigit().frame(width: 62)
                }
            } minimal: {
                if let end = workout.restEnd, !context.isStale, end > Date() {
                    ProgressView(timerInterval: min(workout.restStart ?? workout.start, end)...end, countsDown: true)
                        .progressViewStyle(.circular).labelsHidden().tint(.orange)
                        .accessibilityLabel("Rest remaining")
                } else {
                    Image(systemName: "figure.strengthtraining.traditional").foregroundStyle(.mint)
                }
            }
        }
    }
}
