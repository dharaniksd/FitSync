# FitSync Performance V2 · Final regression and archive readiness report

20 December 2026 · FitSync 1.0 (4) · Phase 11 in progress

**Decision — Hold archive and distribution.** Compilation and isolated regression checks passed. Signed archive validation, physical integrations, prior-release upgrade, privacy review, performance and accessibility acceptance remain open. See TESTFLIGHT.md for beta copy, proposed metadata and device checklists.

## Build and test record

- Xcode BuildProject succeeded for FitSync and FitSyncWatch Watch App (SE 3 simulator, watchOS 27.3). Returned to FitSync and iPhone Air. Both active test plans listed zero tests. The repository uses scripts and Xcode snippets.
- Generic iOS Release build with CODE_SIGNING_ALLOWED=NO succeeded including embedded Watch and widget. The sandbox blocked macro plugins initially. The retry outside the sandbox and final rebuild after accessibility changes succeeded. No signing, archive or distribution validation was performed.
- Reviewed Git diff against local HEAD. git diff --check HEAD passed. Branch feature/plan-workout-logging reported 18 ahead and 7 behind its tracking reference. The working tree already contained staged, unstaged and untracked work including deployment scripts and a screenshot ZIP. Review branch divergence, file inclusion and sensitive material before any commit.
- Run the three shell suites with sh. Run each *Check.swift snippet in the source context in its header. Dashboard and workout snippets initially timed out. The eight Dashboard outputs were true on rerun. Workout passed in the smaller Models/WorkoutSession.swift source context. Xcode combined some snippet logs. Counts below use unique named outcomes only. The phone logic suites preceded the final layout-only edits. Both edited files compiled in final Debug and Release builds.

| Suite | Successful outcomes | Scope |
|---|---:|---|
| DesignSystemTests/run.sh | 2 | Semantic contrasts in four modes and progress bounds |
| AwardTests/run.sh | 6 | Catalog, ranks, evidence, backfill and records |
| AwardTests/run-deletion.sh | 4 | Restart, deletion and rollback. Core Data logged store-change registration errors |
| DashboardCheck | 8 | Logged sets, attendance, week, plan selection and resume |
| LibraryCheck | 9 | Combined search, filters, validation and custom exercise persistence |
| WorkoutCheck | 16 | Input, previous sets, rest, pause, resume, interruption, records, finish and cancellation |
| ProgressCheck | 10 | Local dates, DST, boundaries, working volume, duration, records and empty history |
| ProfileCheck | 12 | Photo data, profile decoding, units, goal creation and editing |
| SetupCheck | 22 | Draft and terminal routing, failed writes, legacy data, history and units |
| CoachCheck | 14 | Filtering, plan candidates, context and links |
| TrophyCheck | 15 | Reduced motion, unlock, replay, favorites, XP and history deletion |
| WatchBridgeCheck | 19 | Units, template, stale commands, reconnection, rest, duplicate prevention and summary |
| WatchReceiverCheck | 7 | Offline cache, expiry, malformed and out-of-order delivery |
| Total | 144 | 12 Swift Testing tests and 132 snippet outcomes |

AwardTests/SwiftDataCheck.swift separately reported replay true/true, one completed workout, 250 kg external volume, one working set, 200 XP and 19 matching images in its isolated fixture. XP survived deletion and the other account remained empty. These are test observations only.

## Simulator evidence

- Fresh install on a new iPhone 17e simulator running iOS 27.3 showed Welcome. Traversed all seven screens, blank identity, Back, skipped measurements, termination at Goals, successful resume, Build Muscle, routine defaults, unpaired Watch, skipped connections and Ready. No unsolicited prompts. Finish and relaunch opened Today. Whole-flow Skip was tested at the checkpoint layer only.
- Separate in-place update from the pre-fix to post-fix build on that simulator retained the setup marker byte for byte and opened Today. A capture after five seconds still showed loading under concurrent build load. A later capture showed Today. This is not a launch benchmark. Older production data, incomplete historical profiles and production upgrade migration remain unverified.
- Dark iPhone 17e (390 × 844) opened all tabs. Light iPhone Air (420 × 912) displayed Today. Sampled primary targets measured 56 pt, chips 44 pt, tabs 54 pt and native inset segments 32 pt. No custom URL handler or scheme found in reviewed sources. Verify widget and notification launches separately.
- Watch active and offline accessibility previews rendered with SE 3 and Ultra 4 destinations selected. The preview images have equal pixel dimensions. Confirm actual case-size layouts on hardware. No real WCSession exchange was inferred from previews.

