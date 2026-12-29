# FitSync nepo — Feature audit

27 December 2026 · feature/recovered-authoritative-app · aef78bbbb5d18613c5fc51224bdce3262e7451b4 plus local changes

Scope covers A–V, including the external media intake and prior release evidence. Evidence comes from the working tree, project settings, source, resource checks and dated reports cited below. Paths start at repository root. Historical results are separate from this static audit. The original audit did not run builds or tests. See the M1 results in the master backlog. No device, production data, signed archive or App Store Connect access.

Related documents · [master backlog](FITSYNC_MASTER_BACKLOG.md) · [asset audit](FITSYNC_ASSET_AUDIT.md) · [technical debt](FITSYNC_TECHNICAL_DEBT.md) · [release checklist](FITSYNC_RELEASE_CHECKLIST.md) · [roadmap](FITSYNC_ROADMAP.md)

## Executive decision

Hold public distribution. The product already supports offline training, a paired command queue, local coaching, exchange, and a substantial awards system. The history editor now uses a value draft. Prove upgrade safety and paired replay before expanding functionality. Only two bounded static inventories are classified COMPLETE. No end-to-end runtime flow receives that designation.

## M1 evidence

Implementation and automated regression evidence are recorded in the master backlog. DATA-01 and DATA-03 passed selected simulator flows. EXERCISE-01 passed synthetic reference and restart checks. DATA-02 and WORKOUT-01 passed synthetic tests only. Release-store evidence and physical interruption, Health and paired Watch checks remain open. Original baseline statements below describe the earlier audit.

## M1.6 verification · 27 December 2026

Build 15 supersedes the earlier build 14 configuration. Xcode build for testing passed for FitSync, Watch, widget and UI tests. The prior 40 Swift Testing and two simulator UI passes remain historical evidence. No new test execution or hardware sign-off. DATA-01 and EXERCISE-01 await owner flows. DATA-02 requires an authorized released store. WORKOUT-01 and DATA-03 await device interruption and linked ownership evidence. See the release checklist for test IDs.

## Repository and baseline

The embedded workspace is FitSync.xcodeproj/project.xcworkspace. Three shared schemes live under FitSync.xcodeproj/xcshareddata/xcschemes. FitSync.xcodeproj/project.pbxproj lines 842–1180 show automatic signing, Swift 5 language mode, Debug and Release, marketing 1.0 and shipping build 14. Compiler version and effective signed capabilities remain unverified. No separate package manifest, resolved dependency graph, external framework target, CI workflow or committed test plan surfaced. scripts/deploy-testflight.sh is deployment automation, outside this audit's execution scope.

| Product | Bundle identifier | Platform and purpose |
| --- | --- | --- |
| FitSync | com.fitsync.workouttracker | iOS 17, FitSyncApp.entitlements, HealthKit and app group |
| FitSyncWatch Watch App | com.fitsync.workouttracker.watchkitapp | watchOS 10, FitSyncWatch.entitlements, workout processing |
| FitSyncWidgetsExtension | com.fitsync.workouttracker.FitSyncWidgets | iOS 17 extension, FitSync.entitlements, app group |
| FitSyncExchangeUITests | com.fitsync.workouttracker.FitSyncExchangeUITests | iOS UI tests, separate build 1 |

HEAD restores the authoritative project after 48742f7 and 8b66112. Initial git status --porcelain -uall showed 36 unstaged modifications and 333 untracked files, no staged changes. By root, FitSync 337, DesignSystemTests 8, Documentation 6, AwardTests 5, Watch app 3, UI tests 2 and one each in FitSync.xcodeproj, FitSyncShared, scripts, THIRD_PARTY_NOTICES.md, three ACHIEVEMENT reports and the screenshot ZIP. These include local project membership, Swift changes, tests, art and media. Do not treat HEAD alone as this snapshot. Ordered status and file-content SHA-256 before audit was 9cd1057ddd569122c60a01bd1e112bf11e632638736dbd3624869b147d2691ed. No requested report existed. No Swift TODO, FIXME, fatalError or try! hit in the targeted scan. This does not establish correctness.

## Execution paths

- FitSync/FitSyncApp.swift 45–178 opens the existing local Schema with CloudKit disabled, prepares StoreBackup, resolves setup, seeds and installs. RootView selects Today, Train, Progress, Coach and You. SwiftUI @Query, @Bindable, environment and shared settings coexist with ObservableObject services and selected view models. This is a hybrid with direct ModelContext writes, isolated import contexts and an award actor. FitSyncShared is source shared across targets.
- SetupProgress.launch and FitnessProfileEditor.skip/save handle legacy and fresh entry. Height, weight, birthday, experience, secondary goals, days, location, equipment, duration, avatar, optional photos, limitations, sleep and energy are local preferences or history. There is no demonstrated need for optional email or full legal name. Device accessibility settings and feedback controls are more evident than a dedicated accessibility profile. No account or Health grant prerequisite found.
- TodayView.startSession, TemplateWorkout.populate and PlanWorkoutLogView.populate create ordered drafts. SmartLogging.prepare fills eligible fields. WorkoutLog.finish prunes drafts, queues eligible Health export and persists attendance. WorkoutRecap uses logged sets. WorkoutSetCard.markDone (1147–1178) reverts the logged flag, mask and completion date on save failure. Supersets have stored group and advance logic. RPE exists in the model and advice but an active entry control was not located. Active alternating backgrounds, reordering and substitution remain unconfirmed. The history editor attaches directly to saved objects. Attendance deletion cannot establish full workout deletion.
- The paired path runs from TrainingSummaryPublisher through WatchConnectivityManager to TrainingReceiver and back through WatchWorkoutBridge.apply. Phone SwiftData owns paired logs. Standalone Health activity has a separate builder. See technical debt for failure sequences.
- ExerciseRegistry.normalize folds width, case, diacritics and punctuation. Pull Up and Pull-Up normalize identically and Pull Ups resolves via the plural alias. Wide-Grip, neutral, assisted and weighted movements retain distinct records. No normalized duplicate in the bundled union. Name-only chart selection still violates the ID invariant. No semantic merge is justified.
- Library version 2 adds 221 exercises, 154 templates and 78 plans. Historical WORKOUT_LIBRARY_QA.md reports 162 templates and 87 plans after installation. Actual installed counts depend on collisions and seeding. Expansion levels 1/2/3 contain 44/28/6 plans, including 41 at most 20 minutes. Goal distribution is Fitness 21, Strength 26, Muscle 8, Endurance 8, Sport 5, Weight 5 and Mobility 5. Bodyweight, chair, dumbbell, band, machine and cardio entries support home, limited and gym selection. DefaultPlansBuilder.swift includes upper/lower programming. Push Pull Legs, No Equipment Full Body, Resistance Band Full Body and Full Body Flexibility are explicit titles. Suitability needs human review. Across 532 template targets, 251 use reps, 205 seconds and 76 side. Sets range from 1 to 3 and rest from 20 to 150 seconds. No metre target in these templates. Sprint 40m uses metres in the expansion exercise list. All 221 expansion records have primary muscle and cue text. 121 have no secondary entries, which may be appropriate for some movements. The seed and custom instructions still require individual review. Identical ordered movements occur in First Walk / Steady Walk, Bike Introduction / Bike Endurance and Rowing Technique / Rowing Base. Compare dosage before calling them duplicates. All 78 ordered plan template sequences differ.
- AwardStore.update reads history into AwardEngine.evaluate and persists the ledger. AwardHost and Trophy Room expose grants. Profile favorites, featured pins and XP levels have evidence. An independent stars economy and guaranteed delivery of unlock alerts do not. ProgressChartsView.swift 333–336 combines ledger-derived ProgressRecord.earned with legacy PersonalRecord queries. ActiveSessionView.swift 1353–1358 labels load and rep records. No direct new PersonalRecord or WorkoutStats initializer call surfaced in app sources. Verify legacy exercise-specific views against a new log. Existing training goals, progress PDF, profile photos, Coach, exchange and sharing should be reused.
- ExchangeHome and ExchangePrompt produce user-controlled text for external tools. FitExchange.parse, Catalog.match and save validate the returned data. Documentation/Exchange/schema-v1.json, plans.json, exercises.json, progress.json and prompts.md describe this separate contract. AI output is untrusted data. Legacy import, workout backup and CSV follow different paths.

