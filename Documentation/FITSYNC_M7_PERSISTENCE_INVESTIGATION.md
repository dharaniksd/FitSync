# M7 stabilization investigation · 28 December 2026

**Original deletionSurvivesRestart — NOT REPRODUCED — ROOT CAUSE UNRESOLVED.** Separate start and restore relationship failures reproduced under parallel host testing. M7 remains partial. Release blocked. M7.1, M7.2, M8 and M9 have not started.

## Baseline and recovery

[Checkpoint receipt and original acceptance matrix](FITSYNC_M7_IMPLEMENTATION_REPORT.md). Recounted 46 PASS, one BLOCKED (criterion 15), 19/33/34 deferred, 50 total. Prior selection 135 functions (58 persistence/excerpts, 26 Watch/widget, 8 registry, 18 awards, 4 media and 21 UI). Guide contains 74 distinct rows plus 14 setup protocols. Original 57-test failure, three successful 57-test repeats, two successful 58-test runs and thirteen filtered successes come from the report only. The named scratch directory is absent. No independent exact order, console, stack, source manifest or original store survives there. The referenced xcresult was for UI, not the failing macOS Swift Testing package.

## Evidence and sequence

- 19:51 AST. Verified the private checkpoint and independent recovery before code changes. Xcode and simctl initially lacked sandbox service access, then both identified FitSync-QA11, iOS Simulator arm64 27.3, C64EBB4E-4261-426F-A4FA-9EB6A6B7C394. Every UI command pinned this destination. No physical fallback. Host jobs use macOS arm64 SwiftPM Debug, SwiftData, synthetic stores and mock Health paths.
- Original LibraryTests, AwardTests/DeletionTests.swift:62, expected a non-nil exercise through the first finished session and first movement. The report implies a nil optional chain. It cannot identify the absent link. The UUID directory contains library.store, CloudKit disabled. Main actor seeds defaults, links Push Day history and an active plan day, deletes template then plan, leaves the first scope, opens another container, reseeds and fetches two sessions. Original test unchanged. Test order and OS errors from the original run unknown.
- 19:52–19:56. Repeated the original in separate processes. Baseline full run failed templateAndPlanStarts at M1Tests.swift:330/338 and quickStartAndRepeatedResume at 558/559 (original line numbers). Expected two template sets, three plan sets and matching quick exercise with three sets. Second run failed template and plan again. All 20 initial seven-function groups passed, ten default scheduling and ten serial. Six temporary instrumented full runs passed, three default and three serial. No order guarantee from launch order.
- The first three 61-test runs failed 1, 3 and 3 functions. The new restoreAndAwardReopen reused timestamp 1800000000, later than this host's clock. Future workouts are correctly excluded. Changed only this new fixture's start to 1700000000. Runs two and three also missed restored movement count and volume, template/plan and quick links. The future date cannot explain those losses.
- 19:56–19:58. Additional schema probes in a disposable package, seven parallel and three serial launches. Parallel launches 4 and 7 both showed nil inverseName for WorkoutSession.sessionExercises and SessionExercise.session. Template identity matched, template items 1, session movements 0, fetched child had the correct session and exercise, independent set count 2. Normal runs showed reciprocal names and one movement with two sets. Both bad launches recorded the template failure then hit SwiftData/BackingData.swift:1145, invalidated WorkoutSession backing during additional inspection after discard. No usable stack. Never infer a production crash from this invasive probe. Host console also showed change-notification registration errors and the intentional incompatible migration error 134110. Neither was correlated to the missing inverse.
- The affected start and import paths populate child.session and rely on the inferred inverse. Missing inverse metadata explains the empty parent collection in these two probes. The original deletion fixture instead sets the parent collection directly. No evidence establishes that its nil chain came from this mechanism. Simultaneous detached fixture creation and schema setup is a candidate trigger, unproven. No confirmed shared store, premature async save, competing writer, simulator failure or cleanup race. Do not change persisted inverse declarations without historical migration evidence.
- 19:58 onward. M4, M6 and M7 tests constructing model graphs now use the same main actor as container fixtures. Default runner scheduling remains enabled, and the concurrent award actor test still runs. Added inverse expectations to templateAndPlanStarts. Five consecutive 61-test runs passed, then three 62-test runs passed after adding cancellation. Repeated the seven-function group with restore, awards and checkpoint instrumentation 20 times. No sleeps, retries inside assertions or suppression of failures.

## Architecture and corrections

WorkoutStore guards one open, awaits off-actor copy preparation and container creation, then seeds on the main actor. LibraryWrite saves pending edits before the rollback boundary, saves mutations synchronously and rethrows after rollback. Template removal detaches the template and preserves the name. Plan removal retains source IDs. Session movements and sets cascade. Stable UUID checks matter separately from SwiftData persistent IDs. No schema change. History edits use value drafts. Restore uses an isolated context with autosave disabled, header checks, ID replay guards and explicit save. AwardRepository owns a separate context per update and serializes evaluation. Neither a second context nor leaving a scope guarantees process termination or SQLite handle closure.

The new seededRelationshipCheckpoints fixture uses a unique directory, deterministic sorted template selection, autosave off, scoped autorelease pools, explicit saves and cleanup. Verify IDs, counts, date, set values and links after save, each deletion, immediate reopen and reseed. The two 100-cycle passes are separate from 100 unmodified isolated executions. Existing tests cover failed and retried edits, unrelated history and linked deletion, partial workout/rest recovery, double start, finish interruption, prescriptions, plan progress and synthetic migration. restoreAndAwardReopen checks invalid header rejection, import, fresh container, replay, volume, one ledger and stable XP. Existing concurrent awards use memory. cancelledAttendanceInsertAndRetry cancels exactly before commit, awaits propagation, checks rollback and verifies one row after retry. This does not simulate a power loss.

AttendanceCalendarView previously ignored two save errors and dismissed. Both now present a retry alert. Creation uses LibraryWrite to roll back a failed insert, editing keeps pending edits for retry. Alert interaction under real storage failure is pending. No speculative rewrite of workout storage. SessionExercise.swift only changes per-call computation, covered by trackingChangesBetweenHistoryReads. Project settings correct two phone usage strings. See [privacy](FITSYNC_PRIVACY_SECURITY_AUDIT.md) and [performance](FITSYNC_PERFORMANCE_REPORT.md). Test changes are in AwardTests/DeletionTests.swift, M1Tests.swift, M4Tests.swift, M6Tests.swift, M7Tests.swift and run-deletion.sh. Six authority files and five supporting reports link or extend evidence. No other intended changes.

## Further diagnostics and decision

On another failure preserve the synthetic store and sidecars privately before cleanup. Capture inverse names at first schema construction, SwiftData persistent and domain IDs before and after both saves, direct child counts and fresh-context reads before and after seed. Compare cold host processes with identical model registration order and no detached model creation. Avoid dereferencing deleted parents. Obtain a symbolicated crash trace if available. Keep QA-01 and CORE-01 open. Independent disposable onboarding, layout, fallback and widget previews can proceed only after approval. Hold durability, migration, paired completion and restore acceptance. No real history should be used.

## Execution ledger

Count one function per invocation, including parameterized functions once. Individual cycles inside a test are not new invocations. Private disposable logs and scripts under /private/tmp/m7stab may be purged. Diagnostic variants count against the same function names. The prior M7 anomaly and historical repeats are excluded.

| Log | Selection | Started | Passed | Failed | Interrupted without verdict |
|---|---|---:|---:|---:|---:|
| before | baseline host | 58 | 56 | 2 | 0 |
| orig | isolated deletion | 100 | 100 | 0 | 0 |
| group | 7 × 20 | 140 | 140 | 0 | 0 |
| after | first instrumentation | 59 | 58 | 1 | 0 |
| stress, reopen-final | 100 cycles each | 2 | 2 | 0 | 0 |
| probe | 59 × 6 | 354 | 354 | 0 | 0 |
| final (intermediate) | 61 × 3 | 183 | 176 | 7 | 0 |
| trace2 | 61 × 10 including two crashes | 610 | 552 | 2 | 56 |
| actor | 61 × 5 | 305 | 305 | 0 | 0 |
| group-final | revised 7 × 20 | 140 | 140 | 0 | 0 |
| baseline-timing, candidate-timing | filtered host | 2 | 2 | 0 | 0 |
| complete | 62 × 3 | 186 | 186 | 0 | 0 |
| Watch/widget, registry, awards, media | (26 + 8 + 18 + 4) × 3 | 168 | 168 | 0 | 0 |
| UI.xcresult and Final.xcresult | 21 × 2 | 42 | 42 | 0 | 0 |
| Total | 139 unique | 2349 | 2281 | 12 | 56 |

