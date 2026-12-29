# Implementation tracker

| Phase | Status |
|---|---|
| 0 — Architecture and UI audit | Complete |
| 1 — Global design system | Complete |
| 2 — Navigation and Today | Complete |
| 3 — Training and exercises | Complete |
| 4 — Active workout | Complete |
| 5 — Profile and goals | Complete |
| 6 — Progress and analytics | Complete |
| 7 — Coach | Complete |
| 8 — Achievements | Complete |
| 9 — Watch and companion UI | Complete |
| 10 — First-Time User Onboarding & Profile Management | Complete |
| 11 — Quality Assurance & TestFlight Preparation | In progress, release checks open |

## Phase 1 · 2026-12-20

Added five Swift sources under FitSync/DesignSystem and their iOS group and build references in FitSync.xcodeproj/project.pbxproj. Added DesignSystemTests/PaletteTests.swift and run.sh plus the five documents in this directory. No screen migration, theme override, schema change or new dependency.

| Check | Result |
|---|---|
| Xcode BuildProject, FitSync | Passed, final build 6.135 seconds |
| DesignSystemTests/run.sh | 2 tests passed, contrast test covers four combinations |
| AwardTests/run.sh | 6 tests passed |
| AwardTests/run-deletion.sh | 4 tests passed with Core Data notification-registration log errors |
| Xcode test discovery | 0 scheme tests, standalone suites used |
| RenderPreview | 5 previews rendered on iPhone 18 Pro, iOS 27.3 |

The first AX5 pass compressed text. Scrollable previews and vertically flexible labels resolved visible truncation on the second pass. No physical-device, VoiceOver or interactive keyboard verification was performed. See [open QA checks](UI_QA_CHECKLIST.md). Watch and widget sources were unaffected. No archive or distribution.

## Phase 2 · 2026-12-20

Updated RootView, TodayView, ActivePlanHomeCard, AdvancedAnalyticsView and AwardViews. Added DesignSystemTests/DashboardCheck.swift as an isolated Xcode snippet outside app target membership. Updated this tracker, the design overview, screen migration plan and QA checklist. Kept the original start, resume, completion and award evaluation logic. No project, asset or persistence changes in this phase.

| Check | Result |
|---|---|
| Swift Testing suites | 2 design system, 6 awards and 4 deletion tests passed. Core Data again logged a notification-registration error during deletion checks |
| In-memory dashboard checks | All eight returned true |
| SwiftUI previews | Eight scenarios rendered, including light, dark, compact AX3, recovery and the active-workout inset |
| Simulator routes | Five tabs, Quick Start, Templates, Achievements and back navigation verified |
| Accessibility and safe areas | Accessibility hierarchy inspected. Final Today card cleared the tab bar by 16 points |

The simulator had no unfinished session. The resume action was checked through an in-memory lookup and visual previews. Live workout changes were avoided. Physical-device VoiceOver and full workout lifecycle checks remain open. No release operations performed.

Final FitSync BuildProject passed in 5.335 seconds. Re-rendered planned, active and resume-bar previews after correcting singular exercise labels.

## Phase 3 · 2026-12-20

Updated Start Workout, Train, plan and week details, planned logging, templates and their editor, exercise library, exercise detail and exercise creation and editing. Shared list styling, exercise artwork and searchable choices keep presentation consistent. The app still uses the existing schema, seed data, media assets and workout creation handlers.

| Check | Result |
|---|---|
| Xcode BuildProject | FitSync succeeded |
| Standalone Swift Testing | 2 design system, 6 award and 4 deletion tests passed. Core Data logged a notification registration error in the passing deletion suite |
| DesignSystemTests/LibraryCheck.swift | Nine checks returned true, including temporary on-disk store reopen after creation, edit and deletion |
| Simulator | Start Workout, plan detail, week, template detail, exercise detail and back navigation verified. Blank and nonblank exercise names changed Save availability |
| Previews | Light library and plans, dark exercise editor and a 320-point AX3 long-title plan card |

The first simulator run exposed a clipped filter header and keyboard overlap with the original picker menus. Added row insets and moved choice lists into searchable sheets. Live data was not used for destructive checks. No archive, upload or distribution.

Final simulator check confirmed header clearance, searchable sheets without keyboard overlap, the combined Bench Press result and reset to the full library. Final FitSync build passed in 9.819 seconds. The build log included an App Intents metadata extraction warning. The three standalone suites passed again.

## Phase 4 · 2026-12-20

Updated ActiveSessionView, ExercisePreviewSheet, PerformanceControls and AwardViews. Added DesignSystemTests/WorkoutCheck.swift. No persistent model, calculator, notification service, Watch or HealthKit service changes. Temporary simulator store selection was removed from FitSyncApp before final verification.

| Check | Result |
|---|---|
| Swift Testing | 2 design system, 6 awards and 4 deletion tests passed. The deletion suite again logged a Core Data notification registration error |
| WorkoutCheck | 16 isolated checks passed |
| Simulator | Start, log, rest, background and reactivate, pause, save and leave, resume, minimize, relaunch, completion and discard verified |
| Keyboard | Initial dismissal failed. Retest passed with explicit field focus, Next and Done |
| Record feedback | Confirmed the evaluator emitted a load record for improved weight at the same repetitions and no false rep record |