## Classification

Each row is a bounded capability or decision, not a screen count. COMPLETE means directly validated static scope. IMPLEMENTED_UNVERIFIED includes implemented features awaiting full acceptance, even when selected automated checks pass. PARTIAL marks substantive gaps. BROKEN marks a demonstrable source counterexample, including conditional defects. MISSING follows a targeted search. PLANNED and DEFERRED describe proposals. BLOCKED needs external clearance. UNKNOWN denotes unavailable measurement. NOT_APPLICABLE has zero rows. Confidence concerns the classification. No product completion ratio is inferred.

| Status | Count |
| --- | --- |
| BLOCKED | 2 |
| BROKEN | 3 |
| COMPLETE | 2 |
| DEFERRED | 2 |
| IMPLEMENTED_UNVERIFIED | 21 |
| MISSING | 2 |
| PARTIAL | 17 |
| PLANNED | 4 |
| UNKNOWN | 1 |

| Area | Rows | Distribution |
| --- | --- | --- |
| A Architecture | 1 | IMPLEMENTED_UNVERIFIED 1 |
| B Profile | 1 | IMPLEMENTED_UNVERIFIED 1 |
| C Workout | 8 | IMPLEMENTED_UNVERIFIED 5, PARTIAL 3 |
| D Programs | 3 | IMPLEMENTED_UNVERIFIED 1, PARTIAL 2 |
| E Registry | 4 | PARTIAL 2, COMPLETE 1, IMPLEMENTED_UNVERIFIED 1 |
| F Media | 2 | PARTIAL 1, DEFERRED 1 |
| G Disclosure | 2 | BLOCKED 1, IMPLEMENTED_UNVERIFIED 1 |
| H Watch | 3 | IMPLEMENTED_UNVERIFIED 3 |
| I Health | 3 | IMPLEMENTED_UNVERIFIED 2, BROKEN 1 |
| J Awards | 3 | COMPLETE 1, IMPLEMENTED_UNVERIFIED 2 |
| K Analytics | 3 | BROKEN 1, PARTIAL 1, IMPLEMENTED_UNVERIFIED 1 |
| L Exchange | 2 | IMPLEMENTED_UNVERIFIED 1, PARTIAL 1 |
| M Persistence | 3 | IMPLEMENTED_UNVERIFIED 1, PARTIAL 2 |
| N Extensions | 2 | IMPLEMENTED_UNVERIFIED 1, MISSING 1 |
| O Coach | 2 | PARTIAL 1, PLANNED 1 |
| P Generator | 1 | PARTIAL 1 |
| Q Accessibility | 1 | PARTIAL 1 |
| R Performance | 1 | UNKNOWN 1 |
| S Security | 2 | MISSING 1, BROKEN 1 |
| T Testing | 2 | PARTIAL 1, PLANNED 1 |
| U Release | 1 | BLOCKED 1 |
| V Expansion | 4 | PLANNED 2, PARTIAL 1, DEFERRED 1 |

## Feature matrix

