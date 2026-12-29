# FitSync Performance

FitSync Performance is the internal name of the SwiftUI design system. The shipping name, identifiers, deployment targets, entitlements and signing remain unchanged.

Phase 1 adds opt-in presentation code to the iOS app. The catalog is debug-only. Production screens still use their existing appearance. FitSyncApp applies UserSettings.appTheme to the scene, including the System default. Components follow the inherited appearance. No second preference or startup work is required.

Keep the SwiftData schema, backup and seeding logic, profile file, preferences, award grants and rules, media lookup, shared snapshots and integrations intact. Display only recorded or derived data with honest empty and unavailable states. Keep preview fixtures separate from live data.

Use the [design guide](DESIGN_SYSTEM.md), [screen plan](SCREEN_MIGRATION_PLAN.md), [tracker](IMPLEMENTATION_TRACKER.md) and [QA checklist](UI_QA_CHECKLIST.md). Each phase needs approval before implementation. Review the affected files, dependencies, risks and acceptance criteria first. Record the diff and verification results before stopping for the next approval.

## Phase 2 — Navigation and Today

The five native tabs are Today, Train, Progress, Coach and You. RootView keeps the original stacks and segmented destinations. The tab tint and Today content use Performance colors. Legacy destinations retain indigo until their foregrounds and controls are migrated. The floating resume control remains a bottom safe-area inset and hides while the workout editor is visible.

Today reads the existing profile display name, local time, active plan, session queries, weekly target, training attendance and award snapshot. An unfinished session takes priority over plan and quick-start actions. An eligible plan uses PlanProgress.next and the existing planned-workout handler. When there is no plan or workout today, a weekday suggestion comes from Quick Start's existing Monday–Saturday list. Sunday offers the routine picker without a prescribed session.

Weekly training days combine completed workouts, attended records and manually completed plan days. Workout count and duration use finished sessions only. The muscle diagram uses the original front/back figures and red/orange overlay geometry. Today includes logged positive-repetition strength sets from finished sessions in the last seven calendar days, excluding warm-ups. Highlights reflect workout timestamps under 24 hours and 24–48 hours. No readiness or physiological recovery percentage is inferred. Older or unmapped groups remain in the list.

The achievement preview reads the most recent grant or the first enabled completed-workout milestone. The gallery handles retry and details. The dashboard does not grant awards or modify catalog data.

## Phase 3 — Training and exercise library

Start Workout uses the existing six-day Quick Start schedule and its original session creation handlers. The Train library keeps its Plans, Templates and Exercises sections. Plan titles wrap within the card and detail header. Weekly rows retain the existing completion and skip rules, active session protection and start date. The first week's workout count comes from the plan's training days. Plans with no weeks omit this count.

Exercises and the template exercise picker share ExerciseFilter. Every query word must occur in at least one of name, muscle or equipment. Nonempty selections combine with the query and with each other. A nil filter means unrestricted, so a stored custom value named All remains distinct. The library's export still uses the filtered results.

The exercise editor offers category and equipment choices from the catalog, an unspecified option and custom entry. Changing type leaves the current values available. Unrelated edits keep custom muscle and equipment strings verbatim. Exercise writes use the existing LibraryWrite save and rollback boundary. Removed local photos are deleted only after a successful edit. Existing exercise IDs, media lookups, anatomical layers, templates, relationships and session creation paths remain in place.

## Phase 4 — Active workout

The editor retains its existing session, selected exercise, unfinished-session prompt, set metadata and workout creation routes. The exercise header opens the existing guide with GIFs, video, instructions and history. Previous values come from the most recent finished workout containing logged sets of that exercise. Matching uses position within the same set type. The separate history disclosure retains load suggestions and the actions for applying them.

Weight entry uses the selected unit, supports decimal input and leaves zero blank for bodyweight work. Values persist in kilograms. Cardio accepts positive minute amounts or minutes and seconds. Seconds must be below 60. Invalid drafts disable completion without overwriting the last valid number. Workout options include exercise navigation, plate calculator and confirmed discard. The workout and rest timers have independent pause controls. The active editor continues to use its own deadline, notification and Watch paths.

WorkoutLog groups existing clock and SwiftData transitions in the editor source for isolated verification. A background transition saves the draft session. Elapsed time continues from the persisted start, while paused time stays frozen. The recap uses the existing volume and energy calculations, Apple Health status and sharing. Personal record labels read the evaluator's session and exercise identifiers from the award ledger as it refreshes. No new records, grants or XP are created by the view.

