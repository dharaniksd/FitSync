# UI verification

## Permanent simulator safeguard

Before every automated application or UI test run, including retries and Watch tests, inspect the available Xcode destinations for the intended scheme. Select the intended simulator explicitly by its unique destination identifier (UDID). Never rely on the previous Xcode selection or a display name alone.

Verify that the selected identifier matches the intended simulator, the platform is iOS Simulator or watchOS Simulator, and the target is neither a physical iPhone nor a physical Apple Watch. For a paired run, verify both endpoints. Record the scheme, simulator identifier and runtime with the results. If a tool cannot select and verify the identifier, use an identifier-capable test runner or stop and report the blocker.

If the intended simulator is missing, unavailable or ambiguous, stop and report the blocker. Never fall back to a physical device. Physical execution requires explicit owner approval for that run.

## Phase 1 evidence

- [x] Build the FitSync scheme in Xcode after final source changes.
- [x] Run sh DesignSystemTests/run.sh for semantic contrast in four appearance and contrast combinations, plus bounds and invalid progress.
- [x] Run sh AwardTests/run.sh and sh AwardTests/run-deletion.sh.
- [x] Render Light and Dark catalog previews, 320-point AX3 controls, dark AX5 indicators and light AX5 states. Inspect visible content for truncation. The compact preview constrains width on the same simulator.
- [x] Confirm the diff leaves production views, models, existing preferences, identifiers and capabilities intact.

## Phase 10 · First-Time User Onboarding & Profile Management

- [x] Exercise setup checkpoints, failed writes, terminal states, legacy profile decoding and measurement history with DesignSystemTests/SetupCheck.swift.
- [ ] On a fresh install time the seven screens. Check Back, skip, termination, relaunch, Today routing and a history-only upgrade.
- [ ] Check photo replacement and removal, optional birth date, independent avatar and gender, imperial fractions, goal choices and conflicting days. Verify You and Today after saving.
- [ ] Test denied and unavailable Health, reminders and Watch pairing on hardware. Verify no unsolicited prompts or duplicate sync.
- [ ] Traverse with VoiceOver, large type and Reduce Motion on a compact phone in both appearances.

## Phase 11 · Quality Assurance & TestFlight Preparation (in progress)

### Device and feature adoption checks

- [ ] Check System appearance changes and persisted overrides on device.
- [ ] Inspect VoiceOver order, selected traits, search clearing, numeric field labels, error feedback and spoken percentage values.
- [ ] Exercise keyboards with decimal commas, optional numbers and unit changes. Check focus with external keyboards.
- [ ] Test long translations, right-to-left layout, largest type, narrow devices and landscape.
- [ ] Verify Increase Contrast, Reduce Motion and Reduce Transparency in running screens.
- [ ] Verify minimum interactive regions, disabled states, destructive confirmation and cancellation.
- [ ] Exercise empty, populated and error states with isolated test data.
- [ ] Before release verify unfinished sessions, existing workouts, awards, integrations, Watch and widget snapshots on supported devices.

## Phase 2 evidence

- [x] iPhone 18 Pro simulator in Dark appearance. Visit Today, Train, Progress, Coach and You. Verify selection and return to Today.
- [x] Open Quick Start, Templates and Achievements, then navigate back. Verify the first milestone wording and bottom clearance. The final card ended 16 points above the tab bar.
- [x] Inspect simulator accessibility names, selected tabs, weekly progress and training-day status. This is a hierarchy inspection only.
- [x] Render light and dark previews for empty, active, returning and planned cases, plus the resume inset. Check 320-point AX3 Today and AX3 recovery. Confirm the original anatomy and overlays render.
- [x] Run DesignSystemTests/DashboardCheck.swift with Xcode RunCodeSnippet in TodayView.swift. Expect eight true results covering logged working sets, active-session exclusion, attendance deduplication, week length, next plan day, active-day exclusion, resume lookup and the seven-day cutoff.
- [ ] Verify VoiceOver speech and focus on a physical device. Exercise the active editor, planned workout creation, missing-exercise fallback and cancellation using disposable data during workout QA.

## Phase 3 evidence

