import SwiftUI
import AudioToolbox

// MARK: - Rest Timer Sheet (bottom sheet shown after marking a set Done)

struct RestTimerSheet: View {
    let exerciseName: String
    let completedSetNumber: Int
    let nextSetNumber: Int
    @Environment(\.dismiss) private var dismiss
    @State private var settings = UserSettings.shared

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Completion header
                VStack(spacing: 6) {
                    HStack {
                        Label("Set \(completedSetNumber) Complete", systemImage: "checkmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(.green)
                        Spacer()
                    }
                    HStack {
                        Text("Get ready for Set \(nextSetNumber) of \(exerciseName)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                }
                .padding()

                Divider()

                RestTimerView(
                    duration: settings.restTimerDuration,
                    exerciseName: exerciseName,
                    nextSetNumber: nextSetNumber,
                    onComplete: { dismiss() }
                )
            }
            .navigationTitle("Rest Timer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Skip") { dismiss() }
                        .foregroundStyle(.orange)
                }
            }
        }
    }
}

// MARK: - Rest Timer View

/// Timer view for rest periods between sets
struct RestTimerView: View {
    @State private var remainingSeconds: Int
    @State private var isRunning = false
    @State private var timer: Timer?
    let duration: Int
    let exerciseName: String
    let nextSetNumber: Int
    let onComplete: () -> Void

    init(
        duration: Int = 90,
        exerciseName: String = "",
        nextSetNumber: Int = 0,
        onComplete: @escaping () -> Void = {}
    ) {
        self._remainingSeconds = State(initialValue: duration)
        self.duration = duration
        self.exerciseName = exerciseName
        self.nextSetNumber = nextSetNumber
        self.onComplete = onComplete
    }

    private var displayTime: String {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    private var progress: Double {
        Double(duration - remainingSeconds) / Double(max(duration, 1))
    }

    private var textColor: Color {
        if remainingSeconds <= 10 { return .red }
        else if remainingSeconds <= 30 { return .orange }
        return .green
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Rest Timer")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ZStack {
                Circle()
                    .stroke(Color(.systemGray5), lineWidth: 8)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(textColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear, value: progress)

                VStack(spacing: 4) {
                    Text(displayTime)
                        .font(.system(size: 48, weight: .bold, design: .monospaced))
                        .foregroundStyle(textColor)

                    if remainingSeconds <= 10 && remainingSeconds > 0 {
                        Text("Almost there!")
                            .font(.caption.bold())
                            .foregroundStyle(.orange)
                    } else if remainingSeconds == 0 {
                        Text("Go! 💪")
                            .font(.caption.bold())
                            .foregroundStyle(.green)
                    }
                }
            }
            .frame(height: 200)

            HStack(spacing: 12) {
                Button {
                    toggleTimer()
                } label: {
                    Image(systemName: isRunning ? "pause.fill" : "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                    resetTimer()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }

            // Preset duration buttons
            HStack(spacing: 8) {
                ForEach([30, 60, 90, 120], id: \.self) { seconds in
                    Button {
                        setDuration(seconds)
                    } label: {
                        Text("\(seconds)s")
                            .font(.caption.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.bordered)
                    .opacity(remainingSeconds == seconds ? 1 : 0.6)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .onAppear { startTimer() }
        .onDisappear { stopTimer() }
    }

    // MARK: - Timer Controls

    private func toggleTimer() {
        if isRunning {
            stopTimer()
            NotificationManager.shared.cancelRestTimerNotification()
        } else {
            startTimer()
        }
    }

    private func startTimer() {
        guard !isRunning else { return }
        isRunning = true

        // Schedule background notification so user is alerted if app is backgrounded
        if !exerciseName.isEmpty && nextSetNumber > 0 {
            NotificationManager.shared.scheduleRestTimerNotification(
                afterSeconds: remainingSeconds,
                exerciseName: exerciseName,
                nextSetNumber: nextSetNumber
            )
        }

        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            if remainingSeconds > 0 {
                remainingSeconds -= 1
                if remainingSeconds == 0 {
                    stopTimer()
                    NotificationManager.shared.cancelRestTimerNotification()
                    playCompletionFeedback()
                    onComplete()
                }
            }
        }
    }

    private func stopTimer() {
        isRunning = false
        timer?.invalidate()
        timer = nil
    }

    private func resetTimer() {
        stopTimer()
        NotificationManager.shared.cancelRestTimerNotification()
        remainingSeconds = duration
    }

    private func setDuration(_ seconds: Int) {
        stopTimer()
        NotificationManager.shared.cancelRestTimerNotification()
        remainingSeconds = seconds
        startTimer()
    }

    private func playCompletionFeedback() {
        if UserSettings.shared.enableRestTimerSound {
            #if !os(tvOS)
            AudioServicesPlaySystemSound(1016)
            #endif
        }
        if UserSettings.shared.enableHapticFeedback {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        }
    }
}

#Preview {
    RestTimerView(duration: 60, exerciseName: "Bench Press", nextSetNumber: 2)
}
