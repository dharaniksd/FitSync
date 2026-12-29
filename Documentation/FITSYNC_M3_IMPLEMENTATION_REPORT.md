# FitSync M3 — Apple Watch Experience V2

28 December 2026 · **IMPLEMENTED — VERIFICATION PENDING**. Physical acceptance, historical migration and release approval remain open.

## A. Repository baseline

Root `/Users/dharaniks/Documents/workspace/ios/FitSync`, branch `feature/recovered-authoritative-app`, HEAD `aef78bbbb5d18613c5fc51224bdce3262e7451b4`. Six AM audit entries, 63 other modified files and 338 untracked files at entry. No index change. The private checkpoint `~/Documents/FitSync-Backups/FitSync_Post_M2_20261227_204747` preserves M1 and M2. Read RECOVERY.md and Verification/Checkpoint.json. The SHA-256 of Verification/SHA256SUMS matched `1f7406b70b967b39d8d5263803750edf4da4547879ed9805da0fcadf5572d2b3`. The manifest check reported no mismatches. The live file comparison before editing differed only in the roadmap, tracking receipt and Xcode UI state. Initial BuildProject passed. Baseline evidence was 58 functions, including 16 reused in the prior report. The four non-UI suites passed fresh before source edits. Simulator verification finished during integrated regression.

## B. Official backlog

