# FitSync M6 · Analytics and interoperability

28 December 2026 · **PARTIALLY COMPLETE** · Public release remains blocked. M7 has not started.

## A. Repository and entry

Working root /Users/dharaniks/Documents/workspace/ios/FitSync on feature/recovered-authoritative-app, HEAD aef78bbbb5d18613c5fc51224bdce3262e7451b4. Entry free space 14 GiB. Logical index SHA-256 from git ls-files --stage was 494c11fd69f93a50fd57d9b0a99c7e9c362715039f70cfe425d078c64a5a2e05, identical to the checkpoint. Six staged audit additions with unstaged edits, 69 other unstaged modifications and 358 individual untracked files at entry. All treated as owner work.

Verified [post-M5 receipt](FITSYNC_M5_IMPLEMENTATION_REPORT.md#t-verified-post-m5-recovery-checkpoint) at /Users/dharaniks/Documents/FitSync-Backups/FitSync_Post_M5_20261228_114642. In that directory, shasum -a 256 Verification/SHA256SUMS matched c68fc5ceaa958d4b5f2c294f294fc42a236bd9918a1b488f0c7def0d53986de5. All 1,168 entries passed shasum -a 256 -c Verification/SHA256SUMS. python3 -B Verification/verify.py "$PWD/Repository" passed on the isolated copy. No live restore or new checkpoint. The checkpoint predates additional owner Watch changes. Those include Watch fixtures, state tests, runner, WatchBridgeCheck, WorkoutSyncRegression, WatchConnectivityManager, TrainingSnapshot, Watch ContentView, FitSyncWatchApp and WatchHealthWorkout. Baseline J includes the additional Watch tests. Project file ordering also differs by four moved library references. No intentional project configuration edit.

## B. Backlog and audit matrix

See the [dated master ledger](FITSYNC_MASTER_BACKLOG.md#m6--28-december-2026--partially-complete) for initial status, reuse, exit evidence and current disposition. The eight roadmap rows are authoritative. M6.0 and M6.18 apply across all rows. No persistent schema changes in any row.

| ID and scope | Existing functionality and gap | Correction and calculation effect | Integrity and performance | Automated evidence and manual gate |
| --- | --- | --- | --- | --- |
| PLAN-01 · 12,16 | Personal copy, schedule swap, rest and completion links lacked isolation proof | Exercise existing copy without changing source | Fresh day IDs. No history rewrite | Copy and multi-week DST tests. Real editor D10 |
| PLAN-02 · 12,16 | Template targets existed but no direct duplicate and timed side export lost side | New ordered copy and seconds plus side round trip | Independent item IDs, original Exercise links, linear copy | Copy and exchange tests. Lifecycle D10 |
| ANALYTICS-01 · 1,3–5,12 | Name-based charts, stale saved PRs, unlogged rows and unrestricted Epley | Use M2 row validation, UUID history, M5 improvements and session bests | No XP writes. Selected history traversal plus sort | Boundary, identity and assistance tests. D02/D06 |
| ANALYTICS-02 · 6–8,14 | Entry counts, timed exclusions and heuristic readiness | Count eligible primary sets, show optional secondary exposure and recency | No new images. Group state isolated from main chart | Attribution, intensity and selection. D03/D07 |
| ANALYTICS-03 · 2,9–13,18 | Progress, PDF, calendar and body entries lacked paired cardio, selected day detail and comparable sessions | Calendar windows, ratio of sums, private history, side-by-side comparison and report | Read-only derivation. Full history queries remain | Calendar, pace, performance and UI tests. D01/D04–07/D11–12 |
| IMPORT-01 · 16–17 | v1 preview and alias matching existed. Units could conflict and progress used stale PR rows | Validate unit maps and repeated ID rules. Derive summary and paired best loads | Preserve preview and atomic context. Bounded input | Unit rejection, privacy and timed template tests. D09 |
| IMPORT-02 · 16 | Unbounded download and CSV formula/draft risk | Stream direct HTTPS with cap, confirm preview, escape cells | No save on fetch. Legacy decoding and preview still on UI actor | CSV and local transport rejection tests. Physical preview D09 |
| DATA-04 · 16 | Workout-only restore lacked clear scope and input bounds | Completed scope, capped read, measurement checks, reuse replay protection | Fresh context and single save. Large JSON still decoded in memory | Synthetic replay and injected pre-save failure. Upgrade D08 |
| HEALTH-01–03 · 15 | Existing ownership, receipts, overlap, mapping and pauses. External UUID compared as text | Parse UUID, reject impossible duration, require measured energy, retain unmatched code | No new authorization scopes or writer | Synthetic mapping, denial gate, attach/replay and Watch tests. D13 |

## C–F. Analytics outcomes

[Calculation guide](FITSYNC_ANALYTICS_CALCULATION_GUIDE.md) defines units, exclusions, rounding and time semantics. Strength, assistance, hold, speed and pace are separate series. The Progress Trends selector searches aliases and filters UUIDs. Session and set bests rederive from finished history. M5 retains its record and award lifecycles. Analytics never grants XP. The earlier stale PersonalRecord list is excluded from current results. Older goal names cannot disambiguate every variation.

Front and rear male/female diagrams reuse approved components, shared forearms and existing glute contour. Select a group from the accessible list to isolate it and reveal dates. Primary counts have one denominator. Secondary contributions overlap. The list covers unmapped groups. Recovery is unavailable from logs alone. No physiological assessment.

The dashboard retains its navigation and adds local week, month, year, rolling, all-time and custom periods, preview and explicit share. Current profile history supports dated mass and body fat. Waist is unavailable. Session comparison matches common UUIDs and identifies changes. Cardio totals use eligible set data only. Health-only distance remains separate. Existing activity grids and attendance calendar remain. No new annual grid. No machine-level history inferred from a default value.

Charts use points, accessible values and dated rows. The dashboard shares a selected-period aggregation and Advanced reuses one grouping for rankings and records. No long-lived cache. A 1,000-session × one-set host fixture took 126.6699, 129.3152 and 131.9417 ms for three successive calculations including sorting and a count assertion, excluding fixture creation. Concurrent build runs were slower. These measurements do not certify frame time, cache behavior, memory, battery or device responsiveness. Full-history SwiftData reads and UI-actor aggregation need profiling.

## G–H. Interoperability

[Interoperability guide](FITSYNC_INTEROPERABILITY_GUIDE.md) documents writer, transfer, consent and recovery behavior. No additional permissions or automatic AI transmission. Measured-only phone energy can leave local estimates absent from Health. M3 Watch ownership and deletion policy remain. No independent speed, raw Health progress payload or new archive model. Unverified paths include real permission transitions, remote server behavior, production disk faults and strict third-party v1 consumers.

## I. Change ledger

Paths are relative to the repository. Risk considers historical interpretation, writes and UI reach.

| Source | Backlog | Purpose and change | Risk |
| --- | --- | --- | --- |
| FitSync/FitSyncApp.swift | ANALYTICS-03 | Debug-only in-memory progress fixtures | Low |
| FitSync/Models/SessionExercise.swift | ANALYTICS-01–03 | Validate evidence, derive per-session metrics and grouped exposure | Medium |
| FitSync/Models/SetEntry.swift | ANALYTICS-01 | Restrict working external Epley to 1–10 reps | Medium |
| FitSync/Models/WorkoutSession.swift | ANALYTICS-01 | Preserve M1 unlinked active draft totals | Medium |
| FitSync/Models/WorkoutTemplate.swift | PLAN-02 | Copy ordered prescriptions and relationships | Low |
| FitSync/Views/ProgressChartsView.swift | ANALYTICS-01–03 | Period dashboard, privacy preview, muscle selection and trend search | Medium |
| FitSync/Views/AdvancedAnalyticsView.swift | ANALYTICS-01–03 | Share UUID totals and rank observed values | Medium |
| FitSync/Views/AttendanceCalendarView.swift | ANALYTICS-03 | Select local days and open session details | Low |
| FitSync/Views/Exercises/ExerciseStatsView.swift | ANALYTICS-01 | Replace stale snapshots with shared selectable point series | Medium |
| FitSync/Views/Exercises/MuscleMapView.swift | ANALYTICS-02 | Low-opacity exposure pass | Low |
| FitSync/Views/History/HistoryView.swift | ANALYTICS-03 | Reconcile set counts and missing volume | Low |
| FitSync/Views/History/SessionDetailView.swift | ANALYTICS-03 | Compare compatible sessions and guard pace | Medium |
| FitSync/Views/GoalsAndAchievementsView.swift | ANALYTICS-01 | Exclude ambiguous matches and assistance from load goals | Medium |
| FitSync/Views/Session/ActiveSessionView.swift | ANALYTICS-01 | Reconcile recap and repetition denominator | Medium |
| FitSync/Views/WorkoutAIAnalysisView.swift | ANALYTICS-02 | Show unavailable readiness | Low |
| FitSync/Helpers/AIWorkoutAnalysisService.swift | ANALYTICS-01–02 | Remove heuristic recovery and imbalance claims, derive UUID-based changes | Medium |
| FitSync/Helpers/HealthKitManager.swift | HEALTH-01–03 | Validate replay and timing, limit energy and preserve fallback code | High |
| FitSync/Helpers/ExchangePrompt.swift | IMPORT-01 | Opt-in location, summary evidence and best paired loads | Medium |
| FitSync/Helpers/ExchangeStore.swift | PLAN-02 / IMPORT-01 | Preserve timed side prescription in v1 | Medium |
| FitSync/Helpers/ExchangeViews.swift | IMPORT-01 | Clarify best-load option | Low |
| FitSync/Helpers/FitExchange.swift | IMPORT-01 | Validate version, units and repeated configurations | Medium |
| FitSync/Helpers/ImportManager.swift | IMPORT-02 | Bound legacy transport, reject redirects and validate shape | Medium |
| FitSync/Helpers/WorkoutDataExporter.swift | DATA-04 / IMPORT-02 | Limit draft scope, neutralize CSV, validate backup | High |
| FitSync/Views/Settings/SettingsView.swift | DATA-04 | Cap backup read and disclose exclusions | Low |
| FitSync/Views/Templates/ImportPlanView.swift | IMPORT-02 | Cancellable download, review and explicit consent | Low |
| FitSync/Views/Templates/TemplatesView.swift | PLAN-02 | Expose guarded duplicate action | Low |

| Tests and documentation | Backlog | Change | Risk |
| --- | --- | --- | --- |
| AwardTests/M6Tests.swift | All eight and Health | 17 synthetic test functions | Low |
| AwardTests/run-deletion.sh | All eight and Health | Include production exporter, prompt, date and synthetic Health boundaries | Medium |
| FitSyncExchangeUITests/ProgressUITests.swift | ANALYTICS-01–03 | Five isolated UI paths | Low |
| Documentation/Exchange/schema-v1.json | IMPORT-01 | Optional tracking, side, distance and summary fields | Medium |
| Documentation/FITSYNC_ANALYTICS_CALCULATION_GUIDE.md | ANALYTICS-01–03 | Calculation contract | Low |
| Documentation/FITSYNC_INTEROPERABILITY_GUIDE.md | IMPORT-01–02, DATA-04, HEALTH-01–03 | Formats and consent | Low |
| Documentation/FITSYNC_M6_IMPLEMENTATION_REPORT.md | All eight | Evidence and decision | Low |
| Documentation/FITSYNC_FEATURE_AUDIT.md | All eight | Revised findings | Low |
| Documentation/FITSYNC_MASTER_BACKLOG.md | All eight | Status transitions | Low |
| Documentation/FITSYNC_ASSET_AUDIT.md | ANALYTICS-02 | Reused artwork and gaps | Low |
| Documentation/FITSYNC_TECHNICAL_DEBT.md | All eight | Limitations and risks | Low |
| Documentation/FITSYNC_RELEASE_CHECKLIST.md | All eight and Health | M7.1 evidence queue | Low |
| Documentation/FITSYNC_ROADMAP.md | All eight | Preserve numbering and update M6 status | Low |

No M6 asset or build configuration changes.

## J–K. Regression and builds

M4 had 84 passes. The M5 implementation report records 100 distinct passes and a later build 17 check. The live baseline had 24 Watch tests instead of 18. The six additional owner tests are counted once at entry. Baseline and final selected runs had zero failures and zero skips. The live Health review test was explicitly excluded, not executed. No device data or physical destination was selected.

| Suite | M5 receipt | Live baseline | Final passed |
| --- | ---: | ---: | ---: |
| Persistence, model and interoperability | 37 | 37 | 54 |
| Registry | 8 | 8 | 8 |
| Watch | 18 | 24 | 24 |
| Awards | 18 | 18 | 18 |
| Python media tests | 4 | 4 | 4 |
| Exchange and library UI | 10 | 10 | 10 |
| Trophy UI | 5 | 5 | 5 |
| Progress UI | 0 | 0 | 5 |
| Distinct total | 100 | 106 | 128 |

Final total 128 executed, 128 passed. Overlapping reruns, parameter examples, audits and builds excluded. Early iterations exposed a test extraction boundary, an M1 unfinished unlinked draft and an assistance fixture looking in the expansion subset. Moved debug fixture, restored unfinished fallback and used the complete tracking dictionary. A multi-week fixture initially omitted prescriptions, so PlanWeek correctly excluded its empty days. Added a real prescription. The prior tests were retained. The final four host tests add multi-week DST, a local URLProtocol stub, the Exchange 4 MiB boundary and a task-local fault immediately before save in the disposable exporter copy. No production injection hook was added. Sandbox Core Data notification diagnostics occurred in the disposable host harness. No test touched a production store. The expanded suite uses production source excerpts for Health decisions and synthetic inputs, not a live Health client.

CoreSimulator listing initially failed inside the sandbox. Authorized destination inspection confirmed FitSync-QA11, arm64 iOS Simulator 27.3, C64EBB4E-4261-426F-A4FA-9EB6A6B7C394, also present in simctl. UI commands used this explicit platform and ID. BuildProject(buildForTesting: true) passed at entry in 4.778 s and after the last source changes in 11.019 s. Xcode built FitSync, FitSyncWatch Watch App, FitSyncWidgetsExtension, shared sources and FitSyncExchangeUITests. The final integrated UI run passed in 208.758 s. Warnings included the existing unused AwardViews target and unused PersonalRecord locals. No physical Watch run, signed archive or production migration.

Commands run from the repository root, with output redirection omitted. The first test command is baseline, second is the focused suite, third is integrated. An intermediate run used the integrated selection before all five Progress tests existed.

```sh
git rev-parse --show-toplevel --abbrev-ref HEAD
git rev-parse HEAD
git ls-files --stage | shasum -a 256
git status --short -uall
df -h .
xcodebuild -project FitSync.xcodeproj -scheme FitSync -showdestinations
xcrun simctl list devices available
sh AwardTests/run.sh
sh AwardTests/run-deletion.sh
sh DesignSystemTests/run-registry.sh
sh DesignSystemTests/run-watch.sh
python3 -B scripts/test_media_inventory.py
python3 -B scripts/validate_library.py
python3 -B scripts/validate_gifs.py --bundle ~/Library/Developer/Xcode/DerivedData/FitSync-cgpxcmsdakvlfzhbfkurahkyrphv/Build/Products/Debug-iphonesimulator/FitSync.app
python3 -B AwardTests/audit_art.py '../gym-workouts-images/Achievements & Badges System'
python3 -B -m json.tool Documentation/Exchange/schema-v1.json
xcodebuild test -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -parallel-testing-enabled NO -only-testing:FitSyncExchangeUITests/FitSyncExchangeUITests -skip-testing:FitSyncExchangeUITests/FitSyncExchangeUITests/testRepeatedHealthReviewNavigation -only-testing:FitSyncExchangeUITests/TrophyUITests
xcodebuild test -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -parallel-testing-enabled NO -only-testing:FitSyncExchangeUITests/ProgressUITests
xcodebuild test -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -parallel-testing-enabled NO -only-testing:FitSyncExchangeUITests/FitSyncExchangeUITests -skip-testing:FitSyncExchangeUITests/FitSyncExchangeUITests/testRepeatedHealthReviewNavigation -only-testing:FitSyncExchangeUITests/TrophyUITests -only-testing:FitSyncExchangeUITests/ProgressUITests
git diff --check
git diff --cached --check
```

Catalogue validator reported 339 movements, 162 sessions, 87 plans. GIF validator checked 342 with zero errors and missing license evidence for all 342. Read-only badge audit reported 130 unique transparent badges. No rights approval follows from validation. The schema was parsed as JSON. Full external JSON Schema conformance was not tested.

## L–N. Manual verification, blockers and safety

The [release queue](FITSYNC_RELEASE_CHECKLIST.md#m6--28-december-2026--partially-complete) retains all 51 prior scenarios. M5 counts 22 tracking/device checks and 9 M3, 10 M4 and 10 M5 checks. Thirteen M6 rows bring the total to 64. D09 and D13 extend the existing plan and Health workflows. All remain DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED.

Keep M1, M2, M3 and M5 implemented with verification pending, M4 partially complete and public release blocked. Carry forward every [M5 gate](FITSYNC_M5_IMPLEMENTATION_REPORT.md#ln-outstanding-verification-and-safety), including historical install and DATA-02 migration, Standing Hamstring Hinge, independent speed, within-set left/right, historical tracking snapshots, active substitution, missing demonstrations, exercise and badge redistribution rights, motion approval, Series 8, live Health, physical synchronization, accessibility, performance and battery. Preserve parallel AI Generator work and the M7 through M10 roadmap.

No M6 deletion of repository files, unrelated edits, migration, dependency, signing, entitlement, version, account, server or release changes. No staging, stash, reset, branch, history rewrite, remote change, commit, push, upload or checkpoint execution. The staged six audits and logical index remain intact. Working files were compared with the private checkpoint separately from Git diff because the checkout already contained owner work. Differences outside the ledger include the owner Watch work, M5 receipt and project reference ordering described in A. No attempt to revert these. No assurance about pre-existing unrelated work beyond observed status and comparison.

## O. Acceptance decision

**PARTIALLY COMPLETE.** Automated suite success does not cover every exit requirement.

| # | Criterion | Result | Evidence or reason |
| ---: | --- | --- | --- |
| 1 | Existing functionality inspected | PASS | B, existing Progress, history, calendar, exchange, Health, M2 and M5 paths |
| 2 | Official backlog | PASS | Eight rows in B |
| 3 | Recovery integrity | PASS | A |
| 4 | Normalization | PASS | kg/lb round trip, set metres, seconds and mile display conversion |
| 5 | Incompatible metrics | PASS | Assistance, hold, cardio and warm-up exclusions |
| 6 | Missing data | BLOCKED | Current series omit missing points. Legacy nonoptional fields and custom defaults lack provenance |
| 7 | Strength progression | PASS | UUID separation, working boundaries and point selection |
| 8 | PR reconciliation | PASS | Recomputed history, M5 edit/delete replay and current ledger keys. Real upgrade verification remains open |
| 9 | Estimated 1RM | PASS | 1, 10, 11 and unsupported tests, labelled UI |
| 10 | Recorded volume | PASS | External and added only, side multiplier once |
| 11 | Assistance | PASS | Assistance fixture excluded from volume and estimates |
| 12 | Distribution | PASS | Primary denominator and secondary checks |
| 13 | Diagram reuse | PASS | Existing layers and selection UI. Alignment pending D03 |
| 14 | Exposure terminology | PASS | Set-count bands and recency descriptions |
| 15 | Descriptive balance | PASS | Removed imbalance and injury predictions |
| 16 | Cardio distance | PASS | Paired set fixture, separate Health detail |
| 17 | Pace and speed | PASS | Paired 3 km in 300 seconds with additional time-only evidence |
| 18 | Active versus elapsed | PASS | Existing validated intervals and pause regression |
| 19 | Calendar | PASS | Halifax DST, multiple sessions, midnight and calendar UI |
| 20 | Period reports | DEFERRED TO M7.1 | D01/D07 need end-to-end ledger, PDF and custom-period reconciliation |
| 21 | Session compatibility | PASS | UUID intersections and changed-structure UI |
| 22 | Body history | DEFERRED TO M7.1 | D07 verify dated profile history across upgrades and display units. No waist field |
| 23 | Recovery limitation | PASS | No heuristic score returned. Exposure and unavailable text |
| 24 | Dashboard | PASS | Validated movement rows, period selection and preview tests |
| 25 | Writer ownership | PASS | Existing M3 owner retained, host Watch checks |
| 26 | Duplicate prevention | PASS | Synthetic UUID replay, existing receipt and retry checks. Live handoff D13 |
| 27 | Unavailable permission | PASS | Synthetic write gate. No live read inference |
| 28 | Format compatibility | NOT RUN | Tested selected v1 and backup round trips. Older external consumers and representative legacy downloads still need a full matrix |
| 29 | Canonical matching | PASS | Registry, template UUID and UI alias tests |
| 30 | Invalid import safety | PASS | Negative validation tests passed. Local URL stub rejects 302, oversized advertised length, invalid schema and cancellation. Exact Exchange size boundary and simulated restore failure passed. Chunked transport and external format matrix remain open |
| 31 | Local AI workflow | PASS | Existing user-reviewed prompt and import with no new service |
| 32 | Privacy defaults | PASS | Synthetic report excludes health identifiers, notes and measurements, explicit measurement opt-in tested |
| 33 | External infrastructure | PASS | No new dependency |
| 34 | M1–M5 compatibility | DEFERRED TO M7.1 | Prior automated selections passed. Real installation, paired sync and changed energy behavior remain unverified |
| 35 | Previous regression | PASS | All 106 entry checks retained |
| 36 | New tests | PASS | 17 host and 5 UI |
| 37 | Affected builds | PASS | J–K |
| 38 | Explicit simulator | PASS | J–K |
| 39 | Six audit updates | PASS | I |
| 40 | Prior queue | PASS | Original rows preserved |
| 41 | New scenarios | PASS | M6-D01–13 |
| 42 | Repository safety | PASS | A and N |

## P. Post-M6 checkpoint plan · approval required

Do not execute yet. Once approved, reconfirm root, branch, HEAD, staged entries, full status and capacity. Use umask 077 and a new timestamped private sibling under the existing owner-only FitSync-Backups directory. Follow the M5 procedure to capture the entire checkout including ignored state and Git using ditto to a nonexistent Repository path. Generate Repository.json with path, mode, size and digest plus the branch, HEAD, raw/logical index and status receipts. Include RECOVERY.md and a copy of the verifier. Generate Verification/SHA256SUMS excluding itself. Compare live and copy inventories, run strict Git checks, verify all hashes, record the manifest digest separately and test verification in isolation. Stop on drift. Never restore over the working checkout, touch older copies or include the external generator. Same-disk recovery does not protect against volume loss or back up a Health database.

## Q. Next action

Keep M6 open for historical semantics review, external format compatibility, chunked transfers, real schedule verification and measured large-history improvements. Obtain owner approval before checkpoint creation or any next milestone. M7 has not begun.

## R. Post-M6 evidence review · 28 December 2026

The owner approved section P after implementation. Sections P–Q describe the earlier decision point. M6 remains **PARTIALLY COMPLETE**. This review authorizes no product changes.

At entry branch, HEAD and logical index matched A. The six audits were AM, 77 other files modified and 363 individual files untracked. Preserve all of them, including Watch work, untracked tests, the existing screenshot ZIP, prior reports, media and local Xcode state. Build 17 was the M6 verification baseline. On resumption the project showed an independent change to build 18 in six app, Watch and widget settings. Marketing version remains 1.0. Test settings remain build 1. Project reference reordering was already documented. The Watch scheme timestamp changed but its bytes match the M5 copy. Window state changed. Modification times showed no newer application source or asset. The M6 host runner and test file postdate the integrated UI run and are covered by the subsequent 54-test host log. The final three audit edits accompanied M6 closeout. No immutable whole-tree digest exists for the original M6 test instant, so timestamps alone cannot prove byte identity.

### Evidence reconciliation

Reviewed the original private temporary logs before the pause. These are historical results, not a new execution of 128 tests.

| Evidence | Result |
| --- | --- |
| m5-storefinal, m5-run-registry.sh, m5-watch2, m5-awardsfinal, m5-media | 37 + 8 + 18 + 18 + 4. The earlier 17-test Watch run was superseded |
| m5-ui and m5-trophy | 14 and 5 with four overlaps. Union of passed UI names = 15. M5 total 100 |
| fs6-run-deletion.sh, fs6-run-registry.sh, fs6-run-watch.sh, fs6-run.sh and fs6uibase | 37 + 8 + 24 + 18 + 15, plus four media checks per M6 record = 106 |
| fs6-tests, fs6final registry, Watch and award runs, fs6uiintegrated | 54 + 8 + 24 + 18 + 20 plus four media checks = 128. The 50-test intermediate run was superseded. No selected failures or skips reported. J–K lists the explicitly excluded live Health route |

Watch log name differences were weightPrecisionAndUnitSwitching, sevenExercisesAlternatingDevicesAndLostReplies, simultaneousSetAndDisconnectedPhoneFinish, skipAndEditedDraft, backgroundTransferAndDuplicateReceipt and rejectedActionDoesNotBlockFreshPhoneProgress. M6 added 17 host and five UI functions. Historical integrated output lists all four targets, 208.758 seconds and the pinned simulator UUID. Current media inventory tests were separately rerun and all four passed. GIF bundle verification checked 342 with zero validation errors, missing license evidence for 342, 128 missing male and 224 missing female matches, duplicate and retired-name warnings. These are variant gaps, not a count of distinct missing exercises. The read-only art audit found 130 unique transparent badges. No new license evidence. No artwork changed.

### Exact acceptance carry-forward

Pass IDs are 1–5, 7–19, 21, 23–27, 29–33 and 35–42. The original 37 passes stand. The three deferred, one blocked and one unrun row below do not prevent independent M7 work. Each gates its own release claim.

| Criterion and requirement | Backlog and reason | Integrity, user impact and release gate | Resolution and required evidence |
| --- | --- | --- | --- |
| 6 BLOCKED · Missing data is not silently treated as zero | ANALYTICS-01–03, DATA-02. Legacy nonoptional defaults, absent side and tracking snapshots, mutable custom definitions | Cannot distinguish missing time or level, per-hand or added load, assistance, rep basis or old muscle mapping in every row. Volume, maxima, 1RM, exposure, pace and comparisons could be misleading. Preserve raw history and exclude unsupported points. No backfill from names or defaults | DATA-02 with authentic old installations and sanitized stores. Compare before/after IDs, nil/defaults, units and rows, then verify exclusions during M7.1. Any repair needs separate authorization |
| 20 DEFERRED TO M7.1 · Weekly and monthly reports use valid data | ANALYTICS-03. Boundary tests and preview do not reconcile every report output | Counts, time, PRs or period attribution could disagree in PDF/share. Hold report acceptance | M6-D01/D07. Hand-calculated week, month, custom, DST and previous-period ledger with redacted preview and PDF after edit/delete |
| 22 DEFERRED TO M7.1 · Body measurement trends protect privacy where supported | ANALYTICS-03, PRIVACY-02, DATA-02. Dated weight and entered fat supported. No waist field | Old undated readings cannot be ordered safely. Unintended inclusion would expose private values. Hold privacy acceptance | M5-D01/D03, M6-D07/D09. Fresh and upgraded fixtures, both units, redacted previews before opt-in, after consent and after cancellation |
| 28 NOT RUN · Existing import/export formats remain compatible | IMPORT-01/02, DATA-04. Selected round trips passed. Full historical and external consumer matrix absent | Strict readers may reject new optional fields or timed-side text. Incorrect mapping could change prescriptions. Hold supported-format compatibility claim | M7 QA fixtures then M6-D08–10. Golden legacy/current pairs, byte boundaries, chunked response, alias/ID and side comparisons, replay twice and no writes after malformed input |
| 34 DEFERRED TO M7.1 · M1–M5 functionality remains preserved | DATA-01–04, WORKOUT-01, WATCH-01–03, HEALTH-01–03, ACH-02. Synthetic evidence cannot prove upgrade, physical transport or energy behavior | Lost edits, duplicate writes, stale goals or replayed grants remain release risks. Build 18 also needs device evidence | Isolated historical installs, Series 8 paired/standalone interruption, controlled live permissions and ledger comparison. DEVICE-01–08, M3-D05–08, M5-D03/D08, M6-D13. Resolve reproduced defects in M7.2 |

Required compatibility covers existing FitSync v1 UTF-8 paste/file plans, templates and exercise definitions, legacy direct HTTPS plan shape, private workout JSON restore with matching plan progress, CSV output and read-only v1 progress. Preserve import preview, registry checks and isolated saves. CSV import, progress reimport, arbitrary vendor formats, a complete portable profile/library/award archive and conversion of unknown schemas are outside the existing contract. Keep unsupported formats explicit. No evidence of general third-party conformance.

## S. M7 dependency assessment · read only

Use the existing roadmap order and [master backlog](FITSYNC_MASTER_BACKLOG.md). The following is a verification scope, not implementation approval.

| Official ID | Reuse and confirmed finding | Independent work after approval | External gate |
| --- | --- | --- | --- |
| PRIVACY-01 | HealthKit and app-group entitlements, standard/shared defaults, permission descriptions, optional Health reads. No project PrivacyInfo.xcprivacy found. No SwiftPM package reference or lockfile found | Inventory API use and required reasons separately for phone, Watch and widget. Inspect embedded components, permission purpose and signed archive report | Owner data-flow answers, privacy policy, store declarations and signed entitlements |
| SECURITY-01 | CachedAsyncImage logs a URL and error through AppLogger’s public formatting. URLSession, optional video/web content, user-entered HTTPS import and local ShareLink are separate exposure paths | Redacted diagnostic audit, invalid URL and query fixture, temporary exports, web requests, crash reports and credential inventory. Limited source scan found no matching private-key headers or tested token patterns. No guarantee of secret absence | Confirm actual production endpoints and retention. No secrets in evidence |
| QA-01 | Existing host harnesses and debug synthetic UI entry points. Dirty checkout and untracked resources make HEAD alone insufficient | Reproduce a curated candidate with catalogues, aliases, fixtures, art and notices. Record exact scheme, UUID, source manifest and bundle contents. Keep host vs UI results separate | Owner approval for candidate preparation, signing, beta or distribution. No release build certified here |
| CORE-01 | FitSyncApp store setup, backups, AwardHost, summary publisher, tab/resume flow and Watch callbacks | Measure cold launch, cancellation, duplicate observers, active draft recovery, atomic edits/deletion, linked removal, transaction faults and UUID replay | Historical fixtures for DATA-02 and devices for interrupted transport |
| PRIVACY-02 | Profile/setup use atomic complete protection. SwiftData, rotating backups, interval receipts, defaults, award archive, local photos, CSV, private backup, prompt and share files have distinct lifetimes | Map deletion, backup retention, file protection and consent. Local workout deletion preserves Health records. Verify no unintended raw Health data or user text in default feedback. No external AI service required | Owner retention/deletion policy, historical database fixtures, controlled permission revocation |
| WIDGET-01 | Shared snapshot, existing privacySensitive/redaction paths, timeline and Live Activity | Exercise stale snapshot, unit switch, removal, lock/unlock and app-group isolation using synthetic evidence | Signed extension, locked phone and actual paired updates |
| UI-02 | Existing semantic controls, chart point values, exposure list, reduced-motion paths and compact Crown editors. Fixed calendar text and long localized content need review | Inspect VoiceOver order, spoken units, largest type, contrast, non-color labels, long names, RTL, light/dark, empty and error states across critical routes | Physical accessibility acceptance and paired Watch sizes. No nutrition-label claim |
| PERF-01 | Broad SwiftData reads, UI-actor aggregation, launch backups, GIF thumbnails/frame arrays, Canvas overlays and award NSCache. Debug simulator app measured 465 MiB allocated. This is not distribution size | Profile launch, set save, repeated range changes, queries, media decode, memory warnings, cache eviction, Watch retries and stale results | QA-01 candidate, comparable hardware and extended energy runs |

Release remains blocked by DATA-02, unresolved historical installation and migration, Standing Hamstring Hinge owner clarification, independent speed, separate within-set sides, historical snapshots and provenance, active substitution, rights and motion approval, missing demos, achievement licensing, compatibility, live HealthKit, physical synchronization, accessibility, memory and battery. Keep all other prior gates. Reconcile THIRD_PARTY_NOTICES.md and exact AI provenance against MEDIA-01/02/04 and ACH-01. Unknown origin cannot receive a confirmed AI disclosure. Obtain licenses or owner decisions on exclusion. RELEASE-01 still requires verified privacy/support URLs, metadata, screenshots for the actual candidate, privacy declarations, signed archive and authorized TestFlight evidence. No store or beta action. Preserve the parallel generator initiative.

### Proposed PERF-01 protocol, pending owner agreement

Historical host fixture used 1,000 sessions with one set each. Three final passes took 126.7, 129.3 and 131.9 ms including sort and count assertion. No chart, device or energy acceptance follows. Suggested synthetic tiers are 100, 1,000 and 10,000 sessions at 20 sets each, plus the original fixture, mixed cardio, holds, aliases, missing fields, duplicate retries and DST. Use a fixed seed, isolated store, ten cold launches and at least 30 warm interactions per tier on the same release configuration and reference hardware. Measure median and p95 with Instruments App Launch, Time Profiler, Hangs, SwiftUI, Allocations, Leaks and Energy Log. Repeat completion, edit, delete, import, Watch sync and metadata change, compare each refreshed result to a reference ledger. Exercise scrolling GIFs, overlays and badges, background/resume and memory pressure.

Proposed initial targets, not official requirements or observations, are p95 cold usable screen within 2 s, set feedback within 100 ms, warm range update within 500 ms at 1,000 and 2 s at 10,000, zero stale results or data loss, no main-thread stall over 250 ms and retained memory within 10% of warm baseline after ten cycles and settling. Record peak memory, query counts, dropped frames and charge loss on a matched 90-minute Series 8 run. Investigate greater than 10% relative energy regression versus a matched baseline. No absolute battery claim without repeatable physical measurements.

### M7.1 preparation

Keep the existing 64-case rollup of 22 tracking checks, 9 M3, 10 M4, 10 M5 and 13 M6. Preserve the eight DEVICE and six WATCH-DEVICE protocol rows as well. They overlap and extend this work and are not 14 additional credited passes. The checklist has no complete one-to-one crosswalk. The original 22 short checkboxes lack uniform IDs, fixtures, expected outcomes, evidence and actual-result fields. Before execution map each by existing text to its protocol, record device, OS, build, prerequisites, expected and actual results, timestamps and redacted evidence. Do not merge distinct outcomes. M3-D05 extends Watch draft cases, D07–08 extend Health cases, M5-D08 adds grant behavior, M6-D09 adds import/privacy and M6-D13 adds energy/replay.

1. Freeze candidate and synthetic reference ledgers. Resolve movement clarification and licensing prerequisites separately. Prepare clean and authentic upgraded stores for DATA-02, M4-D10, M5-D01/D03, M6-D07/D08.
2. Run dependent DEVICE-01–06 in sequence, then edit/removal and phone-only tracking, library, reports, templates, privacy and accessibility. Keep Health off for isolated tests.
3. Pair Series 8 for WATCH-DEVICE, M3-D01–06 and M5-D08. Run separately authorized disposable live Health tests only for writer, link and permission checks including M3-D07–08 and M6-D13.
4. Run large-library and history workloads for M4-D09 and M6-D12, then charged-device endurance for M3-D09 and M5-D10. Carry evidence to M7.2 defect resolution and final regression. All manual results remain deferred.


### Build 18 verification protocol

The independent version change made simulator build and selected app tests necessary. Rechecked xcodebuild -project FitSync.xcodeproj -scheme FitSync -showdestinations and xcrun simctl list devices available before launch. Both identified FitSync-QA11, arm64 iOS Simulator 27.3, C64EBB4E-4261-426F-A4FA-9EB6A6B7C394. No attached device selection. BuildProject(buildForTesting: true) succeeded in 11.444 seconds. Embedded product plists showed version 1.0 build 18 for the simulator phone, Watch simulator app and widget. The host sources did not change with the build number. Host suite counts remain historical except the four media tests. The UI rerun uses the following selection and remains separate from the historical total.

```sh
xcodebuild test -project FitSync.xcodeproj -scheme FitSync -destination 'platform=iOS Simulator,id=C64EBB4E-4261-426F-A4FA-9EB6A6B7C394' -parallel-testing-enabled NO -only-testing:FitSyncExchangeUITests/FitSyncExchangeUITests -skip-testing:FitSyncExchangeUITests/FitSyncExchangeUITests/testRepeatedHealthReviewNavigation -only-testing:FitSyncExchangeUITests/TrophyUITests -only-testing:FitSyncExchangeUITests/ProgressUITests
```

Earlier recovery directories were read only. Manifest digests matched the existing receipts for M2, M3, M4 and M5. Their checksum lists respectively verified 1,152, 1,160, 1,164 and 1,168 entries without errors. Do not remove these copies.

Build 18 result · 20 executed, 20 passed, zero failures or skips in selected tests, 210.443 seconds. Ten Exchange/library, five Progress and five Trophy tests. Result bundle Test-FitSync-2026.12.28_18-56-24--0400.xcresult in local DerivedData. No live Health review, personal Health records or physical-device tests. The build 18 simulator bundle also passed the 342-file GIF gate with the same rights warnings. This verifies the configuration change without claiming a fresh 128-test run.

## T. Verified post-M6 recovery checkpoint

**M7 READY FOR OWNER APPROVAL — M1–M6 OUTSTANDING REQUIREMENTS PRESERVED.** This supersedes the pending checkpoint language in P and Q only. No M7 implementation or physical acceptance.

Created 2026-12-28 19:00:56 Atlantic (UTC−04) at `/Users/dharaniks/Documents/FitSync-Backups/FitSync_Post_M6_20261228_190056`. Owner-private 0700, 18,346,291,200 bytes free before copying. Total logical size 680,239,091 bytes. Repository.json inventories 1,167 files totaling 679,743,535 bytes plus directory modes. Includes complete checkout, .git, index and local work, ignored state and existing in-tree logs, media, registries, tests, configuration, all six audits and manual queue. Treat the entire directory as sensitive, including Git history, user state, logs and existing screenshots. No public archive. DerivedData, simulator and device stores, Health records, external generator, system Keychain and external signing files were outside the copied tree. Same volume /dev/disk3s5. No protection against physical storage loss.

All 1,174 SHA-256 entries passed, covering the checkout and seven supporting files. Manifest SHA-256 `27827ca4f7a7053b587a5230365c37edf86590eddca3c5c9f087eb54dea4d2dd`. An initial support-file count check caught the absent git-fsck.txt receipt before manifest creation. The unchanged tree was rechecked, strict Git audit captured and verification completed in the same directory. The isolated copy passed git fsck --full --strict and Verification/verify.py. Full path, mode, byte size, content, branch, HEAD, status and raw/logical index comparisons passed before and after verification. Raw index SHA-256 3ffcb077d2b12af889e76cf33e78bd2fcdc35c03c3e9f3aaa7d2f7a4277abdbb. No live restore. Only the final receipt and linked readiness annotations in this report, roadmap and backlog follow the copy.

From the checkpoint root compare `shasum -a 256 Verification/SHA256SUMS` with the digest above, then run `shasum -a 256 -c Verification/SHA256SUMS`. Stop on mismatch. Follow RECOVERY.md with umask 077, a new private parent outside the working checkout and an absolute nonexistent child destination. Run `test ! -e "$dest" && ditto Repository "$dest"` and only after success run `python3 -B Verification/verify.py "$dest"` before opening Xcode. Never overwrite the current checkout. Keep the explicit simulator safeguard.

Next action is owner review of the existing eight-item M7 scope. No independent M7 work is blocked by the five open M6 criteria. M7.1, M7.2, release and all rights, device and migration gates remain separate.