Zero reported skips within selection. The live Health navigation case was deliberately excluded. Both result bundles are under /private/tmp/m7stab. XCUI took 236.262 and 231.097 seconds. Two runs cover the initial and final analytics versions. No third UI run given the four-minute cost per pass. All 135 inherited functions plus four new functions passed in the final selection of 139. This is a composite across host, media and simulator jobs. Library validator and GIF inventory were separate checks. All 342 bundled GIFs validated. No physical results.

In trace2, 39 and 25 functions respectively passed before process death. Count each observed template assertion as failed despite no final function verdict. The other 21 and 35 starts are incomplete. One scratch sed probe failed before discovery and an initial five-run argument forwarding attempt passed internal extraction arguments to SwiftPM. Zero test starts in either case. Replaced positional parameter mutation and verified both filters and repeated runs. Change-notification warnings persisted on the sandboxed host. The incompatible fixture intentionally rejects migration. No signed device, archive or live Health tests.

### Commands from the repository root

The scratch drivers listed here capture the original pre-amendment SwiftPM invocations. They use the project harness in disposable packages with the same resource environment. Use the workspace harness equivalents below for future runs. Always recheck both destination listings and stop if unmatched. Use fresh result and derived paths when repeating.

```sh
xcodebuild -project FitSync.xcodeproj -scheme FitSync -showdestinations 2>&1 | grep 'platform:iOS Simulator.*C64EBB4E-4261-426F-A4FA-9EB6A6B7C394.*FitSync-QA11' && xcrun simctl list devices available | grep 'FitSync-QA11 (C64EBB4E-4261-426F-A4FA-9EB6A6B7C394)'
sh /private/tmp/m7stab/orig.sh
sh /private/tmp/m7stab/before.sh
sh /private/tmp/m7stab/group.sh
sh AwardTests/run-deletion.sh
sh /private/tmp/m7stab/stress.sh
sh /private/tmp/m7stab/probe.sh
sh /private/tmp/m7stab/final.sh
sh /private/tmp/m7stab/trace.sh
FITSYNC_TEST_RUNS=5 sh AwardTests/run-deletion.sh
FITSYNC_REOPEN_CYCLES=100 sh AwardTests/run-deletion.sh --filter seededRelationshipCheckpoints
FITSYNC_TEST_RUNS=20 sh AwardTests/run-deletion.sh --filter 'deletionSurvivesRestart|templateAndPlanStarts|quickStartAndRepeatedResume|restoreAndAwardReopen|seededRelationshipCheckpoints|concurrentAwardReplayAndRestart|interruptedWorkoutFinishRetryAndDiscard'
sh /private/tmp/m7stab/bench.sh baseline
sh /private/tmp/m7stab/bench.sh candidate
FITSYNC_TEST_RUNS=3 sh AwardTests/run-deletion.sh
sh DesignSystemTests/run-watch.sh
sh DesignSystemTests/run-registry.sh
sh AwardTests/run.sh
python3 -B scripts/test_media_inventory.py
python3 -B scripts/validate_library.py
python3 -B scripts/validate_gifs.py --bundle /private/tmp/m7stab/rel/Build/Products/Release-iphonesimulator/FitSync.app
xcodebuild test -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -parallel-testing-enabled NO -only-testing:FitSyncExchangeUITests/FitSyncExchangeUITests -skip-testing:FitSyncExchangeUITests/FitSyncExchangeUITests/testRepeatedHealthReviewNavigation -only-testing:FitSyncExchangeUITests/TrophyUITests -only-testing:FitSyncExchangeUITests/ProgressUITests -derivedDataPath /private/tmp/m7stab/dd -resultBundlePath /private/tmp/m7stab/UI.xcresult >/private/tmp/m7stab/ui 2>&1
xcodebuild build -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -configuration Release -derivedDataPath /private/tmp/m7stab/rel >/private/tmp/m7stab/release 2>&1
xcodebuild test -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -parallel-testing-enabled NO -only-testing:FitSyncExchangeUITests/FitSyncExchangeUITests -skip-testing:FitSyncExchangeUITests/FitSyncExchangeUITests/testRepeatedHealthReviewNavigation -only-testing:FitSyncExchangeUITests/TrophyUITests -only-testing:FitSyncExchangeUITests/ProgressUITests -derivedDataPath /private/tmp/m7stab/dd -resultBundlePath /private/tmp/m7stab/Final.xcresult >/private/tmp/m7stab/finalui 2>&1
```

Portable original replay uses FITSYNC_TEST_RUNS=100 sh AwardTests/run-deletion.sh --filter deletionSurvivesRestart. For the first group use FITSYNC_TEST_RUNS=10 with --filter 'deletionSurvivesRestart|templateAndPlanStarts|quickStartAndRepeatedResume|twoSyntheticOpens|historyCancelFailureRetryAndReopen|interruptedWorkoutFinishRetryAndDiscard|localRemovalPreservesOtherHistory', then repeat with --no-parallel. The disposable diagnostics added reads described above and used --skip-build after the first build. Default suite discovery remains enabled.

### Stabilization acceptance

| Criteria from the amendment | Result | Evidence or limit |
|---|---|---|
| 1, 2 | PASS | Recovery receipt, owner tree and index verified |
| 3, 4 | PASS | Evidence traced, uncertainty retained |
| 5, 6 | PASS | Attendance write errors handled, original assertions retained |
| 7, 8 | PASS | Bounded tests and fresh containers verified in stated fixtures |
| 9, 10 | BLOCKED | Intermittent graph loss in history restore and active starts. No final durability verdict |
| 11 | PASS | Synthetic replay, single draft, repeated award and rollback checks |
| 12, 13 | PASS | Flow review and confirmed permission wording correction, external gates preserved |
| 14, 15 | PASS | Repeated validation removed and remeasured. Hardware and all-time latency remain open |
| 16, 17 | PASS | No stored-model declaration or asset changes |
| 18, 19 | PASS | Regression executed, adverse outcomes included |
| 20 | PASS | Xcode BuildProject(buildForTesting: true) 23.632 s, Debug test and simulator Release builds. Standalone SwiftPM unit targets compiled. Nested Watch and widget plus phone 1.0 (18), three manifests parsed |
| 21, 22, 23 | PASS | Six authorities amended, 74 scenarios retained and extended in place |
| 24, 25 | PASS | Register retained. No distribution or Git mutation requested or performed |

### Next recovery plan only

After owner approval, recheck free space, changed paths, index and evidence. Repeat the verified receipt procedure into a new owner-private timestamped post-stabilization directory. Include the amended tests, reports and a redacted result summary. Exclude external credentials, derived products, synthetic databases and private logs. Verify the manifest, fresh restore and Git state again. Preserve all predecessors and arrange separate encrypted off-volume protection. No additional checkpoint created.


### Final safety comparison

Compared all 1,176 checkpoint file hashes with the working tree. Only the 20 intended existing files listed above and Xcode's per-user UserInterfaceState.xcuserstate differed. One new investigation document. No removed files. Left IDE state untouched. Branch, HEAD, raw and logical indexes and six staged entries unchanged. Same bundle IDs, signing, deployments, entitlements, schema declarations and assets. All prior checkpoints retained. No staging, distribution, external generator edits or physical tests.

## M7-P0 critical persistence amendment

**PERSISTENCE INVESTIGATION OPEN — DATA INTEGRITY ACCEPTANCE BLOCKED.** 28 December 2026. This section continues the stabilization report and execution ledger above. M1 evidence resides in the master backlog M1 validation and M1.6 sections and technical debt M1.6 migration procedure. No separate M1 or stabilization report was found. [Verified checkpoint receipt](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p0-post-stabilization-receipt--28-december-2026).

Recounted 46/50 original M7 passes, one blocked and three deferred. Stabilization had 23/25 passes and blocks 9 and 10. The ledger above records 139 unique, 2,349 starts, 2,281 passed, 12 failed and 56 interrupted, zero selected skips. Both old XCUI bundles independently reported 21 passes on QA11. They do not contain the host failures.

