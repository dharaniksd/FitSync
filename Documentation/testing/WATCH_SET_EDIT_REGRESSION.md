# Watch editor regression · 29 December 2026

**Owner confirmed the build 20 editor worked as expected on the Series 8.** The follow-up check at 11:47 Atlantic found the same process and only the three prior build 18 crashes. Individual actions and timing were not reported, so W01–W30 still require case-level evidence. [Investigation](../bugs/WATCH_SET_EDIT_FREEZE.md). Xcode and CoreDevice identified Dharani’s iPhone (15 Pro, iOS 27.3, FitSync 1.0 build 18) and Dharani’s Apple Watch (Series 8, watchOS 26.6.2). Both paired with developer mode enabled. Instruments initially listed the Watch offline, then available. CoreDevice repeatedly failed to mount developer services while locked (12040 / 10003). After unlock, both FitSync processes were running and the companion also reported 1.0 (18). Time Profiler attached to the physical Watch and recorded a six-second baseline with 101 sample rows and zero potential-hang rows at the 250 ms threshold. No editor interaction was confirmed during recording. This is the installed build, not acceptance evidence for the candidate. Paired delivery and editor behavior remain unverified. Keep device identifiers out of the repository.

## Installed beta failure

After baseline recording, the owner reproduced an editor hang and relaunch on build 18. Three matching main-thread allocation aborts were collected from the Watch. See the [crash analysis](../bugs/WATCH_SET_EDIT_FREEZE.md). Exact field order was not recorded. No candidate hardware case is marked passed. Retest Weight and Reps separately on development build 20, confirm process continuity and check for new crash reports after each. The owner approved in-place replacement. CoreDevice verified 1.0 (20) on both devices and both processes launched. The first Watch launch returned LaunchServicesDataMismatch during registration. A retry succeeded without a reset or uninstall.

## Development build 20 hardware smoke check

A 90-second Series 8 Time Profiler recording returned 2,847 sample rows and zero potential-hang rows. The Watch process retained its PID across the window. Only the three previous build 18 FitSync crash reports were present afterward. No owner-confirmed edit during this window, so this establishes launch and short-term process continuity only. Confirm saved history on the phone and test the editors in a real or isolated workout.

## Automated evidence

| Run | Result |
|---|---|
| Clean generic iOS and watchOS Debug builds | Both signed with existing development profiles. Xcode BuildProject passed again after the journal timing probe |
| sh DesignSystemTests/run-watch.sh | 29 passed on macOS with fixture transport and Health clients. Includes 10,000 draft changes, invalid values, bounds, reversal, refresh, restoration, 30 projected logs at synthetic three-minute intervals, duplicate replay, offline receipts, simultaneous completion and delayed snapshots |
| sh AwardTests/run-deletion.sh | 64 passed including M7, one run. Historical intermittent deletion gate remains open |
| sh AwardTests/run.sh, sh DesignSystemTests/run.sh, sh DesignSystemTests/run-registry.sh | 18, 2 and 10 passed respectively, including library validation in the registry runner |
| FitSync-QA11 iOS simulator | testMobilitySetCard and testWorkoutSetCards passed. WatchBridgeCheck and HealthLoggingCheck passed through RunCodeSnippet in WatchConnectivityManager.swift |

The HealthLoggingCheck fixture initially expected zero-load Bench Press acceptance, undo with pre-edit values and two working sets including a warm-up. The revised fixture verifies rejection, logs 75, uses the saved step for undo and checks one remaining working set. Production validation is unchanged. No Watch UI test target exists. Host arithmetic, synthetic time and fixture callbacks cannot verify watchOS focus, real concurrent metrics, display sleep, memory growth or wall-clock endurance.

## One paired session

Wear and unlock the Watch, keep the unlocked phone nearby with wireless connectivity enabled, and confirm the installed builds in Xcode. Use an isolated profile with Health export disabled for synthetic logs. If isolation is unavailable, use a planned real workout for normal edits only. Defer synthetic logging, force-close and interruption cases. Never remove user data. Use an authorized live workout for Health observations.

Attach Instruments Time Profiler and Hangs to the Watch process before tapping. Record FitSync subsystem logs in Console, noting timestamps for tap, first value, Done, log and acknowledgement. Compare original and candidate builds on the same set when available. If stalled, sample before dismissing or relaunching. Check focus, main-thread stacks, journal warnings, pending queue and allocation growth. Redact identifiers and health values from exported evidence.

| IDs | Actions and pass conditions |
|---|---|
| W01–03 | Start once from each device in separate sessions. Verify counterpart receives it and a default log advances once |
| W04–08 | Edit weight alone, reps alone, then both. Confirm 70 to 75 lb and 15 to 12, no completion until Log Set |
| W09–14 | Spin rapidly both ways, reopen repeatedly, cancel, confirm and log immediately. Check original on cancel, next set and exercise progression |
| W15–18 | Change the same set on phone, refresh unrelated state while editing, disconnect temporarily, log offline and reconnect. Verify draft preservation for unrelated updates, phone conflict review and one record per set |
| W19–24 | Lower and raise wrist, background and return, edit during pulse updates and rest. Check lb/kg conversion between logs and rapid duplicate taps |
| W25–27 | Finish and reopen both histories. Verify values and counts. In a separate isolated session force-close after confirmation and offline log, then verify journal recovery |
| W28–30 | Complete 30 edits and logs over 60–90 real minutes. At about 72 minutes use Cable Crunch 5/7 set 1/3 at 70 lb × 15. Repeat both edits with live metrics. Compare first and last editor latency, memory and CPU, verify no hangs or missing records |

Repeat applicable controls across strength, bodyweight, assisted, cardio, machine cardio, static and dynamic stretching, mobility, isometric, unilateral, bilateral and distance profiles. Compare visible fields with each exercise’s M2 schema, including added load, assistance, per hand, side, reps, hold, duration, level, metres and kilometres. Verify required values block incomplete logs and irrelevant fields stay hidden. Record build pair, result per ID, timing and redacted trace references in the existing M7.1 evidence process.