| Feature ID | Area | Feature | Status | Evidence | Gap | Priority | Confidence |
| --- | --- | --- | --- | --- | --- | --- | --- |
| F-CORE-01 | A | Lifecycle and navigation | IMPLEMENTED_UNVERIFIED | `FitSync/FitSyncApp.swift:45-80` · `FitSync/Views/RootView.swift:4-31,152` · `FitSync/Helpers/WatchConnectivityManager.swift:9-52` — Tab stacks, resume bar, environment awards and background publisher | State changes span shared services and view tasks | P1 | Medium |
| F-UI-01 | B | Setup and returning profile | IMPLEMENTED_UNVERIFIED | `FitSync/FitSyncApp.swift:148-176` · `FitSync/Views/Settings/SettingsView.swift:427-567,917,1144` · `FitSync/Helpers/UserSettings.swift:107-211,375-410` — Skippable setup, fields, birthday validation, avatar, weight history, preferences and protected draft | Optional email purpose unclear. Reset settings preserves profile | P1 | Medium |
| F-DATA-01 | C | Atomic history edits | IMPLEMENTED_UNVERIFIED | HistoryDraft in WorkoutSession.swift, EditCompletedSessionView — HistoryDraft stages set, exercise and notes changes for one validated save within 48 hours | Verify process termination and actual persistent-store write failure on device | P0 | High |
| F-WORKOUT-01 | C | Session durability | IMPLEMENTED_UNVERIFIED | ActiveSessionView, TodayView, TemplatesView, PlanWorkoutLogView, WatchConnectivityManager — WorkoutLog shares start and resume checks and saves completion before terminal effects | Test actual kill, reboot, clock changes and paired Watch replay on hardware | P0 | Medium |
| F-WORKOUT-02 | C | Set editing and visibility | PARTIAL | `FitSync/Views/Session/ActiveSessionView.swift:732-802,865-1104,1147,1306` · `FitSync/Models/SetEntry.swift:6-59` — Add, swipe delete, edit, undo, type picker, duration, metres, effort, decimal input and recap | Reorder, swap and alternating rows unclear. Notes mostly displayed | P1 | Medium |
| F-WORKOUT-03 | C | Previous and next values | PARTIAL | `FitSync/Views/Session/ActiveSessionView.swift:806-865` · `FitSync/Views/Exercises/ExerciseDetailView.swift:292-320` · `FitSync/Views/Settings/SettingsView.swift:1925` — Type-aware history, fill masks, automatic advance and opt-in apply | Explicit bulk apply writes all pending rows without mask check | P1 | Medium |
| F-WORKOUT-04 | C | Rest and reminders | IMPLEMENTED_UNVERIFIED | `FitSync/Views/Session/ActiveSessionView.swift:476-499,554-577` · `FitSync/Helpers/NotificationManager.swift:39-111` · `FitSync/Views/Session/RestTimerView.swift:113` — Frozen rest and deadlines, auto-rest option, notifications and haptics | Background delivery, privacy and cancellation unverified | P1 | Medium |
| F-WORKOUT-05 | C | Plate calculation | IMPLEMENTED_UNVERIFIED | `FitSync/Views/Session/PlateCalculatorView.swift:1-45` · `FitSync/Helpers/UserSettings.swift:19` — Kg and lb bars and plate options | Machine presets and equipment-specific starting loads not evident | P1 | Medium |
| F-WORKOUT-06 | C | Advanced prescriptions | PARTIAL | `FitSync/Models/SetEntry.swift:6-59` · `FitSync/Models/SessionExercise.swift:1-39` · `FitSync/Views/Session/ActiveSessionView.swift:843-855` — Warm-up, working, drop, failure, stored RPE, superset rotation and exercise notes | No clear RIR, pyramid, machine memory or full grouping editor | P2 | Medium |
| F-DATA-03 | C | Completed workout removal | IMPLEMENTED_UNVERIFIED | WorkoutSession.removeHistory, SessionDetailView, AttendanceCalendarView, HealthKitManager — Confirmed local removal deletes only linked attendance, stats and owned workout rows | Review scope wording and verify real export concurrency on device. No external delete operation | P1 | Medium |
| F-PLAN-01 | D | Plans and schedules | IMPLEMENTED_UNVERIFIED | `FitSync/Views/Plans/NewPlanView.swift:93` · `FitSync/Views/Plans/WorkoutPlansView.swift:214` · `FitSync/Views/Plans/PlanWeekDetailView.swift:13,228-304` · `FitSync/WorkoutLibrary.swift:428-490` — Custom creation, delete, personal copy, repeat week, rest and day status | Automatic missed-day handling and full editing parity unclear | P1 | Medium |
| F-PLAN-02 | D | Template lifecycle | PARTIAL | `FitSync/Views/Templates/TemplatesView.swift:158-198,316-599` · `FitSync/Views/Today/TodayView.swift:203` · `FitSync/Models/TemplateItem.swift:1-34` — Creation, editing, export and ordered draft launch with targets | Direct duplication and preservation of timed, rest and side metadata unclear | P1 | Medium |
| F-PLAN-03 | D | Bundled programs | PARTIAL | `FitSync/WorkoutLibrary.swift:104-157,190-249` · `Documentation/WORKOUT_LIBRARY_QA.md` — Marker-based installation and equipment scoring | Skipped collisions can still receive installation marker | P1 | Medium |
| F-EXERCISE-01 | E | Referenced custom deletion | IMPLEMENTED_UNVERIFIED | Exercise.swift, ExercisesView, ExercisesViewModel — ExerciseRegistry blocks deletion of linked custom exercises, redirects and media owners | Confirm blocked and allowed actions in the full library UI and paired replay | P0 | Medium |
| F-EXERCISE-02 | E | Canonical catalog snapshot | COMPLETE | `FitSync/Models/Exercise.swift:109-369` · `FitSync/WorkoutLibrary.json` · `FitSync/SeedData.swift:540-601` — 339 distinct UUIDs and keys. Expansion references resolve | Future inputs and legacy records need regression guards | P1 | High |
| F-EXERCISE-03 | E | Discovery and creation | PARTIAL | `FitSync/Views/Exercises/ExercisesView.swift:4-20,143-236` · `FitSync/Views/Exercises/AddEditExerciseView.swift:116-121,192-201` · `FitSync/Views/Exercises/ImportExercisesView.swift:120-142` — Alias search, equipment and muscle filters, variation confirmation and normalized import | Custom variation choice and independent paths risk semantic duplication. No clear exercise favorites or recents | P1 | Medium |
| F-EXERCISE-04 | E | Instruction quality | PARTIAL | `FitSync/WorkoutLibrary.swift:6-14,116-124` · `FitSync/Models/Exercise.swift:25-38` · `FitSync/Views/Exercises/ExerciseDetailView.swift:47` — Expansion cues, gear, level, family, secondary muscles and generic safety tips | No comprehensive mistake, pattern and alternative taxonomy across seed and custom rows | P2 | Medium |
| F-MEDIA-02 | F | Male demonstrations | PARTIAL | `FitSync/Models/Exercise.swift:98-105` · `Documentation/ExerciseGIFIntegrationReport.md` — 211 of 339 canonical male files resolve | 128 missing and renamed movements need review | P1 | Medium |
| F-MEDIA-03 | F | Female demonstrations | DEFERRED | `FitSync/Models/Exercise.swift:98-105` · `Documentation/ExerciseGIFIntegrationReport.md` — 115 female variants resolve | 224 open slots under male-first priority | P3 | Low |
| F-MEDIA-01 | G | Distribution rights | BLOCKED | `THIRD_PARTY_NOTICES.md:1-14` · `ASSET_LICENSE.md:1-10` · `FitSync/Models/ExerciseMedia.swift:53-85` — Ten verified AI manifest entries and conditional original-art terms | Remaining provenance and redistribution evidence unresolved | P0 | High |
| F-MEDIA-04 | G | AI disclosure | IMPLEMENTED_UNVERIFIED | `FitSync/Models/ExerciseMedia.swift:53-85` · `FitSync/Views/Exercises/ExerciseDetailView.swift:330-418` · `FitSync/Views/Session/ExercisePreviewSheet.swift:68-79` · `FitSync/Views/Settings/SettingsView.swift:1533` — Verified flag and classification gate label and About disclosure | Pager checks bundled and remote GIFs but excludes localImage. Verify local file policy, thumbnails and VoiceOver | P1 | Medium |
| F-WATCH-01 | H | Paired replay and conflicts | IMPLEMENTED_UNVERIFIED | `FitSyncWatch Watch App/FitSyncWatchApp.swift:97-204,257-327` · `FitSync/Helpers/WatchConnectivityManager.swift:262-338,428-625` · `FitSyncShared/TrainingSnapshot.swift:201` — Atomic journal, projected FIFO edits, interactive reply and lastWatchEvent protect retries | Single receipt and reachability dependence leave stale, concurrent and clock-skew cases open | P0 | Medium |
| F-WATCH-02 | H | Active return and logging | IMPLEMENTED_UNVERIFIED | `FitSyncWatch Watch App/FitSyncWatchApp.swift:8-14,85-131` · `FitSyncWatch Watch App/ContentView.swift:17-138,149-216,318-346,399-424` · `FitSyncWatch Watch App/WatchHealthWorkout.swift:32-81` — Recovery handler, dim mode, Crown, haptic deadline, next values, pause, finish and empty cancel | Return and background recovery depend on system and device. Nonempty discard limited | P1 | Medium |
| F-WATCH-03 | H | Standalone workout | IMPLEMENTED_UNVERIFIED | `FitSyncWatch Watch App/WatchHealthWorkout.swift:81-210` · `FitSync/Helpers/HealthKitManager.swift:12-40,540-558` — Standalone builder, metrics, mirroring and save path | Independent Health activity differs from cached paired template logging | P1 | Medium |
| F-HEALTH-01 | I | Single Health writer | IMPLEMENTED_UNVERIFIED | `FitSyncWatch Watch App/WatchHealthWorkout.swift:32-54,115-164` · `FitSync/Helpers/HealthKitManager.swift:77-156,295-354` — Paired collection discarded. Phone writes sync UUID and optional energy. Standalone Watch saves separately | Overlap query conditional on import and visible samples. Crash between Health and local commit untested | P0 | Medium |
| F-HEALTH-02 | I | Authorization and classification | IMPLEMENTED_UNVERIFIED | `FitSync/Helpers/HealthKitManager.swift:40-77,158-265` · `FitSyncShared/WorkoutCategory.swift:1-90` — Conditional read and share, body weight, workout matching, name rules and other fallback | String rules and missing read results can mislead | P1 | Medium |
| F-HEALTH-03 | I | Paused export interval | IMPLEMENTED_UNVERIFIED | `FitSync/Models/WorkoutSession.swift:18-20` · `FitSync/Views/Session/ActiveSessionView.swift:599-608` · `FitSync/Helpers/HealthKitManager.swift:92-145` — WorkoutIntervals validates running segments. HealthKitManager uses actual end with pause events | Missing historical intervals hold export pending | P1 | High |
| F-ACH-01 | J | Catalog and badges | COMPLETE | `FitSync/achievements.json` · `FitSync/xp_ranks.json` · `ACHIEVEMENT_ASSET_AUDIT.md` — 130 unique mapped tier badges with consistent XP | Artwork semantics and candidate membership still need review | P1 | High |
| F-ACH-02 | J | Historical grants and XP | IMPLEMENTED_UNVERIFIED | `FitSync/AwardEngine.swift:140-249,328-375` · `FitSync/AwardStore.swift:39-101,187-205` · `AwardTests/AwardTests.swift` — Ledger, historical evaluation, refresh and cached rollups. Prior replay evidence | Current upgrade, edits and Watch retries need integrated proof | P1 | Medium |
| F-ACH-03 | J | Trophy Room and profile | IMPLEMENTED_UNVERIFIED | `FitSync/AwardViews.swift:327-399` · `FitSync/AwardEngine.swift:157,421-483` · `ACHIEVEMENT_V2_QA_REPORT.md` — Pins, favorites, progress, animation, recommendations, trends and opt-in sharing | Physical feedback, independent profile stars and scheduled challenges unproved | P1 | Medium |
| F-ANALYTICS-01 | K | Canonical strength trends | BROKEN | `FitSync/Views/ProgressChartsView.swift:438-459` · `FitSync/Models/SessionExercise.swift:51-60` · `FitSync/Views/Session/ActiveSessionView.swift:1285-1304` · `FitSync/Models/SetEntry.swift:65-72` — Epley, volume, max and recent suggestion use different selection rules | Name equality merges distinct same-name IDs. All-set totals differ from logged-only recap | P1 | High |
| F-ANALYTICS-02 | K | Muscle load and recovery | PARTIAL | `FitSync/Views/AdvancedAnalyticsView.swift:15-39,75,453` · `FitSync/Views/Exercises/MuscleMapView.swift:31-49,103-196` — Seven-day primary set counts and dual-view layers | Timed movements classified cardio drop out. Secondary contribution and recovery uncertainty unclear | P1 | Medium |
| F-ANALYTICS-03 | K | Progress and goals | IMPLEMENTED_UNVERIFIED | `FitSync/Views/ProgressChartsView.swift:14-122` · `FitSync/Views/AdvancedAnalyticsView.swift:174-286,649-769` · `FitSync/Views/GoalsAndAchievementsView.swift:112-253` · `FitSync/Views/AttendanceCalendarView.swift:388` — Frequency, trends, period comparison, PDF, calendar and goal editors | Boundary, missing values, PR refresh and historical edit behavior open | P1 | Medium |
| F-IMPORT-01 | L | Exchange v1 | IMPLEMENTED_UNVERIFIED | `FitSync/Helpers/FitExchange.swift:88-212` · `FitSync/Helpers/ExchangeStore.swift:30-54,124-159` · `FitSync/Helpers/ExchangePrompt.swift:78-152` · `Documentation/Exchange/README.md` — Profile prompt and optional progress, paste/file preview, alias matching, choices, inactive versioned save and export | Cross-format parity, repeated IDs and invalid data need regression | P1 | Medium |
| F-IMPORT-02 | L | Legacy import and CSV | PARTIAL | `FitSync/Views/Templates/ImportPlanView.swift:60-66` · `FitSync/Helpers/ImportManager.swift:84-128` · `FitSync/Helpers/WorkoutDataExporter.swift:99-137,226-231` — Remote JSON decodes into template path and CSV escapes delimiters | No visible pre-download size ceiling or equivalent preview. CSV can include drafts and spreadsheet expressions | P1 | Medium |
| F-DATA-02 | M | Upgrade and interrupted open | IMPLEMENTED_UNVERIFIED | StoreBackup in FitSyncApp.swift, SeedData, M1Tests — Existing SwiftData startup now checks SQLite headers and protects interrupted snapshots | Obtain authorized release stores and rehearse interruption, missing WAL and device recovery | P0 | Medium |
| F-PRIVACY-02 | M | Retention and erasure | PARTIAL | `FitSync/Views/Settings/SettingsView.swift:1329-1335` · `FitSync/Helpers/UserSettings.swift:206-210` · `FitSync/Helpers/WorkoutDataExporter.swift:219` · `FitSync/FitSyncApp.swift:186-241` — Protected profile, temporary exports and rotating store copies | No unified erase or documented retention across copies | P1 | Medium |
| F-DATA-04 | M | Backup and restore scope | PARTIAL | `FitSync/Helpers/WorkoutDataExporter.swift:65-75,237-326` · `FitSync/Views/Settings/SettingsView.swift:1590-1676` — Isolated restore skips unfinished workouts, checks counts, dates, Health IDs and UUIDs | Workout export lacks full profile, award ledger and library snapshot | P1 | Medium |
| F-WIDGET-01 | N | Widget and Live Activity | IMPLEMENTED_UNVERIFIED | `FitSyncWidgets/FitSyncWidgets.swift:9-46` · `FitSyncWidgets/FitSyncWidgetsBundle.swift:15` · `FitSync/Helpers/WatchConnectivityManager.swift:145-238` — Weekly small, medium and accessory views, aggregate defaults, activity updates, rest and Dynamic Island | Expiry, stale snapshots and lock-screen exposure unverified | P1 | Medium |
| F-WIDGET-02 | N | Quick actions and complications | MISSING | `FitSyncWidgets/FitSyncWidgetsBundle.swift:1-40` · `FitSync/Views/RootView.swift:4-31` — Weekly widget exists | No AppIntent, Siri shortcut, incoming deep link handler or dedicated Watch complication found | P2 | Medium |
| F-COACH-01 | O | Local coaching | PARTIAL | `FitSync/Views/CoachChatView.swift:60-113,226-240` · `FitSync/Helpers/AIWorkoutAnalysisService.swift:435-580` · `FitSync/Views/Exercises/ExerciseDetailView.swift:309-320` — Existing local plan, equipment, recent set and effort guidance | Progression differs across surfaces and missing effort may be treated as low | P2 | Medium |
| F-COACH-02 | O | Optional on-device summaries | PLANNED | `FitSync/Helpers/AIWorkoutAnalysisService.swift:580` · `FitSync.xcodeproj/project.pbxproj:1113-1180` — Deterministic summaries available | No FoundationModels integration found | P3 | Low |
| F-GENERATOR-01 | P | Reproducible media intake | PARTIAL | `FitSync/Models/ExerciseMedia.swift:53-85` · `Documentation/ExerciseGIFIntegrationReport.md` — External workflows, avatars, batch files and provenance keys exist | No proven canonical manifest through rig, motion review and app | P2 | Medium |
| F-UI-02 | Q | Accessibility across surfaces | PARTIAL | `FitSync/Views/AttendanceCalendarView.swift:388-395` · `FitSync/Views/Session/ActiveSessionView.swift:759-769,1036-1104` · `FitSync/DesignSystem/PerformancePalette.swift` · `FitSyncWatch Watch App/ContentView.swift:149` — Semantic actions and minimum targets coexist with fixed calendar text | Contrast, small screens, focus, motion and long translations not proven | P1 | Medium |
| F-PERF-01 | R | Launch, playback and computation | UNKNOWN | `FitSync/Helpers/GIFImageView.swift:23-101` · `FitSync/FitSyncApp.swift:144-176` · `FitSync/AwardStore.swift:39-101` · `FitSync/Views/AdvancedAnalyticsView.swift:286-332` — Detached local decode, frame arrays, startup copies, broad history and cached grants | Uncancelled work, remote decode and history scans may raise memory and latency | P1 | Low |
| F-PRIVACY-01 | S | Privacy declarations | MISSING | `FitSync/Helpers/WatchConnectivityManager.swift:145-155` · `FitSync/Helpers/UserSettings.swift:356` · `FitSync.xcodeproj/project.pbxproj:842-1180` — App group and standard defaults are used | No PrivacyInfo.xcprivacy found. Approved reasons and archive report unresolved | P0 | Medium |
| F-SECURITY-01 | S | Private diagnostics | BROKEN | `FitSync/Helpers/CachedAsyncImage.swift:37` · `FitSync/Helpers/AppLogger.swift:25-49` · `FitSync/ViewModels/ExercisesViewModel.swift:47-65` — Image failure includes URL in publicly formatted OS log | URLs can contain sensitive query data. Legacy calls include names | P0 | High |
| F-QA-01 | T | Reproducible candidate | PARTIAL | `FitSync/FitSyncApp.swift:18-40` · `Documentation/FitSyncPerformance/PHASE_11_QA.md` · `ACHIEVEMENT_V2_QA_REPORT.md` — Standalone suites, snippet fixtures and debug UI entry points exist | Historic runs span different snapshots and new resources are untracked | P0 | Medium |
| F-QA-02 | T | Automated regression discovery | PLANNED | `DesignSystemTests/run-registry.sh` · `AwardTests/run.sh` · `FitSyncExchangeUITests/FitSyncExchangeUITests.swift` · `scripts/deploy-testflight.sh` — Scripts, snippets and UI sources exist | No checked-in CI workflow or test plan found | P2 | Low |
| F-RELEASE-01 | U | Public release decision | BLOCKED | `FitSync.xcodeproj/project.pbxproj:842-1180` · `Documentation/FitSyncPerformance/TESTFLIGHT.md` · `Documentation/FitSyncPerformance/PHASE_11_QA.md` — Automatic signing references, beta copy, generated launch and build 14 | Signed validation, public metadata and current devices unverified | P0 | High |
| F-PLAN-04 | V | Equipment and calendar extensions | PLANNED | `FitSync/WorkoutLibrary.swift:190-249,449` · `FitSync/Helpers/UserSettings.swift:150-179` — Equipment preferences, goals and multi-week schedules already exist | No dedicated gym inventories or conflict-aware replanning verified | P2 | Low |
| F-ACH-04 | V | Optional challenges and reports | PLANNED | `FitSync/AwardEngine.swift:421-483` · `FitSync/Views/AdvancedAnalyticsView.swift:228` · `FitSync/Helpers/UserSettings.swift:150-179` — Share cards, PDF, check-ins and private before/after fields exist | No verified recurring monthly report, expanded photo timeline or challenge opt-in | P2 | Low |
| F-UI-03 | V | French and adaptive layout | PARTIAL | `FitSync/Views/Settings/SettingsView.swift:301-323` · `FitSync/Views/History/SessionDetailView.swift:158` · `FitSync/Views/RootView.swift:4` — Localized literals and locale-aware fields mixed with fixed duration strings | No string catalog or verified French and iPad coverage found | P2 | Medium |
| F-CORE-02 | V | Costly platform expansion | DEFERRED | `ROADMAP.md` · `FitSync/FitSyncApp.swift:141` · `FitSync/Helpers/UserSettings.swift:150-179` — Local-first product with optional sleep entry | No need established for accounts, social feeds, rankings, servers, paid inference, camera correction, full nutrition or Android | P3 | Low |

