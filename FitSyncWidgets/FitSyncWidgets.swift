import SwiftUI
import WidgetKit

struct WeekEntry: TimelineEntry {
    let date: Date
    let snapshot: WeeklyWidgetData?
}

struct WeekProvider: TimelineProvider {
    func placeholder(in context: Context) -> WeekEntry {
        WeekEntry(date: .now, snapshot: WeeklyWidgetData(TrainingSnapshot(weekStart: .now, weekEnd: .distantFuture,
                                                        days: 3, goal: 4, minutes: 125, workouts: 3)))
    }

    private func load() -> WeeklyWidgetData? {
        guard let data = UserDefaults(suiteName: TrainingSnapshot.group)?.data(forKey: TrainingSnapshot.key) else { return nil }
        return try? JSONDecoder().decode(WeeklyWidgetData.self, from: data)
    }

    func getSnapshot(in context: Context, completion: @escaping (WeekEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : WeekEntry(date: .now, snapshot: load()?.current(at: .now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WeekEntry>) -> Void) {
        let now = Date()
        let snapshot = load()
        var dates = [now]
        if let end = snapshot?.weekEnd, end > now { dates.append(end) }
        if let expires = snapshot?.expires, expires > now { dates.append(expires) }
        let entries = Set(dates).sorted().map { WeekEntry(date: $0, snapshot: snapshot?.current(at: $0)) }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(snapshot == nil ? 3600 : 86400))))
    }
}

struct WeeklyTrainingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: TrainingSnapshot.widgetKind, provider: WeekProvider()) { entry in
            WeeklyTrainingView(entry: entry)
                .privacySensitive()
                .containerBackground(for: .widget) {
                    LinearGradient(colors: [.indigo.opacity(0.18), .teal.opacity(0.08)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
        }
        .configurationDisplayName("FitSync · Weekly goal")
        .description("Track training days, workouts and minutes this week.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

private struct WeeklyTrainingView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WeekEntry

    var body: some View {
        if let snapshot = entry.snapshot {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Label("FitSync", systemImage: "figure.strengthtraining.traditional")
                        .font(.headline).foregroundStyle(.indigo)
                    if family == .accessoryRectangular {
                        Text("\(snapshot.days)/\(snapshot.goal) days · \(snapshot.minutes) min")
                            .font(.caption.bold())
                    } else {
                        Text("\(snapshot.days)/\(snapshot.goal)")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        Text("Training days").font(.caption).foregroundStyle(.secondary)
                    }
                    ProgressView(value: Double(min(snapshot.days, snapshot.goal)), total: Double(max(1, snapshot.goal)))
                        .tint(.teal)
                }
                if family == .systemMedium {
                    Divider()
                    VStack(alignment: .leading, spacing: 8) {
                        Text("This week").font(.subheadline.bold())
                        Label(snapshot.workouts == 1 ? LocalizedStringKey("1 workout") : "\(snapshot.workouts) workouts", systemImage: "calendar")
                        Label("\(snapshot.minutes) min", systemImage: "clock")
                        if let start = snapshot.start {
                            Text(start, style: .timer).foregroundStyle(.teal).monospacedDigit()
                        }
                    }
                    .font(.caption)
                }
            }
            .privacySensitive()
        } else {
            Label("Open FitSync to sync your week", systemImage: "figure.strengthtraining.traditional")
                .font(.subheadline)
        }
    }
}
