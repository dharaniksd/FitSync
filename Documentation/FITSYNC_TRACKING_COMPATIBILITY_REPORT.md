# M2 · Tracking compatibility and implementation evidence

27 December 2026 · WORKOUT-07, WORKOUT-02, WORKOUT-03, WORKOUT-04 and WORKOUT-05

See the [catalogue audit](FITSYNC_EXERCISE_CLASSIFICATION_AUDIT.md), [339-row matrix](FITSYNC_EXERCISE_TRACKING_MATRIX.csv), [master backlog](FITSYNC_MASTER_BACKLOG.md) and [manual release queue](FITSYNC_RELEASE_CHECKLIST.md#m71--workout-tracking).

## Compatibility decisions

| Surface | Behavior and evidence |
| --- | --- |
| iPhone | WorkoutSetCard derives inputs, accessibility labels and completion checks from Exercise.tracking. Locale-aware decimal entry converts kg/lb and m/km/mi. Optional time can be blank. Required load and counts must be positive. Done saves once and protects the logged row. Moving a set changes ordering while retaining its UUID. |
| SmartLogging | Same exercise, matching set type, compatible fields and mask only. A manually cleared distance stays cleared. Side conflicts stop preparation. Bulk weight suggestions skip non-load and sided movements and respect locked fields. |
| Plans and templates | Canonical references, ordering and existing targets remain stored. Time prescriptions occupy the duration slot. Incompatible legacy targets remain on their source. Missing required dimensions require entry. No guessed counts from seconds. The Plank fix applies to newly seeded templates. |
| Custom and legacy | The existing custom strength and cardio selections remain available. Unknown raw metadata falls back to reps with optional load. The editor warns and avoids rewriting unknown metadata on unrelated edits. No arbitrary new custom measurement editor. |
| Watch | Optional fields in Target, Step and WatchRequest carry field lists, required load, side, optional interval, carry distance and hold weight. Existing log, measured and timed actions remain. Missing metadata decodes with old controls. The phone checks the trusted profile. Incompatible old in-flight actions can require reconciliation. Projected steps respect side, fill and distance flags. |
| Set storage | SetEntry.fillableFields retains preparation bits 0–4. Bits 5–6 encode unknown, left, right and both as 0–3. Completion clears preparation bits. The JSON backup carries an optional side and validates its range. No new persistent property. No launch rewrite. |
| Laterality | Both means the entered count and time apply to each side of a single set. Total repetitions and compatible external volume include the second side once. Single-side or legacy unspecified values are counted once. A different value for each side can be logged as distinct single-side rows. Stored duration remains the entered value. |
| History | The shared editor uses a value draft. Unchanged legacy rows do not need to satisfy a new prescription to save unrelated edits. Historical summaries retain recorded weight, reps, time and distance, and preserve non-default levels. No conversion of old distance to reps or resistance to load. Old records cannot prove whether a stored level of 5 was entered or was the model default. |
| Analytics and records | Count compatible external or added load only. Exclude assistance, holds, carry distance, mobility and level from volume and 1RM. Existing PersonalRecord objects remain intact. Historical totals for incompatible loads may decrease. Prior grants and XP remain in the existing award ledger. The evaluator screens non-strength categories before strength records. |
| HealthKit | Existing workout-level scoring, explicit category override, writer, retry and standalone Watch ownership remain. The stretch family already maps to mobility. No new Health samples, per-exercise workouts or historical writes. HEALTH-01 and delayed replay remain M3 concerns. |
| AI exchange | FitSync v1 Reference accepts optional tracking and measurementUnits. The prompt and library export include IDs, semantics, required and optional fields, units and side support. Resolve with Catalog before comparing against trusted metadata. Conflicts fail inside LibraryWrite. Unmodified older inputs may omit new keys. Strict older readers may reject enriched exports. |
| Rest and plates | Pause, resume, undo, selection, finish and discard use existing rest ownership. Cancellation also removes delivered rest alerts. PlateCalculator displays the absolute difference for impossible targets. Boundary tests cover kg, lb and below-bar targets. |

## Evidence and limits

The working tree contained prior M1 changes. No reset, staging, commit, push or upload was performed. No real user store, Health data or paired hardware was used. No schema change was attempted. DATA-02 remains blocked on an authorized historical release fixture. Separate persisted speed, arbitrary custom field sets, separate within-set left/right numbers and a full recorded profile snapshot are unavailable. A historical legacy weight cannot always establish whether the user meant assistance or lifted load. The conservative volume filter excludes assisted load.

| Check | Result |
| --- | --- |
| python3 -B scripts/validate_library.py | PASS · 339 movements, 162 bundled sessions, 87 plans, 130 family keys |
| sh DesignSystemTests/run-registry.sh | PASS · 6 tests plus catalogue validation |
| sh DesignSystemTests/run-watch.sh | PASS · 6 tests including missing optional metadata, projected side, interval and loaded hold preparation |
| sh AwardTests/run.sh | PASS · 12 tests including mobility exclusion and grant replay |
| sh AwardTests/run-deletion.sh | PASS · 26 tests including M1 history, rollback, recovery, registry, real profiles, exchange, seed idempotence, unit conversion and plate boundaries. The isolated store emitted Core Data notification-registration diagnostics. |
| Xcode BuildProject with buildForTesting | PASS · FitSync, embedded FitSyncWatch Watch App, widget and UI test target |
| Xcode RunSomeTests · FitSyncExchangeUITests | PASS · 8 of 8 on simulator. Mobility side selection and completion, distance selector, accessibility-size hold, set edit and undo, history Cancel and local deletion, exchange review/export and invalid response. The first side-selector query used the wrong control type. Its stable identifier passed the rerun. |
| Physical devices and Apple Health | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |

## Amendment acceptance

Statuses describe the implementation and automated evidence. Real paired behavior remains in M7.1.

| Criterion | Status | Evidence or remaining work |
| --- | --- | --- |
| 1 | PASS | Canonical Adductor Rock Back mobility UI |
| 2 | PASS | No distance or level on that set card |
| 3 | PASS | Matrix reconciled against 339 UUIDs |
| 4 | PASS | 235 confirmed corrections. Standing Hamstring Hinge remains provisional |
| 5 | PASS | Review queue and per-row confidence |
| 6 | PASS | Category separate from field lists |
| 7 | PASS | Dynamic fields on both editors |
| 8 | PASS | Optional interval omitted during simulator completion |
| 9 | PASS | Hidden measurements absent from required field checks |
| 10 | PASS | Left, right, both and unknown. One completed set |
| 11 | PASS | Bundled template targets validated. Seeded hold regression covered |
| 12 | PASS | Existing templates and plan targets preserved by read-time interpretation |
| 13 | PASS | Registry and catalogue gates, unchanged IDs and alias definitions |
| 14 | PASS | Unchanged schema, isolated history and Cancel checks. Historical release migration evidence remains open under DATA-02 |
| 15 | PASS | Masked compatible preparation, manual reps and legacy extras tested |
| 16 | PASS | Shared optional metadata, Watch projection tests and compilation. Paired verification deferred |
| 17 | PASS | Compatible load calculations and award replay tests |
| 18 | DEFERRED TO M7.1 | Workout-level mapping inspected. No live writer test |
| 19 | PASS | Enriched v1 round trip, legacy reference resolution and invalid profile rejection |
| 20 | PASS | Generator, validator, registry gate and loader coverage |
| 21 | PASS | Automated suite results above |
| 22 | PASS | Xcode build for testing |
| 23 | PASS | Unchecked M7.1 scenarios in release checklist |
| 24 | PASS | M1 atomic edit, recovery and synthetic upgrade tests retained. No schema migration |

## Files changed for M2

- Catalogue and scripts — FitSync/WorkoutLibrary.json, FitSync/WorkoutLibrary.swift, FitSync/SeedData.swift, scripts/tracking.py, scripts/build_library.py, scripts/validate_library.py.
- FitSync/Models — Exercise.swift, SessionExercise.swift, SetEntry.swift, TemplateItem.swift, WorkoutSession.swift.
- FitSync/Views — Session/ActiveSessionView.swift, Session/PlateCalculatorView.swift, History/EditCompletedSessionView.swift, History/SessionDetailView.swift, Today/TodayView.swift, Templates/TemplatesView.swift, Plans/PlanWorkoutLogView.swift, Exercises/ExerciseDetailView.swift, Exercises/AddEditExerciseView.swift, AdvancedAnalyticsView.swift, ProgressChartsView.swift.
- FitSync/Helpers — AIWorkoutAnalysisService.swift, CalorieBurnCalculator.swift, ExchangePrompt.swift, ExchangeStore.swift, ExchangeViews.swift, FitExchange.swift, NotificationManager.swift, WatchConnectivityManager.swift, WorkoutDataExporter.swift.
- Awards and Watch — FitSync/AwardEngine.swift, FitSync/AwardStore.swift, FitSyncShared/TrainingSnapshot.swift, FitSyncWatch Watch App/ContentView.swift and FitSyncWatchApp.swift.
- Tests — AwardTests/AwardTests.swift, AwardTests/M1Tests.swift, AwardTests/run-deletion.sh, DesignSystemTests/run-registry.sh, DesignSystemTests/WatchStateTests.swift, FitSyncExchangeUITests/FitSyncExchangeUITests.swift.
- Documentation — the six existing FITSYNC audit documents, FITSYNC_EXERCISE_CLASSIFICATION_AUDIT.md, FITSYNC_EXERCISE_TRACKING_MATRIX.csv and this report.

## Final M2 reconciliation

27 December 2026 · **IMPLEMENTED — VERIFICATION PENDING** for the approved non-schema M2 scope. All mandatory automated suites have passing evidence. The amendment explicitly allows unresolved technique to be flagged. Do not claim a final static or dynamic prescription for Standing Hamstring Hinge. Physical acceptance remains deferred. Checkpoint recovery has been verified. Historical migration and owner decisions remain open.

| Item and dependency | Reused and implemented | Automated acceptance | Outstanding implementation and manual acceptance |
| --- | --- | --- | --- |
| WORKOUT-02 · WORKOUT-07 | WorkoutSetCard, SetInput and HistoryDraft retain identity, add, delete, type, edit, undo, reorder, recap and one-action completion. Keyboard Next now targets reps, distance or duration according to the visible measurements. | Four focused simulator tests passed. M1 structural edits, Cancel and failed-save rollback remain covered. | No known remaining approved code change. M7.1 covers one-handed reorder, keyboard and VoiceOver focus. The preview fixture does not exercise the whole toolbar. |
| WORKOUT-03 · WORKOUT-02 and WORKOUT-07 | Reused SmartLogging and existing fill masks. Previous and next match exercise and set type. Automatic preparation and explicit apply protect edited or locked values. Watch timed holds inherit weight without overwriting time. Untargeted optional time can carry forward. | Preparation tests cover legacy nil, manual level, locked time, cleared distance and side. Watch projection checks 12 kg carries forward while a 30-second target survives a 45-second set. | M7.1 covers paired replay. Watch-started template defaults remain fillable per WatchBridgeCheck. Explicit plan targets stay locked. |
| WORKOUT-04 · WORKOUT-01 | WorkoutLog, NotificationManager and existing rest controls manage deadlines, frozen time, pause, resume, skip, undo, finish and cancellation. Both delivered and pending rest alerts are cleared. | cancelledRestDoesNotResume, interruptedWorkoutFinishRetryAndDiscard and Watch restAndPause passed. | No outstanding logic defect identified. M7.1 covers real OS delivery, silent fallback, denied permission, reconnect and clock changes. No delivery result inferred from state tests. |
| WORKOUT-05 · independent | Existing kg/lb plates and bar choices feed symmetric distribution and explicit target difference. | symmetricPlateRemainders covers 102 kg loading to 100, 225 lb exact and a 15 kg target below a 20 kg bar. Conversion checks passed. | M7.1 verifies the rendered totals. No additional machine presets in the acceptance requirement. |
| WORKOUT-07 · WORKOUT-01 and EXERCISE-01 | Registry, two seed sources, profile dictionary, Watch metadata, existing exchange and award paths retained. Reviewed only the seven disputed rows. Four changed, three confirmed. | Catalogue and registry gates, reviewedMeasurements, mobility and exchange tests, awards, history and simulator checks. | Owner decision on hinge technique. M7.1 covers device, Health and real paired scenarios. DATA-02 blocks the three separate enhancements. |

### Test reconciliation

The M1 master backlog records the four suite counts and two selected history tests. The available M2 logs contain all corresponding functions. Comparing the suite sources in the isolated pre-M1 checkpoint, the M1 fixture inventory and the saved passing names found no omitted, renamed, replaced or consolidated M1 tests. A parameterized function counts once. The earlier M1 summary did not provide a separate signed per-test manifest.

| Suite | M1 | Earlier M2 | Reconciled | Evidence |
| --- | ---: | ---: | ---: | --- |
| Deletion, persistence and logging | 19 | 23 | 26 | Fresh run. Four deletion tests and 15 M1 fixture functions retained. M2 added catalogueTrackingAndCompatibility, mobilityPreparationAndExchange, symmetricPlateRemainders and seededHoldsAreIdempotent. Reconciliation added reviewedMeasurements, preparationProtectsManualAndLegacyFields and cancelledRestDoesNotResume. |
| Registry and media | 6 | 6 | 6 | Fresh run. All four registry and two provenance functions retained. |
| Watch state | 4 | 5 | 6 | Fresh run. Added mobilityAndLegacySteps then loadedHoldPreservesTimeAndPreparesLoad. |
| Awards | 11 | 12 | 12 | Reused passing output for unchanged evaluator and fixtures. Added mobilityIsNeitherCardioNorLoadedStrength. |
| Selected simulator UI | 2 | 8 | 8 | Retained testHistorySwipeAndDiscard and testHistoryLocalDeletionScope. Reused these and testReviewSaveAndExport and testInvalidResponse. Reran testWorkoutSetCards, testMobilitySetCard, testMachineDistanceUnits and testHoldAtAccessibilitySize. |
| Total distinct passing functions | 42 | 54 | 58 | 42 fresh, 16 reused. No duplicate credit for reruns. |

The initial new rest test omitted an explicit paused argument. The corrected fixture compiled and the full 26-test suite passed. Three additional UI tests for Health navigation and trophy privacy were outside both selected M1 and M2 inventories. They are not included as passes. BuildProject with buildForTesting succeeded. The build log includes SwiftDriver for FitSync, FitSyncWatch Watch App, FitSyncWidgetsExtension and FitSyncExchangeUITests. Four focused simulator checks passed in the final Xcode run. No archive or physical-device claim.

### Checkpoint plan

**VERIFIED · 27 December 2026.** Owner approval covered private preservation and verification. The explicit prohibition on staging, commits and branches superseded the proposed commit-and-bundle step. A single full private copy preserves working files, ignored files, untracked work, the Git object store and index together. A Git bundle alone would omit uncommitted work.

| Evidence | Result |
| --- | --- |
| Location | `/Users/dharaniks/Documents/FitSync-Backups/FitSync_Post_M2_20261227_204747` |
| Created and initial verification | 2026-12-27 20:47:47 and 20:47:50 Atlantic time (UTC−04:00) |
| Free space before copying | 16,789,848,064 bytes |
| Size | 679,018,251 bytes of repository files. 679,493,592 bytes including verification records and recovery instructions. About 651 MiB allocated. |
| Files | 1,142 repository files and 255 subdirectories, including all 338 untracked files, tests, media, catalogue, audit reports, user modifications and screenshot ZIP |
| Git | feature/recovered-authoritative-app at `aef78bbbb5d18613c5fc51224bdce3262e7451b4`. Six pre-existing AM audit entries and 63 other modified files. Index, refs, branch, ignored and untracked lists and porcelain status matched. |
| Recovery check | The isolated Repository directory resolved its own worktree, Git directory and object store. Strict full Git fsck passed. Preserved 49 dangling blobs, one dangling tree and one dangling commit. No missing or corrupt objects reported. |
| Integrity | All paths, file contents, lengths and modes matched. All 1,152 entries in Verification/SHA256SUMS verified. |
| SHA-256 of Verification/Repository.json | `1e99fd04af09959997d87d1315dbf7b2365b50e40bdba267b95d41c25a92f574` |
| SHA-256 of Verification/SHA256SUMS | `1f7406b70b967b39d8d5263803750edf4da4547879ed9805da0fcadf5572d2b3` |

The backup operation left the live inventory, contents and Git metadata unchanged. The snapshot intentionally predates the two requested receipt edits in this report and FITSYNC_ROADMAP.md. It is a local, owner-only directory (0700) on the same volume. It protects against checkout loss, not disk failure. It includes private local metadata and generated logs for fidelity. Do not distribute it. No shareable backup was produced. The separate pre-M1 checkpoint at 991217b and external GIF intake remain untouched.

#### Recovery instructions

1. Read `RECOVERY.md` inside the checkpoint. From the checkpoint root run `shasum -a 256 Verification/SHA256SUMS` and compare with the digest above. Then run `shasum -a 256 -c Verification/SHA256SUMS`.
2. Copy the entire `Repository` directory, including hidden files and .git, to a new, nonexistent destination outside the active checkout. Never overlay an existing project. Use the example in RECOVERY.md.
3. Verify the new copy with `git --no-optional-locks fsck --full --strict` from its root. Check HEAD and branch, compare the staged index and status to the recorded NUL-delimited manifests and compare files to Verification/Repository.json before opening Xcode. Preserve the six staged entries and all working edits.
4. Open FitSync.xcodeproj in the recovered copy only. Use disposable app data. The snapshot is source recovery evidence, not proof of historical user database migration.

### M3 readiness

The verified baseline is ready for M3 — Apple Watch Experience V2. Wait for the next owner implementation prompt. The [M7.1 queue](FITSYNC_RELEASE_CHECKLIST.md#m71--workout-tracking) retains routine device work. Revisit independent speed storage, within-set left/right values and full tracking snapshots after historical DATA-02 validation and before release if required for integrity or advertised functionality. These remain BLOCKED in the master backlog. M3 has not started.