### Failure register and chronology

All line numbers below refer to the failing snapshots. LibraryTests used macOS SwiftPM Debug, no simulator, unique local UUID directories, CloudKit off and mainContext on the main actor. The calls to start, delete, save and fetch were synchronous. Concurrent Swift Testing jobs constructed other model graphs. The award actor update in the new restore test was awaited. Exact starts below are one-based positions among function-start messages, not a schedule of actor execution.

| Evidence and frequency | Expected and observed | Classification |
|---|---|---|
| Original 1/57 run, DeletionTests.swift:62 deletionSurvivesRestart | Finished WorkoutSession → first SessionExercise → Exercise expected present after template and plan deletion and reseed. Report implies nil chain. No child counts, first failing stage, exact order or original bundle | NOT REPRODUCED — ROOT CAUSE UNKNOWN. Raw evidence unavailable |
| before, after, final 2/3, trace2 4/7, six templateAndPlanStarts failures | M1Tests.swift:330/338, probe :332. Template ID and two sets, then three planned sets on reopen. Aggregate expressions false. Both trace launches had matching template, one linked child pointing to parent, two direct sets and zero parent movements. The plan probe then crashed. Other runs lack exact counts | REPRODUCED — ROOT CAUSE UNKNOWN. Missing reciprocal metadata observed in two processes, trigger unconfirmed |
| before, final 2/3, three quickStartAndRepeatedResume failures | M1Tests.swift:558/559. Recovered ID and three sets expected through first movement. Both comparisons false. No reliable distinction between missing movement, exercise mismatch or incorrect count | REPRODUCED — ROOT CAUSE UNKNOWN |
| final 1–3, three restoreAndAwardReopen failures | M1Tests.swift:798. Expected workout_0001 value 1. Fixture started after the test clock's actual current date. Qualifying count comparison false. Existing amendment corrected timestamp | CONFIRMED TEST INFRASTRUCTURE DEFECT for date only |
| final 2/3 within the same restore failures | M1Tests.swift:804/805. Expected one movement and volume 240 on reopen. Both comparisons false. Actual values absent. Restore used a separate autosave-disabled context | REPRODUCED — ROOT CAUSE UNKNOWN. Date does not explain graph mismatch |
| trace2 4/7, two interrupted processes | BackingData.swift:1145 invalidated WorkoutSession backing after discard while diagnostics read child-to-parent links. A stale parent dereference is plausible. No symbolicated stack identifies the exact read | REPRODUCED — ROOT CAUSE UNKNOWN. Avoid post-delete model traversal |

| Evidence log | Deletion | Template | Quick | Restore |
|---|---:|---:|---:|---:|
| before | 51 | 38 | 54 | absent |
| after | 52 | 3 | 14 | absent |
| final 1 | 9 | 36 | 58 | 24 |
| final 2 | 7 | 19 | 37 | 52 |
| final 3 | 47 | 34 | 54 | 7 |
| trace2 4 | 14 | 40 | 58 | 49 |
| trace2 7 | 12 | 10 | 56 | 51 |

All seven logs used default parallel scheduling. Evidence/trace2 lines 1106–1116 and 1841–1851 show the inverse difference. The other eight schema dumps show reciprocal names. Both earlier-schema migration tests had already passed in some failing runs and neither had completed in others. No consistent preceding migration or shared-store dependency established.

### Architecture and causality

WorkoutStore.open guards a single application container, awaits detached backup preparation and opening, then seeds through mainContext. Test stores use the same models with reduced schemas where indicated. Session and set ownership uses cascade arrays and optional inferred child references. Exercise is an optional independent catalogue reference. Template items and plan week/day/entry chains cascade from their own roots. Plan entries retain exerciseID and resolve through ExerciseRegistry. LibraryDeletion snapshots persistent identifiers, detaches template links and preserves source UUIDs. No exercise deletion requested. Quick, TemplateWorkout, PlannedWorkout and restore set the child link. The original deletion test assigns the parent array. Missing inverse metadata explains the traced empty collection but cannot be projected onto the historical nil chain.

WorkoutLog.start checks unfinished sessions before population. LibraryWrite flushes pending changes, applies mutations, explicitly saves and rolls back on failure. finish checks context identity, prior finish and logged work, drops pending sets, records lastWatchEvent and attendance, and queues eligible Health work in the save. WatchConnectivityManager uses actor-isolated receipt and replay checks. HealthKitManager guards in-flight and mirrored writers and reconciles receipts separately. Tests disable live Health. AwardRepository uses a private context and serialized ledger updates. MovementResult aggregates by exercise and session UUID with per-call rule reuse. HistoryDraft commits values into the owning context. Restore builds its own context and checks replay IDs. Explicit saves and awaited actors were identified on the affected paths. No failed save was recorded in the historical relationship assertions.

The original restart's second container and several M1 read checks can coexist with the first container. Scope exit alone cannot establish final handle release. The new probe scopes containers and carries only UUIDs between opens. The process experiment below exits the writer completely. No cross-context model transfer, premature task return, concurrent writer, cascade loss, stale cache, SQLite corruption or framework defect was established. Prior Core Data notification registration diagnostics also appeared on passing sandbox runs.

### New evidence and complete execution ledger

Only AwardTests/M1Tests.swift changed outside documentation. Fixture.open adds an in-memory control, preserving the disk default. relationshipLifecycleProbe resolves seeded Bench Press and Pull-Up through the registry. It builds two out-of-order movements, assigns one from each side, explicitly saves with autosave disabled and compares both inverse directions, direct counts, order, IDs, timestamps and measurements. Test-only logs identify operation, store, actor, pre-save counts, save completion or error code, fresh context, reopen, repeat fetch and completion. Cleanup follows scoped autorelease pools. interruptedWorkoutFinishRetryAndDiscard now checks the next set ID, logged values and a repeated Watch completion receipt across reopen. Original expectations retained. No app changes, new schema or retry-on-failure logic.

| Current execution | Functions started and passed |
|---|---:|
| Disposable parallel control ab0, 5 functions | 5 |
| ab, 12 × 11 focused functions | 132 |
| race, 10 × 60 excluding two scaling benchmarks | 600 |
| parallel, 5 × 62 including both benchmarks | 310 |
| min and graph200, one function per invocation | 2 |
| group, 20 × 7 | 140 |
| full, 3 × 63 | 189 |
| Watch, registry, awards and media, 3 × (26 + 8 + 18 + 4) | 168 |
| QA11 UI | 21 |
| Total | 1,567 |

140 unique functions including 139 inherited and one new. Zero failed, interrupted or skipped within selection. Live Health navigation excluded. The UI selection ran once given its 232-second cost and no application changes. Baseline failures remain in the prior ledger. The scratch control removed only the prior actor annotations from the twelve affected M4/M6/M7 fixture tests in a disposable package. It could not reproduce the anomaly. This weakens any claim that actor isolation alone cured it.

Additional diagnostics excluded from function totals, using Apple Swift 6.4.4 and Xcode 27.3 (27C47) on arm64 macOS:

- 200 cold process schema probes, 40 each bare, serial, parallel, mixed schema/model and prewarmed. All four reciprocal names present. 200 further fresh processes with serial, concurrent detached graphs, mixed opens, simultaneous distinct schemas or prewarming, and 200 varying the first model and partial schema. All 400 in-memory saves returned one movement and one set in both original and fresh contexts. No deliberately shared mutable model or context.
- One pilot and 200 paired cycles in graph200, each with a unique in-memory and disk store. All passed. One pilot then 100 process-separated Push Day deletion trials using the M1 schema, new directories, a finished session and active plan. Each of the 100 verified SQLite quick_check and the workout → movement → exercise UUID join in read-only mode after writer exit. An independent reader compared the same IDs before and after reseeding. No production store access or table writes. This variant strengthens the earlier 100 isolated original runs. The original function also ran in each focused group and full run.
- No link failure reproduced. No evidence warrants a production schema change or speculative workaround. The original test's first missing link remains undetermined. A first probe link command used an obsolete SwiftPM output layout and stopped before running. Using the actual Debug module and Library.o fixed the tooling. No assertions were retried.

### Commands and artifacts

