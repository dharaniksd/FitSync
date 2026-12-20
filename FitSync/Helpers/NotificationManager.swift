import Foundation
import UserNotifications

/// Manages all local notifications for the FitSync app
@Observable
final class NotificationManager {
    static let shared = NotificationManager()

    var isAuthorized = false

    private init() {
        Task { await checkAuthorizationStatus() }
    }

    // MARK: - Permission

    func requestPermission() async {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            await MainActor.run { isAuthorized = granted }
        } catch {
            #if DEBUG
            print("Notification permission error: \(error.localizedDescription)")
            #endif
        }
    }

    func checkAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        await MainActor.run {
            isAuthorized = settings.authorizationStatus == .authorized
        }
    }

    // MARK: - Rest Timer Notification

    /// Schedule a notification to fire after `seconds` when app is backgrounded
    func scheduleRestTimerNotification(afterSeconds seconds: Int, exerciseName: String, nextSetNumber: Int) {
        guard isAuthorized, seconds > 0 else { return }

        // Cancel any existing rest timer notification first
        cancelRestTimerNotification()

        let content = UNMutableNotificationContent()
        content.title = "Rest Complete 💪"
        content.body = "Time to start Set \(nextSetNumber) of \(exerciseName)!"
        content.sound = .default
        if #available(iOS 15.0, *) {
            content.interruptionLevel = .timeSensitive
        }

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(seconds), repeats: false)
        let request = UNNotificationRequest(identifier: "rest_timer", content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                #if DEBUG
                print("Failed to schedule rest timer notification: \(error.localizedDescription)")
                #endif
            }
        }
    }

    func cancelRestTimerNotification() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["rest_timer"])
    }

    // MARK: - Set Completion Notification

    private static let motivationalMessages = [
        "Keep pushing! 🔥",
        "Nailed it! 💪",
        "Beast mode activated! 🦁",
        "One more down! 🚀",
        "You're on fire! 🔥",
        "Crushing it! 💥",
        "Great work! 🏆",
        "Stay focused! 🎯"
    ]

    /// Fire an immediate notification celebrating a completed set.
    func scheduleSetCompletionNotification(setNumber: Int, exerciseName: String, reps: Int, weight: Double, weightUnit: String) {
        guard isAuthorized else { return }

        let content = UNMutableNotificationContent()
        content.title = "Set \(setNumber) Complete! \(Self.motivationalMessages.randomElement() ?? "💪")"
        let weightStr = weight > 0 ? " @ \(String(format: "%.1g", weight))\(weightUnit)" : ""
        content.body = "You just smashed \(reps) rep\(reps == 1 ? "" : "s") of \(exerciseName)\(weightStr)!"
        content.sound = .default

        // Fire with a tiny 0.5 s delay so the haptic and sound don't clash
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.5, repeats: false)
        let request = UNNotificationRequest(
            identifier: "set_done_\(setNumber)_\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                #if DEBUG
                print("Failed to schedule set completion notification: \(error.localizedDescription)")
                #endif
            }
        }
    }

    // MARK: - Workout Reminder Notification

    /// Schedule a repeating daily workout reminder for specified weekdays (1=Sun … 7=Sat)
    func scheduleWorkoutReminder(hour: Int, minute: Int, weekdays: [Int]) {
        cancelWorkoutReminder()
        guard isAuthorized else { return }

        for day in weekdays {
            var components = DateComponents()
            components.hour = hour
            components.minute = minute
            components.weekday = day

            let content = UNMutableNotificationContent()
            content.title = "Gym Time! 🏋️"
            content.body = "Time for your workout. Let's crush it today!"
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            let request = UNNotificationRequest(
                identifier: "workout_reminder_day_\(day)",
                content: content,
                trigger: trigger
            )
            UNUserNotificationCenter.current().add(request) { error in
                if let error = error {
                    #if DEBUG
                    print("Failed to schedule workout reminder for day \(day): \(error.localizedDescription)")
                    #endif
                }
            }
        }
    }

    func cancelWorkoutReminder() {
        let ids = (1...7).map { "workout_reminder_day_\($0)" }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    // MARK: - UserDefaults keys for reminder prefs

    static let reminderEnabledKey = "workoutReminderEnabled"
    static let reminderHourKey    = "workoutReminderHour"
    static let reminderMinuteKey  = "workoutReminderMinute"
    static let reminderDaysKey    = "workoutReminderDays"

    var reminderEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: Self.reminderEnabledKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.reminderEnabledKey) }
    }

    var reminderHour: Int {
        get {
            let v = UserDefaults.standard.integer(forKey: Self.reminderHourKey)
            return v > 0 ? v : 7
        }
        set { UserDefaults.standard.set(newValue, forKey: Self.reminderHourKey) }
    }

    var reminderMinute: Int {
        get { UserDefaults.standard.integer(forKey: Self.reminderMinuteKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.reminderMinuteKey) }
    }

    /// Weekdays as [Int] where 1=Sun, 2=Mon … 7=Sat
    var reminderWeekdays: [Int] {
        get {
            let saved = UserDefaults.standard.array(forKey: Self.reminderDaysKey) as? [Int]
            return saved ?? [2, 4, 6] // Mon, Wed, Fri
        }
        set { UserDefaults.standard.set(newValue, forKey: Self.reminderDaysKey) }
    }

    /// Re-applies the saved reminder schedule (call on app launch if enabled)
    func reapplyReminderIfNeeded() {
        guard reminderEnabled else { return }
        scheduleWorkoutReminder(hour: reminderHour, minute: reminderMinute, weekdays: reminderWeekdays)
    }

    // MARK: - Weekly Summary Notification

    /// Schedule a Sunday evening notification with the weekly workout recap
    func scheduleWeeklySummary(workoutsThisWeek: Int, totalVolumeKg: Double, streakDays: Int) {
        cancelWeeklySummary()
        guard isAuthorized else { return }

        var components = DateComponents()
        components.weekday = 1   // Sunday
        components.hour = 19
        components.minute = 0

        let settings = UserSettings.shared
        let unit = settings.weightUnit.rawValue
        let displayVolume = Int(settings.weightUnit == .kg ? totalVolumeKg : totalVolumeKg * 2.20462)

        let content = UNMutableNotificationContent()
        content.title = "Your Weekly Recap 📊"
        content.body = "This week: \(workoutsThisWeek) workout\(workoutsThisWeek == 1 ? "" : "s"), \(displayVolume) \(unit) lifted, \(streakDays)-day streak. Keep it up!"
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "weekly_summary", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                #if DEBUG
                print("Weekly summary schedule error: \(error)")
                #endif
            }
        }
    }

    func cancelWeeklySummary() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["weekly_summary"])
    }

    // MARK: - Inactivity Reminder

    /// Schedule a notification if the user hasn't logged a workout in `days` days.
    /// Call this after each workout to reset the inactivity clock.
    func scheduleInactivityReminder(afterDays days: Int = 3) {
        cancelInactivityReminder()
        guard isAuthorized, days > 0 else { return }
        let seconds = TimeInterval(days * 24 * 3600)

        let content = UNMutableNotificationContent()
        content.title = "Miss the Gym? 💪"
        content.body = "It's been \(days) days since your last workout. Time to get back in there!"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(identifier: "inactivity_reminder", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                #if DEBUG
                print("Inactivity reminder schedule error: \(error)")
                #endif
            }
        }
    }

    func cancelInactivityReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["inactivity_reminder"])
    }

    // MARK: - UserDefaults keys for notification prefs

    static let weeklySummaryEnabledKey  = "weeklySummaryEnabled"
    static let inactivityReminderDaysKey = "inactivityReminderDays"

    var weeklySummaryEnabled: Bool {
        get { UserDefaults.standard.object(forKey: Self.weeklySummaryEnabledKey) == nil
              ? true : UserDefaults.standard.bool(forKey: Self.weeklySummaryEnabledKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.weeklySummaryEnabledKey) }
    }

    var inactivityReminderDays: Int {
        get {
            let v = UserDefaults.standard.integer(forKey: Self.inactivityReminderDaysKey)
            return v > 0 ? v : 3
        }
        set { UserDefaults.standard.set(newValue, forKey: Self.inactivityReminderDaysKey) }
    }
}
