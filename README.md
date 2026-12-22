# GYM – Comprehensive Workout Tracker

Welcome to the **GYM App**, a robust and natively built iOS/iPadOS workout-tracking application. This document provides a complete guide to the features, architecture, and design of the application to help users and developers understand its capabilities immediately upon opening the repository.

---

## 1. Feature Previews & Capabilities

The GYM app is designed to provide everything a fitness enthusiast needs, from planning workouts to tracking progress and integrating with external health devices.

### A. Workout Planning & Libraries
- **Exercise Library:** Comes with a built-in repository of exercises (with images, videos, muscle groups, and equipment details). Users can add custom exercises, attach their own local or remote images, and embed YouTube demonstration videos.
- **Workout Templates & Plans:** Users can construct flexible workout routines ("Templates" like "Push Day") or enroll in multi-week structured "Workout Plans".
- **AI Analytics Service:** Includes an `AIWorkoutAnalysisService` to provide smart insights and potential workout plans based on past performance.

### B. Session Tracking
- **Active Session Logging:** Start workouts from scratch (Quick Start) or based on a Template.
- **Live Tracking:** Log sets, reps, and weights (in kg/lbs) during the workout in real-time. Features a built-in session timer.
- **Exercise Previews:** Interactive bottom sheets during active sessions (powered by `ExercisePreviewSheet`) guide the user on how to perform the current exercise, including step-by-step instructions and looping media/animations.

### C. History & Analytics
- **Detailed History:** Past workouts are logged and grouped by date. Users can review exact sets, duration, and volume lifted.
- **Advanced Analytics & Personal Records:** Dedicated views to visualize lifting progress over time, track 1-Rep Maxes, and celebrate Personal Records (PRs).
- **Calorie & Effort Tracking:** Integrated `CalorieBurnCalculator` estimates energy expenditure based on session intensity and duration.

### D. Health & Ecosystem Integration
- **Apple Health (HealthKit):** Syncs workout data (calories burned, duration, heart rate) bi-directionally with Apple Health via `HealthKitManager`.
- **Renpho Smart Scale Integration:** Pulls body metrics directly from Renpho scales via `RenphoHealthManager`.
- **Apple Watch Companion:** Seamless synchronization with the Apple Watch using `WatchConnectivityManager`, allowing users to track sets and heart rate from their wrists.
- **Data Export:** Built-in `WorkoutDataExporter` lets users export their historical data in standard formats.

---

## 2. Technical Architecture & Design

The app is built using modern Apple frameworks to ensure high performance and seamless integration with the Apple ecosystem.

### A. Core Technologies
- **UI Framework:** **SwiftUI** for building reactive and fluid user interfaces across iOS and iPadOS.
- **Data Persistence:** **SwiftData** (Apple's modern wrapper over SQLite / Core Data). It provides local-first, blazing-fast data access with automatic iCloud Sync potential.
- **Device Support:** Fully adaptive layout. Uses `NavigationSplitView` on iPad for sidebar navigation and standard `NavigationStack` on iPhone.

### B. Data Models
The domain is modeled cleanly with SwiftData:
- `Exercise`: Defines an exercise (name, muscle, equipment, instructions).
- `ExerciseMedia`: Defines visual aids (supports local paths, remote URLs, and YouTube IDs).
- `WorkoutTemplate` & `TemplateItem`: Define reusable routines.
- `WorkoutSession`, `SessionExercise`, & `SetEntry`: The core triad for tracking an active or completed workout.
- `WorkoutGoal` & `WorkoutPlan`: Manage long-term fitness objectives.

### C. Services & Helpers
The `Helpers` directory contains modular single-responsibility services:
- **`MediaHelper` / `YouTubeHelper` / `CachedAsyncImage`:** Manage efficient media loading and display (including WKWebView for YouTube embeds).
- **`HealthKitManager` / `RenphoHealthManager`:** Handle required permissions and background syncing for third-party health metrics.
- **`AppLogger` & `AppError`:** Standardized logging and error tracking for robust debugging.

---

## 3. User Experience (UX) Philosophy

1. **Frictionless Logging:** The UI during an active session is built to be usable with sweaty hands. Tap a checkbox to finish a set, easily duplicate previous sets, and view previous session history right inline.
2. **Visual Guidance:** Every exercise card and preview prominently features visual guidance (images or videos) to ensure proper form.
3. **Local-First & Private:** Data belongs to the user. Core data is local to the device and only synced securely via the user's personal iCloud account. Health data interactions are completely governed by strict HealthKit privacy policies.

Explore the source code to dive deeper, starting at `FitSync/FitSyncApp.swift` to see the initialization phase, and navigating through `Views/` for a look at the SwiftUI composition.

---

## Build & Run

1. **Clone the repository:**
   ```bash
   git clone https://github.com/dharani-ksd/GYM.git
   cd GYM
   ```
2. **Open in Xcode:** `open GYM.xcodeproj`
3. **Build & Run (⌘R):** Setup an iOS 17+ Simulator or connected device.

---

## Author

- **Dharani K S**
- GitHub: [dharani-ksd](https://github.com/dharani-ksd) & [dharaniksd](https://github.com/dharaniksd)
