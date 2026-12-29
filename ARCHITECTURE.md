# Architecture & Integration Diagram

## Exercise identity invariant

This rule is permanent and mandatory for all developers and AI coding agents.

Each genuinely distinct exercise has one canonical record. Multiple aliases may resolve to that record’s ID. An exercise family groups related variations that each retain their own canonical ID. Family membership alone never justifies merging records.

Workout plans, templates, workout logs, imports, analytics and synchronization must use canonical exercise IDs. Resolve legacy names, aliases and redirects to the canonical record before linking or aggregating data. Preserve existing SwiftData IDs and published library UUIDs as described in the [registry contract](Documentation/EXERCISE_CANONICAL_REGISTRY.md). Leave ambiguous matches for review.

Every creation path, including seeding, library installation, manual entry and import, must use the centralized `ExerciseRegistry` and existing duplicate validation before saving. Reuse a confirmed match. Never introduce a parallel registry or independent matching rules.

Automated validation must block library updates that violate these rules. Follow the [library maintenance workflow](Documentation/WORKOUT_LIBRARY_EXPANSION.md#content-maintenance) and extend the existing validator and registry tests for any uncovered cases before accepting an update.

## 🏗️ System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        GYM APP                                   │
│  (SwiftUI + SwiftData)                                          │
└─────────────────────────────────────────────────────────────────┘
                              │
                ┌─────────────┼─────────────┐
                │             │             │
        ┌───────▼────────┐   │   ┌────────▼──────────┐
        │ RootView       │   │   │ ActiveSessionView │
        │ (Navigation)   │   │   │ (Workout)         │
        └────────────────┘   │   └────────┬───────────┘
                             │            │
            ┌────────────────┘            └──────┐
            │                                     │
    ┌───────▼──────────┐            ┌────────────▼────────┐
    │ AttendanceCalendar          Session Managers       │
    │ - Calendar view │            │ - HealthKitManager │
    │ - Streak track  │            │ - WatchConnManager │
    │ - Statistics    │            │ - RenphoManager    │
    └─────────────────┘            └────────────────────┘
                                            │
            ┌───────────────────────────────┼───────────────────────────┐
            │                               │                           │
    ┌───────▼──────────┐    ┌──────────────▼──────┐    ┌──────────────▼───┐
    │  Apple Health    │    │  Apple Watch        │    │  Renpho API      │
    │  - Workouts      │    │  - Real-time sync   │    │  - Weight sync   │
    │  - Calories      │    │  - Duration         │    │  - History       │
    │  - Volume data   │    │  - Exercise count   │    │  - BMI           │
    └──────────────────┘    └─────────────────────┘    └──────────────────┘

    ┌───────────────────────────────────────────────────────┐
    │            Local SwiftData Database                   │
    │  - AttendanceRecords                                 │
    │  - WorkoutSessions                                   │
    │  - Exercises                                         │
    │  - Templates                                         │
    └───────────────────────────────────────────────────────┘
```

---

## 📊 Data Flow Architecture

### Workout Completion Flow
```
┌────────────────────────────────────────────────────────────┐
│                   User Taps "Finish"                       │
└────────────────────────┬─────────────────────────────────────┘
                         │
        ┌────────────────▼────────────────┐
        │ ActiveSessionView               │
        │ - Capture workout data          │
        │ - Calculate calories            │
        │ - Prepare sync package          │
        └────────────┬───────────────────┘
                     │
    ┌────────────────┼────────────────┐
    │                │                │
    ▼                ▼                ▼
┌──────────────┐ ┌──────────────┐ ┌──────────────┐
│ Local DB     │ │ Apple Health │ │ Apple Watch  │
│ Save session │ │ Sync workout │ │ Send data    │
└──────────────┘ └──────────────┘ └──────────────┘
    │                │                │
    └────────────────┼────────────────┘
                     │
        ┌────────────▼────────────────┐
        │ AttendanceRecord            │
        │ - Create record             │
        │ - Store metadata            │
        │ - Update streaks            │
        └────────────┬────────────────┘
                     │
        ┌────────────▼────────────────┐
        │ UI Updates                  │
        │ - Show confirmation         │
        │ - Dismiss view              │
        │ - Refresh calendar          │
        └────────────────────────────┘
```

### Health Sync Flow
```
┌──────────────────────────────────┐
│ HealthKitManager.shared          │
└────────────┬─────────────────────┘
             │
    ┌────────▼────────┐
    │ Check Auth      │
    │ Status          │
    └────────┬────────┘
             │
    ┌────────▼────────────────┐
    │ Is Authorized?          │
    ├─ Yes ──────┐            │
    │            │ No         │
    │            ▼            ▼
    │      ┌─────────┐  ┌──────────────┐
    │      │ Format  │  │ Log Error    │
    │      │ Data    │  │ Update UI    │
    │      └─────┬───┘  └──────────────┘
    │            │
    │    ┌───────▼────────┐
    │    │ Send to Health │
    │    │ API            │
    │    └───────┬────────┘
    │            │
    │    ┌───────▼────────┐
    │    │ Handle Result  │
    │    ├─ Success ─┐    │
    │    │           │    │
    │    │   ┌───────▼──┐ │
    │    │   │ Update   │ │
    │    │   │ Cache    │ │
    │    │   └──────────┘ │
    │    │                │
    │    │   ┌────────┐   │
    │    │   │ Failure│   │
    │    │   └────┬───┘   │
    │    │        │       │
    │    │ ┌──────▼─────┐ │
    │    │ │ Show Error │ │
    │    │ │ Message    │ │
    │    │ └────────────┘ │
    │    └────────────────┘
    │
    └────────────────────────
```

### Analytics Data Processing
```
┌──────────────────────────┐
│ User Views Analytics     │
└────────────┬─────────────┘
             │
    ┌────────▼──────────────┐
    │ Filter by Date Range  │
    │ - Last week/month/3mo │
    └────────┬──────────────┘
             │
    ┌────────▼──────────────┐
    │ Query Sessions        │
    │ From SwiftData        │
    └────────┬──────────────┘
             │
    ┌────────▼──────────────────┐
    │ Process Data              │
    ├─ Volume calculation ──┐   │
    │                       │   │
    │  ┌──────────────────┐ │   │
    │  │ Group by date    │ │   │
    │  │ Sum volumes      │ │   │
    │  │ Calculate trends │ │   │
    │  └──────────────────┘ │   │
    │                       │   │
    ├─ Strength analysis ──┐    │
    │                      │    │
    │  ┌──────────────────┐    │
    │  │ Find max weights │     │
    │  │ Track progression│     │
    │  │ Calculate deltas │     │
    │  └──────────────────┘     │
    │                           │
    └────────┬──────────────────┘
             │
    ┌────────▼──────────────┐
    │ Render Charts         │
    │ - Volume trend        │
    │ - Strength progress   │
    │ - Consistency         │
    └────────┬──────────────┘
             │
    ┌────────▼──────────────┐
    │ Display to User       │
    └──────────────────────┘
```

---

## 🔄 Integration Points

### Apple Health Integration
```
┌─────────────────────────────────┐
│ iOS Health App                  │
│ - Workouts                      │
│ - Body Mass                     │
│ - Active Energy                 │
│ - Heart Rate                    │
└──────────────▲──────────────────┘
               │
        ┌──────┴──────┐
        │ HealthKit   │
        │ Framework   │
        └──────▲──────┘
               │
    ┌──────────┴─────────┐
    │                    │
    ┌─────────▼───┐ ┌────▼─────────┐
    │ Save        │ │ Query        │
    │ Workouts    │ │ Weight Data  │
    │ Calories    │ │ History      │
    └─────────────┘ └──────────────┘
         ▲                  ▲
         │                  │
         └──────────┬───────┘
                    │
         ┌──────────▼─────────────┐
         │ HealthKitManager      │
         │ - Singleton pattern   │
         │ - Async operations    │
         │ - Error handling      │
         └──────────────────────┘
```

### Apple Watch Integration
```
┌──────────────────────────┐
│ Apple Watch              │
│ - Workout App            │
│ - Display metrics        │
│ - Health app integration │
└───────────────▲──────────┘
                │
        ┌───────┴────────┐
        │ WatchConnectivity
        │ Framework      │
        └───────▲────────┘
                │
    ┌───────────┴────────────────┐
    │                            │
    ┌─────────▼──┐      ┌────────▼──────┐
    │ Send Data  │      │ Receive Status│
    │ - Duration │      │ - Reachable?  │
    │ - Exercises│      │ - Activated?  │
    │ - Volume   │      │ - Connected?  │
    └────────────┘      └───────────────┘
         ▲                       ▲
         │                       │
         └───────────┬───────────┘
                     │
        ┌────────────▼─────────────┐
        │ WatchConnectivityManager │
        │ - Session management    │
        │ - Message handling      │
        │ - Error recovery        │
        └────────────────────────┘
```

### Renpho API Integration
```
┌──────────────────────────┐
│ Renpho Smart Scale       │
│ - Cloud storage          │
│ - Weight database        │
│ - User history           │
└───────────────▲──────────┘
                │
        ┌───────┴─────────┐
        │ HTTPS API       │
        │ REST endpoints  │
        └───────▲─────────┘
                │
    ┌───────────┴──────────────┐
    │                          │
    ┌─────────▼─┐     ┌────────▼──────┐
    │ POST      │     │ GET            │
    │ Sync      │     │ Fetch          │
    │ Weight    │     │ History        │
    │ Data      │     │ (3 months)     │
    └───────────┘     └────────────────┘
         ▲                     ▲
         │                     │
         └──────────┬──────────┘
                    │
        ┌───────────▼──────────────┐
        │ RenphoHealthManager      │
        │ - API credential store   │
        │ - Request formatting     │
        │ - Response parsing       │
        │ - Error handling         │
        └────────────────────────┘
```

---

## 📂 Data Model Relationships

```
┌──────────────────┐
│ WorkoutSession   │
├──────────────────┤
│ - id             │
│ - date           │
│ - duration       │
│ - template?      │
│ - isFinished     │
└────────┬─────────┘
         │
         │ 1:N
         │
    ┌────▼──────────────┐
    │ SessionExercise   │
    ├───────────────────┤
    │ - id              │
    │ - exercise        │
    │ - setNumber       │
    └────┬──────────────┘
         │
         │ 1:N
         │
    ┌────▼──────────┐
    │ SetEntry      │
    ├───────────────┤
    │ - id          │
    │ - weight      │
    │ - reps        │
    └───────────────┘

┌─────────────────────┐
│ AttendanceRecord    │
├─────────────────────┤
│ - id                │
│ - date              │
│ - isAttended        │
│ - duration          │
│ - sessionId         │
│ - notes             │
└─────────────────────┘

┌────────────────┐
│ Exercise       │
├────────────────┤
│ - id           │
│ - name         │
│ - category     │
│ - muscleGroup  │
└────────────────┘
```

---

## 🔐 Security Layers

```
┌──────────────────────────────────────┐
│      User Data / App Boundary        │
└──────────────────────────────────────┘
            ▼
┌──────────────────────────────────────┐
│ SwiftUI Layer                        │
│ - User permissions               │
│ - Input validation                   │
└──────────────────────────────────────┘
            ▼
┌──────────────────────────────────────┐
│ Business Logic Layer                 │
│ - Data processing                    │
│ - Calculations                       │
│ - Validation                         │
└──────────────────────────────────────┘
            ▼
┌──────────────────────────────────────┐
│ Data Layer                           │
│ - SwiftData (encrypted)              │
│ - Local storage only                 │
└──────────────────────────────────────┘
            ▼
┌──────────────────────────────────────┐
│ External Services (Encrypted HTTPS)  │
│ - Apple Health (encrypted)           │
│ - Apple Watch (secure channel)       │
│ - Renpho API (HTTPS + token auth)    │
└──────────────────────────────────────┘
```

---

## 🎯 Component Relationships

```
┌────────────────────────────────────────────────────┐
│                    RootView                        │
│  (Main navigation hub)                             │
└────┬───────────────────────────────────┬───────────┘
     │                                   │
     ▼                                   ▼
┌──────────────────┐          ┌──────────────────────┐
│ TodayView        │          │ AttendanceCalendarView
│ - Start workout  │          │ - View calendar
│ - Quick stats    │          │ - Manage records
└──────────────────┘          │ - Track streaks
                              └──────────────────────┘
     │                                   │
     ▼                                   ▼
┌──────────────────────────────────────────────────┐
│              ActiveSessionView                    │
│ (Workout in progress)                            │
│ - Add exercises                                  │
│ - Health sync status                             │
│ - Finish workout                                 │
└────┬─────────────────────────────────┬───────────┘
     │                                 │
     ▼                                 ▼
┌────────────────────┐      ┌──────────────────────┐
│ Managers           │      │ AdvancedAnalyticsView│
│ - HealthKit        │      │ - Volume trends
│ - Watch Conn       │      │ - Strength prog
│ - Renpho           │      │ - Analytics
└────────────────────┘      └──────────────────────┘
     │                                 │
     ▼                                 ▼
┌──────────────────────────────────────────────────┐
│              Local Database (SwiftData)           │
│ - WorkoutSessions                                │
│ - AttendanceRecords                              │
│ - Exercises                                      │
│ - All app data                                   │
└──────────────────────────────────────────────────┘
```

---

## 📱 State Management Flow

```
┌─────────────────────────────────────────┐
│ User Interaction                        │
│ (Tap buttons, fill forms)               │
└────────────────┬────────────────────────┘
                 │
    ┌────────────▼────────────┐
    │ View State Changes      │
    │ (@State, @Bindable)     │
    └────────────┬────────────┘
                 │
    ┌────────────▼────────────┐
    │ Managers Update         │
    │ (@Published, @Observable)
    └────────────┬────────────┘
                 │
    ┌────────────▼────────────┐
    │ Network/Local Ops       │
    │ (Async/Await)           │
    └────────────┬────────────┘
                 │
    ┌────────────▼────────────┐
    │ Data Persisted          │
    │ (SwiftData saves)       │
    └────────────┬────────────┘
                 │
    ┌────────────▼────────────┐
    │ UI Re-renders           │
    │ (SwiftUI reactive)      │
    └─────────────────────────┘
```

---

This architecture ensures:
✅ Modular design
✅ Easy testing
✅ Clear separation of concerns
✅ Efficient data flow
✅ Security & privacy
✅ Scalability