Disposable root /private/tmp/fsP0. Host tests target macOS only. Xcode and simctl confirmed FitSync-QA11, arm64 iOS Simulator 27.3 before destination-dependent calls. No fallback. Xcode BuildProject(buildForTesting: true) passed in 0.986 s. The pinned Debug test and Release builds compiled phone, Watch, widget and shared code. All three Release product plists read 1.0 (18). Unit tests compiled in temporary Swift packages. XCUI bundle /private/tmp/fsP0/UI.xcresult, 21 passed in 232.207 s. Use new scratch paths when repeating.

```sh
xcodebuild -project FitSync.xcodeproj -scheme FitSync -showdestinations 2>&1 | grep 'platform:iOS Simulator.*C64EBB4E-4261-426F-A4FA-9EB6A6B7C394.*FitSync-QA11' && xcrun simctl list devices available | grep 'FitSync-QA11 (C64EBB4E-4261-426F-A4FA-9EB6A6B7C394)'
xcodebuild test -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -parallel-testing-enabled NO -only-testing:FitSyncExchangeUITests/FitSyncExchangeUITests -skip-testing:FitSyncExchangeUITests/FitSyncExchangeUITests/testRepeatedHealthReviewNavigation -only-testing:FitSyncExchangeUITests/TrophyUITests -only-testing:FitSyncExchangeUITests/ProgressUITests -derivedDataPath /private/tmp/fsP0/dd -resultBundlePath /private/tmp/fsP0/UI.xcresult >/private/tmp/fsP0/ui 2>&1
xcodebuild -project FitSync.xcodeproj -scheme FitSync -showdestinations 2>&1 | grep 'platform:iOS Simulator.*C64EBB4E-4261-426F-A4FA-9EB6A6B7C394.*FitSync-QA11' && xcrun simctl list devices available | grep 'FitSync-QA11 (C64EBB4E-4261-426F-A4FA-9EB6A6B7C394)'
xcodebuild build -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -configuration Release -derivedDataPath /private/tmp/fsP0/dd >/private/tmp/fsP0/release 2>&1
xcrun xcresulttool get test-results summary --path /private/tmp/fsP0/UI.xcresult
sh AwardTests/run-deletion.sh --filter relationshipLifecycleProbe
FITSYNC_GRAPH_CYCLES=200 sh AwardTests/run-deletion.sh --filter relationshipLifecycleProbe
FITSYNC_TEST_RUNS=20 sh AwardTests/run-deletion.sh --filter 'deletionSurvivesRestart|relationshipLifecycleProbe|templateAndPlanStarts|quickStartAndRepeatedResume|restoreAndAwardReopen|interruptedWorkoutFinishRetryAndDiscard|historyCancelFailureRetryAndReopen'
FITSYNC_TEST_RUNS=3 sh AwardTests/run-deletion.sh
# Each of the following four ran three times
sh DesignSystemTests/run-watch.sh
sh DesignSystemTests/run-registry.sh
sh AwardTests/run.sh
python3 -B scripts/test_media_inventory.py
python3 -B scripts/validate_library.py
```

The temporary experiments used the following commands with the disposable package prepared by setup.sh. first.swift, second.swift, third.swift and cold.swift are the successive driver sources. The private logs cold.log, graphs, graphs3, process, ab0, ab, race, parallel, min, graph200, group and full are disposable. Retain redacted evidence before purging. Run process.py only in its own synthetic scratch directory.

```sh
d=/private/tmp/fsP0
sh "$d/setup.sh"
# In the disposable copy only, remove the prior fixture annotations as described above.
sh "$d/harness.sh" --filter 'templateAndPlanStarts|historyScalingAndInvalidation|pairedCardio|editedRecordsAndIdentity|syntheticHistoryTiming'
sh "$d/ab.sh"
sh "$d/race.sh"
# Five fresh test processes
sh "$d/harness.sh" --skip-build
# From the scratch directory, recompile each driver as cold.swift before its mode group
swiftc -swift-version 6 -module-cache-path package/cache -I package/.build/debug cold.swift package/.build/debug/Library.o -o cold
# 40 rounds each of groups 1 and 2, 50 rounds of group 3
for m in bare serial parallel mixed warm; do ./cold "$m"; done
for m in serial parallel mixed schemas warm; do ./cold "$m"; done
for m in plain partial varied warm; do ./cold "$m"; done
# Fourth driver, using a fresh subdirectory per trial
python3 -B /private/tmp/fsP0/process.py
```

### M7-P0 acceptance

| Criterion | Result | Basis |
|---|---|---|
| 1 | PASS | New checkpoint, evidence, manifests and independent recovery |
| 2 | BLOCKED | All available evidence preserved. Original failing log and store unavailable |
| 3 | PASS | All historical assertion families and diagnostic crashes examined |
| 4 | PASS | Minimal link probes attempted. Failure remains intermittent |
| 5 | PASS | Container scopes and separate writer exit tested |
| 6 | PASS | Both directions, optional edges, cascades and direct reads reviewed |
| 7 | PASS | Save, rollback, cancellation and reopen boundaries reviewed |
| 8 | PASS | Parallel controls and isolated contexts compared |
| 9 | PASS | Unique fixture paths, actor ownership and teardown reviewed |
| 10 | NOT APPLICABLE | No new defect confirmed for correction. Prior date correction retained |
| 11 | PASS | Original failing test and behavioral expectations retained |
| 12 | PASS | New graph test and extended partial workout and receipt checks |
| 13 | PASS | Bounded cycle, process and group verification |
| 14 | BLOCKED | Stabilization 9. History edits, deletion, linked cleanup, restore, XP and analytics passed synthetically. Earlier missing graph unexplained |
| 15 | BLOCKED | Stabilization 10. Partial sets, rest, position, repeated completion and mocked Watch/Health ownership passed. Earlier start and resume losses unexplained |
| 16 | PASS | No application source, model, project or asset changes. Inherited selection passed |
| 17 | PASS | 140 distinct tests, complete ledger above |
| 18 | PASS | Debug, simulator Release and temporary test packages passed |
| 19 | PASS | All six authorities updated |
| 20 | PASS | 74 distinct scenario IDs retained |
| 21 | PASS | Eight phone and six Watch setup protocols retained |
| 22 | PASS | Existing release register remains binding |
| 23 | PASS | HEAD and index unchanged. No distribution, device or prohibited Git actions |

19 PASS, 3 BLOCKED, 1 NOT APPLICABLE. Public release remains blocked. No schema change proposed. On recurrence stop before discard, preserve the synthetic store with sidecars after writers exit, capture schema names before first insertion, direct and inverse counts before and after each save, then compare separate reader and reseed results. Capture a symbolicated crash stack and actual scheduling before attributing the failure to an implementation or platform. Obtain the original failing artifact if still available elsewhere. The historical install and migration requirements still need authorized fixtures. Independent non-durability checks require separate approval.

### Post-correction recovery plan only

No additional checkpoint executed. With new approval, recheck disk, branch, HEAD, status, raw and logical indexes. Capture the complete amended tree and Git metadata in a new owner-only timestamped directory. Preserve the diagnostic drivers and redacted results separately, excluding synthetic stores, external credentials and derived products. Recheck manifests and strict Git state and verify a fresh empty recovery destination. Keep all current copies.

Final comparison against all 1,177 checkpoint files showed only AwardTests/M1Tests.swift, the ten amended documentation files and the IDE-managed UserInterfaceState.xcuserstate differed. No added or missing files. Both manual lists retained their original byte prefixes. Final HEAD, raw index hash and logical index hash match the P0 receipt. The catalogue validator passed for 339 movements, 162 sessions and 87 plans. No production database, real Health data or external generator used.

## M7-P0.1 failure capture

**FAILURE EVIDENCE CAPTURED — ROOT CAUSE INVESTIGATION OPEN.** This amends the earlier stabilization and P0 decisions. The first failing host process was preserved. A missing reciprocal relationship caused the observed divergence. Why that process registered the relationship differently remains unknown. No evidence establishes an affected production installation. No repair or migration attempted.

### Evidence and controls

[Pre-change receipt](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p01-preservation-receipt--28-december-2026). Current baseline 140 unique tests, 1,567 prior executions passed. The older 12 failures and 56 interrupted executions in the stabilization ledger remain part of the record. Original line 62 store and raw log still unavailable. M7 acceptance 46/50, criterion 15 blocked and criteria 19, 33 and 34 deferred. Stabilization 23/25 with 9 and 10 blocked. P0 acceptance 19 pass, three blocked and one not applicable.