- [x] Open Start Workout and return without creating a session. Visit Train, plan details, Week 8, template details and Bench Press.
- [x] Inspect a long plan name at 320 points with AX3. Check Light and Dark presentations in previews and the simulator.
- [x] Confirm a blank exercise name disables Save and typing a valid name enables it.
- [x] Run DesignSystemTests/LibraryCheck.swift with RunCodeSnippet in ExercisesView.swift. Expect nine true results for case and accent matching, muscle and equipment exclusion, filter reset, deduplicated choices, name validation, template relationship, editing and deletion after reopening the store.
- [x] Run the three standalone test scripts. Keep the SwiftData deletion-suite notification log caveat in the tracker.
- [ ] Verify VoiceOver speech, hardware keyboard behavior, photo access, remote media playback and full workout creation on a disposable device profile.
- [x] Retest the padded search header and searchable filter sheets on iPhone 18 Pro. The library went from 127 to 4 results for bench, 3 with Chest, and 1 with Barbell. Clear filters restored 127. The clear action measured 44 points high.
- [x] Confirm bundled GIF thumbnails load, custom muscle input returns to the exercise draft and Cancel leaves the library unchanged.

## Phase 4 evidence

- [x] Run DesignSystemTests/WorkoutCheck.swift in the context of ActiveSessionView.swift with Xcode RunCodeSnippet. All 16 checks passed. The snippet uses a disposable on-disk SwiftData container and a controlled timeline.
- [x] Check decimal dot and comma, blank bodyweight, invalid weight, positive whole reps, duration parsing and prior-set matching by type.
- [x] Reopen a running session and a paused session. Check remaining rest, manual rest pause, resumed elapsed time, discarded sessions, logged-only volume, single attendance and award ledger evidence.
- [x] In an isolated simulator store, start a routine, enter 22.5 kg and 6 reps, complete a set, pause and resume rest, background the app, reactivate, pause the workout, save and leave, resume and minimize.
- [x] Confirm the original interrupted simulator session reopens after process relaunch, with its completed set and elapsed time preserved and expired rest cleared. One intermediate installation used a different fresh container.
- [x] Check pending-set confirmation, recap, sharing control and Done. An isolated workout with one logged set showed 135 kg. A separate unfinished 15.5 kg entry was excluded.
- [x] Confirm an empty session disables Finish and requires discard confirmation. Check that previously completed history remains.
- [x] Verify Next moves from weight to reps, Done dismisses the keyboard and the bottom actions return.
- [ ] Check physical haptic and audio output, VoiceOver speech, real Apple Health writes and paired Watch delivery. Verify the award safe-area change with a new unlock on device.

- [x] Review light, compact dark and AX3 set rows. Confirm Working fits on one line at compact width.

## Phase 5 · Profile and goals

- [x] Render setup in light and compact dark appearance, plus goal creation in light and dark accessibility text.
- [x] Run DesignSystemTests/ProfileCheck.swift via Xcode RunCodeSnippet in GoalsAndAchievementsView.swift. Check decimal separators, invalid input, email, feet and inches, weight conversion, profile JSON round trip, goal validation, draft isolation, persistent create and edit, and bodyweight unit retention.
- [x] Inspect the weekday binding to confirm loading preferences does not overwrite an independently edited weekly count.
- [ ] On device, try setup deferral, photo editing, keyboard and ruler input, existing profile save and relaunch, theme switching, VoiceOver, weekday overrides and reminder delivery.
- [ ] Verify legacy imperial goals against known targets. Older records have no unit metadata.

## Phase 6 · Progress and analytics

- [x] Run DesignSystemTests/ProgressCheck.swift with Xcode RunCodeSnippet in ProgressChartsView.swift. Check local midnight across DST, inclusive dates, unfinished and future exclusions, duration, volume and pounds, same-day grouping, cross-year weeks, ledger deduplication, missing records and empty history.
- [x] Check compact dark dashboard and larger-text empty state. Correct the single-day chart axis to span the whole selected period.
- [ ] Verify VoiceOver speech, history navigation and editing, attendance sheets, anatomy selection and PDF export on device.

## Phase 7 · AI Coach