## Accessibility and performance

- Dynamic Type verdict — FAIL for blanket coverage. Calendar weekday and date labels (AttendanceCalendarView.swift lines 391 and 448) and analytics grid labels (AdvancedAnalyticsView.swift lines 729 and 745) retain fixed sizes. Validate adaptive alternatives and calendar accessibility at AX5.
- VoiceOver verdict — FAIL for full acceptance. Legacy RestTimerView.swift lines 130–144 uses icon-only pause and reset without explicit action labels. The active session has separate labeled controls. Check actual traversal, pronunciation and focus recovery on device.
- Contrast verdict — PASS for tested palette combinations, NEEDS VERIFICATION for system tints, overlays and rendered artwork. No claim of global compliance.
- Fixed onboarding Back and Skip hit areas after measuring 20.3 pt accessibility frames. Moved minimum frames inside labels. Replaced two fixed 9 pt mood rows with one scalable calendar grid with selection traits and a checkmark. Re-measure on device. Confirm emoji, wrapping and notes persistence. Test System appearance, landscape keyboard, safe areas, motion and error recovery throughout.
- Today queries sessions and the exercise library. Startup prepares store backups before opening. GIF thumbnails limit decoded frame size but animation retains frame arrays. Profile launch, peak memory, CPU, scrolling, awards and GIF playback with Instruments on large datasets. No CPU, memory, frame rate or battery measurements were collected.
- UI coverage is sampled. Plan/template CRUD and import, demonstrations, live rest notifications, record feedback, calendar editing, muscle overlays, AI unavailable state, photo picker, denied permissions and offline recovery still require the manual checklist. HealthKit is phone-side. The Watch bridge transmits relevant workout values including unit and increment. No full profile sync was assumed.

## Identity and archive gates

| Product | Built bundle ID | Display name | Minimum OS |
|---|---|---|---|
| iPhone | com.fitsync.workouttracker | FitSync | iOS 17.0 |
| Watch | com.fitsync.workouttracker.watchkitapp | FitSyncWatch | watchOS 10.0 |
| Widget | com.fitsync.workouttracker.FitSyncWidgets | FitSyncWidgets | iOS 17.0 |

All built products report 1.0 (4). Watch companion ID matches iPhone. Team YZP837D2JN, signing settings, bundle IDs, names, deployment targets, Health purpose strings, HealthKit entitlement, app group and entitlement files show no Phase 11 changes. The built iPhone name is FitSync. Confirm that name against the intended FitSync nepo identity before release.

Pre-existing differences from HEAD include build 1 to 4, ITSAppUsesNonExemptEncryption set to false for phone and Watch, widget SpringBoard launch scheme changes and design-system file additions. Confirm export declaration accuracy. No project PrivacyInfo.xcprivacy was found despite UserDefaults use. Review required-reason declarations, store privacy answers and actual data use before archiving. No release configuration edits were made.

Keep Phase 11 open until device evidence, accessibility fixes, prior-release upgrade, privacy review, branch reconciliation and performance sign-off are recorded. Obtain explicit authorization separately for commit, archive and distribution.

## Physical-device follow-up · 20 December 2026

Xcode built for the connected iPhone (iOS 27.3) and paired Apple Watch (watchOS 26.6.1). CoreDevice found FitSync and its Watch companion at 1.0 (4). Xcode launched the current iPhone build. CoreDevice launched the installed Watch companion. The Watch build was not separately reinstalled.

**Live snapshot delivery passed.** The phone reported an activated WCSession, a paired Watch, installed companion and nonempty outgoing application context. Initially the Watch was unreachable and confirmedAt was nil. After foregrounding the Watch app, reachability became true and confirmedAt became non-nil. In this build only a successful Watch acknowledgment of a decodable training snapshot sets that value. This verifies the live message and reply path. It does not establish delivery of every field, background context receipt, radio-disconnection recovery or exactly-once workout writes.

HealthKit reported available. Debugger-only authorization expressions were interrupted with EXC_BAD_ACCESS during evaluation. LLDB restored execution and the app continued responding. No permission result was inferred. No test workouts, Health samples or permission changes were requested. Remote UI synthesis supported simulators only. Physical UI, authorization, delivery, workout editing, duplication, performance and release gates remain open. No personal screenshots or health values are included.