The [master backlog](FITSYNC_MASTER_BACKLOG.md#m3-acceptance-update) records initial and current status, implementation, evidence and outstanding acceptance for every item. WATCH-01, HEALTH-01, WATCH-02, WATCH-03 and HEALTH-02 began at Verify. HEALTH-03 began Open. All six now await verification. Compact Workout Logging UI V2 is part of WATCH-02. The [gap matrix](WatchWorkout.md#m3-architecture-and-gap-matrix) maps dependencies, data impact and testing.

## C. Reuse

Retained ExerciseRegistry and canonical identities, WorkoutLog, LibraryWrite, TemplateWorkout, SmartLogging, fill masks, lastWatchEvent, pending-set.json, TrainingSnapshot, WCSession, notification identifier, award ledger, recovery delegate and native builder. No additional synchronization service, complication, exercise dataset or SwiftData property.

## D. Lifecycle

FitSyncWatchApp restores the journal and attempts native reattachment. WatchHealthWorkout serializes preparation, authorization, running, pause, resume, interruption, retry and completion using the native state, busy flag and desired paired identity. It rechecks desired state after authorization. ContentView restores the active or paused set directly, including a reduced-luminance representation. System policies determine wrist return, illumination, background execution and native recovery. See [all eleven flows](WatchWorkout.md#runtime-paths).

## E. Synchronization and durability

The phone owns committed workout state. Watch projections and confirmed editor drafts survive restart in the protected journal. FIFO retries keep stable IDs. A matching receipt advances the queue. Publication order, closed IDs, matching set revision and field masks guard against stale state. Rejection preserves the queue for review. An incompatible phone revision invalidates the current draft. Editing before Done stays local to the editor. Undo requires a connected phone. Deadlines, frozen seconds and previous state guard manual rest changes. The Watch records a claimed deadline before haptic delivery. No distributed exactly-once guarantee.

## F. HealthKit

The paired Watch collects live metrics and discards its temporary builder. The phone exports eligible logs even when finish originated on Watch. Standalone saves require standalone metadata. The phone stores a protected intent and returned UUID before acknowledging locally. An uncertain write waits for visible matching evidence. Explicit save failure allows retry. Actual start and finish bound the workout. Rest counts as active, workout pauses do not. Validated running segments generate pause events. No guessed historical gap. The category snippet verified eight mappings including unknown and a ninth mixed case. Live metrics and real exported durations require M7.1. See [failure boundaries](WatchWorkout.md#timing-and-durability-boundaries).

## G. Compact UI

The raw integer Stepper competed with inline controls and duplicated the duration. The shared clock renders 1200 seconds as 20:00. Measurement buttons lead to focused editors with Crown, accessible buttons, fine adjustment, cancellation and Done. Average speed and pace use valid distance and duration only. [Preview evidence](FITSYNC_WATCH_UI_VALIDATION.md) shows the complete primary action at default size on 40 and 49 mm. Series 8 was unavailable. Large text, actual VoiceOver focus and Crown behavior remain open.

## H. Tracking

WatchWorkoutBridge uses the M2 required and optional fields. Treadmill has duration and optional distance without level. Adductor Rock Back retains reps, side and optional time. Assisted Pull-Up uses assistance outside lifted volume. Farmer’s Carry uses load and distance with optional time. Plank uses hold time. Side selection stays in existing bits. Preparation respects kind, field masks and locks. No side-split or speed storage was added. Device checks cover actual paired fields.

## I. M3 file inventory

Paths are relative to the repository. Historical modifications outside this delta remain intact.

| Group and path | Task | Change | Risk |
| --- | --- | --- | --- |
| UI · FitSyncWatch Watch App/ContentView.swift | WATCH-02 | Compact editors, Crown, rest, progress, metrics and preview | Medium |
| UI · FitSync/Views/Session/ActiveSessionView.swift | HEALTH-03, WATCH-02 | Record running intervals and reuse time and distance constants | Medium |
| Models · FitSync/Models/WorkoutSession.swift | HEALTH-01, HEALTH-03 | Separate protected files, validation and removal cleanup | High |
| Shared · FitSyncShared/TrainingSnapshot.swift | WATCH-01, WATCH-02, HEALTH-02 | Optional publication and receipt data, rest action, projection and formatting | High |
| Services · FitSyncWatch Watch App/FitSyncWatchApp.swift | WATCH-01, WATCH-02 | Drafts, retries, receipts and terminal guards | High |
| Services · FitSyncWatch Watch App/WatchHealthWorkout.swift | WATCH-03, HEALTH-01, HEALTH-02 | Session identity, interruption, metrics and finalization guards | High |
| Services · FitSync/Helpers/WatchConnectivityManager.swift | WATCH-01, HEALTH-02 | Publication numbers, rest validation and categories | High |
| Services · FitSync/Helpers/HealthKitManager.swift | HEALTH-01–03 | Export reconciliation, pause events and activity selection | High |
| Tests · AwardTests/M1Tests.swift | HEALTH-01, HEALTH-03 | Receipt recovery and validation fixtures | Low |
| Tests · AwardTests/run-deletion.sh | HEALTH-01 | Isolate timing files in disposable storage | Low |
| Tests · DesignSystemTests/WatchStateTests.swift | WATCH-01–03, HEALTH-01–02 | Add 11 Watch regression functions | Low |
| Tests · DesignSystemTests/WatchTransportFixture.swift | WATCH-01 | Mock WCSession and haptics | Low |
| Tests · DesignSystemTests/WatchHealthFixture.swift | WATCH-03, HEALTH-01–02 | Mock native session, builder and sample availability | Low |
| Tests · DesignSystemTests/run-watch.sh | WATCH-01–03 | Compile real journal and controller with doubles | Low |
| Docs · Documentation/WatchWorkout.md | All six | Architecture and gap matrix | Low |
| Docs · Documentation/FITSYNC_WATCH_UI_VALIDATION.md | WATCH-02 | Layout validation and constraints | Low |
| Docs · Documentation/WatchValidation/Treadmill-40mm.png, Documentation/WatchValidation/Treadmill-46mm.png, Documentation/WatchValidation/Treadmill-49mm.png | WATCH-02 | Synthetic previews, 46 mm intermediate | Low |
| Docs · Documentation/FITSYNC_FEATURE_AUDIT.md | All six | Feature evidence | Low |
| Docs · Documentation/FITSYNC_MASTER_BACKLOG.md | All six | Status and acceptance | Low |
| Docs · Documentation/FITSYNC_ASSET_AUDIT.md | WATCH-02, HEALTH-03 | Document preview-only delta and timing status | Low |
| Docs · Documentation/FITSYNC_TECHNICAL_DEBT.md | All six | Residual risks | Low |
| Docs · Documentation/FITSYNC_RELEASE_CHECKLIST.md | All six | M7.1 queue and gates | Low |
| Docs · Documentation/FITSYNC_ROADMAP.md | All six | M3 progress only | Low |
| Docs · Documentation/FITSYNC_M3_IMPLEMENTATION_REPORT.md | All six | Evidence and decision | Low |

No configuration edit was made for M3. On resume, FitSync.xcodeproj/project.pbxproj had independently changed build 15 to 16 in six configurations. That delta was preserved. The Xcode UI state and earlier FITSYNC_TRACKING_COMPATIBILITY_REPORT.md receipt are outside the implementation delta.

## J. Automated results

| Invocation | Prior | Final passing |
| --- | ---: | ---: |
| `sh AwardTests/run-deletion.sh` | 26 | 28 |
| `sh DesignSystemTests/run-registry.sh` including `python3 -B scripts/validate_library.py` | 6 | 6 |
| `sh DesignSystemTests/run-watch.sh` | 6 | 17 |
| `sh AwardTests/run.sh` | 12 | 12 |
| Xcode RunSomeTests, FitSyncExchangeUITests | 8 | 8 |
| Total distinct functions | 58 | 71 |

All previous functions retained. No renames, removals or consolidation. 13 added, 71 passed, 0 failed and 0 skipped in the selected final runs. Excludes three unrelated UI functions, snippet assertions, previews and reruns. The two persistence additions cover interval validation and export receipt recovery. The eleven Watch additions cover formatting, derived metrics, manual rest replay, Treadmill replay, reconnect and stale context, Crown bounds, navigation and alert receipts, paired lifecycle, standalone retry, denied or failed start and unexpected termination.

Exact Xcode selection used `RunSomeTests` with targetName `FitSyncExchangeUITests` and testIdentifier prefix `FitSyncExchangeUITests/` in four pairs.

1. `testHistorySwipeAndDiscard()`, `testHistoryLocalDeletionScope()`
2. `testMobilitySetCard()`, `testMachineDistanceUnits()`
3. `testHoldAtAccessibilitySize()`, `testWorkoutSetCards()`
4. `testReviewSaveAndExport()`, `testInvalidResponse()`

An initial combined run cancelled during compilation at PlanDay. Subsequent paired runs passed without modifying that unrelated file. The first successful UI batches ran on the connected iPhone because the active destination was not checked first. The launch arguments select in-memory history, set card and exchange fixtures. This was unintended and is not physical acceptance. The same selection was repeated on FitSync-QA11. No live Health workflow was requested. Initial test harness issues included a sandbox-denied receipt path and a mock method label. Both were corrected before counting results. Registry validation reordered a generated dictionary. Its original order was restored.

RunCodeSnippet exercised DesignSystemTests/WatchBridgeCheck.swift in WatchConnectivityManager.swift with disposable stores and cleanup of timing sidecars. Assertions covered delayed completion, duplicate rejection, one attendance, award persistence, offline duration and measured replay. A separate synthetic classification snippet ran in HealthKitManager.swift. Neither adds to the function count.

## K. Build

Xcode MCP `BuildProject({"buildForTesting":true})` using scheme FitSync succeeded at entry and after implementation. The build graph includes FitSync, FitSyncWatch Watch App, FitSyncWidgetsExtension, shared sources and FitSyncExchangeUITests. iOS 17 and watchOS 10 minimums retained. The final simulator build passed on FitSync-QA11 with build number 16. Xcode was returned to its original scheme and destination after verification. Development builds only. An unsupported DisclosureGroup and preview result-builder issue were corrected. No archive or upload.

## L. Deferred verification

The [release queue](FITSYNC_RELEASE_CHECKLIST.md#m3-automated-gate-and-m71-paired-queue) preserves the original 22 checks, DEVICE-01–08 and WATCH-DEVICE-01–06 and adds M3-D01–09. All remain DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED.

## M. Risks and blockers

M1 and M2 verification remains open. DATA-02 requires historical stores. Standing Hamstring Hinge awaits owner clarification. Independent speed storage, separate within-set left/right values and full historical tracking snapshots stay blocked. Native recovery is conditional. A lost standalone builder cannot be reconstructed. Uncertain Health writes require visible reconciliation. Test actual permission changes, phone resets, oversized payloads, rest notification routing, long sessions, energy use, low power and paired interruptions. No measured battery claim.

## N. Safety

No reset, stash, staging, branch, commit, history rewrite, remote action, new backup, TestFlight upload, dependency change, bundled asset change, database migration or deletion of repository files. Git index compared with the verified checkpoint. No M4 work. The unintended automated iPhone fixture run is disclosed in J.

## O. Decision and acceptance

**IMPLEMENTED — VERIFICATION PENDING**. PASS below applies to the specified automated or inspected scope only.

| Criterion | Status | Evidence or remaining check |
| --- | --- | --- |
| 1 Native lifecycle | DEFERRED TO M7.1 | Mock transitions passed. OS recovery and competing workouts require hardware |
| 2 Return to active workout | DEFERRED TO M7.1 | Journal restore passed. Wrist return is system controlled |
| 3 No forced wake | PASS | Existing supported workout mode only |
| 4 Shared identity | PASS | Bridge and projected start IDs |
| 5 Offline durability | PASS | Atomic journal restart |
| 6 Reconnection | DEFERRED TO M7.1 | Mock reconnect passed. Paired radio behavior outstanding |
| 7 Repeated delivery | PASS | Duplicate log and finish replay |
| 8 Stale state | PASS | Publication floor, revision and pending queue checks |
| 9 Idempotent completion | PASS | Bridge reopen, attendance and award checks |
| 10 Writer ownership | PASS | Paired discard and standalone metadata guard |
| 11 Duplicate Health export | DEFERRED TO M7.1 | Receipt recovery tested. Live save and lost acknowledgement pending |
| 12 Duration | DEFERRED TO M7.1 | Validated 1800 wall and 1500 active seconds. Verify actual Health event processing |
| 13 Interrupted recovery | DEFERRED TO M7.1 | Synthetic restart passed. Native availability and reboot pending |
| 14 Duration formatting | PASS | 20:00 in tests and previews |
| 15 Unit wrapping | PASS | Both default-size previews show intact time and distance |
| 16 Readability | DEFERRED TO M7.1 | Small and large previews passed. Long titles and assistive sizes require review |
| 17 Crown | DEFERRED TO M7.1 | Arithmetic passed. Hardware focus and accessible interaction pending |
| 18 Large distance | PASS | 15 increments of 100 m yield 1500 m |
| 19 Log set accessibility | DEFERRED TO M7.1 | Visible in both previews. VoiceOver and target checks open |
| 20 Prepared sets | PASS | Offline progression and one-action commit path |
| 21 Manual and locked values | PASS | M2 protection, draft and hold tests |
| 22 Compatible preparation | PASS | Fill-mask and kind fixtures |
| 23 Synchronized rest | DEFERRED TO M7.1 | Offline transitions passed. Paired clocks pending |
| 24 Obsolete alerts | DEFERRED TO M7.1 | Scoped cancellation inspected. OS delivery pending |
| 25 Haptic deduplication | DEFERRED TO M7.1 | Receipt survives restart. Physical routing pending |
| 26 Live metrics | DEFERRED TO M7.1 | Mock samples passed. Sensor verification pending |
| 27 Missing data | PASS | Optional sample assertions |
| 28 M2 fields | PASS | Registry and shared configuration fixtures |
| 29 Adductor Rock Back | PASS | Mobility projection and set card regression |
| 30 Historical compatibility | BLOCKED | No schema change. DATA-02 historical database evidence missing |
| 31 M1/M2 regression | PASS | 58 retained functions |
| 32 M3 regression | PASS | 13 new functions |
| 33 Affected builds | PASS | Integrated build for testing |
| 34 Six audits | PASS | Updated in place |
| 35 Queue | PASS | M7.1 scenarios recorded |
| 36 Git and release safeguards | PASS | Unchanged index and HEAD, no publication |

## P. Verified post-M3 recovery checkpoint

The owner approved the private checkpoint after the implementation review. The earlier safety summary describes the implementation phase. This receipt records the separately authorized backup.

| Evidence | Result |
| --- | --- |
| Location | `/Users/dharaniks/Documents/FitSync-Backups/FitSync_Post_M3_20261228_070218` |
| Atlantic time | Created 28 December 2026 at 07:02:18, verification complete at 07:02:24 (UTC−04:00) |
| Space | 14,508,789,760 bytes free before copying. Repository files total 679,207,720 bytes. Complete checkpoint totals 679,724,619 bytes including recovery instructions and verification data. |
| Inventory | 1,149 files and 256 subdirectories in Repository, including .git, build 16, the M1–M3 implementation, tests, media, catalogues, audit documents, 345 untracked and 23 ignored files. No build output directory was present. |
| Git | `feature/recovered-authoritative-app` at `aef78bbbb5d18613c5fc51224bdce3262e7451b4`. Six AM audit entries and 63 other unstaged modifications. Branch, HEAD, refs, raw index, staged entries, status, ignored and untracked inventories matched. |
| Recovery verification | Independent worktree, Git directory and object store. Strict full fsck passed. Existing dangling objects retained (49 blobs, one tree and one commit). No missing or corrupt objects reported. No restore over the live checkout. |
| SHA-256 verification | All 1,160 manifest entries passed. Paths, lengths, modes and contents matched the live inventory before and after the copy. |
| Verification/SHA256SUMS | `e930ff16d01798b91d778322c9f5737de5b335d4a27ab0b6fc07d48d8557229d` |
| Verification/Repository.json | `8258b3b25e96ac6110e8046b10cd9f9a5b4632b8218f3db110b3ea041777b267` |
| .git/index | `d7e4af2be30a24bbeaaf8a6beacf374719abb8666c685a85845b8224364773f9` |

The backup operation left the live tree and index unchanged. The copy includes the [permanent simulator safeguard](FitSyncPerformance/UI_QA_CHECKLIST.md#permanent-simulator-safeguard). Only this receipt and the roadmap receipt postdate the checkpoint. The post-M2 checkpoint remains intact.

The checkpoint directory is owner-only (0700) on the same volume. It includes private local files, logs and Git metadata. Keep it private. No separate encryption or off-volume disaster recovery was added. This is a repository checkpoint and does not back up device databases or Health records.

### Recovery procedure

1. Read `RECOVERY.md` inside the checkpoint. From its root run `shasum -a 256 Verification/SHA256SUMS` and compare with the receipt above. Run `shasum -a 256 -c Verification/SHA256SUMS`. Stop on mismatch.
2. Under a fresh private parent outside the live checkout, choose a nonexistent destination. Run `umask 077` and `test ! -e /path/to/new/FitSync && ditto Repository /path/to/new/FitSync`. Never merge into an existing checkout.
3. Before opening Xcode, compare the restored tree to `Verification/Repository.json`. Confirm the isolated Git root, branch, HEAD and index. Run `git --no-optional-locks -C /path/to/new/FitSync fsck --full --strict`. Compare porcelain status and staged entries byte-for-byte with `Verification/status.nul` and `Verification/index.nul` as directed in RECOVERY.md.
4. Preserve all local changes. Use only disposable data and the simulator safeguard for future tests. Physical execution requires explicit owner approval.

## Q. Next action

The recovery prerequisite is verified. M4 — Exercise Library & Media V2 awaits separate owner approval. M1, M2 and M3 remain implemented with verification pending. All 31 M7.1 scenarios, Series 8, live HealthKit, accessibility, battery, historical migration, the hinge decision and all three schema-dependent requirements remain open. M7.2 and release gates are unchanged.