Private case root `~/Documents/FitSync-Backups/Diagnostics-M7-P01`. Case `2bff9dc7-cf24-44fa-a3bc-9e129fdf6a06`, 23 MiB allocated, PID 19649. All 133 checksum entries passed in the original and durable copy. SHA256SUMS digest `6ec46c30d3787be4b3fb808f877710f5e6a5085629aec6238e20ae715f084ed9`. Contains 28 .store files, 30 WAL, 29 SHM and two journal files across the batch, including recovery fixtures. Counts include the other tests in that same process. Inventory, source excerpts, execution.json, run.log, tests-swift-testing.xml, test bundle and matching arm64 dSYM F0EBFDAE-FEC2-3DD4-8660-9DD2800DFACE retained. This was macOS 27.3.1 arm64, Swift 6.4.4, SDK 27.3, Xcode 27.3 (27C47), SwiftPM Debug with synthetic data and no CloudKit. No simulator involved in the failure.

The sibling Review-2bff9dc7-cf24-44fa-a3bc-9e129fdf6a06 directory includes the exact historical driver, controls, batch output, read-only query driver, db-summary.json and clean-process reader results. Its manifest was checked separately. Keep both private. For further work verify SHA256SUMS and use ditto to a fresh owner-only directory before opening anything. The first separate analysis copy is /private/tmp/fsP01/analysis. Independent SwiftData reads used additional copies under readers. No production store was accessed.

### What happened

The historical driver removed the twelve fixture actor annotations only from temporary M4/M6/M7 test sources. No model code or relationship definitions changed. Three 63-function launches passed. The fourth reported four failing functions and 37 issues. The driver completed that process, preserved its stores and stopped the seven-run batch before launch five. All 46 logged container opens in the affected process lacked the session/movement inverse. Movement/set inverses were present. This is a process-wide observation across logged opens, not proof of a particular runtime bug. Job starts, monotonic transaction events, context identities, fixture IDs and assertions are in run.log. The failure sequence was quick start, template, bidirectional probe and restore. No corresponding save error was logged.

| Captured M1Tests.swift line and store prefix | Expected versus observed | Physical rows in separate read-only copies |
|---|---|---|
| quickStartAndRepeatedResume 593–594, 65B32 | One movement matching the selected exercise with three sets. Zero parent members before save, after save and on reopen | One child with correct exercise and three linked sets. Child session 1, parent-side column null |
| templateAndPlanStarts 346–347 and 354, 13BA3 | Both reciprocal names expected, both nil. One template movement with two sets expected. Zero members before save, after save and in a fresh context | One child, two sets. Child session 1, parent-side column null. Stopped before discard to retain the first failing graph. Plan half did not run in this invocation |
| relationshipLifecycleProbe 905–912, F2FC2 and memory 2DA3E | Two ordered children expected. One visible from parent before save, after save, fresh, disk reopen and repeat fetch. Direct counts two movements and two sets. Thirty cascading comparison issues | Order 0 has child session 1 and null parent column. Order 1 has null child session and parent column 1. One set per child. Positional ID and repetition failures follow from the missing first member |
| restoreAndAwardReopen 846–847, C9FE1 | Expected one restored movement and volume 240. Empty parent collection after restore and reopen, no first volume | One child, exercise and one linked set. Child session 1, parent-side column null. The earlier future-date fixture problem did not recur |
| deletionSurvivesRestart, C638C | Original forward-link expectation passed in this same process. Two sessions and one child. Completed session retained its exercise through reseeding | Parent-side column 2, child session null. Original test did not check that reverse edge. New direct-child expectations cover it |

The captured M1 stores physically contain ZSESSION and Z16SESSIONEXERCISES in ZSESSIONEXERCISE. The smaller deletion schema uses Z12SESSIONEXERCISES as its second column. A healthy prior M1 control has only ZSESSION. All five read-only SQLite quick checks passed. Two independent associations explain why child-side writes were invisible to the parent and vice versa. This is persisted divergence, already visible before save, across in-memory and disk configurations. A stale view, a missing insert, delayed disk flush or a failed reopen alone cannot account for it. The captured data does not show overwritten set measurements.

A clean process with the reciprocal schema successfully read the healthy M1 control. Each of the four affected M1 copies requested migration and failed in allowsSave:false mode (Cocoa 134110, SQLite read-only error 8). This demonstrates schema incompatibility with that reader. It does not establish whether writable migration would preserve either edge. No writable trial allowed. Never infer applicability to released databases from this fixture.

### Classification and corrections

- Original historical deletion assertion — NOT REPRODUCED — ROOT CAUSE UNKNOWN. Its parent-side link survived even in the captured split schema. Its original raw evidence is unavailable.
- Four current failures — REPRODUCED — ROOT CAUSE UNKNOWN at initialization. The immediate mechanism is confirmed. Missing reciprocal metadata yielded two separately persisted associations. Historical parallel scheduling exposed it, but prior counterexamples and current passes do not prove causation. No confirmed framework, SQLite, simulator or production defect. Earlier planned-workout failure remains untraced independently.
- Historical diagnostic crashes — CONFIRMED TEST INFRASTRUCTURE DEFECT. Two previously unavailable macOS reports were recovered from DiagnosticReports, swiftpm-testing-helper-2026-12-28-195713.ips and -195728.ips. Both faulted on thread 0 com.apple.main-thread in SwiftData backing access via WorkoutSession.id.getter, WorkoutSession.swift:9, closure #7 of templateAndPlanStarts, temporary M1Tests.swift:340, Collection.map. The old PLAN diagnostic read child.session?.id after discard. It encountered an invalidated parent. The crash occurred after the template assertion. Both OS-symbolicated reports and stacks were preserved with independent hashes. No matching historical dSYM was found for 09BBEF17-7F56-3993-9A7E-D6B3A46D1F1D. Framework internals remain partially unsymbolicated. No current crash.
- Prior award date — CONFIRMED TEST INFRASTRUCTURE DEFECT, already corrected. No change here.

AwardTests/StoreTrace.swift now records test-only lifecycle, save and relationship events. It relates children by reference to live fetched parents, avoiding ID reads through discarded parents. M1Tests.swift inspects the saved and fresh template graphs before discard and returns on the failed original expectation. DeletionTests.swift preserves the original assertion and checks the child back-link independently. run-deletion.sh instruments save boundaries only in copied host sources. capture_persistence.py assigns per-process UUID directories outside the disposable package. It waits for the child to exit before hashing, retaining sidecars and symbols or removing only that successful run's newly created directory. No active database copy is treated as consistent. The final runner additionally inventories links on disposable copies. The captured real case predates that last helper and has its equivalent report in Review. The runner checks for available matching crash reports at exit. Delayed system reports may need later collection.

Private temporary root /private/tmp/FitSync-Persistence-501 on this host. Eight retained or active case directories or less than 3 GiB free stops new launches. No existing case is evicted. The retained real case was copied to owner-private durable storage before analysis. Diagnostic copies share the same volume. The shell uses Python 3 with hashlib.file_digest and existing SwiftPM tools. Archives include synthetic fixture IDs and local build paths. Do not publish them.

### P0.1 execution ledger · reconciled 29 December 2026

The targeted selection covered 122 distinct functions of the prior 140. There were no new test names. Eighteen unrelated UI checks were outside the selection. No selected skips or interrupted executions. Count functions once per launch, including parameterized tests. The 37 individual assertion issues are four failed functions.

| Phase | Started | Passed | Failed |
|---|---:|---:|---:|
| Pilot of four target functions | 4 | 4 | 0 |
| Intentional capture controls, separate disposable packages | 2 | 0 | 2 |
| Historical scheduling, four of seven planned launches | 252 | 248 | 4 |
| Current harness, three successive 63-function launches | 189 | 189 | 0 |
| Watch/widget, registry, awards and media | 56 | 56 | 0 |
| Targeted history and logging XCUI | 3 | 3 | 0 |
| Total | 506 | 500 | 6 |