## Verification and dependencies

Each feature uses the same task ID without F-. Dependencies refer to tasks. The master backlog controls changes.

| Feature | Risk | Depends on | Action | Acceptance | Verification |
| --- | --- | --- | --- | --- | --- |
| F-DATA-01 | High | - | Verify process termination and actual persistent-store write failure on device | Cancel, swipe and failed save leave identical sets, notes and totals after relaunch. Save persists once | Disk reopen, injected pre-save failure and retry, pending changes, repeated save, invalid input, expiry and simulator swipe/discard/save passed |
| F-EXERCISE-01 | High | - | Confirm blocked and allowed actions in the full library UI and paired replay | Referenced plan, template, PR and log still resolve after removal and restart | Plan, legacy name, template, log, record, stats, media, redirect, rollback and unused deletion cases passed across reopen |
| F-DATA-02 | High | - | Obtain authorized release stores and rehearse interruption, missing WAL and device recovery | IDs, sets, dates, grants, custom media and unfinished timers survive two opens or recover without overwrite | Two opens, representative lightweight upgrade, incompatible migration, journal copying, interrupted staging and injected out-of-space failure passed |
| F-WORKOUT-01 | High | DATA-02 | Test actual kill, reboot, clock changes and paired Watch replay on hardware | Exactly one unfinished or finished log, correct elapsed excluding pauses, one attendance and no drafts after finish | Quick, empty, plan and template starts, paused and running reopen, rest, failed finish, retry, attendance, repeated finish and discard passed |
| F-WATCH-01 | High | WORKOUT-01 | Prove ordered replay and retain rejected work for explicit reconciliation | Same ordered IDs and values on both devices, no lost set or second finish after lost reply | Paired radios off, kill each peer, reconnect and edit same draft |
| F-HEALTH-01 | High | WATCH-01 | Verify writer handoff, pending retry and explicit overlap review | One linked workout and energy series per authorized event, none on denial, local history intact | Paired synthetic export, restart, read off, revocation and replay |
| F-PRIVACY-01 | High | - | Inventory APIs per binary and supply justified declarations where required | Archive report matches actual access and reviewer approves declarations | Release engineer and privacy review against Apple TN3183 |
| F-SECURITY-01 | High | - | Remove dynamic identifiers and restrict messages to safe codes | Synthetic names and URL markers absent in console and exported diagnostics | Offline image error and release log inspection |
| F-MEDIA-01 | High | - | Obtain source-by-source clearance or exclude uncleared files with fallback | Every distributed image, model output and component has traceable rights and required credits | Owner and legal review of checksums against signed archive |
| F-RELEASE-01 | High | QA-01,PRIVACY-01,SECURITY-01,MEDIA-01,HEALTH-01,DATA-01,EXERCISE-01 | Freeze reviewed inputs and complete release checklist | Signed products validate, blocking checks closed and beta feedback triaged | Owner review on release candidate and Connect manually |
| F-QA-01 | High | WORKOUT-01 | Reproduce from curated clean candidate including resources and tests | All targets build, tests discovered or explicitly run, results attached to same revision | Clean isolated build, suites, XCUI and device smoke |
| F-CORE-01 | Medium | WORKOUT-01 | Trace activation, cancellation and duplicate callbacks before extracting seams | One publisher and visible resume route after repeated foreground cycles | Scene lifecycle UI test and memory graph |
| F-UI-01 | Medium | DATA-02 | Minimize optional fields and explain reset scope | Skip without permissions, resume draft, reject invalid birthday and preserve returning profile | Fresh, legacy and interrupted setup UI flows |
| F-PRIVACY-02 | Medium | DATA-02 | Map protection and deletion scopes including media, journal and shares | Confirmed local erase removes scoped data after relaunch and explains external copies | Sandbox inventory before and after erase and device lock |
| F-WORKOUT-02 | Medium | WORKOUT-01 | Test one-handed completion and preserve row identity when changing order | Prepared set logs with one action, focus moves, current and done discernible without hue | Large text, keyboard, decimal comma, undo and set removal |
| F-WORKOUT-03 | Medium | WORKOUT-02 | Protect manual edits and locked plan targets or preview overwrite | Edited weight, reps, level, distance and time survive automatic fill and rejected bulk changes | Mixed typed sets, legacy nil mask and Watch comparison |
| F-WORKOUT-04 | Medium | WORKOUT-01 | Trace rest ownership through pause, undo, finish and resume | One appropriate alert or silent fallback, no stale alert after cancellation | Locked device, permission denied, time change and reconnect |
| F-WORKOUT-05 | Medium | - | Verify symmetric loading, rounding and impossible totals | Displayed total equals bar plus paired plates with explicit remainder | Boundary table in both units |
| F-WORKOUT-06 | Low | WORKOUT-03 | Add only selected modes with reversible defaults | Legacy logs unchanged and optional effort, side and grouping round-trip | Model, UI, export and Watch fixtures |
| F-DATA-03 | Medium | DATA-01 | Review scope wording and verify real export concurrency on device. No external delete operation | Only selected log removed, plan, attendance, analytics and external Health scope explained | Linked and unlinked deletion, matching dates, failed write, retry, active export block, plan reopening and simulator cancel/delete passed |
| F-PLAN-01 | Medium | EXERCISE-01 | Exercise copy, edit, reschedule, skip and completion without changing source | Personal schedule shifts preserve completed links and rest days | Multi-week fixture across DST and deletion |
| F-PLAN-02 | Medium | EXERCISE-01 | Round-trip all fields through editor and copy | Copy has new identity and same ordered prescriptions. Delete leaves logs intact | UI create, reorder, edit, launch, remove and export |
| F-PLAN-03 | Medium | EXERCISE-02 | Surface skipped dependencies and make repair idempotent | Every applicable template and plan resolves or has a visible reason, rerun adds no duplicate | Seed custom title and ID collisions and retry |
| F-EXERCISE-02 | Medium | - | Retain registry and require both project validators on change | Alias variants converge, true variations stay separate, links and media preserved | Run registry and library gates plus migration fixture |
| F-EXERCISE-03 | Medium | EXERCISE-02 | Route all creation checks through registry and require distinguishing variation detail | Equivalent spellings reuse one ID and related movements remain discoverable | Manual, plain text, JSON, restore and Watch launch matrix |
| F-EXERCISE-04 | Low | EXERCISE-02 | Review cues and family alternatives without changing IDs | Reviewed movements have useful instructions, limitations and equipment-compatible alternatives | Content review across all families |
| F-MEDIA-02 | Medium | MEDIA-01 | Validate existing takes first, integrate approved missing files only | Each slot has approved motion or accessible instructions and intentional fallback | Checksum audit and movement-by-movement human review |
| F-MEDIA-03 | Low | MEDIA-02 | Defer remaining variants until reviewed sources exist | Selection uses approved variant or clear fallback | Variant and missing media UI tests |
| F-MEDIA-04 | Medium | MEDIA-01 | Exercise all media routes with exact provenance and unknown fallback | Only confirmed AI receives spoken label, expected disclosure reachable and text matches | Four-class fixtures, bad manifest, pager switch and VoiceOver |
| F-GENERATOR-01 | Low | EXERCISE-02,MEDIA-01 | Reconcile checksum manifest and approve only changed slots | Dry run skips every approved unchanged file and quarantines renamed conflicts | Offline manifest comparison without generation |
| F-WATCH-02 | Medium | WATCH-01 | Validate quick return and preserve pending Crown edits | Reopen goes directly to same active set with correct timer and explicit sync state | Small Watch, wrist down, Always On where supported, low power and competing session |
| F-WATCH-03 | Medium | HEALTH-01 | Prove standalone recovery and reconciliation | Disconnected start produces one correct activity or visible retry. No invented set history | Watch-only exercise, competing app, relay interruption and later link |
| F-HEALTH-02 | Medium | - | Validate mixed activities, explicit fallback and permission changes | Unknown movement uses defensible category, hidden data stays unknown and core logging remains available | Grant subsets, deny, revoke and compare synthetic category fixtures |
| F-HEALTH-03 | Medium | HEALTH-01 | Define wall-clock and active-duration semantics with pause events | A 30-minute session with 5 minutes paused ends at actual finish and reports 25 active minutes | Synthetic paused log and paired sample timestamps |
| F-ACH-01 | Medium | QA-01 | Preserve catalog and compare compiled resources | All enabled rules render corresponding badge and tier with no missing image | Compiled named lookup and visual contact review |
| F-ACH-02 | Medium | DATA-02,WATCH-01 | Replay synthetic history before and after update | One grant per qualifying ID, stable XP and rank on repeat, prior earned awards retained | All rank boundaries, duplicate import, restart, delete and late Health link |
| F-ACH-03 | Medium | ACH-02 | Verify five pins, share privacy, recovery-friendly copy and notification preferences | Sixth and locked pins rejected, no private defaults or pressure to skip rest | Reduce Motion, VoiceOver, share preview and historical unlock |
| F-ANALYTICS-01 | Medium | DATA-01,EXERCISE-02 | Use canonical ID and shared eligibility rules for trends, PRs and advice | Same-name fixtures remain separate and edited totals match in kg and lb | Draft, high reps, warm-up, one rep, unilateral, assisted and bodyweight fixtures |
| F-ANALYTICS-02 | Medium | ANALYTICS-01 | Document inclusion and label estimates. Review taxonomy and overlay alignment | Each fixture shows explained counts and text equivalent. Missing data never implies medical readiness | Mixed timed strength and cardio, secondary groups and both avatars |
| F-ANALYTICS-03 | Medium | ANALYTICS-01 | Reconcile period definitions and stale derived records | Weekly and monthly totals, durations, PRs and goal progress agree after edits and timezone changes | Synthetic Sunday, midnight, DST and duplicate sessions |
| F-IMPORT-01 | Medium | EXERCISE-02 | Validate every payload and require explicit resolution before commit | Valid example reuses IDs and preserves order. Invalid or ambiguous input writes nothing without review | Schema fixtures, 4 MiB boundary, duplicate IDs, malformed text and late save failure |
| F-IMPORT-02 | Medium | IMPORT-01 | Bound transfer and validate source, preview and inert CSV text | Oversize or invalid input rejected before writes, notes stay text and draft scope explicit | Local stub, redirect, cancellation, quoted text and Unicode round trip |
| F-DATA-04 | Medium | DATA-02,IMPORT-01 | Label exact scope and version future archive independently | Supported data round-trips twice without duplicates. Unsupported sections disclosed and failed restore leaves no inserts | Legacy JSON, missing exercise, duplicate date and save fault |
| F-WIDGET-01 | Medium | WORKOUT-04 | Exercise timeline invalidation and redaction | Finish clears activity, week rolls and no private detail enters group payload | Lock, reboot, disable activities, inspect group and Island on supported phone |
| F-WIDGET-02 | Low | WIDGET-01,WATCH-01 | Consider explicit safe start and optional goal or trophy widget | Validated destination resumes existing workout and never starts two. Sensitive tiles opt in | Intent, locked launch, unsupported OS and Watch family tests |
| F-COACH-01 | Low | ANALYTICS-01,EXERCISE-04 | Consolidate conservative explainable rules with opt-out | Same inputs yield same rationale offline. No automatic load increase or medical claim | Beginner, stale data, no RPE, limitations and unavailable equipment |
| F-COACH-02 | Low | COACH-01 | Evaluate optional wording only on supported systems | Unavailable model, disabled feature or error returns same rule-based guidance offline | Availability, cancellation and privacy checks |
| F-UI-02 | Medium | WORKOUT-02,WATCH-02 | Scale text and test critical routes in both appearances | All essential controls reachable without color, clipping or motion. Spoken set includes state and units | AX5, VoiceOver, contrast measurements and Reduce Motion device tour |
| F-PERF-01 | Medium | QA-01 | Profile before changing caching, queries or media format | No hangs, stale image, sustained memory growth or repeated unchanged grant work across identical runs | Physical Instruments scenarios in debt report |
| F-QA-02 | Low | QA-01 | Make isolated repeatable checks independent of deployment | Fresh run discovers expected suite counts and cannot upload or access personal stores | Offline clean runner with synthetic data |
| F-PLAN-04 | Low | PLAN-01,COACH-01 | Extend preferences and offer reversible suggested schedule shifts | Selected equipment honored, rest preserved and history unchanged | Limited kit, home, missed day and travel week fixtures |
| F-ACH-04 | Low | ACH-03,ANALYTICS-03 | Build optional local summaries and recovery-friendly challenges only on demand | Disable removes prompts and private data never enters shared cards by default | Empty month, recovery week, opt-out and privacy review |
| F-UI-03 | Low | UI-02 | Audit English extraction, French plurals and resizable layouts | Units and dates round-trip in English and French without clipped actions | Regional formats, narrow split view and large text |
| F-CORE-02 | Low | - | Defer those initiatives, hydration, sleep feeds and extra SDKs pending clear benefit | Any proposal demonstrates consent, offline fallback, sustainable cost and maintenance capacity | Product and privacy decision before development |