- [x] Run DesignSystemTests/CoachCheck.swift via RunCodeSnippet in WorkoutAIAnalysisView.swift. Check empty history, future and unfinished exclusions, same-day restrictions, report factors, filters, editing and refresh, guarded plan selection, duplicate names and working-set context.
- [x] Render light, returning-user dark and 320-point accessibility previews.
- [ ] Verify live Apple Intelligence generation, disabled or unsupported locale behavior, Writing Tools, VoiceOver, profile load failure, midnight rollover and end-to-end check-in saving on device. Confirm low energy, short sleep and saved limitations continue to suppress exercise options.

## Phase 8 · Trophy Room

- [x] Run DesignSystemTests/TrophyCheck.swift via RunCodeSnippet in AwardViews.swift. Exercise 15 checks in an isolated on-disk store including repeat refresh, relaunch, earned dates, favorites, retained grants, XP, all categories, thumbnail dimensions and motion gating.
- [x] Render dark, compact light, accessibility text, earned and locked detail previews. Recheck compact filter text after stacking controls.
- [x] VoiceOver source review passed for named controls, grouped cards, hidden decorative art, labeled progress and text alternatives to color.
- [ ] Confirm spoken order, tilt, haptics, system Reduce Motion and memory pressure on device. Peak memory was not profiled.

## Phase 9 · Apple Watch

- [x] Run WatchReceiverCheck.swift in the Watch app entry file. Validate old cached snapshots, disconnected timing, expiry, week rollover, malformed data, reconnection and out-of-order delivery.
- [x] Run WatchBridgeCheck.swift in WatchConnectivityManager.swift using a temporary store with notifications suppressed. Check starts, stale and duplicate requests, unit conversion, rest, exercise advance, completion and single attendance.
- [x] Render 40 mm previews for active logging, Crown input, rest, last workout and offline larger text.
- [ ] On a paired Watch and iPhone, start from both devices, edit the same pending set, log and advance, and compare weights in kg and lb. Check physical Crown detents, VoiceOver, haptics, small and large screens.
- [ ] With the Watch awake, disconnect Bluetooth and Wi-Fi. Check saved totals, rest expiry and disabled writes. Reconnect, foreground both apps, verify refresh without replay, then repeat with a lost acknowledgement and a relaunched app.
- [ ] Test wrist-down, low power, locked iPhone, app suspension and background WCSession delivery. Check Live Activity, rest and completion notifications. Finish once on iPhone and confirm a single workout, attendance record and authorized Apple Health entry with the same external UUID. Verify denial, pause, discard and partially logged sessions. Validate mixed versions and that widgets display aggregates only.

## Phase 11 evidence

See [regression results and archive decision](PHASE_11_QA.md) and [beta copy and acceptance checklists](TESTFLIGHT.md). Physical-device and release checks remain open.

- [x] Physical phone and paired Watch builds, app launches and live training snapshot acknowledgment verified. See PHASE_11_QA.md for limits.

## Phase 12 · AI Workout Planner & Smart Import/Export

- [x] Run isolated ExchangeCheck for validation, alias and ambiguous matching, duplicate protection, rollback, exercise/template round trips, inactive versions, workout launch, saved history, unchanged award archive, prompt privacy and backup restore.
- [x] Rerun library checks and award evaluator regression tests.
- [x] Run both FitSyncExchangeUITests on the iPhone 17 simulator. Invalid JSON was blocked and the custom exercise review, save and export preview flow passed.
- [x] Validate the three sample JSON structures and round-trip all nine built-in plans through the v1 codec.
- [ ] On iPhone and iPad, open You → Import & Export with light and dark appearances, accessibility text sizes and VoiceOver. Check long names, sheet controls and match announcements.
- [ ] Use Files and fenced JSON. Resolve ambiguous exercises, replace, skip, create and cancel. Check unsupported versions, large inputs, repeat imports and comparisons.
- [ ] Share a plan to Files, open on a second device and verify exercise assets and target notes. Confirm inactive status, preserved records and no new XP.
- [ ] Verify report boundaries with a local midnight workout. Inspect weights in both units, measurements, records, possible substitutions and all opt-outs.
- [ ] Copy a prompt, review the returned JSON, import a revision, activate manually and log a workout with a paired Watch. Verify earlier history and the backup restore flow.

## Phase 13 · Apple Health, smart logging and Watch workouts

### Automated evidence