Both controls stopped after the first of two requested launches. The first injected an impossible count of 99 and verified the post-exit archive, XML and matching dSYM. Its later discard changed the graph before process exit. The second created three template sets against the existing two-set expectation. The final failure guard retained one parent, one movement and three linked sets without running discard. Verified 47 and 48 checksums respectively. These were deliberate harness checks, not additional spontaneous failures. Control IDs f5bd97bc-8cff-4f55-afbf-f83791b8dafa and 93341eb3-9e6c-48c7-963e-86b113ab0b18. No injected fault is present in the repository.

The 248 final executions passed. They cover history edits and removal, active interruption and completion replay, mocked offline Watch and Health ownership, restore, awards, analytics, security and privacy fixtures. Passing current jobs do not settle the original incident. No live Health, owner data or physical-device work. Xcode BuildProject(buildForTesting: true) passed in 0.354 s. Simulator build-for-testing passed for the phone, embedded Watch and widget, shared code and UI tests. Temporary SwiftPM unit targets compiled. No production changes or new archive. QA11 arm64 iOS Simulator 27.3 was explicitly verified with Xcode and simctl. An initial destination filter did not match, so the chained build did not start until both checks succeeded. No fallback. XCUI took 47.327 s. Result at /private/tmp/fsP01/History.xcresult. Earlier P0 Release evidence remains separate.

Commands from the repository root, with the original disposable paths. Verify both listings again before testing. Reproduction drivers in the private Review directory reflect the exact experiment sources at the time. Retain the archived case as read-only and use fresh paths for any later investigation.

```sh
xcodebuild -project FitSync.xcodeproj -scheme FitSync -showdestinations 2>&1 | grep 'platform:iOS Simulator.*C64EBB4E-4261-426F-A4FA-9EB6A6B7C394.*FitSync-QA11' && xcrun simctl list devices available | grep 'FitSync-QA11 (C64EBB4E-4261-426F-A4FA-9EB6A6B7C394)'
sh AwardTests/run-deletion.sh --filter 'deletionSurvivesRestart|templateAndPlanStarts|quickStartAndRepeatedResume|restoreAndAwardReopen'
FITSYNC_TEST_RUNS=2 sh /private/tmp/fsP01/canary.sh --filter templateAndPlanStarts
FITSYNC_TEST_RUNS=7 sh /private/tmp/fsP01/historical.sh
FITSYNC_TEST_RUNS=3 sh AwardTests/run-deletion.sh
FITSYNC_TEST_RUNS=2 sh /private/tmp/fsP01/control.sh --filter templateAndPlanStarts
sh DesignSystemTests/run-watch.sh
sh DesignSystemTests/run-registry.sh
sh AwardTests/run.sh
python3 -B scripts/test_media_inventory.py
python3 -B scripts/validate_library.py
xcodebuild -project FitSync.xcodeproj -scheme FitSync -showdestinations 2>&1 | grep 'platform:iOS Simulator.*C64EBB4E-4261-426F-A4FA-9EB6A6B7C394.*FitSync-QA11' && xcrun simctl list devices available | grep 'FitSync-QA11 (C64EBB4E-4261-426F-A4FA-9EB6A6B7C394)'
xcodebuild build-for-testing -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -derivedDataPath /private/tmp/fsP01/dd >/private/tmp/fsP01/build 2>&1
xcodebuild -project FitSync.xcodeproj -scheme FitSync -showdestinations 2>&1 | grep 'platform:iOS Simulator.*C64EBB4E-4261-426F-A4FA-9EB6A6B7C394.*FitSync-QA11' && xcrun simctl list devices available | grep 'FitSync-QA11 (C64EBB4E-4261-426F-A4FA-9EB6A6B7C394)'
xcodebuild test-without-building -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -derivedDataPath /private/tmp/fsP01/dd -parallel-testing-enabled NO -only-testing:FitSyncExchangeUITests/FitSyncExchangeUITests/testHistorySwipeAndDiscard -only-testing:FitSyncExchangeUITests/FitSyncExchangeUITests/testHistoryLocalDeletionScope -only-testing:FitSyncExchangeUITests/FitSyncExchangeUITests/testWorkoutSetCards -resultBundlePath /private/tmp/fsP01/History.xcresult >/private/tmp/fsP01/ui 2>&1
```

### Decisions and safety

- **Workout history integrity, stabilization 9 — BLOCKED.** Restore read zero parent movements despite a correctly persisted child and set. The earlier missing exercise assertion is still unexplained.
- **Active recovery, stabilization 10 — BLOCKED.** Quick start and template population lost the parent view before save. Synthetic interruption and duplicate completion checks passed under current scheduling only.
- **Next decision.** Approve an isolated investigation of first model registration with the captured versions and controlled initialization order. Preserve the capture as a fixture outside source control. Obtain the original line 62 artifacts if available. No persistent schema change is proven necessary. Before a writable compatibility experiment or any migration, separately approve a plan to compare both association columns by stable ID, quarantine conflicts, verify the full history, active state and ledger on independent synthetic copies and demonstrate rollback. Historical release fixtures remain required. No direct table edits, silent repair or replacement store.
- **Repository safety.** On resumption all 133 durable case checksums still passed. Branch and HEAD unchanged. Raw Git index hash on 29 December was ecc3c4be4b94a746559a235e7433931a29038c6a7ad473ff4491e2ff8a8598b2, different from the capture. The logical index matched Verification/index.nul byte for byte and all six staged entries were preserved. No attribution for the raw change. The Xcode interface state also changed. Neither was restored. Only test infrastructure and documentation intentionally changed. No production code, assets, project settings, signing, generator or distribution actions.
- **Recovery.** No post-correction checkpoint executed. If separately approved, capture the amended tests, runner and documents using the existing owner-private process, retain evidence separately, verify SHA-256 and restore into a fresh directory. Preserve all predecessors.

## M7-P0.2 schema and relationship registration

29 December 2026 · **PRODUCTION EXPOSURE UNRESOLVED**. This continues the forensic report and execution ledger above. [Recovery receipt](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p02-recovery-receipt). No production correction, migration or acceptance promotion.

### Evidence boundary

Rechecked P0.1 case 2bff9dc7-cf24-44fa-a3bc-9e129fdf6a06, review and both symbolicated crash archives. All 133 case checks passed again after experiments. The temporary /private/tmp/fsP01/History.xcresult is absent. The P0 bundle and this run's new bundle are distinct. The previous reports record synthetic-only work and no release actions. Git confirms the reported HEAD and logical index. Local artifacts cannot independently prove historical non-access, absence of staging at any earlier instant or external activity.

New owner-private evidence under ~/Documents/FitSync-Backups/Diagnostics-M7-P02-20261229_064301. SHA256SUMS digest 20a1351eec69a8a66cb605446c8842cf33b4e9a96170542582b714ccc8481240, 764 entries verified. Includes probes, compiler diagnostics, host sources, traces, XML, simulator bundle, build logs, checks and both writable branches. Nested original manifests in those branches describe the inputs only. Use the outer manifest for results. To rerun compare.py in a fresh private copy, copy the verified P0.1 case to baseline there first. Never open the original. Keep the original and outputs separate.

### Configuration matrix

Ordered roots below. P = Exercise, ExerciseMedia, WorkoutTemplate, LibrarySeed, TemplateItem, WorkoutSession, SessionExercise, SetEntry, AttendanceRecord, PersonalRecord, WorkoutStats, WorkoutGoal, Achievement, AwardArchive, WorkoutPlan, PlanWeek, PlanDay, PlanExerciseEntry. D = Exercise, ExerciseMedia, SessionExercise, SetEntry, WorkoutSession, WorkoutPlan, PlanWeek, PlanDay, PlanExerciseEntry, WorkoutTemplate, TemplateItem, LibrarySeed, PersonalRecord, WorkoutStats. F = D followed by AttendanceRecord, WorkoutGoal, Achievement, AwardArchive.

Short names in the table use S WorkoutSession, M SessionExercise, K SetEntry, E Exercise, T WorkoutTemplate, L LibrarySeed, Pn WorkoutPlan, Dn PlanDay, R PersonalRecord, A AttendanceRecord, W WorkoutStats, G WorkoutGoal, H Achievement, B AwardArchive. All use the SwiftData default unversioned declaration (no explicit version or SchemaMigrationPlan). Related types enter through the edges below. Root order is source order, not a claim about internal traversal. Disk entries use CloudKit none and implicit compatible migration. Memory entries have no historical store. Each row starts with schema or variadic roots, then configuration/container and local context unless noted. SwiftUI supplies its environment context. Host fixture owners are main actor unless noted.

