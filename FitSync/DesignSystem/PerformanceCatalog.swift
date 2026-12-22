#if DEBUG
import SwiftUI

private struct PerformanceCatalog: View {
    @State private var selected = true
    @State private var favorite = false
    @State private var search = ""
    @State private var name = ""
    @State private var weight: Double?
    @State private var period = 0
    @State private var showingDialog = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Performance.Space.lg) {
                Text("Controls").font(Performance.TypeStyle.title)
                PerformanceActions(showingDialog: $showingDialog)
                Toggle("Strength", isOn: $selected)
                    .toggleStyle(PerformanceSelectionStyle(kind: .chip))
                Toggle("Favorite exercises", isOn: $favorite)
                    .toggleStyle(PerformanceSelectionStyle(kind: .card))
                periodPicker.performanceSegments()
                PerformanceSearchField(label: "Search exercises", query: $search)
                TextField("Name", text: $name, axis: .vertical)
                    .performanceInput("Workout name")
                TextField("Weight", value: $weight, format: .number)
                    .keyboardType(.decimalPad)
                    .performanceInput("Weight in kilograms", error: weight.map { $0 < 0 } == true ? Text("Enter zero or more.") : nil)
                PerformanceExamples()
            }
            .padding(.vertical, Performance.Space.lg)
        }
        .performanceScreen()
    }

    private var periodPicker: some View {
        Picker("Period", selection: $period) {
            Text("Week").tag(0)
            Text("Month").tag(1)
            Text("Year").tag(2)
        }
    }
}

private struct PerformanceActions: View {
    @Binding var showingDialog: Bool

    var body: some View {
        VStack(spacing: Performance.Space.sm) {
            Button("Confirm", systemImage: "checkmark") { showingDialog = true }
                .buttonStyle(PerformanceButtonStyle(kind: .primary))
                .confirmationDialog("Close the preview dialog?", isPresented: $showingDialog, titleVisibility: .visible) {
                    Button("Close", role: .cancel) {}
                }
            Button("Review") { showingDialog = true }
                .buttonStyle(PerformanceButtonStyle(kind: .secondary))
            HStack {
                Button("Options", systemImage: "ellipsis") { showingDialog = true }
                    .labelStyle(.iconOnly)
                    .buttonStyle(PerformanceButtonStyle(kind: .icon))
                Button("Locked") {}
                    .buttonStyle(PerformanceButtonStyle(kind: .primary)).disabled(true)
            }
        }
    }
}

private struct PerformanceExamples: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Performance.Space.md) {
            Text("Indicators").font(Performance.TypeStyle.section)
            PerformanceStatistic(title: "Training volume", value: Text(verbatim: "—"), symbol: "chart.bar.fill")
            PerformanceProgressIndicator(title: "Preview progress", value: 0.65, kind: .bar).performanceCard()
            PerformanceProgressIndicator(title: "Preview progress", value: 0.65, kind: .ring).performanceCard()
            PerformanceStatesPreview()
        }
    }
}

private struct PerformanceStatesPreview: View {
    var body: some View {
        VStack(spacing: Performance.Space.md) {
            PerformanceState(kind: .empty(symbol: "dumbbell"), title: "No workouts yet",
                             detail: Text("Completed workouts will appear here."))
            PerformanceState(kind: .loading, title: "Loading workouts…")
            PerformanceState(kind: .failure, title: "Unable to load workouts", actionTitle: "Try again", action: {})
        }
    }
}

#Preview("Light") { PerformanceCatalog().preferredColorScheme(.light) }
#Preview("Dark") { PerformanceCatalog().preferredColorScheme(.dark) }
#Preview("Compact · AX3") {
    PerformanceCatalog().frame(width: 320).dynamicTypeSize(.accessibility3).preferredColorScheme(.light)
}
#Preview("Dark · AX5") {
    ScrollView { PerformanceExamples().padding() }.background(Performance.Ink.background.ignoresSafeArea())
        .dynamicTypeSize(.accessibility5).preferredColorScheme(.dark)
}
#Preview("States · AX5") {
    ScrollView { PerformanceStatesPreview().padding() }
        .background(Performance.Ink.background.ignoresSafeArea())
        .dynamicTypeSize(.accessibility5).preferredColorScheme(.light)
}
#endif