- [x] Xcode simulator builds for FitSync and FitSyncWatch Watch App. Watch build destinations include SE 3 (40 mm) and Ultra 4 (49 mm). Build success does not verify visual layout.
- [x] Run DesignSystemTests/HealthLoggingCheck.swift in WatchConnectivityManager.swift with Xcode RunCodeSnippet. Synthetic activities exercise duplicate import, conflicting time ranges, linking and absent measurements. Check mapping, explicit values, zero load, replay, undo and completion.
- [x] WatchBridgeCheck in WatchConnectivityManager.swift, WatchReceiverCheck in FitSyncWatchApp.swift, WorkoutCheck in ActiveSessionView.swift and ExchangeCheck in ExchangeViews.swift passed. Use default preferences on a clean simulator.
- [x] sh AwardTests/run.sh passed six checks. sh AwardTests/run-deletion.sh passed four with the existing Core Data registration diagnostic.

### Physical acceptance still required

Use a designated test profile and paired devices. Record only OS versions, outcomes and nonpersonal diagnostics. Do not delete unrelated Health data.

- [ ] Install over a prior-release store. Compare profile, units, active drafts, history, plan links, XP and achievements. Back up and restore into a separate test installation. Confirm no automatic Health replay.
- [ ] Test unavailable Health, denial, workout-only permission, energy denied, read-only, revoked and full permission independently. Confirm local logging, clear explanations, no false read status and retry after reinstating access.
- [ ] Start a four-exercise workout on iPhone. Log on both devices simultaneously, pause on Watch, resume on phone and finish on Watch. Repeat with a Watch template start and iPhone finish. Verify one workout, one attendance, one volume contribution and one award evaluation outcome.
- [ ] Enter 50 kg × 12 on an unplanned working set, add a set and verify carry-forward. Check zero load, lb conversion, comma decimals, planned targets, warm-ups, drop sets, bodyweight, cardio levels, supersets, undo and manual overrides. Disable auto-fill and progression independently.
- [ ] Disconnect during a set. Relaunch Watch before reconnecting. Verify the pending set remains visible and applies once. Change the phone draft before reconnecting and verify conflict review. Test out-of-order delivery, phone termination, restart, resume and discard.
- [ ] Adjust rest on either device, lock the phone, lower the wrist and verify one countdown, correct deadline after pause or skip, and no repeated haptics. Confirm manual finish remains required. Verify record and award alerts respect preferences.
- [ ] Start Watch-only activity offline, verify live sensors against Health, pause and recover. Reconnect with mirroring and metric sharing on and off. Check elapsed time, pace, save, failed-save retry and import. Compare Health and Fitness workout totals, calories and eligible rings.
- [ ] Start an Apple Workout first. Verify conflict handling, ignore, standalone import and confirmed link for an overlap. Repeat with a second source and ambiguous candidates. Retry export after interruption and verify no duplicate workouts or energy samples.
- [ ] Verify VoiceOver, Dynamic Type, Crown editing, contrast, light and dark modes and long names on small and large Watches. Profile battery, message count and memory during an extended workout. Check that no health values enter production logs.

## Active Workout V2

- [x] Run FitSyncExchangeUITests/testWorkoutSetCards() with the isolated in-memory fixture. Complete, open and save the editor, then undo.
- [x] Inspect simulator screenshot and hierarchy. Confirm green check, one current set, neutral upcoming card and 44 pt Edit and Undo controls.
- [ ] Check template and plan targets, matching history, lb conversion, zero load, time, distance and effort. Edit values and check final volume, records and awards.
- [ ] Add and delete through zero sets. Skip and restore a partially completed exercise. Verify progress and Add Set visibility with keyboard and rest controls.
- [ ] Check light and dark themes, VoiceOver, AX3, landscape, Reduce Motion and scrolling. Disable automatic rest, then enable it and relaunch during a paused rest.
- [ ] Pair a Watch, log simultaneously, disconnect, undo and reconnect. Confirm one Health workout with the correct owner and no duplicate energy or awards.
- [x] 2026-12-27 · Xcode simulator build passed including the embedded Watch app. HealthLoggingCheck, WatchBridgeCheck and WorkoutCheck passed in disposable stores. Coverage includes selection and skip counts, protected values, replay rejection, measured sets, reconnection, rest recovery, logged-only history, weight records and single attendance. Health checks used synthetic activities.