The first award banner overlapped the summary. Its host now reserves top safe-area space while an award is pending. Real HealthKit, paired Watch, physical haptics and VoiceOver speech remain device checks. No distribution operations.

Final Xcode build succeeded in 1.915 seconds. All 16 workout checks passed again. Reviewed light, compact dark and AX3 previews. Corrected the compact set picker wrapping and verified the new rendering.

## Phase 5 · Profile and goals

2026-12-20 · SettingsView.swift and GoalsAndAchievementsView.swift updated. Added DesignSystemTests/ProfileCheck.swift. No schema, project, identity or deployment changes.

Xcode BuildProject succeeded. All 12 ProfileCheck assertions, 2 design system tests, 6 award tests and 4 deletion tests passed. The deletion suite logged its existing Core Data notification registration error. Four previews rendered. Full device interaction, VoiceOver, photo permissions and notification delivery remain manual checks. Stop here for approval.

## Phase 6 · Progress and analytics

Updated RootView, ProgressChartsView, AdvancedAnalyticsView, AttendanceCalendarView, HistoryView, SessionDetailView and ExerciseStatsView. Added DesignSystemTests/ProgressCheck.swift. Xcode build succeeded. All 10 isolated analytics checks and 12 existing regression tests passed. The deletion suite retained its Core Data notification registration warning. No persistence or award rule changes. Await approval before Phase 7.

## Phase 7 · AI Coach

Updated WorkoutAIAnalysisView.swift, CoachChatView.swift and SettingsView.swift. Added DesignSystemTests/CoachCheck.swift. Xcode BuildProject succeeded. All 14 focused checks and 12 existing regression tests passed. The deletion suite retained its Core Data notification registration warning. Light, dark and compact accessibility previews rendered. No change to AIWorkoutAnalysisService, WorkoutAnalysisViewModel, persistence or network services. Stop before Phase 8.

## Phase 8 · Trophy Room

Changed AwardViews.swift, TodayView.swift and GoalsAndAchievementsView.swift. Added DesignSystemTests/TrophyCheck.swift. Final Xcode build succeeded. All 15 TrophyCheck assertions, 2 design system tests, 6 award tests and 4 deletion tests passed. The deletion suite retained its existing Core Data notification registration message. AwardEngine, AwardStore, catalogs, artwork and persisted schemas are unchanged. Stop before Watch work.

## Phase 9 · Apple Watch

Changed the Watch ContentView and FitSyncWatchApp, shared TrainingSnapshot, iOS WatchConnectivityManager, TodayView and ActiveSessionView. Added DesignSystemTests/WatchBridgeCheck.swift and WatchReceiverCheck.swift. No changes to entitlements, deployment targets, HealthKit writes or persistent schemas.

Both Xcode builds succeeded on the Apple Watch SE 3 (40 mm) simulator destination and the original iPhone build destination. The original FitSync scheme and destination were restored. All 7 Watch receiver checks, 19 phone bridge checks, 16 workout checks, 2 design system tests, 6 awards tests and 4 deletion tests passed. The deletion suite logged the existing Core Data registration message. Five previews rendered. VoiceOver source review passed for labels and alternative Crown controls. Paired transport, background execution, VoiceOver speech, physical Crown and actual HealthKit delivery remain device checks in UI_QA_CHECKLIST.md.

## Phase 10 · First-Time User Onboarding & Profile Management

The launch router and You share the profile editor. Protected checkpoints resume setup offline. Phase 10 adds optional identity fields, avatar choice, body measurement history, secondary goals, routine preferences and explicit permission actions. No SwiftData schema or Watch payload changes.

Xcode built FitSync. Setup, profile and goal, Coach, design system, awards and deletion checks passed. The deletion suite retained the Core Data registration diagnostic. Simulator previews sampled both appearances and accessibility type. See UI_QA_CHECKLIST.md for outstanding device checks. Phase 11 has started.

## Phase 11 evidence

See [regression results and archive decision](PHASE_11_QA.md) and [beta copy and acceptance checklists](TESTFLIGHT.md). Physical-device and release checks remain open.

Physical follow-up verified a live Watch snapshot acknowledgment after reachability returned. Phase 11 remains open for device workout, HealthKit and other release gates.

## Phase 12 · AI Workout Planner & Smart Import/Export

Implemented local v1 JSON exchange, import review, exercise matching, new inactive versions, comparison, native sharing, configurable prompts and opt-in progress reports. Existing models and LibraryWrite handle persistence. No migration or API service is involved. See [exchange contract and limitations](../Exchange/README.md). Device and accessibility checks remain in the [QA checklist](UI_QA_CHECKLIST.md).

## Phase 13 · Apple Health, smart logging and Watch workouts

### Inspection and ownership