| Source and owner | Ordered roots | Purpose, lifecycle and store |
|---|---|---|
| FitSyncApp.swift WorkoutStore.open | P | Main actor guarded schema, default writable disk URL, detached backup preparation, setup, awaited detached open, main context seed and injection, backup commit. Retry after failure |
| FitSyncApp.body DEBUG flags progress, library, historyDraft, setCard, trophy, exchange | S A Pn / E S T / S Pn A W / S / S G Pn B / Pn E T S R | Mutually selected SwiftUI memory fixtures, including health review within exchange |
| RootView previews, DashboardPreview in TodayView | S Pn T L / E twice / S T E Pn A R W G H B L | SwiftUI memory per preview |
| ActiveSessionView WorkoutInputPreview.isolated, WorkoutAIAnalysisView, AdvancedAnalyticsView, AttendanceCalendarView, GoalsAndAchievementsView previews | S / S E / S Dn A / A Dn S / G E twice | SwiftUI memory per preview |
| AwardTests/M1Tests Fixture.open, launchAndReducedRegistration | F / S then P then F then P | synthetic.store or memory. New check holds S memory through P disk, F memory and P reopen. P extracted by run-deletion.sh |
| M1Tests syntheticLightweightUpgrade, failedUpgradePreservesSnapshot | Earlier.WorkoutSession / Incompatible.WorkoutSession | Single-type synthetic disk writers before F, including intentional rejection and old reader |
| DeletionTests deletionSurvivesRestart, seededRelationshipCheckpoints | D | library.store, seed and reopen |
| DeletionTests customDeletionOnlyRemovesOwnedRecords, cancelDeleteAndRecreateLibraryItems, failedLibraryWriteRollsBack | S Pn T / S Pn T / T | Independent memory containers |
| M4Tests retryBlockedLibraryInstallation, M5Tests awardContainer | E T S L Pn / S Pn G B E | Memory. Award actor takes container and owns a context |
| M6Tests syntheticHealthAndBackupReplay, progressPrivacyAndConsent, timedSideTemplateExchange, restoreFailureIsIsolated | S Pn A L / S / T Pn S / S Pn A L | Memory, including independent replay destinations |
| AwardTests/SwiftDataCheck top level | S M E K G Pn B | Memory, explicit ModelContext |
| DesignSystemTests CoachCheck, DashboardCheck, HealthLoggingCheck, ProgressCheck, ExchangeCheck.checkExchange.store | S / S Pn A / S A T / S / Pn E T S R B | Memory, main context, fresh progress reader and independent exchange stores |
| RegistryCheck top level | L E S Pn R W T | Memory, explicit contexts across initial, fresh and upgrade containers |
| LibraryCheck.openLibrary, ProfileCheck.openGoals, WorkoutCheck.openWorkoutStore, TrophyCheck.openStore, WatchBridgeCheck.openStore | E S T Pn / G / S A G Pn B / S G Pn A B / S T A G Pn B | Main actor isolated disk respectively isolated.store, goals.store, workout.store, awards.store, watch.store |
| Watch app, widget, shared transport, UI test process | None | No independent SwiftData registration. Phone reconciles messages, widget reads projections, UI process launches debug fixtures |

Cold install and relaunch share WorkoutStore. Foreground, logging, finish, resume, editing, Watch delivery and exports reuse the injected store. ImportManager, WorkoutDataExporter.restore, ExchangeStore, SeedData, WorkoutLibrary, ImportExercisesView and AwardStore can make contexts from that container. No reduced-schema switch found on these release paths. A failed open may lead to another P attempt. No proof that every model's first access is serialized across all runtime activity.

### Relationship audit and captured sequence

WorkoutSession.sessionExercises ↔ SessionExercise.session, SessionExercise.sets ↔ SetEntry.sessionExercise, WorkoutTemplate.items ↔ TemplateItem.template and Exercise.media ↔ ExerciseMedia.exercise use initialized nonoptional cascading arrays and optional to-one references with inferred inverses. Optional WorkoutSession.template, SessionExercise.exercise and TemplateItem.exercise have no reverse collection. To-one rules default to nullify. WorkoutPlan.weeks → PlanWeek.days → PlanDay.exercises → PlanExerciseEntry are cascading arrays without a declared child backlink. IDs carry exercise and plan references where applicable. No second active graph or Watch model declaration found. Starts and restore assign the session on the child. The deletion fixture populates the collection. An absent explicit inverse alone proves no defect.

PID 19649 started overlapping tests under the historical twelve-annotation removal. First traced open was cancelledAttendanceInsertAndRetry, then backupRotationPreservesPreviousAndJournals and syntheticLightweightUpgrade. All 46 traced containers already lacked both session inverse names. Expected session and sessionExercises respectively, got nil and nil. sets and sessionExercise remained reciprocal. No healthy-to-broken transition recorded. Trace does not order every detached constructor or uninstrumented schema. See P0.1 table above for exact assertion lines, memory control, pre-save and post-save observations. No failed save explains the split. The two historical invalidated-backing crashes were diagnostic reads after discard, separate from registration.

### Writable compatibility results

Before opening, duplicated the entire closed case twice including sidecars, verified 133 hashes per branch, and treated automatic migration as possible. A third verified copy supplied read-only comparison. No SQLite writes by investigators. Public SwiftData Schema, inverseName, ModelContainer, ModelContext and fetches provided runtime observations. SQLite column names and quick checks are diagnostic implementation details only. Both branches opened twice with writable isolated URLs, without manual graph edits. F or D matched the writer roots, P used production order. Each pair agreed on both opens. Counts below are captured disk observations. Parent-visible and child-linked count edges, not records.

| Test and store | Writer and sequence | Parents / direct movements / sets | Parent-visible / child-linked before | Both after each branch |
|---|---|---|---|---|
| quickStartAndRepeatedResume 65B32 | F start, save, reopen | 1 / 1 / 3 | 0 / 1 | 1 / 1 |
| templateAndPlanStarts 13BA3 | F populate, save, fresh context, stop before discard | 1 / 1 / 2 | 0 / 1 | 1 / 1 |
| restoreAndAwardReopen C9FE1 | F import, save, reopen | 1 / 1 / 1 | 0 / 1 | 1 / 1 |
| relationshipLifecycleProbe F2FC2 | F both directions, save, fresh, reopen | 1 / 2 / 2 | 1 / 1 on different rows | 1 / 1 on order 0 only |
| deletionSurvivesRestart C638C control | D seed, delete, save, reopen and reseed | 2 / 1 / 0 | 1 / 0 | 0 / 0 |

All ten migrated copies retained session and movement ID sets and set-to-movement ID pairs. The two association columns became ZSESSION alone. Result matched the old ZSESSION for every movement. F2FC2 lost the parent-only B198C association while exposing 36E1F. C638C lost the only association to DCC08. Direct counts alone would miss both losses. Earlier read-only rejection 134110 is consistent with this conversion. Healthy metadata on reopen cannot certify repair. This is **reproduced compatibility loss with production registration on malformed synthetic inputs**. It does not establish that a shipping app created such inputs or that the original restart failure involved migration.

### Initialization experiments and execution ledger

macOS arm64, Xcode 27.3 (27C47), Swift 6.4.4, macOS SDK target 27.3. Host package uses production model excerpts and synthetic paths, not an installed iOS binary. Probe.swift logs ordered mode, all effective edges at construction/open, retained metadata, IDs and counts. Each letter creates a retained memory store then a distinct disk store, saves one parent, one child and one set in each, reads fresh contexts, reopens disk and revisits retained stores. Each mode starts a fresh process.

| Modes | Processes | Result |
|---|---:|---|
| P, D, F | 3 | All reciprocal, including F's different order |
| PD, DP, PP, DD, FP, PF | 6 | No metadata loss following a different or repeated schema |
| raceP, warmP | 2 | Eight concurrent iterations mixing P and detached models, cold or after P. Both healthy |
| ColdProbe.swift raceModelsP | 6 | Eight concurrent detached constructors first. Uppercase M dispatches to fallback D then P. All healthy |
| Launch.swift P | 1 | Disk first, main actor schema, awaited detached container, save, fresh context and detached reopen. Healthy. No default URL, launch UI or setup side effects |
| Probe.swift copy | 10 | Twenty opens, results above |
| Minimal.swift plain, parent, child, schemas, race, warm and Cold.swift models | 6 + 8 | Two models, child-side assignment, direct fetch, fresh and reopened reads. 0/14 failures. No framework attribution or Feedback submission |

