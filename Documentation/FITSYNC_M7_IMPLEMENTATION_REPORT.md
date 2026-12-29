# FitSync M7 implementation report · 28 December 2026

**PARTIALLY COMPLETE. Public release blocked.** M7.1, M7.2 and M8 have not started.

## A. Starting point

`/Users/dharaniks/Documents/workspace/ios/FitSync`, feature/recovered-authoritative-app, HEAD aef78bbbb5d18613c5fc51224bdce3262e7451b4. Logical index SHA-256 494c11fd69f93a50fd57d9b0a99c7e9c362715039f70cfe425d078c64a5a2e05. Six staged audit additions with unstaged edits, 77 other modified paths and 363 untracked files at entry. Treat all as owner work. 17 GiB available. Marketing 1.0 build 18, test target 1. Outside Git and xcuserdata only the M6 report, roadmap and backlog receipt annotations differed from the copy.

Verified [post-M6 checkpoint](FITSYNC_M6_IMPLEMENTATION_REPORT.md#t-verified-post-m6-recovery-checkpoint) at /Users/dharaniks/Documents/FitSync-Backups/FitSync_Post_M6_20261228_190056. Manifest 27827ca4f7a7053b587a5230365c37edf86590eddca3c5c9f087eb54dea4d2dd. All 1,174 entries passed shasum -a 256 -c and Verification/verify.py passed on Repository. Earlier copies untouched.

M5 report 100, six pre-existing Watch checks reconcile to 106, then 17 host and five UI additions for 128. M6 selected zero failures and skips and build evidence are historical. Recounted 37 PASS, 20/22/34 deferred, 6 blocked on historic provenance and 28 not run for broader formats. Keep M0 complete, M1–3 and M5 verification pending, M4 and M6 partial.

## B. Official gap and acceptance matrix

| ID | Original requirement and reuse | Gap | Official action | Priority / effort | Dependencies | Acceptance | Manual evidence | Entry | Risk | M7 work | Tests and remaining work | Exit |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| PRIVACY-01 | **Privacy declarations** — App group and standard defaults are used | No PrivacyInfo.xcprivacy found. Approved reasons and archive report unresolved | Inventory APIs per binary and supply justified declarations where required | P0 / M | - | Archive report matches actual access and reviewer approves declarations | Release engineer and privacy review against Apple TN3183 | Open | High | Standard and group defaults mapped to three bundled manifests | Parsed nested Release plists. Archive and reason review open | Partial |
| SECURITY-01 | **Private diagnostics** — Image failure includes URL in publicly formatted OS log | URLs can contain sensitive query data. Legacy calls include names | Remove dynamic identifiers and restrict messages to safe codes | P0 / S | - | Synthetic names and URL markers absent in console and exported diagnostics | Offline image error and release log inspection | Open | High | Allowlisted AppLogger events, sanitized errors, constrained photo paths, Watch size and backup validation | Code-only history, invalid envelopes and invalid backup tests. Release console pending | Verify |
| QA-01 | **Reproducible candidate** — Standalone suites, snippet fixtures and debug UI entry points exist | Historic runs span different snapshots and new resources are untracked | Reproduce from curated clean candidate including resources and tests | P0 / M | WORKOUT-01 | All targets build, tests discovered or explicitly run, results attached to same revision | Clean isolated build, suites, XCUI and device smoke | Open | High | Isolated source and resource inventory, host harness and AX launch metric | Separate candidate tests and simulator Release. Intermittent restart failure and device smoke open | Partial |
| CORE-01 | **Lifecycle and navigation** — Tab stacks, resume bar, environment awards and background publisher | State changes span shared services and view tasks | Trace activation, cancellation and duplicate callbacks before extracting seams | P1 / M | WORKOUT-01 | One publisher and visible resume route after repeated foreground cycles | Scene lifecycle UI test and memory graph | Verify | High | Traced guarded open, pending backup, publisher task, setup guard and resume path. No service extraction | Synthetic restart inconsistent. Foreground memory graph and recovery still required | Verify |
| PRIVACY-02 | **Retention and erasure** — Protected profile, temporary exports and rotating store copies | No unified erase or documented retention across copies | Map protection and deletion scopes including media, journal and shares | P1 / M | DATA-02 | Confirmed local erase removes scoped data after relaunch and explains external copies | Sandbox inventory before and after erase and device lock | Open | High | Protected JSON and CSV, explicit temporary file removal and retention text | Scoped removal, replay and failure tests. Full local erasure unresolved | Partial |
| WIDGET-01 | **Widget and Live Activity** — Weekly small, medium and accessory views, aggregate defaults, activity updates, rest and Dynamic Island | Expiry, stale snapshots and lock-screen exposure unverified | Exercise timeline invalidation and redaction | P1 / M | WORKOUT-04 | Finish clears activity, week rolls and no private detail enters group payload | Lock, reboot, disable activities, inspect group and Island on supported phone | Verify | Medium | Weekly projection, timer expiry, unique timeline entries and missing-data refresh | Payload keys and expiry tested. Activity finish, Island and actual system timing pending | Verify |
| UI-02 | **Accessibility across surfaces** — Semantic actions and minimum targets coexist with fixed calendar text | Contrast, small screens, focus, motion and long translations not proven | Scale text and test critical routes in both appearances | P1 / M | WORKOUT-02,WATCH-02 | All essential controls reachable without color, clipping or motion. Spoken set includes state and units | AX5, VoiceOver, contrast measurements and Reduce Motion device tour | Open | Medium | Calendar text styles, wrapping Watch name, privacy identifier and AX5 empty-state launch | Simulator UI checks. VoiceOver, measured contrast, long names and compact devices pending | Partial |
| PERF-01 | **Launch, playback and computation** — Detached local decode, frame arrays, startup copies, broad history and cached grants | Uncancelled work, remote decode and history scans may raise memory and latency | Profile before changing caching, queries or media format | P1 / M | QA-01 | No hangs, stale image, sustained memory growth or repeated unchanged grant work across identical runs | Physical Instruments scenarios in debt report | Measure | High | Reuse resolved tracking and propagate image cancellation | Three host tiers and simulator launch. Full-history stalls, allocations and battery pending | Partial |

## C. Privacy and security

[Flow inventory, permissions, threat review, Apple references and unpublished drafts](FITSYNC_PRIVACY_SECURITY_AUDIT.md). Changed public event logging, local photo paths, remote still requests and export handling. Never converted empty Health reads into a permission verdict. No new network service. Provider retention and release log inspection remain open.

## D. Integrity

SwiftData schema and WorkoutStore guard unchanged. StoreBackup stages before open and retains recovery generations. Versionless legacy workout JSON and schemaVersion 1 accepted. Reject unsupported versions and repeated session IDs within a file before presenting restore and before mutation. Existing-store replay still skipped. Existing in-memory tests cover isolated save failure and retry. This backup omits drafts, full plans, preferences, measurements outside workout records and the award ledger. No full device restore claim. Use authorized prior installation fixtures defined in the [register](FITSYNC_RELEASE_BLOCKERS.md). Never infer absent sides, assistance, duration, load or historical configuration.

## E. Performance

[Reproduction, provisional budgets and limits](FITSYNC_PERFORMANCE_REPORT.md). Median 5,000-session computation fell from 3.344 s to 1.464 s. A synchronous redraw at this cost is still unacceptable. No device energy, thermal or retained-memory verdict.

## F. Watch and widgets

Existing setup has a didSetup guard and ends prior activities. TrainingSummaryPublisher refreshes on activation and cancels its week-boundary sleep. Watch edits retain sequence, journal and single-writer paths. Weekly summary now crosses the group boundary separately from the Watch envelope. Missing data requests a later refresh, expiry entries deduplicate and week counters clear. Refresh is system scheduled. No new deep link. Physical reboot, disabled activities, lock and stale-state tests remain.

## G. Accessibility

Calendar day and weekday fonts now use text styles. Watch exercise names can wrap vertically while compact Crown rows retain their current one-line values and scale floor. AX5 launch and existing chart navigation ran. VoiceOver and Dynamic Type release assessment **FAIL** for evidence sufficiency. Long values at ContentView.swift single-line editors, seven-column grids, contrast, focus and reduced motion still need hardware evidence. Settings uses localizable SwiftUI text. No new translations or string catalogue. Test en-CA and fr-CA decimals, duration, pluralization and long text.

## H. Rights and compliance

[Asset audit](FITSYNC_ASSET_AUDIT.md). 342 GIFs checked, zero validation errors and 342 lack rights evidence. 326 active variants, 128 movements lack a mapped demonstration. 130 unique transparent awards, 45 metric and parameter groups checked. No artwork modified. AI wording and LTX uncertainty preserved. Manifests packaged, distribution approval outstanding.

## I. Change ledger

| Relative path | Backlog | Purpose and change | Risk |
|---|---|---|---|
| FitSync/Helpers/AppLogger.swift | SECURITY-01 | Fixed event vocabulary for OSLog and memory | Medium |
| FitSync/Helpers/AppError.swift | SECURITY-01 | Remove captured error text | Medium |
| FitSync/ViewModels/ExercisesViewModel.swift | SECURITY-01 | Remove exercise names and counts | Medium |
| FitSync/Helpers/CachedAsyncImage.swift | SECURITY-01 | Reject unsafe URLs and stale callbacks | Medium |
| FitSync/Helpers/MediaHelper.swift | SECURITY-01 | Limit file paths and sanitize errors | Medium |
| FitSync/Helpers/NotificationManager.swift | SECURITY-01 | Remove reminder error payloads | Medium |
| FitSync/Helpers/GIFImageView.swift | PERF-01 | Propagate task cancellation into frame loop | Medium |
| FitSync/Models/SessionExercise.swift | PERF-01 | Reuse measurement rules and row values | Medium |
| FitSync/Models/SetEntry.swift | PERF-01 | Separate validated repetition and estimate arithmetic | Medium |
| FitSync/Helpers/WorkoutDataExporter.swift | PRIVACY-02 | Protect files, validate restore, scope temporary removal | Medium |
| FitSync/Views/Settings/SettingsView.swift | PRIVACY-02 | Explain retention and confirm scoped removal | Medium |
| FitSync/Views/AttendanceCalendarView.swift | UI-02 | Scale calendar text | Medium |
| FitSyncWatch Watch App/ContentView.swift | UI-02 | Wrap Watch exercise title | Medium |
| FitSync/Helpers/WatchConnectivityManager.swift | WIDGET-01 | Project shared data and bound incoming requests | Medium |
| FitSyncShared/TrainingSnapshot.swift | WIDGET-01 | Define minimal payload and request decoder | Medium |
| FitSyncWidgets/FitSyncWidgets.swift | WIDGET-01 | Schedule expiry and fallback refresh | Medium |
| AwardTests/run-deletion.sh | QA-01 | Include logger and new tests | Low |
| AwardTests/M7Tests.swift | QA-01 | Measure history, validate backups, cleanup and logs | Low |
| DesignSystemTests/WatchStateTests.swift | WIDGET-01 | Check keys, expiry and malformed requests | Low |
| FitSyncExchangeUITests/ProgressUITests.swift | UI-02 | Measure accessible empty launch | Low |
| FitSync.xcodeproj/project.pbxproj | PRIVACY-01 | Include phone manifest resource | Medium |
| FitSync/PrivacyInfo.xcprivacy | PRIVACY-01 | Declare both defaults scopes | Medium |
| FitSyncWatch Watch App/PrivacyInfo.xcprivacy | PRIVACY-01 | Declare standard defaults | Medium |
| FitSyncWidgets/PrivacyInfo.xcprivacy | PRIVACY-01 | Declare shared defaults | Medium |

Source precedes tests and configuration. No asset changes. Documentation changes are low risk.

| Relative path | Backlog | Purpose |
|---|---|---|
| Documentation/FITSYNC_FEATURE_AUDIT.md | CORE-01 | Record reviewed behavior |
| Documentation/FITSYNC_MASTER_BACKLOG.md | QA-01 | Preserve entry rows and reconcile eight statuses |
| Documentation/FITSYNC_ASSET_AUDIT.md | PERF-01 | Recount and classify rights evidence |
| Documentation/FITSYNC_TECHNICAL_DEBT.md | CORE-01 | Keep schema and timing risks |
| Documentation/FITSYNC_ROADMAP.md | QA-01 | Record partial decision |
| Documentation/FITSYNC_RELEASE_CHECKLIST.md | QA-01 | Preserve release gates |
| Documentation/FITSYNC_M7_IMPLEMENTATION_REPORT.md | QA-01 | Consolidate scope and results |
| Documentation/FITSYNC_PRIVACY_SECURITY_AUDIT.md | PRIVACY-01 | Inventory and policy drafts |
| Documentation/FITSYNC_PERFORMANCE_REPORT.md | PERF-01 | Record repeatable timings |
| Documentation/FITSYNC_RELEASE_BLOCKERS.md | QA-01 | Classify dependencies |
| Documentation/FITSYNC_M7_1_MANUAL_VERIFICATION_GUIDE.md | QA-01 | Consolidate procedures |

## J. Automated regression

Final candidate, distinct functions only. 128 inherited plus seven new. **135 executed, 135 passed, zero failed, zero skipped in selection.** Excluded repeated live Health review by name. No real Health access or physical destination. Intermediate reruns excluded.

| Suite | M6 | New | Final pass |
|---|---|---|---|
| Persistence and production excerpts | 54 | 4 | 58 |
| Watch state | 24 | 2 | 26 |
| Registry | 8 | 0 | 8 |
| Awards | 18 | 0 | 18 |
| Media inventory | 4 | 0 | 4 |
| Exchange, Trophy and Progress UI | 20 | 1 | 21 |

Intermediate persistence run had one failure among 57 at DeletionTests.swift:62. After template and plan deletion the reloaded finished session did not resolve its exercise. LibraryWrite saves pending changes before deletion and the path detaches the template. No proven cause. Three 57-test reruns, both subsequent 58-test runs and 13 filtered restart runs passed. Keep open and instrument object IDs before and after each save and reopen. No test removed. Initial candidate omitted FitSync-Workout-Library.md required for registry and media. Copied that unchanged input and reran both suites. UI candidate 235.624 s. Earlier working-copy UI 240.509 s. Warnings include existing unused values in PersonalRecord and AwardViews.

Private scratch /private/tmp/fs7.t8mlfA contains temporary candidate, logs, inputs.sha256 and derived/Logs/Test/Test-FitSync-2026.12.28_19-31-39--0400.xcresult. These are disposable, not a recovery point. 881 checks verified against working files. Manifest SHA-256 09efaff81c6e4c48246bf6f7c5a9c0bedaf068c7a54aff98143b522ebec2fb6b. Recreate by copying existing files from sorted git ls-files -co --exclude-standard under FitSync, FitSync.xcodeproj, FitSyncExchangeUITests, FitSyncShared, FitSyncWatch Watch App, FitSyncWidgets, DesignSystemTests, AwardTests, scripts and Documentation (exclude Markdown under Documentation), root entitlement and plist files and FitSync-Workout-Library.md. Use new private scratch and fresh derived path. No Git metadata or real user store needed.

## K. Commands and builds

Xcode BuildProject(buildForTesting: true) passed in 33.336 s during development. Final isolated Debug test build and simulator Release build compiled phone, Watch, widget and shared code. Release ran from working files with matching candidate sources. Three Release manifests verified. Standalone Swift Testing harnesses compile temporary packages. No signed hardware or archive validation.

```sh
xcodebuild -project FitSync.xcodeproj -scheme FitSync -showdestinations
xcrun simctl list devices available
sh AwardTests/run-deletion.sh
sh DesignSystemTests/run-watch.sh
sh DesignSystemTests/run-registry.sh
sh AwardTests/run.sh
python3 -B scripts/test_media_inventory.py
python3 -B scripts/validate_library.py
python3 -B scripts/validate_gifs.py --bundle ~/Library/Developer/Xcode/DerivedData/FitSync-cg*/Build/Products/Debug-iphonesimulator/FitSync.app
python3 -B AwardTests/audit_art.py '../gym-workouts-images/Achievements & Badges System'
xcodebuild test -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -parallel-testing-enabled NO -only-testing:FitSyncExchangeUITests/FitSyncExchangeUITests -skip-testing:FitSyncExchangeUITests/FitSyncExchangeUITests/testRepeatedHealthReviewNavigation -only-testing:FitSyncExchangeUITests/TrophyUITests -only-testing:FitSyncExchangeUITests/ProgressUITests
xcodebuild build -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -configuration Release
cd /private/tmp/fs7.t8mlfA/candidate && xcodebuild -project FitSync.xcodeproj -scheme FitSync -showdestinations 2>&1 | grep 'platform:iOS Simulator.*C64EBB4E-4261-426F-A4FA-9EB6A6B7C394.*FitSync-QA11' && xcrun simctl list devices available | grep 'FitSync-QA11 (C64EBB4E-4261-426F-A4FA-9EB6A6B7C394)' && xcodebuild test -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -parallel-testing-enabled NO -only-testing:FitSyncExchangeUITests/FitSyncExchangeUITests -skip-testing:FitSyncExchangeUITests/FitSyncExchangeUITests/testRepeatedHealthReviewNavigation -only-testing:FitSyncExchangeUITests/TrophyUITests -only-testing:FitSyncExchangeUITests/ProgressUITests -derivedDataPath /private/tmp/fs7.t8mlfA/derived >/private/tmp/fs7.t8mlfA/cleanui 2>&1
```

Both destination listings confirmed FitSync-QA11, iOS Simulator 27.3 arm64, C64EBB4E-4261-426F-A4FA-9EB6A6B7C394. Before every rerun verify the platform, name and identifier again. Stop if unavailable. Do not fall back to a physical device.

## L. M7 acceptance

| Criterion | Official ID | Result | Evidence or remaining requirement |
|---|---|---|---|
| 1 | QA-01 | PASS | Checkpoint independently verified |
| 2 | QA-01 | PASS | Eight official rows reconciled |
| 3 | CORE-01 | PASS | Existing services inspected |
| 4 | QA-01 | PASS | Prior work retained, regression selection rerun |
| 5 | PRIVACY-01 | PASS | Data flows mapped to source and retention |
| 6 | PRIVACY-02 | PASS | Sensitive copies and protections reviewed |
| 7 | PRIVACY-01 | PASS | Permission gates unchanged and synthetic paths tested |
| 8 | CORE-01 | PASS | Single writer preserved in Watch and phone paths |
| 9 | PRIVACY-02 | PASS | Default exclusions and explicit preview retained |
| 10 | SECURITY-01 | PASS | No new external transport introduced |
| 11 | SECURITY-01 | PASS | Targeted source and configuration scan completed within stated limits |
| 12 | SECURITY-01 | PASS | No secret values published |
| 13 | SECURITY-01 | PASS | Backup and envelope validation added |
| 14 | SECURITY-01 | PASS | Static events and sanitized failure paths tested |
| 15 | CORE-01 | BLOCKED | Intermittent restored relationship failure unresolved |
| 16 | CORE-01 | PASS | Historical fixture and migration dependencies identified |
| 17 | PRIVACY-02 | PASS | Supported backup round trips, failed save and replay checked |
| 18 | CORE-01 | PASS | Guarded startup and recovery copies reviewed |
| 19 | CORE-01 | DEFERRED TO M7.1 | Low storage, lock and interrupted foreground recovery need M7-D02/03 |
| 20 | PERF-01 | PASS | Isolated launch metric collected, normal launch still pending |
| 21 | PERF-01 | PASS | Three aggregation tiers measured, UI budget remains open |
| 22 | PERF-01 | PASS | Calculation fixtures and edit and removal assertions passed |
| 23 | PERF-01 | PASS | Playback lifecycle and teardown reviewed |
| 24 | PERF-01 | PASS | Worker cancellation propagated between frames, savings unmeasured |
| 25 | PERF-01 | PASS | GIF originals unchanged |
| 26 | PERF-01 | PASS | Award artwork unchanged |
| 27 | PERF-01 | PASS | Watch timer cadence and journal reviewed |
| 28 | CORE-01 | PASS | Synthetic transport suite passed |
| 29 | UI-02 | PASS | Compact measurement controls retained |
| 30 | WIDGET-01 | PASS | Snapshot lifecycle reviewed and expiry tested |
| 31 | WIDGET-01 | PASS | Group allowlist tested and privacy marking reviewed |
| 32 | UI-02 | PASS | Calendar and exercise title scaling implemented |
| 33 | UI-02 | DEFERRED TO M7.1 | Motion settings require physical playback, award and transition checks |
| 34 | UI-02 | DEFERRED TO M7.1 | Compact long names and control clipping need real display tour |
| 35 | UI-02 | PASS | Localization gaps identified, no language expansion |
| 36 | PRIVACY-01 | PASS | Rights inventory reconciled, permission remains blocked |
| 37 | PRIVACY-01 | PASS | Existing disclosure preserved and registry tests passed |
| 38 | PRIVACY-01 | PASS | Three packaged manifests inspected |
| 39 | PRIVACY-01 | PASS | Defaults scopes reviewed, final archive report outstanding |
| 40 | PRIVACY-02 | PASS | Draft describes observed storage, sharing and retention |
| 41 | PRIVACY-01 | PASS | Questionnaire draft flags unresolved provider processing |
| 42 | QA-01 | PASS | Evidence-based register separates optional scope |
| 43 | QA-01 | PASS | Final inherited selection passed, see earlier anomaly |
| 44 | QA-01 | PASS | Seven new checks passed |
| 45 | QA-01 | PASS | Debug and simulator Release succeeded |
| 46 | QA-01 | PASS | Explicit destination confirmed twice |
| 47 | QA-01 | PASS | Six authoritative audits updated |
| 48 | QA-01 | PASS | Original queue retained |
| 49 | QA-01 | PASS | Ten additions with evidence fields |
| 50 | QA-01 | PASS | Index and HEAD preserved, no migration or distribution |

PASS 46, FAIL 0, BLOCKED 1, NOT RUN 0, DEFERRED TO M7.1 3, NOT APPLICABLE 0. Review and measurement passes cover the stated check only. Official exit gates remain in B.

## M. Manual queue

[Guide](FITSYNC_M7_1_MANUAL_VERIFICATION_GUIDE.md) retains 22 tracking, nine M3, ten M4, ten M5 and thirteen M6 cases. Ten new checks make 74 deferred. Fourteen earlier setup protocols remain separate. Reuse existing battery, live Health, restore, sharing and analytics cases.

## N. Remaining gates

[Register](FITSYNC_RELEASE_BLOCKERS.md) and [checklist](FITSYNC_RELEASE_CHECKLIST.md) remain binding. No waiver of historical install, provenance, formats, motion, licensing, privacy, performance, synchronization or device requirements.

## O. Safety

Preserved owner edits and six staged additions. No unrelated edits, deleted originals, assets, schema, package, signing, entitlement, deployment, version or build changes. No staging, commits, branch operations, pushes, checkpoint deletion, TestFlight, App Store or external generator actions.

## P. Decision

**PARTIALLY COMPLETE.** Investigate the restart failure, verify retention and declaration scope, and bound full-history UI work before release signoff. Independent physical evidence still requires authorization.

## Q. Recovery plan only

After explicit approval, check free space and current owner changes, capture branch, HEAD, status, raw and logical index and input hashes. Use umask 077 and a new timestamped owner-only FitSync-Backups directory outside this tree. Copy the full working tree and .git including required untracked tests, assets and documents using ditto. Exclude external DerivedData, device stores, external keys and generator. Record exclusions. Reuse the M6 mode, size, path and SHA-256 inventory and verifier. Compare source before and after, verify every manifest entry, run strict Git fsck in the copy and test recovery into a new empty private location. Never overwrite the live tree. Preserve previous copies and record same-volume risk. No M7 checkpoint created.

## R. M7.1 readiness

After authorization, independent synthetic onboarding, logging, library, report and widget cases can proceed. Defer upgrade cases to receipt of sanitized supported builds, hinge to owner decision, rights review to provenance records and live Health or paired tests to approved devices. Whole-app erase and independent speed or side storage are unavailable. No manual acceptance executed. Next action is owner review of the unresolved M7 gates.

## Verified post-M7 checkpoint and stabilization amendment · 28 December 2026

This receipt supersedes the plan in Q. [Investigation, execution ledger, decision and next plan](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md). No M7.1 execution.

At 19:51:25 AST the repository in A still had the same branch, HEAD and logical index. Six staged audit additions also had working edits, 82 other tracked paths were modified and 372 files untracked (258 collapsed entries). The raw index SHA-256 was df19488cdbaaa7f424752a944375780c2c4becb59e02aff9adf8d53cba010513. 15 GiB free. App 1.0 (18), test target 1. The M6 and M7 inventories differ outside Git only in the M7 ledger paths, M6 receipt and Xcode interface state. No removed paths or changed artwork, GIF or catalogue. All six audits and five supporting documents show M7 changes. No evidence of later milestone execution. Original scratch and input hashes are unavailable for comparison, so later edits within those paths, prior run counts and historical operator actions cannot be independently certified. Preserved everything present. Pre-M1 and post-M2 through M6 directories remain alongside this copy.

Owner-only 0700 directory `~/Documents/FitSync-Backups/FitSync_Post_M7_20261228_195125`. Repository holds 1,176 files, 679,841,190 logical bytes including .git, ignored files, existing logs and all untracked data. Verification holds Checkpoint.json, Repository.json (paths, modes, sizes, hashes), status.nul, index.nul and the M6 verifier. External DerivedData, caches, simulator and device stores, keychain, signing material outside the repository, generator and sibling assets excluded. Keep this private, including Git history and screenshots. Same disk, no independent disaster protection or encryption claim.

Initial sandbox write denied before creation. Authorized external copy used ditto and umask 077. Source inventories and Git state matched before and after. Initial SHA256SUMS had a surplus separator space, causing path lookup failures. Corrected that separator only. All 1,181 entries passed. SHA256SUMS digest 73f1b56485f2c11b59d5e01ffa6df8ca4263b70b06df092af71dfa4622e3e5e2. Repository and independent /private/tmp/m7stab/recovered passed inventory, status, both index checks and strict full Git fsck. No live restore. To recover, compare the first digest to this receipt and stop on mismatch, then run the remaining commands from this directory with a fresh private destination.

```sh
shasum -a 256 SHA256SUMS
set -e
umask 077
shasum -a 256 -c SHA256SUMS
python3 -B Verification/verify.py Repository
dest=$(mktemp -d "$HOME/Documents/FitSync-Recovery.XXXXXXXX")
ditto Repository "$dest/Repository"
python3 -B Verification/verify.py "$dest/Repository"
```

Final selection 139 unique passes including four additions. Across all attempts 2,349 starts, 2,281 passes, 12 failures, 56 interrupted without verdict and zero selected skips. Two diagnostic process crashes included. The original deletion assertion remains unexplained. The 25 stabilization criteria have 23 passes and two blocks (9 and 10). Release stays blocked.

## M7-P0 post-stabilization receipt · 28 December 2026

The plan in the stabilization investigation was executed at 20:08:44 AST before source edits. Root, branch, HEAD and logical index remain as in A. Six staged additions with working edits, 83 other modified paths, 373 untracked files, 13 GiB available. Entry raw index SHA-256 5f8f294bf892a316c423f656adcab87c6c55bd3f520834d6e4a9fb26e7037ce5 differs from the earlier receipt. Logical entries match. Preserved the entire current state. No evidence of later milestone activity in the reports. The independent generator is outside this repository and was left alone.

Owner-only 0700 directory `~/Documents/FitSync-Backups/FitSync_Post_Stabilization_20261228_200844`, 656 MiB allocated, same disk. Repository contains 1,177 files totaling 679,885,813 logical bytes. Verification includes the full mode, path, size and SHA-256 inventory, raw index hash, logical index, status and verifier. Evidence includes available synthetic stabilization logs, scripts, redacted summary and both UI result bundles, compared with the sources. No failing host xcresult existed. Original pre-stabilization failure scratch was absent. External builds, scratch recovery tree, device data, external credentials, keys and generator excluded. Treat the entire copy as sensitive. Protect independently off volume.

SHA256SUMS digest `a5a2191f15bf37db242b34b8c5bbc624ca15d49f1fdde4e3c6f64c00f05c385d`. All 1,400 entries verified. Live inventory and Git state matched before and after capture. The checkpoint and /private/tmp/fsP0/recovered independently passed the inventory, index, status and strict Git checks. Use the recovery commands in the preceding receipt from this new directory with this new digest, always to an empty private location. Never overwrite the live repository.

Reverified all six post-M2 through post-M7 manifests. Pre-M1 Repository.json had one file-content mismatch, .git/index. Its strict Git fsck passed and its current git ls-files -s digest matches the active logical index. The old byte mismatch remains unexplained. Do not treat pre-M1 as byte-verified. No prior checkpoint altered.

## M7-P0 decision

[Stabilization amendment, failure register, commands, execution ledger and acceptance](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p0-critical-persistence-amendment). M7 remains partial. Criteria 9 and 10 remain blocked. No new production correction supported. M7.1 awaits owner approval. No M7.2, M8 or M9 work. Public release blocked.

## M7-P0.1 preservation receipt · 28 December 2026

The prior post-stabilization snapshot passed all 1,400 checks and its verifier. Comparison showed it predates the P0 M1Tests.swift changes and ten report amendments. At 20:33:58 AST the approved separate capture recorded the root, branch and HEAD from A, six staged audit additions with working edits, 83 other modified paths and 373 untracked files. Logical index SHA-256 still 494c11fd69f93a50fd57d9b0a99c7e9c362715039f70cfe425d078c64a5a2e05. Raw index a8333af2b322d6b99d9f9b98f79be37f64d512fca0e853e56afadd8fa158377e. 14 GiB available. App 1.0 (18).

Owner-only 0700 directory `~/Documents/FitSync-Backups/FitSync_Post_M7_P0_20261228_203358`. 655 MiB allocated. Repository contains 1,177 files totaling 679,915,402 logical bytes including Git metadata, current tests, configuration, assets and reports. Verification holds the full inventory and state. Evidence retains P0 logs, drivers and UI bundle. External build products, scratch package, previous restore tree, synthetic databases, external credentials, signing material and generator excluded. Same-volume storage remains a limitation. Earlier checkpoints and the pre-M1 index caveat remain unchanged.

SHA256SUMS digest `2b7cb9000b78c5a550a366be49da3609edd325b594f4de37b67aeed44b083154`. All 1,320 entries passed. Source before and after matched. Repository and separate /private/tmp/fsP01/recovered passed inventory, raw and logical index, status and strict full Git checks. Use the verified post-M7 receipt commands above from this directory, checking this digest first. Restore only to a new owner-private destination.

[Failure capture and execution ledger](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p01-failure-capture). Four synthetic graph failures captured under historical fixture scheduling. Earlier diagnostic crashes identified. No application code, schema or migration changes. History and recovery remain blocked. The diagnostic archive is separate from repository checkpoints.

## M7-P0.2 recovery receipt

29 December 2026. Root /Users/dharaniks/Documents/workspace/ios/FitSync, feature/recovered-authoritative-app, aef78bbbb5d18613c5fc51224bdce3262e7451b4. Six staged audit additions with edits, 83 other modified paths, 375 individual untracked files. Logical git ls-files -s SHA-256 494c11fd69f93a50fd57d9b0a99c7e9c362715039f70cfe425d078c64a5a2e05. Raw index e322286956fffbed151b6294c46948fd79e04a2a206dae3cbe3196afc43ec8d8 differs from P0.1, logical entries unchanged. 18 GiB available. M2 through M7, stabilization and P0 manifests passed, P0 verifier passed. Pre-M1 raw index caveat unchanged.

Approved pre-investigation capture at ~/Documents/FitSync-Backups/FitSync_Post_M7_P01_20261229_063358. Owner-only same-volume ditto copy of repository including Git, owner edits and untracked files. External diagnostics, build products, generator, credentials and device data outside the tree excluded. Source inventory and Git state matched before and after copy. SHA256SUMS digest 5397c6186dcd295e637349d72cb16c8a5019903d7cdec36739eaf0e0b6fd38e6. All 1,184 checks passed. Repository and independent /private/tmp/fsP02/recovered passed inventory, index, status and strict full fsck. Recovery from this checkpoint only, never onto live files, in a fresh shell:

```sh
set -eu
umask 077
cd ~/Documents/FitSync-Backups/FitSync_Post_M7_P01_20261229_063358
echo '5397c6186dcd295e637349d72cb16c8a5019903d7cdec36739eaf0e0b6fd38e6  SHA256SUMS' | shasum -a 256 -c -
shasum -a 256 -c SHA256SUMS
python3 -B Verification/verify.py Repository
dest=$(mktemp -d)
ditto Repository "$dest/Repository"
python3 -B Verification/verify.py "$dest/Repository"
```

[Schema audit, forensic experiments and execution ledger](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p02-schema-and-relationship-registration). 93 unique tests, 162 passing executions. M7 partial, criteria 9 and 10 blocked. No production source change. Xcode interface state changed during the session and was left intact. After separate approval only, repeat the owner-private checkpoint process in a new timestamped directory including the amended host test, runner and documents. Compare source before and after, verify hashes and strict Git state in a separate empty restore, keep diagnostic archives independent and preserve every predecessor. This additional checkpoint has not been executed.

## M7-P0.3 · 29 December 2026

The prior checkpoint request was fulfilled by ~/Documents/FitSync-Backups/FitSync_Post_M7_P02_20261229_065109. SHA256SUMS digest ff19958e82d445101e0f78f63fad37270d217c10a058c74f45e3b847cab7064c. All 1,184 entries and Verification/verify.py passed. Branch, HEAD, raw and staged index matched. No file differences outside .git and xcuserdata before documentation edits. No duplicate created.

[Execution ledger](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#execution-ledger--first-access) records five passing host controls in two batches. No correction, build or integrated rerun. Stabilization remains 23/25, criteria 9 and 10 blocked. M7 partial. [Owner sequence](FITSYNC_M7_1_MANUAL_VERIFICATION_GUIDE.md#owner-sequence-for-m7-p03--29-december-2026) awaiting approval with 22 ready, 38 conditional and 14 blocked. Public release blocked.