The iOS 17 and watchOS 10 targets already shared training snapshots. The phone owned SwiftData, logged-set history, attendance, rest deadlines, Live Activities and award evaluation. The Watch could select templates and submit strength sets online. The original Health path distinguished only mixed cardio and strength and guarded only the most recent export in memory. The Watch lacked HealthKit entitlements. No third-party service was added.

- **Shared workout** — Start on iPhone or choose a phone template on Watch. The iPhone serializes set edits, attendance and completion. The Watch can adjust weight or reps with the Crown, log timed sets, undo the last set for correction, navigate, skip, adjust rest, pause, resume and explicitly finish. The phone writes at most one workout per logical session, using stable external and sync identifiers and version 1 for workout and estimated energy. The stored end for the Health export uses start plus active duration. The actual finish date stays in SwiftData. Individual paused intervals are not reconstructed in Health.
- **Separate Watch activity** — Start Watch-only activity after finishing other recordings. HealthKit owns sensor collection through HKWorkoutSession, HKLiveWorkoutBuilder and its live data source. No second energy sample is added. When mirroring is available, You → Apple Health offers controls. Optional metric sharing to the paired iPhone is off by default, coalesced to at most one update every five seconds and kept in memory. Recovery requests the active session at launch and through the Watch recovery delegate. Save failures offer retry while the builder remains available. Import completed activities on the phone.
- **Categories** — FitSyncShared/WorkoutCategory.swift maps names, equipment cues and strength/cardio classification. Only logged sets vote for the primary category. Declaration order breaks ties. Choose a category in the active workout or change the automatic fallback in Health settings. The SDK has no circuitTraining case, so circuits use crossTraining. Regular rows and bicycle crunches remain strength exercises. Activity names and exercise metadata stay intact.
- **Permissions** — Open You → Apple Health → Health settings and imports. Select the required metrics, then review Health permissions. Workout-write access is independent of read visibility. Body mass supports existing strength awards. Activity imports, average heart rate and distance are opt-in. Energy can be disabled. The Watch requests access only on explicit start. Manage or revoke access in Health. No permission outcome is inferred from empty results.
- **Import and retry** — Review up to 200 visible workouts from the last 90 days. Source and time are shown. Existing Health UUIDs and FitSync external IDs prevent repeat imports. For overlap, category, start, end, duration and source rank candidates. Confirm a link or ignore the record. Import a nonoverlapping workout as a separate activity with one attendance record and no invented sets. Links retain existing sets and attendance. Measured energy takes precedence over the estimate in analytics. No third-party workouts are changed. When workout review is enabled, visible overlaps suppress automatic export. If recording in another app, turn off FitSync export and link after completion. The OS may hide other sessions. Pending exports are retried manually from Health settings.
- **Smart logging** — Manual fields and plan targets are protected independently. Eligible fields use the preceding completed set of the same type, then the corresponding set from the latest finished workout for that exercise, then existing defaults. Template reps remain planned. Warm-ups and drop sets remain separate. Only currently supported fields are filled. Imported target notes are interpreted in the original unit. Loads stay in kg. A logged set never completes a later one. The optional automatic progression follows order and alternates pending superset partners. Exercise-specific rest overrides the general timer. Configure these options under Smart logging and Watch feedback.
- **Recovery and privacy** — Snapshots carry optional fields for older clients. New Watch log requests have an event UUID, original draft, unit, set revision and timestamp. The Watch saves one unconfirmed set to a protected file, retries at activation or reconnect, and blocks further edits until acknowledged or explicitly discarded. Conflicts retain the pending values. Undo changes the revision. Other commands require a live connection. The last log UUID is saved with the set. The existing evaluator supplies new achievement and record alerts. No independent XP evaluator exists on Watch.
- **Compatibility** — Additive optional SwiftData fields on WorkoutSession, SessionExercise and SetEntry use inferred lightweight migration. Nil draft masks protect legacy values. No destructive fallback was added. Full JSON backups retain optional Health links and measured values. Restores never queue exports. Treat these backups as sensitive. Selective plan exports still exclude health history.

### Remaining work and boundaries

1. Shared workouts require the iPhone database. Fully independent multi-set Watch editing would require a replicated exercise and plan store, durable ordered operations and conflict review. The current outbox deliberately holds one set. Watch-only recording supports sensor activities and manual import. It does not create a second offline strength database.
2. Health review is foreground and user-initiated. No background observer, automatic import or automatic retry loop was enabled. Add an anchored observer after establishing retention, authorization and conflict rules for unattended imports. A workout not visible to FitSync cannot be deduplicated against other apps. Apple determines Activity Ring credit.
3. No separate fields exist for pyramid schemes, per-side reps, incline, resistance or set distance. Preserve explicit targets and current set types. Distance and derived pace are workout-level. Separate volume-record and streak alerts require evidence from the current catalog. Existing grants and record deltas drive Watch feedback.
4. Physical sensor quality, competing native Workout sessions, permission revocation, background haptics, crash recovery, Watch provisioning, energy usage and upgrade from a real prior-release store require device QA. The Watch cannot persist an ended HealthKit builder across a failed-save process termination. Retain the app until retry succeeds. Validate privacy disclosures before release.
