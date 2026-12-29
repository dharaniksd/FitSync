# FitSync — Comprehensive Developer Guide

> **Version:** 1.0  
> **Platform:** iOS 17+  
> **Language:** Swift 5.9+  
> **UI Framework:** SwiftUI  
> **Data Persistence:** SwiftData  
> **Architecture:** MVVM + Observable Singleton Services

---

## Table of Contents

1. [Overview](#1-overview)
2. [Architecture & Design](#2-architecture--design)
3. [Project Structure](#3-project-structure)
4. [Data Model (Entity Relationship)](#4-data-model-entity-relationship)
5. [Feature Breakdown](#5-feature-breakdown)
6. [App Flow & Navigation](#6-app-flow--navigation)
7. [Service Layer (Managers & Helpers)](#7-service-layer-managers--helpers)
8. [Seed Data & Default Content](#8-seed-data--default-content)
9. [Workspace Setup (For New Developers)](#9-workspace-setup-for-new-developers)
10. [Building & Running](#10-building--running)
11. [Installing on a Physical Device](#11-installing-on-a-physical-device)
12. [Cloning the Repo & Getting Started](#12-cloning-the-repo--getting-started)
13. [Configuration & Entitlements](#13-configuration--entitlements)
14. [Testing Guide](#14-testing-guide)
15. [Coding Conventions & Style Guide](#15-coding-conventions--style-guide)
16. [Known Limitations & Future Roadmap](#16-known-limitations--future-roadmap)
17. [Troubleshooting](#17-troubleshooting)
18. [Contributing](#18-contributing)
19. [License](#19-license)

---

## 1. Overview

**FitSync** is a feature-rich iOS workout tracking app built entirely with **SwiftUI** and **SwiftData**. It provides a comprehensive gym companion experience including:

- **Workout session tracking** — Start, track, and finish workouts with real-time timers, per-set logging, and rest timers.
- **Exercise library** — 100+ pre-loaded exercises with animated GIF demonstrations, YouTube video links, and detailed instructions.
- **Workout templates** — Save and reuse workout routines.
- **Multi-week workout plans** — 8 pre-built periodized plans (Beginner to Advanced) spanning 3 weeks to 12 months.
- **AI Coach** — On-device workout analysis providing insights, recovery scores, deload recommendations, and progressive overload suggestions.
- **Analytics & Progress** — Charts for volume, 1RM progression, personal records, streaks, and muscle group distribution.
- **Goals & Achievements** — Set fitness goals and unlock achievements.
- **Gym Attendance Tracker** — Calendar-based attendance with mood tracking and workout type logging.
- **Apple Health integration** — Sync workouts, calories, and weight data.
- **Apple Watch connectivity** — Send live workout summaries to an Apple Watch.
- **Renpho smart scale integration** — Pull weight history from Renpho devices.
- **Plate calculator** — Visual barbell plate loading calculator.
- **Data export** — Export workout history as JSON or CSV.
- **Notifications** — Rest timer alerts, set completion celebrations, daily workout reminders, weekly summaries, and inactivity nudges.

---

## 2. Architecture & Design

### 2.1 Pattern: MVVM + Observable Services

```
┌─────────────────────────────────────────────────┐
│                    Views (SwiftUI)               │
│  TodayView, ActiveSessionView, ExercisesView,   │
│  AnalyticsView, SettingsView, etc.               │
├─────────────────────────────────────────────────┤
│               ViewModels (@Observable)           │
│  ExercisesViewModel, WorkoutAnalysisViewModel    │
├─────────────────────────────────────────────────┤
│              Service Layer (Singletons)          │
│  HealthKitManager, WatchConnectivityManager,     │
│  NotificationManager, RenphoHealthManager,       │
│  CalorieBurnCalculator, ImportManager,           │
│  WorkoutDataExporter, AIWorkoutAnalysisService   │
├─────────────────────────────────────────────────┤
│             Data Layer (SwiftData)               │
│  ModelContainer → ModelContext → @Model classes  │
│  Exercise, WorkoutSession, WorkoutPlan, etc.     │
└─────────────────────────────────────────────────┘
```

### 2.2 Key Design Decisions

| Decision | Rationale |
|----------|-----------|
| **SwiftData** (not Core Data) | Modern, declarative persistence that integrates seamlessly with SwiftUI via `@Query` and `@Bindable`. |
| **No CloudKit** | `cloudKitDatabase: .none` — the app stores data locally only. Enables offline-first with zero setup. |
| **Singleton services** | `HealthKitManager.shared`, `NotificationManager.shared`, etc. — lightweight managers initialized lazily and shared across the app. |
| **`@Observable` / `@ObservableObject`** | HealthKit and WatchConnectivity managers use `ObservableObject` (class requirement for delegate protocols). `UserSettings` and `NotificationManager` use the modern `@Observable` macro. |
| **MET-based calorie estimation** | Uses the Compendium of Physical Activities (Ainsworth et al.) to map exercises to MET values. No external API needed. |
| **On-device AI analysis** | `AIWorkoutAnalysisService` uses `NaturalLanguage` framework for text analysis — no server calls, fully private. |
| **Automatic schema migration** | If SwiftData migration fails, the app deletes the old store and recreates it (development convenience). |

---

## 3. Project Structure

```
GYM/
├── GYMApp.swift                    # App entry point (@main), ModelContainer setup
├── SeedData.swift                  # Pre-loads 100+ exercises with media on first launch
├── GYM.entitlements                # HealthKit entitlements
│
├── Models/                         # SwiftData @Model classes
│   ├── Exercise.swift              # Exercise entity (name, muscle, equipment, type)
│   ├── ExerciseMedia.swift         # Media attachments (images, YouTube, local files)
│   ├── WorkoutSession.swift        # A single workout session
│   ├── SessionExercise.swift       # Junction: session ↔ exercise (with order, notes)
│   ├── SetEntry.swift              # Individual set (reps, weight, duration, RPE, type)
│   ├── WorkoutTemplate.swift       # Reusable workout template
│   ├── TemplateItem.swift          # Template ↔ exercise junction
│   ├── WorkoutPlan.swift           # Multi-week training plan + PlanWeek, PlanDay, PlanExerciseEntry
│   ├── DefaultPlansBuilder.swift   # Factory for 8 pre-built plans
│   ├── AttendanceRecord.swift      # Daily gym attendance log
│   ├── PersonalRecord.swift        # PR tracking + WorkoutStats model
│   └── WorkoutGoal.swift           # Goal tracking + Achievement system
│
├── ViewModels/
│   ├── ExercisesViewModel.swift    # Exercise list filtering/search
│   └── WorkoutAnalysisViewModel.swift # AI Coach analysis orchestration
│
├── Views/
│   ├── RootView.swift              # NavigationSplitView — app-wide sidebar navigation
│   ├── Today/
│   │   ├── TodayView.swift         # Home dashboard: greeting, stats, quick start
│   │   └── HeaderStylesPreview.swift
│   ├── Session/
│   │   ├── ActiveSessionView.swift # Live workout: timer, exercises, sets, rest timer
│   │   ├── ExercisePreviewSheet.swift # Exercise info/demo modal
│   │   ├── PlateCalculatorView.swift  # Barbell plate loading calculator
│   │   └── RestTimerView.swift     # Standalone rest timer
│   ├── Exercises/
│   │   ├── ExercisesView.swift     # Exercise library browser
│   │   ├── ExerciseDetailView.swift # Full exercise detail page
│   │   ├── ExerciseStatsView.swift # Per-exercise analytics
│   │   ├── ExerciseAnimationView.swift # GIF animation player
│   │   ├── AddEditExerciseView.swift # Create/edit custom exercises
│   │   └── ImportExercisesView.swift # Import exercises from JSON
│   ├── Templates/
│   │   ├── TemplatesView.swift     # Template list
│   │   └── ImportPlanView.swift    # Import template from URL/presets
│   ├── Plans/
│   │   ├── WorkoutPlansView.swift  # Plan catalogue & management
│   │   ├── PlanDetailView.swift    # Single plan overview with weeks
│   │   ├── PlanWeekDetailView.swift # Week-by-week day/exercise breakdown
│   │   ├── NewPlanView.swift       # Create new plan wizard
│   │   └── ActivePlanHomeCard.swift # Active plan widget for TodayView
│   ├── History/
│   │   ├── HistoryView.swift       # Chronological workout list
│   │   ├── SessionDetailView.swift # Completed session review
│   │   └── EditCompletedSessionView.swift # Edit within 48h window
│   ├── Settings/
│   │   └── SettingsView.swift      # All user preferences
│   ├── AttendanceCalendarView.swift # Gym attendance calendar + mood/type
│   ├── AdvancedAnalyticsView.swift # Volume, muscle, exercise charts
│   ├── ProgressChartsView.swift   # 1RM, PR, streak charts
│   ├── GoalsAndAchievementsView.swift # Goals + achievements tabs
│   └── WorkoutAIAnalysisView.swift # AI Coach dashboard
│
├── Helpers/
│   ├── HealthKitManager.swift      # Apple Health read/write
│   ├── WatchConnectivityManager.swift # WCSession for Apple Watch
│   ├── RenphoHealthManager.swift   # Renpho smart scale API
│   ├── NotificationManager.swift   # All local notifications
│   ├── CalorieBurnCalculator.swift # MET-based calorie estimation
│   ├── AIWorkoutAnalysisService.swift # On-device AI analysis engine
│   ├── ImportManager.swift         # Template/plan import from JSON/URL
│   ├── WorkoutDataExporter.swift   # JSON & CSV export
│   ├── UserSettings.swift          # @Observable settings (UserDefaults)
│   ├── MediaHelper.swift           # Image save/load/delete for exercise media
│   ├── YouTubeHelper.swift         # YouTube URL/ID parsing
│   ├── CachedAsyncImage.swift      # Image loading with 50MB mem / 500MB disk cache
│   ├── AppLogger.swift             # Centralized os_log logging
│   └── AppError.swift              # Typed error handling
│
├── WebView/
│   └── YouTubeWebView.swift        # WKWebView wrapper for YouTube embeds
│
├── Assets.xcassets/                # App icons, colors, images
└── Preview Content/                # SwiftUI preview assets
```

---

## 4. Data Model (Entity Relationship)

```
Exercise (1) ──────< ExerciseMedia (*)
    │
    │ (referenced by)
    │
    ├──< TemplateItem (*) >── WorkoutTemplate
    │
    ├──< SessionExercise (*) >── WorkoutSession
    │       │
    │       └──< SetEntry (*)
    │
    └──< PlanExerciseEntry (*) >── PlanDay >── PlanWeek >── WorkoutPlan

WorkoutSession (1) ──< AttendanceRecord (*)   (via sessionId string)

Standalone:
    PersonalRecord      — PR tracking per exercise
    WorkoutStats        — Aggregate stats per session/exercise
    WorkoutGoal         — User-defined goals
    Achievement         — Unlockable badges
```

### 4.1 Key Models

| Model | Key Fields | Purpose |
|-------|-----------|---------|
| **Exercise** | `name`, `primaryMuscle`, `equipment`, `instructions`, `exerciseType` (strength/cardio) | Exercise catalogue |
| **ExerciseMedia** | `type` (localImage/remoteImage/youtubeVideo), `value`, `order` | Media gallery per exercise |
| **WorkoutSession** | `date`, `duration`, `isFinished`, `completedAt`, `estimatedCaloriesBurned` | A single workout |
| **SessionExercise** | `order`, `supersetGroupID`, `exerciseNotes` | Links exercise to session with ordering |
| **SetEntry** | `setNumber`, `reps`, `weight`, `setType` (warmup/working/dropset/failure), `rpe`, `durationSeconds`, `cardioLevel`, `completedAt` | Individual set log |
| **WorkoutTemplate** | `title`, `notes` → `items: [TemplateItem]` | Reusable workout blueprint |
| **WorkoutPlan** | `title`, `goal`, `expertise`, `duration`, `isActive` → `weeks: [PlanWeek]` | Periodized training plan |
| **PlanWeek** → **PlanDay** → **PlanExerciseEntry** | Hierarchical plan structure | Weekly/daily exercise prescription |
| **AttendanceRecord** | `date`, `isAttended`, `sessionId`, `duration`, `notes` | Gym check-in log |
| **PersonalRecord** | `exerciseId`, `maxWeight`, `maxReps`, `achievedDate` | PR tracking |
| **WorkoutGoal** | `type`, `targetValue`, `currentValue`, `status`, `deadline` | User fitness goals |
| **Achievement** | `title`, `detail`, `earnedDate`, `icon` | Unlockable badges |

---

## 5. Feature Breakdown

### 5.1 Today Dashboard (`TodayView`)
- Time-of-day greeting with emoji
- Daily stats: sets, volume, calories, duration
- Weekly progress ring (workouts completed vs. goal)
- Current workout streak counter
- Active plan summary card
- Active (in-progress) session banner
- Quick-start workout buttons (empty or from template)
- Recent templates carousel
- Motivational quote footer (rotates daily)

### 5.2 Active Workout Session (`ActiveSessionView`)
- **Live timer** — elapsed time counting up, persisted on background/dismiss
- **Health sync status banner** — Apple Health and Apple Watch connection indicators
- **Real-time calorie estimation** — MET × bodyweight × duration
- **Per-exercise sections** with:
  - Start/In Progress toggle with exercise preview (GIF + instructions)
  - Set rows: weight, reps, set type (warmup/working/dropset/failure), RPE
  - Cardio sets: duration (MM:SS), effort level (1–10)
  - Done button per set with haptic feedback and notification
  - Progressive overload hints: estimated 1RM (Epley formula) and suggested next weight
  - Superset grouping support
- **Inline rest timer** — circular countdown with skip button, progress ring, background notification
- **Plate calculator** — accessible from toolbar during workout
- **Add/remove exercises** dynamically during session
- **Finish workflow** — saves duration, calories, attendance record; syncs to Health & Watch
- **Cancel/discard** — with confirmation dialog if exercises have been logged

### 5.3 Exercise Library (`ExercisesView`)
- 100+ seeded exercises across all muscle groups
- Search and filter by name
- Strength and Cardio type badges
- Animated GIF demonstrations for each exercise
- YouTube video links
- Remote image gallery
- Create custom exercises with media attachments
- Per-exercise stats: volume history, 1RM progression, usage frequency

### 5.4 Workout Templates (`TemplatesView`)
- Create templates with ordered exercises, default sets/reps
- Start a new session from any template (pre-populates exercises)
- Import templates from JSON URL or built-in presets (5-day split included)

### 5.5 Workout Plans (`WorkoutPlansView`)
- 8 pre-built periodized plans:
  - Beginner: Overall Fitness (12W), Weight Loss (8W), Endurance (6W)
  - Intermediate: Strength (12W), Hypertrophy (6M), Flexibility (8W)
  - Advanced: Body Recomp (6M), Athletic Performance (9M)
- Organized by goal, expertise level, and duration
- Weekly and daily exercise prescriptions with sets/reps
- Activate a plan to track progress week-by-week
- Progress percentage and current week indicator
- Create custom plans

### 5.6 Workout History (`HistoryView`)
- Chronological list of all completed sessions
- Session detail view: exercises, sets, volume, duration, calories
- Edit completed sessions within 48-hour window
- Delete sessions

### 5.7 AI Coach (`WorkoutAIAnalysisView`)
- On-device analysis using `NaturalLanguage` framework
- **Insights** across categories: Volume, Frequency, Balance, Recovery, Progression, Streak
- **Recovery Score** (0–100) with contributing factors
- **Deload Recommendation** — detects overtraining patterns and suggests deload periods
- **Suggestions** — personalized workout recommendations
- **Summary text** — compatible with Apple Intelligence Writing Tools
- Overall workout score with color-coded gauge

### 5.8 Analytics (`AdvancedAnalyticsView`)
- Time range filters: 1W, 1M, 3M, All
- Volume over time chart (Swift Charts)
- Muscle group distribution pie chart
- Top exercises by volume
- Calories burned trend
- Duration trends
- Workout frequency heatmap

### 5.9 Progress Charts (`ProgressChartsView`)
- Volume progression line charts
- Estimated 1RM tracking per exercise
- Personal records timeline
- Workout streak visualization
- Exercise-specific filtering

### 5.10 Goals & Achievements (`GoalsAndAchievementsView`)
- **Goal types**: weekly frequency, total volume, exercise weight, exercise reps, streak, bodyweight, calories burned
- Goal progress bars with status (active/completed/failed/paused)
- **Achievement system**: unlockable badges for milestones (first workout, streak records, volume milestones, etc.)
- Achievement unlock notifications

### 5.11 Gym Attendance Tracker (`GymTrackerView`)
- Calendar view with attendance dots
- Manual check-in with workout type (Strength, Cardio, HIIT, Yoga, Sports, Recovery)
- Mood tracking per session (Excellent → Terrible with emoji)
- Monthly stats and current streak
- Notes per attendance entry

### 5.12 Settings (`SettingsView`)
- **Units**: kg/lb, km/miles, weight increment
- **Body**: bodyweight input, show in stats toggle
- **Workout**: rest timer duration (10–600s), haptic feedback, rest timer sound
- **Notifications**: permission status, set completion alerts, daily workout reminders (time + weekday picker), inactivity reminders
- **Appearance**: system/light/dark theme
- **Calendar**: week start day
- **Data**: export (JSON/CSV), reset settings
- **Info**: app version, about

### 5.13 Plate Calculator (`PlateCalculatorView`)
- Unit toggle (kg/lb)
- Bar weight selection (10/15/20/25 kg or 25/35/45/55 lb)
- Target weight input with ±2.5/5/10 quick buttons
- Greedy plate distribution algorithm (heaviest first)
- IWF/IPF color-coded plate visualization
- Visual barbell representation
- Closest achievable weight alert

### 5.14 Data Export (`WorkoutDataExporter`)
- **JSON**: full workout history with exercises, sets, metadata (ISO 8601 dates, pretty printed)
- **CSV**: spreadsheet-friendly format with Date, Exercise, Muscle, Set, Weight, Reps columns
- Shared via iOS share sheet

---

## 6. App Flow & Navigation

### 6.1 Navigation Architecture

The app uses `NavigationSplitView` with a sidebar for iPad/Mac and collapses to a tab-like list on iPhone.

```
┌─ NavigationSplitView ──────────────────────────────────────────────┐
│                                                                     │
│  SIDEBAR                          DETAIL                            │
│  ──────                           ──────                            │
│  ☀️  Today          ──────────>   TodayView                         │
│  📋 Plans           ──────────>   WorkoutPlansView                  │
│  ▦  Templates       ──────────>   TemplatesView                     │
│  📅 History         ──────────>   HistoryView                       │
│  🏋️ Exercises       ──────────>   ExercisesView                     │
│  ── Tracking ──                                                     │
│  💪 Gym Tracker     ──────────>   GymTrackerView                    │
│  📊 Analytics       ──────────>   AdvancedAnalyticsView             │
│  📈 Progress        ──────────>   ProgressChartsView                │
│  🎯 Goals           ──────────>   GoalsAndAchievementsView          │
│  ── Intelligence ──                                                 │
│  🧠 AI Coach        ──────────>   WorkoutAIAnalysisView             │
│  ──                                                                 │
│  ⚙️  Settings        ──────────>   SettingsView                      │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘
```

### 6.2 Workout Session Flow

```
TodayView
  │
  ├── "Start Empty Workout" ──> Creates WorkoutSession ──> ActiveSessionView
  │
  └── "From Template" ──> TemplatePickerSheet ──> Creates session with
                          pre-populated exercises ──> ActiveSessionView

ActiveSessionView
  │
  ├── Add Exercise ──> ExercisePickerForSession (sheet)
  │                      └── Select exercise ──> Creates SessionExercise + default SetEntry
  │
  ├── Per Exercise:
  │     ├── "Start [Exercise]" ──> (optional) ExercisePreviewSheet (GIF + instructions)
  │     │                           └── "Start" callback ──> marks exercise as in-progress
  │     ├── Set Rows:
  │     │     ├── Edit weight / reps / set type
  │     │     └── "Done" ──> marks set complete, triggers rest timer, haptic + notification
  │     ├── Rest Timer (inline banner):
  │     │     ├── Countdown with circular progress ring
  │     │     ├── Background notification if app is backgrounded
  │     │     └── "Skip" to dismiss early
  │     ├── "Add Set" ──> copies previous set values
  │     └── "Done" (exercise) ──> stops rest timer
  │
  ├── Plate Calculator (toolbar) ──> PlateCalculatorView (sheet)
  │
  ├── "Finish Workout" ──> Confirmation dialog
  │     ├── Stops timer, saves duration
  │     ├── Calculates final calorie burn (MET-based, per-set)
  │     ├── Creates AttendanceRecord
  │     ├── Syncs to Apple Health (if authorized)
  │     ├── Sends summary to Apple Watch (if reachable)
  │     ├── Reschedules inactivity reminder
  │     └── Dismisses view
  │
  └── "Cancel" ──> Confirmation if exercises exist
        └── Deletes session ──> Dismisses view
```

### 6.3 Data Lifecycle

```
Launch
  │
  ├── FitSyncApp.init()
  │     └── Creates ModelContainer with schema for all 13+ model types
  │         └── If migration fails: deletes old store, recreates fresh
  │
  ├── FitSyncApp.body.task
  │     ├── SeedData.insertIfNeeded() ──> Populates exercises (backfill mode)
  │     ├── NotificationManager.requestPermission()
  │     ├── NotificationManager.reapplyReminderIfNeeded()
  │     └── NotificationManager.scheduleInactivityReminder()
  │
  └── RootView ──> TodayView (default selection)
```

---

## 7. Service Layer (Managers & Helpers)

### 7.1 HealthKitManager

| Method | Description |
|--------|-------------|
| `setup()` | Requests HealthKit authorization for workouts, body mass, active energy, heart rate |
| `saveWorkout(date:duration:calories:exerciseCount:totalVolume:)` | Saves `HKWorkout` with FitSync metadata |
| `fetchWeightData(completion:)` | Retrieves last 3 months of body weight samples |

**Entitlements required**: `com.apple.developer.healthkit`, `com.apple.developer.healthkit.background-delivery`

### 7.2 WatchConnectivityManager

| Method | Description |
|--------|-------------|
| `setup()` | Activates `WCSession` |
| `sendActiveWorkout(duration:exerciseCount:totalVolume:totalSets:estimatedCalories:)` | Sends workout summary message to paired Apple Watch |

### 7.3 NotificationManager

| Feature | Notification ID |
|---------|----------------|
| Rest timer complete | `rest_timer` |
| Set completion celebration | `set_done_{N}_{UUID}` |
| Daily workout reminder | `workout_reminder_day_{1-7}` |
| Weekly summary | `weekly_summary` |
| Inactivity nudge | `inactivity_reminder` |

### 7.4 CalorieBurnCalculator

- Uses **MET (Metabolic Equivalent of Task)** values from the Compendium of Physical Activities
- Maps exercise names to MET values via keyword matching (e.g., "deadlift" → 6.0 MET)
- **Strength formula**: `MET × bodyweight(kg) × (reps × 3s / 3600) × loadFactor`
- **Cardio formula**: `MET × bodyweight(kg) × (durationSeconds / 3600)`
- Adds passive burn for rest periods (~60% of session time at 1.2 MET)
- Quick estimate for live display: `5.0 × bodyweight × hours`

### 7.5 AIWorkoutAnalysisService

- Uses `NaturalLanguage` framework for on-device text analysis
- Generates `AIAnalysisReport` containing:
  - Workout insights (volume, frequency, balance, recovery, progression, streak)
  - Workout suggestions (personalized recommendations)
  - Recovery score (0–100 with contributing factors)
  - Deload recommendation (detects overtraining)
  - Summary text (Apple Intelligence Writing Tools compatible)

### 7.6 ImportManager

- Imports workout templates from JSON URLs or built-in presets
- Includes a pre-configured 5-day split (Chest/Back/Legs/Shoulders/Cardio)
- `RemotePlan` / `RemoteExercise` Codable structures

### 7.7 WorkoutDataExporter

- **JSON export**: `ExportedData` → `ExportedWorkoutSession` → `ExportedSessionExercise` → `ExportedSetEntry`
- **CSV export**: flat table with Date, Workout, Exercise, Muscle, Equipment, Set, Weight, Reps, Notes, Duration
- Files written to temp directory and shared via `UIActivityViewController`

### 7.8 UserSettings

All preferences are stored in `UserDefaults` and exposed through an `@Observable` singleton:

| Setting | Default | Options |
|---------|---------|---------|
| Weight unit | `kg` | kg, lb |
| Distance unit | `km` | km, miles |
| App theme | `system` | system, light, dark |
| Rest timer duration | `90s` | 10–600s |
| Rest timer sound | `true` | — |
| Haptic feedback | `true` | — |
| Set completion notifications | `true` | — |
| Weight increment | `2.5` | any decimal |
| Bodyweight | `0` (unset) | any decimal |
| Week start day | `2` (Monday) | 1 (Sun) – 7 (Sat) |

---

## 8. Seed Data & Default Content

On first launch (and as a backfill on subsequent launches), `SeedData.insertIfNeeded()` populates:

- **100+ exercises** across muscle groups: Chest, Back, Shoulders, Biceps, Triceps, Quadriceps, Hamstrings, Calves, Core, Cardio
- Each exercise includes:
  - Name, primary muscle, equipment, detailed instructions
  - YouTube video ID for demonstration
  - Remote image URL (Unsplash)
  - Local GIF filename (animated demonstrations stored in `exercise_gifs/`)
- **Cardio detection** — exercises are tagged as cardio based on a predefined name set

### Exercise GIF Assets

The `exercise_gifs/` directory contains animated GIF demonstrations for all exercises. These are referenced by `ExerciseMedia` entries with `type: .localImage`.

---

## 9. Workspace Setup (For New Developers)

### 9.1 Prerequisites

| Requirement | Minimum Version |
|-------------|-----------------|
| **macOS** | 14.0 (Sonoma) or later |
| **Xcode** | 15.0 or later |
| **iOS SDK** | 17.0 or later |
| **Swift** | 5.9+ |
| **Apple Developer Account** | Free (simulator) or Paid ($99/yr for device) |

### 9.2 System Setup

1. **Install Xcode** from the [Mac App Store](https://apps.apple.com/app/xcode/id497799835) or [Apple Developer Downloads](https://developer.apple.com/download/applications/).

2. **Install Command Line Tools** (if not already present):
   ```bash
   xcode-select --install
   ```

3. **Accept Xcode license**:
   ```bash
   sudo xcodebuild -license accept
   ```

4. **Verify installation**:
   ```bash
   xcodebuild -version
   # Expected: Xcode 15.x or 16.x
   # Build version 15Xyz
   ```

---

## 10. Building & Running

### 10.1 Open the Project

```bash
cd /path/to/GYM
open GYM.xcodeproj
```

Or double-click `GYM.xcodeproj` in Finder.

### 10.2 Select a Scheme & Destination

1. In Xcode, ensure the **GYM** scheme is selected in the toolbar.
2. Choose a destination:
   - **iPhone Simulator** (e.g., iPhone 15 Pro) for quick testing
   - **Physical device** (see [Section 11](#11-installing-on-a-physical-device))

### 10.3 Build & Run

- Press **⌘R** (or **Product → Run**)
- First build will compile all Swift files and link frameworks
- The app will launch in the selected simulator or device

### 10.4 Build from Command Line

```bash
# Build for simulator
xcodebuild -project GYM.xcodeproj \
  -scheme GYM \
  -destination 'platform=iOS Simulator,name=iPhone 15 Pro' \
  -configuration Debug \
  build

# Build for device (requires signing)
xcodebuild -project GYM.xcodeproj \
  -scheme GYM \
  -destination 'generic/platform=iOS' \
  -configuration Release \
  build
```

### 10.5 Clean Build

If you encounter build issues:

```bash
# From Xcode: Product → Clean Build Folder (⇧⌘K)
# Or from terminal:
xcodebuild -project GYM.xcodeproj -scheme GYM clean
```

---

## 11. Installing on a Physical Device

### 11.1 Free Developer Account (Limited)

With a free Apple ID, you can deploy to your own device with some limitations:
- App expires after 7 days (must re-install)
- Limited to 3 apps at a time
- No push notifications, CloudKit, or App Store distribution

**Steps:**

1. **Add your Apple ID to Xcode**:
   - Xcode → Settings → Accounts → `+` → Apple ID
   - Sign in with your Apple ID

2. **Set the development team**:
   - Select the **GYM** project in the navigator
   - Select the **GYM** target
   - Go to **Signing & Capabilities** tab
   - Check **Automatically manage signing**
   - Select your **Personal Team** from the Team dropdown

3. **Change the Bundle Identifier** (must be unique):
   - In Signing & Capabilities, change `Bundle Identifier` to something unique:
     ```
     com.yourname.fitsync
     ```

4. **Connect your iPhone** via USB cable

5. **Trust the device** (first time only):
   - On your iPhone: Settings → General → VPN & Device Management → Trust your developer profile

6. **Select your device** as the build destination in Xcode toolbar

7. **Press ⌘R** to build and install

### 11.2 Paid Developer Account ($99/year)

With a paid account, you get:
- Apps persist indefinitely
- HealthKit entitlements work fully
- TestFlight distribution
- App Store publishing

**Steps are the same as above**, except:
- Your signing certificate is valid for 1 year
- You can create provisioning profiles for HealthKit capability
- No 7-day expiry

### 11.3 HealthKit Setup on Device

HealthKit requires a **real device** (not simulator). After installing:

1. Launch the app on your iPhone
2. The app will request HealthKit permissions on first use
3. Grant access to: Workouts, Body Mass, Active Energy, Heart Rate
4. Verify in **Apple Health app** → Browse → Activity → FitSync data appears

### 11.4 Troubleshooting Device Installation

| Issue | Solution |
|-------|----------|
| "Untrusted Developer" | iPhone → Settings → General → VPN & Device Management → Trust |
| "Could not launch" | Ensure device is unlocked and on the same network |
| "No signing identity" | Add Apple ID in Xcode → Settings → Accounts |
| "Failed to register bundle identifier" | Change the Bundle ID to a unique value |
| "Device is locked" | Unlock your iPhone before building |
| HealthKit not available | HealthKit only works on real devices, not simulators |

---

## 12. Cloning the Repo & Getting Started

### 12.1 Clone

```bash
git clone https://github.com/YOUR_USERNAME/GYM.git
cd GYM
```

### 12.2 Open in Xcode

```bash
open GYM.xcodeproj
```

### 12.3 Configure Signing

1. Go to **GYM target → Signing & Capabilities**
2. Select your development team
3. Change the Bundle ID to something unique (e.g., `com.yourname.fitsync`)

### 12.4 First Run Checklist

- [ ] Xcode 15+ installed
- [ ] iOS 17+ simulator or device selected
- [ ] Signing configured with your team
- [ ] Bundle ID changed to unique value
- [ ] Build succeeds (⌘B)
- [ ] App launches (⌘R)
- [ ] Exercise library loads with 100+ exercises
- [ ] GIF animations display in exercise previews
- [ ] Start a test workout and verify timer works

### 12.5 No External Dependencies

This project has **zero third-party dependencies**. It uses only Apple frameworks:
- `SwiftUI` — UI
- `SwiftData` — Persistence
- `Charts` — Analytics charts
- `HealthKit` — Health data
- `WatchConnectivity` — Apple Watch
- `NaturalLanguage` — AI analysis
- `AudioToolbox` — Sound effects
- `UserNotifications` — Local notifications
- `WebKit` — YouTube embeds

No CocoaPods, SPM packages, or Carthage setup required.

---

## 13. Configuration & Entitlements

### 13.1 Entitlements (`GYM.entitlements`)

```xml
<dict>
    <key>com.apple.developer.healthkit</key>
    <true/>
    <key>com.apple.developer.healthkit.access</key>
    <array/>
    <key>com.apple.developer.healthkit.background-delivery</key>
    <true/>
</dict>
```

### 13.2 Info.plist Keys (Required)

Ensure these keys are set in the target's Info.plist or Build Settings:

| Key | Description |
|-----|-------------|
| `NSHealthShareUsageDescription` | "FitSync reads your weight and workout data to provide analytics." |
| `NSHealthUpdateUsageDescription` | "FitSync saves your workouts and calories to Apple Health." |

### 13.3 SwiftData Schema

The `ModelContainer` is initialized with these model types:

```swift
Schema([
    Exercise.self,
    ExerciseMedia.self,
    WorkoutTemplate.self,
    TemplateItem.self,
    WorkoutSession.self,
    SessionExercise.self,
    SetEntry.self,
    AttendanceRecord.self,
    PersonalRecord.self,
    WorkoutStats.self,
    WorkoutGoal.self,
    Achievement.self,
    WorkoutPlan.self,
    PlanWeek.self,
    PlanDay.self,
    PlanExerciseEntry.self
])
```

If you add new `@Model` classes or modify properties, SwiftData attempts automatic migration. If migration fails, the app deletes and recreates the store (development behavior — change for production).

---

## 14. Testing Guide

### 14.1 Manual Testing Checklist

#### Workout Flow
- [ ] Start empty workout → timer starts
- [ ] Add exercise → appears in list
- [ ] Start exercise → shows "In Progress"
- [ ] Edit weight and reps in set row
- [ ] Mark set as done → haptic + notification + rest timer starts
- [ ] Rest timer counts down → rings alarm → auto-dismisses
- [ ] Skip rest timer works
- [ ] Add additional sets → copies previous values
- [ ] Change set type (warmup/working/dropset/failure)
- [ ] Add multiple exercises
- [ ] Finish workout → session saved in History
- [ ] Cancel workout → session deleted

#### Cardio Exercises
- [ ] Add cardio exercise → shows duration + level controls
- [ ] Edit duration in MM:SS format
- [ ] Adjust effort level stepper (1–10)

#### Templates
- [ ] Create template with exercises
- [ ] Start workout from template → exercises pre-populated
- [ ] Import preset plan

#### Plans
- [ ] Browse default plans by goal/expertise
- [ ] View plan detail → weeks → days → exercises
- [ ] Activate a plan
- [ ] Verify progress tracking

#### Analytics
- [ ] Complete multiple workouts
- [ ] View analytics → charts render correctly
- [ ] Filter by time range (1W/1M/3M/All)
- [ ] Progress charts show volume and 1RM trends

#### Settings
- [ ] Switch weight unit → all views update
- [ ] Change rest timer duration → reflected in workout
- [ ] Toggle haptic/sound feedback
- [ ] Export data → share sheet appears
- [ ] Reset settings → defaults restored

### 14.2 Simulator Limitations

| Feature | Simulator | Device |
|---------|-----------|--------|
| HealthKit | ❌ Not available | ✅ Full support |
| Apple Watch | ❌ No WCSession | ✅ Requires paired watch |
| Haptic feedback | ❌ No haptics | ✅ Full support |
| Push notifications | ⚠️ Local only | ✅ Full support |
| Workout session | ✅ Works | ✅ Works |
| GIF animations | ✅ Works | ✅ Works |
| Camera (for exercise media) | ❌ No camera | ✅ Works |

---

## 15. Coding Conventions & Style Guide

### 15.1 Swift Conventions

- **Naming**: camelCase for variables/functions, PascalCase for types
- **Access control**: `private` by default, expose only what's needed
- **Views**: one view per file, nested private subviews are fine
- **Models**: `@Model final class` with explicit `init()`
- **Enums**: raw-value backed (`String` or `Int`) for persistence

### 15.2 SwiftUI Patterns

```swift
// Use @Query for SwiftData fetches in views
@Query(sort: \Exercise.name) private var exercises: [Exercise]

// Use @Bindable for mutable model bindings
@Bindable var session: WorkoutSession

// Use @State for local view state
@State private var showingSheet = false

// Use @Environment for context and dismiss
@Environment(\.modelContext) private var context
@Environment(\.dismiss) private var dismiss
```

### 15.3 File Organization

```swift
struct MyView: View {
    // 1. Properties (@Query, @State, @Environment, etc.)
    // 2. Computed properties
    // 3. body
    // 4. Subview builders (@ViewBuilder)
    // 5. MARK: – Actions (private functions)
}
```

### 15.4 Commits

- Use descriptive commit messages
- Group related changes (model + view + helper)
- Test before committing

---

## 16. Known Limitations & Future Roadmap

### 16.1 Current Limitations

| Limitation | Detail |
|-----------|--------|
| No CloudKit sync | Data is local-only; no cross-device sync |
| No Apple Watch app | Watch receives data but has no standalone app |
| Schema migration | Destructive migration in development (delete and recreate) |
| Renpho integration | API-based; requires valid API key (not bundled) |
| Offline only | No server-side backend or user accounts |

### 16.2 Potential Improvements

- [ ] **iCloud sync** via CloudKit for cross-device data
- [ ] **Apple Watch companion app** with standalone workout tracking
- [ ] **Proper schema migration** with `SchemaMigrationPlan` for production releases
- [ ] **Widgets** (Lock Screen, Home Screen) for quick stats
- [ ] **Live Activity** during active workouts (Dynamic Island)
- [ ] **Siri Shortcuts** for starting workouts by voice
- [ ] **Social features** — share workouts, challenge friends
- [ ] **Barcode/QR scanner** for gym equipment identification
- [ ] **Body measurement tracking** with photos
- [ ] **Custom exercise categories** and muscle groups
- [ ] **Workout sharing** via deep links
- [ ] **Localization** (multi-language support)
- [ ] **Unit tests** and **UI tests** with XCTest
- [ ] **Accessibility audit** — VoiceOver, Dynamic Type support

---

## 17. Troubleshooting

### 17.1 Build Errors

| Error | Solution |
|-------|----------|
| "Cannot find type 'X' in scope" | Ensure all model files are added to the target. Check Target Membership. |
| "Failed to initialize ModelContainer" | Delete app from simulator (or device) to clear corrupt store. |
| SwiftData migration crash | The app auto-handles this by deleting the store. If it persists, clean build folder (⇧⌘K). |
| "Signing requires a development team" | Set team in Signing & Capabilities. |
| "Module 'Charts' not found" | Ensure deployment target is iOS 16+ (Charts requires iOS 16). |
| "Module 'HealthKit' not found" | HealthKit is only available on iOS, not macOS. Ensure platform is iOS. |

### 17.2 Runtime Issues

| Issue | Solution |
|-------|----------|
| Exercises don't appear | Delete and reinstall app — `SeedData` runs on fresh database. |
| GIF animations don't load | Verify `exercise_gifs/` folder is included in the app bundle. |
| HealthKit permission denied | Go to iPhone Settings → Health → Data Access → FitSync → enable permissions. |
| Rest timer notification doesn't fire | Ensure notification permission is granted. Check Settings → Notifications → FitSync. |
| Data export empty | Ensure you have completed (finished) workout sessions. |
| Apple Watch not showing | Verify Watch is paired and WCSession is supported. |

### 17.3 Data Recovery

If the database gets corrupted:

1. **Simulator**: Delete the app from the simulator
2. **Device**: Delete and reinstall the app
3. **Export first**: Use Settings → Export Data before deleting if possible

The database is stored at the default SwiftData location:
```
~/Library/Containers/<BundleID>/Data/Library/Application Support/default.store
```

---

## 18. Contributing

### 18.1 Getting Started

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/my-feature`
3. Make your changes
4. Test thoroughly (see [Section 14](#14-testing-guide))
5. Commit with clear messages
6. Push to your fork
7. Open a Pull Request

### 18.2 Code Review Checklist

- [ ] Code compiles without warnings
- [ ] New views follow the existing MVVM pattern
- [ ] New models are added to the `Schema` in `GYMApp.swift`
- [ ] SwiftData relationships use appropriate `deleteRule`
- [ ] No force unwraps (`!`) except for well-known system APIs
- [ ] Accessibility labels on interactive elements
- [ ] Comments on complex logic

---

## 19. License

This project is for educational and personal use. See the LICENSE file for details.

---

## Quick Reference Card

| Action | How |
|--------|-----|
| **Start workout** | Today → Start Empty or From Template |
| **Log a set** | Tap exercise → Enter weight/reps → Tap "Done" |
| **View analytics** | Sidebar → Analytics or Progress |
| **Export data** | Settings → Export Data → Choose JSON or CSV |
| **Change units** | Settings → Weight Unit → kg or lb |
| **Plate calculator** | During workout → tap ⚖️ in toolbar |
| **AI analysis** | Sidebar → AI Coach → Analyse |
| **Set goal** | Sidebar → Goals → tap `+` |

---

*Last updated: April 4, 2026*