Across the 17 multi-configuration probe processes, 58 saves and 29 disk reopens succeeded. Correct inverse names and graph counts at every checked stage. Initial compiler sandbox and actor diagnostics retained. Host notification-registration warnings interleaved stderr with stdout. Verification removed only that exact warning for parsing, retaining raw logs. No runtime probe crashes. A passing control does not identify the mechanism.

Reproduction from a fresh private copy of the P02 archive with Xcode selected, using only new output paths. For historical replay use archived P0.1 Sources and Tests instead of the current pair in a separate package with the same Package.swift. For host tests set FITSYNC_TRACKING and GYM_RESOURCES to the repository WorkoutLibrary.json and FitSync directory respectively and TMPDIR and FITSYNC_CAPTURE_ROOT to separate new private directories. Run swift test then swift test --skip-build --no-parallel --filter 'launchAndReducedRegistration|relationshipLifecycleProbe|templateAndPlanStarts|quickStartAndRepeatedResume|deletionSurvivesRestart|restoreAndAwardReopen'. The repository runner also supports these filters.

```sh
set -eu
umask 077
out=$(mktemp -d)
swift build --build-tests
swiftc Minimal.swift -o "$out/minimal"
swiftc Cold.swift -o "$out/cold"
for m in plain parent child schemas race warm; do "$out/minimal" "$m" "$out/$m.store"; done
for i in 1 2 3 4 5 6 7 8; do "$out/cold" models "$out/models$i.store"; done
for p in Probe ColdProbe; do
    swiftc -I .build/debug "$p.swift" .build/debug/Library.o -o "$out/$p"
done
swiftc -swift-version 6 -I .build/debug Launch.swift .build/debug/Library.o -o "$out/Launch"
for m in P D PD DP PP DD F FP PF raceP warmP; do "$out/Probe" "$m" "$out/$m"; done
for i in 1 2 3 4 5 6; do "$out/ColdProbe" raceModelsP "$out/cold$i"; done
"$out/Launch" P "$out/launch.store"
```

Use Probe copy F or D followed by an absolute working store path, then copy P on another independent duplicate. Always reverify inputs first. Do not substitute a live or original evidence path.

| Test phase | Executions | Passed |
|---|---:|---:|
| Archived sources, one fresh default-scheduled replay, 47 traced opens | 63 | 63 |
| Current integrated host package including new registration test | 64 | 64 |
| Serial comparison in another process | 6 | 6 |
| Mock Watch and widget suites | 26 | 26 |
| History swipe/discard, local deletion scope and workout set cards | 3 | 3 |
| Total, 93 distinct functions and 69 repeat executions | 162 | 162 |

Counts exclude standalone probes and earlier failures. The historical replay left all 47 logged session inverses intact. No inference about scheduling from a pass. Pinned FitSync-QA11 arm64 iOS Simulator 27.3 C64EBB4E-4261-426F-A4FA-9EB6A6B7C394 confirmed with simctl and showdestinations after sandbox denial. Same P0.1 test-without-building selection with /private/tmp/fsP02 paths. Xcode build-for-testing with FitSync scheme and that exact destination succeeded for FitSync, embedded Watch app, widgets, shared code and FitSyncExchangeUITests. Host SwiftPM unit targets compiled separately. No standalone Xcode unit target identified.

### Decisions and acceptance

- Quick start, template, lifecycle and restore each **REPRODUCED — ROOT CAUSE UNKNOWN** in P0.1. The common immediate mechanism is two independent associations in the effective schema before save. Incorrect materialization alone cannot explain the physical columns. Neither order, concurrency, declaration nor framework causation established. Original line 62 **NOT REPRODUCED — ROOT CAUSE UNKNOWN**. No original store or log. C638C passed the original assertion before conversion. Its compatibility loss is a distinct experiment.
- Registration trigger **POTENTIAL PRODUCTION EXPOSURE — NOT CONFIRMED**. Conversion of split associations **REPRODUCED IN PRODUCTION-EQUIVALENT CONFIGURATION**, limited to the synthetic host schema and writable open. No evidence warrants a test-only verdict.
- Compatibility gate before editing tests excluded all production changes. P order, model definitions, optionality, inverses, rules, configuration, default migration behavior and app schema inputs are byte unchanged. Only a host test and extraction step added. No proposed schema edit, automatic repair, explicit inverse or warm-up workaround. No evidence yet that a schema change is required.
- Criterion 9 **BLOCKED** despite healthy creation, ordered movements and sets, save, fresh/reopen, restore, editing, deletion and unrelated-row tests. Criterion 10 **BLOCKED** despite healthy start, partial sets, interruption, position, resume, duplicate finish and mocked offline reconciliation checks. Neither excludes cold registration failure or guarantees preservation on conversion. Physical acceptance pending.
- Next obtain a trace from before first model access through first schema construction in an isolated cold host and simulator process, including detached constructors, and authorized historical build/store fixtures. Compare both associations by stable ID before any writable historical trial. Quarantine conflicts and verify history, active position, awards and unrelated records on separate copies. Require a verified untouched rollback copy and separate approval for any schema or migration design. No production opening or migration authorized. M7 partial, stabilization 23/25, M7.1 awaiting owner approval, no later milestone started, release blocked.

## M7-P0.3 · 29 December 2026

**First access review.** FitSyncApp initializes WorkoutStore, settings (profile load) and AwardCenter. Watch receipt installs a HealthKit mirroring handler. No explicit SwiftData instance or reduced schema was found before the loading task calls main-actor WorkoutStore.open. It constructs all 18 P roots before configuration, backup and detached container creation. RootView and award publishing require the opened container. This source order cannot exclude implicit framework access. DEBUG fixtures bypass it. AwardTests/M7Tests.historyScalingAndInvalidation constructs Exercise, WorkoutSession, SessionExercise and sets without a local schema. Parallel scheduling permits early construction. PID 19649 under the historical annotation changes already had missing inverses at all 46 traced opens, starting with cancelledAttendanceInsertAndRetry. Its first constructor and first schema were never timed.

### Execution ledger · first access

Used the review package Launch.swift pattern with the P0.2 host Library module, separate fresh synthetic URLs, CloudKit off and detached container opens. Temporary files in /private/tmp/fsP03.UDlVhf. Added reverse set UUID output. Each process saved once and opened twice.

| Batch | First explicit operations before the normal P run | Cold processes | Result |
|---|---|---:|---|
| 1 | No prelude (production registration), P then session and movement, session then movement, movement then session | 4 | 4 passed |
| 2 | Three exercises then one detached session graph with two sets per movement, modeled on the scaling fixture | 1 | 1 passed |

All ten schema/container pairs showed reciprocal names. For each newly inserted test graph, all three reads (before save, fresh context, reopened container) matched exact session ↔ movement and movement ↔ set UUIDs. The detached prelude was separate from the saved graph. These five serial host controls do not reproduce parallel test scheduling or an app launch. No simulator launch (sandboxed simctl unavailable), physical run, integrated regression or app build. No application change. Prior 14 minimal launches excluded.

**Stop decision.** No demonstrated ordering defect or supported correction. Production exposure remains potential. Resolving causality requires a failing process trace ordering first constructor and schema entry/exit, thread or actor and inverse names through first open. Healthy launches cannot supply that missing interval. No further phase scheduled.

Build 15 is a checklist reference. M2–M7 source snapshots, simulator products, Earlier and Incompatible controls, healthy and divergent P0.1 synthetic stores and P0.2 conversion evidence supply no matched historical release pair. Parent-only loss remains demonstrated on synthetic conversion. For each supported origin, starting with the oldest, supply the installable producing build, build and OS identifiers, model hashes/version, authorized sanitized pre-upgrade store with matching journals, verified untouched rollback copy and expected UUID graph for finished, active, restored and deleted-source cases. Compare both directed edge sets independently before and after first and repeat opens on copies, including set ownership, order, canonical exercise IDs, active position, awards and unrelated history. Quarantine disagreements for owner adjudication. Never infer ownership from counts.