## Conclusion

Existing phase labels describe historical delivery. Close the blocking evidence gaps against one candidate before public claims. Asset counts, test boundaries and milestone gates are in the companion reports.

## M2 · F-WORKOUT-07 · IMPLEMENTED_UNVERIFIED

The [classification audit](FITSYNC_EXERCISE_CLASSIFICATION_AUDIT.md) covers both seed sources. WORKOUT-02 uses field-aware cards and a shared value editor. WORKOUT-03 respects mask locks and compatible history. The [M2 verification and compatibility](FITSYNC_TRACKING_COMPATIBILITY_REPORT.md) report supersedes earlier descriptions of unrestricted bulk fill. Paired verification and one technique decision remain open. The six resolved definitions and the interim timed hinge are documented in the classification audit.

### M2 exit evidence

WORKOUT-02 routes Next to a supported input. WORKOUT-03 preserves the prescribed time while preparing a compatible hold weight on Watch. WORKOUT-04 has an isolated cancelled-rest regression and awaits OS delivery checks. WORKOUT-05 covers paired plate totals and differences in both units. [Milestone reconciliation](FITSYNC_TRACKING_COMPATIBILITY_REPORT.md#final-m2-reconciliation) supersedes earlier implementation gaps. Independent speed, within-set side splits and complete historical configuration snapshots remain blocked under DATA-02.

### M2 final reconciliation

Compared file contents against checkpoint 991217b. No tracked exercise GIF or asset catalogue file from that checkpoint changed. Both Kickbacks demonstration images show one dumbbell and a supporting hand. Both Squats images show an unloaded setup. Stretching illustrates a particular position, insufficient to assign a single hold to a five-minute sequence. No exact matching demonstration was found for Standing Hamstring Hinge, Supported Weight Shift or Seated Punches. This was a targeted visual check of existing material, with no new assets, motion certification or licensing conclusion.

## M3 asset delta

No bundled assets, icons, exercise media, achievement art, catalogue or licenses changed. The only new images are documentation-only [Watch previews](FITSYNC_WATCH_UI_VALIDATION.md). Existing media counts and rights gates stand. The [M3 gap matrix](WatchWorkout.md#m3-architecture-and-gap-matrix) supersedes historical Watch and Health findings.

## M4 · 28 December 2026 · MEDIA-01 blocked

[Full audit](FITSYNC_EXERCISE_MEDIA_AUDIT.md) · [678-slot inventory](FITSYNC_EXERCISE_MEDIA_MANIFEST.csv) · [male work queue](FITSYNC_AI_GENERATOR_MANIFEST.json)

339 canonical exercises, 211 with mapped GIFs, 128 without. 326 active variants, 16 retired, six redundant alias copies, zero corrupt files or duplicate active mappings. All 123 external entries matched the prior ledger. No new approved integration, replacement, deletion or conversion. 200,529,730 GIF bytes before and after. Ten confirmed AI and 332 unknown across 342 files. All 342 need rights evidence and all 326 active slots need final movement approval. Existing LTX notice retained pending checkpoint and asset evidence. No female generation.

## M5 · 28 December 2026 · IMPLEMENTED — VERIFICATION PENDING

[Catalogue](FITSYNC_ACHIEVEMENT_CATALOGUE_AUDIT.md) and [extended manifest](../AwardTests/Inventory.csv). 130 definitions, 130 unique mapped transparent PNGs and 130 compiled lookups. Zero missing, duplicate, corrupt, added or replaced. 19 original, 110 batch, one pre-existing local completion. All 130 require rights verification. Unchanged 299,925,334 source bytes. No added Watch art. The iOS Debug simulator product contained 226,558,312 bytes of compiled assets across all features. No isolated artwork size delta claimed.

[Implementation, tests and acceptance](FITSYNC_M5_IMPLEMENTATION_REPORT.md)

## M6 · 28 December 2026 · PARTIALLY COMPLETE

ANALYTICS-02 uses TrainingAnatomy and MuscleFigure over the existing Recovery male/female front and rear sets. The shared forearm image and existing drawn glute contour remain in use because the rear layer sets omit glutes. No new overlay files, avatars, GIFs or award art. The diagram may group several regions under one catalogue label. Unmapped entries stay in the primary/secondary list. The fourth state uses lower opacity on the existing secondary pass. No assertion of complete alignment or redistribution rights. Validate both avatars, side-by-side contrast and the text alternative in M6-D03. All previous asset and license inventories remain in force.

[Implementation evidence and outstanding checks](FITSYNC_M6_IMPLEMENTATION_REPORT.md)

## M7 · 28 December 2026 · PARTIALLY COMPLETE

Inventory rechecked against bundled assets and manifests. Original files unchanged. Release simulator app 467,042,599 logical bytes. GIF playback cancellation improved. Full-frame allocations remain unmeasured.

| Asset keys | Source or provider and evidence | License, redistribution, attribution, modification and commercial use | Status |
|---|---|---|---|
| ExerciseGIFs filenames and SHA-256 | FITSYNC_EXERCISE_MEDIA_MANIFEST.csv, provenance.json, THIRD_PARTY_NOTICES.md. Free Exercise DB references alone do not identify creators | All five unverified for 342 GIFs (200,529,730 bytes). No LTX checkpoint-to-output proof | Blocked. 326 mapped variants (211 male and 115 female), 128 male gaps including seven holds and 224 female gaps. Human review required |
| Award assetName | AwardTests/Inventory.csv, existing and batch sources, generated reference row | All five require evidence by checksum. Source labels do not establish authorship | 130 unique transparent badges passed art audit. Rights unresolved |
| Recovery front/rear, overlays, icons | Assets.xcassets and existing audit. Creator evidence incomplete | All five pending owner evidence | Reused unchanged. Shared forearm and drawn glute fallback retained |
| Online images, video IDs and user photos | Provider links, individual owners and THIRD_PARTY_NOTICES.md | No redistribution inferred. Check provider terms, consent and attribution before bundling or promotion | External review open |
| System fonts, symbols and frameworks | Apple platform terms and third-party notices | Verify applicable use and marketing terms before release | No third-party runtime package identified |

Exact AI disclosure retained in ExerciseDetailView. Unknown assets retain their classification. No licensing clearance inferred from the software license, model availability or free distribution.

## M7 stabilization · 28 December 2026

342 Release GIFs checked with zero validation errors. Originals, awards and overlays retained. Redistribution, missing demonstrations, artwork licensing and motion review remain open. [Verified recovery receipt](FITSYNC_M7_IMPLEMENTATION_REPORT.md) and [investigation, stress results and acceptance](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md). Original restart cause unresolved. Permission wording corrected and per-call tracking validation reused. Physical privacy and performance gates remain open.

## M7-P0 persistence · 28 December 2026

No asset or catalogue changes. All media rights, motion, missing demonstration and artwork gates stay open. [Verified post-stabilization recovery](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p0-post-stabilization-receipt--28-december-2026). [Failure evidence and 140-test regression](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p0-critical-persistence-amendment). No new production correction. Public release blocked.

## M7-P0.1 forensic review · 29 December 2026

No original assets or exercise records changed. Synthetic evidence remains outside the repository. All rights, missing demonstration and motion gates remain open. [Capture, ledger and limits](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p01-failure-capture). [Preservation receipt](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p01-preservation-receipt--28-december-2026). Public release remains blocked.

## M7-P0.2 schema registration · 29 December 2026

No catalogue, media or rights changes. Standing Hamstring Hinge clarification, licensing, missing demonstrations and motion approval remain open. Persistence evidence confers no asset clearance. [Forensic findings, configuration matrix and execution ledger](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p02-schema-and-relationship-registration).