## Phase 5 · Profile and goals

Phase 10 extends optional setup to first launch. You and Coach retain profile editing. Preferred weekdays and weekly count are independent. Conflicts are surfaced for explicit correction.

Goal edits preserve identity and type. Completed targets stay locked. Volume and lift targets use kilograms to match stored set values. Bodyweight targets retain the original comparison rule of meeting or exceeding the target. New and explicitly saved bodyweight goals record their unit under goalWeight.<UUID> in local defaults. Older bodyweight goals lack source-unit metadata and use the current setting until saved. No historical values were migrated. Check older imperial targets before relying on them.

## Phase 6 · Progress and analytics

Overview uses the past 7, 30 or 365 local calendar days including today through the current instant. Only finished sessions contribute. Frequency counts workouts, while training days count distinct dates. Volume uses existing set weight times reps including warmups, converted once from kilograms. Duration sums stored seconds. Load and rep improvements use unique session, exercise and record-type keys from the award ledger. A dash indicates an unavailable snapshot. The separate Records list also retains saved PersonalRecord entries. Muscle distribution counts exercise entries by primary muscle and highlights mapped anatomy. These counts do not predict recovery.

## Phase 7 · AI Coach

Coach uses the existing local AIWorkoutAnalysisService and WorkoutAnalysisViewModel. Inputs include completed workouts through the current time, the exercise library, saved training preferences, weekly target, units and an optional current-day sleep and energy check-in. The workout-based recovery estimate remains separate from self-reported energy. No new readiness metric.

On supported iOS 26 devices the existing Foundation Models chat uses the report, selected recent sets and temporary conversation context. Model-generated exercise numbers are resolved only against permitted suggestions. Without options, chat can select a report topic only. Closing clears the conversation. Availability and language checks, the existing user-initiated Writing Tools editor and explicit Copy remain. No new network service, API, health-data transmission or automatic model request was added.

## Phase 8 · Trophy Room

The gallery reads AwardCenter snapshots and never issues grants. Rank, level and next threshold come from xp_ranks.json. The ledger supplies lifetime XP, grant dates, favorites and tracked values. Earned status takes precedence over current progress. Unavailable milestones have no recorded value. All 130 definitions across 14 categories retain their names and rules. Only 19 images are bundled as ready. The other 111 continue to use the existing tier and category fallback.

## Phase 9 · Apple Watch

The watchOS 10 app remains a companion. The iPhone owns the workout database, rest deadlines, Live Activity, attendance, finish and discard, notifications and Apple Health writes. The Watch does not create HKWorkoutSession objects or request new permissions. Timed sets, pause and resume, adding or removing exercises, and final workout confirmation remain on iPhone.

TrainingSnapshot keeps its original key and fields. The optional companion property is added only to the paired Watch payload after publishing the aggregate widget snapshot. It can contain up to 60 recent nonempty template titles and IDs, the current exercise and pending set with display units, or the latest completed workout totals. No workout database, personal profile, notes or new external service is involved. The phone uses the existing Today template population code and logged-set statistics.

The Watch sends connected actions through WCSession message data. Main-actor validation checks the unfinished workout, original pending set and units. Next requires the current exercise to be complete. Skip rest requires an identical, unexpired deadline. A start request carries its workout UUID and checks for an unfinished session or previously saved ID. A failed acknowledgement prompts a refresh rather than an automatic retry.

Offline operation uses the last application context. Elapsed time and rest use absolute timestamps. Weekly values roll over at week end and stale active status expires after eight hours. Reconnection requests the latest context. No independent offline logging or queued writes were added.

## Phase 10 · First-Time User Onboarding & Profile Management

Phases 0–10 are complete. Fresh installs see Welcome before Today. Existing stores, profiles and preferences bypass first-time setup. A protected FitSyncSetup.json checkpoint tracks progress independently of seeded library content. Skip and successful completion remove draft contents. The existing profile and settings remain authoritative after setup. Optional JSON fields allow older profiles to load without a database migration.

History stores centimeters and kilograms. A previous value with no recorded date keeps an unknown date. Avatar choice is separate from gender. Maintain Fitness extends the existing goal enum and uses the general fitness Coach path. Health and reminder prompts require a user action. There is no account or remote profile restore.

Phase 11 · Quality Assurance & TestFlight Preparation is in progress.

## Phase 11 evidence

See [regression results and archive decision](PHASE_11_QA.md) and [beta copy and acceptance checklists](TESTFLIGHT.md). Physical-device and release checks remain open.
