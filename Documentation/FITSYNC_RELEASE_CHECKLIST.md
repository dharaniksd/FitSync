# FitSync nepo — Release checklist

27 December 2026 · feature/recovered-authoritative-app · aef78bbbb5d18613c5fc51224bdce3262e7451b4 plus local changes

Scope covers internal beta, external TestFlight and version 1.0 public submission. Evidence anchors include FitSync.xcodeproj/project.pbxproj 842–1180, Documentation/FitSyncPerformance/{PHASE_11_QA,TESTFLIGHT,UI_QA_CHECKLIST}.md, Documentation/WatchWorkout.md and ACHIEVEMENT_V2_QA_REPORT.md. Evidence comes from the working tree, project settings, source, resource checks and dated reports cited below. Paths start at repository root. Historical results are separate from this static audit. The original audit did not run builds or tests. See the M1 results in the master backlog. No device, production data, signed archive or App Store Connect access.

Related documents · [feature audit](FITSYNC_FEATURE_AUDIT.md) · [master backlog](FITSYNC_MASTER_BACKLOG.md) · [asset audit](FITSYNC_ASSET_AUDIT.md) · [technical debt](FITSYNC_TECHNICAL_DEBT.md) · [roadmap](FITSYNC_ROADMAP.md)

## NOT READY

**Permanent QA gate** · Follow the [simulator safeguard](FitSyncPerformance/UI_QA_CHECKLIST.md#permanent-simulator-safeguard) before every automated application or UI test run. Inspect destinations, explicitly select the intended simulator by UDID and verify the selected platform and identifier. Never rely on the previous destination. Stop and report an unavailable simulator. A physical iPhone or Apple Watch requires explicit owner approval.

History draft and local removal regression checks passed. Private diagnostic content, upgrade safety, Watch replay, Health ownership, media distribution rights and manifest review remain open. No current signed candidate has been verified. Checked boxes establish only the stated static fact. Each open line names the responsible environment, pass condition and owner task. **Block** holds public release. **Review** permits deferral if excluded or documented and no essential function or privacy boundary fails.

## M1 automated evidence

- [x] DATA-01 and DATA-03 · Simulator history discard, blocked swipe, save, cancel and local deletion passed.
- [x] EXERCISE-01 · Synthetic reference guards and restart tests passed. Both registry checks passed.
- [x] DATA-02 and WORKOUT-01 · Synthetic upgrade, rejected migration, backup staging, interruption, completion retry and discard tests passed.
- [ ] Obtain authorized prior-release fixtures, verify user preferences and media files, and rehearse failed rotation, missing sidecars, actual termination and reboot. Retain all device and release gates below.

## M1.6 owner acceptance · build 15

**MANUAL VERIFICATION REQUIRED for every row.** Record date, device and OS versions, both app builds, test label, local times and a redacted evidence reference. Leave unobserved results pending. Use only disposable test data in an isolated development installation. Keep Health export off for phone-only checks. No personal database, real workout deletion or production migration. Do not proceed with interruption or database trials until the post-M1 checkpoint is verified.

### iPhone

Use kg. Begin with no existing draft and a uniquely named test exercise or template. Run DEVICE-01 to DEVICE-06 on one continuous draft. If a step fails, record the state before retrying. Do not start another workout to mask a missing one.

| Test and backlog | Preconditions | Actions | Expected | Evidence required | Actual result | PASS / FAIL |
| --- | --- | --- | --- | --- | --- | --- |
| DEVICE-01 · WORKOUT-01 | No unfinished workout | Today → Quick Start → Empty session. Add the test lift. Prepare at least four sets. Log 10 kg × 8 and 12 kg × 6. Background for 30 seconds and reopen. | Same draft, two logged sets, 152 kg, same next set. | Before and after set list and time | ___ | ___ |
| DEVICE-02 · WORKOUT-01 | DEVICE-01 saved | Swipe FitSync away in the app switcher. Relaunch, select the unfinished workout and resume. | One original draft with both sets and no history duplicate. | Resume prompt, set list and history count | ___ | ___ |
| DEVICE-03 · WORKOUT-01 | Recovered running session | Tap Pause. Note elapsed time. Quit, wait 60 seconds, relaunch and inspect before tapping Resume. Then resume. | Still paused. Paused time excluded, elapsed advances only after Resume. | Two elapsed readings and wall times | ___ | ___ |
| DEVICE-04 · WORKOUT-01 | Automatic rest enabled, duration 90 seconds, fourth set pending | Log set three at 10 kg × 5. Note rest deadline. Background for 30 seconds and reopen. Leave again until past deadline and reopen. | About 60 seconds remain on first return, then zero. No reset. Manually paused rest stays frozen. | Clock and countdown at each return | ___ | ___ |
| DEVICE-05 · WORKOUT-01 | Three logged sets, running | Note elapsed and next set. Restart the phone, unlock, open FitSync and inspect the recovered session. | Same single draft and three sets. Running time follows wall time and excludes prior pause. | Redacted pre/post restart values | ___ | ___ |
| DEVICE-06 · WORKOUT-01 | Recovered draft, fourth set unlogged | Finish workout and confirm. Inspect History and attendance. Quit and relaunch. | One completed log, three sets, 202 kg, no pending set or active draft, one linked attendance. | Recap, history and linked count after relaunch | ___ | ___ |
| DEVICE-07 · DATA-01 | DEVICE-06 within 48 hours | History → workout → Edit. Change first set to 11 kg × 9 and notes to M1-edit. Try swiping down, then Cancel → Discard Changes. Reopen. Repeat and Save, then relaunch. | Dirty swipe blocked. Cancel leaves original notes and 202 kg. Save retains 221 kg and M1-edit once. | Original, discarded and saved details after reopen | ___ | ___ |
| DEVICE-08 · EXERCISE-01 | Fresh unique custom lift without media | Exercises → Add Exercise. Save it to a test template and log a disposable workout with it. Attempt Delete from Exercises and confirm. Relaunch and open both links. | Explanation blocks removal. Both links resolve to the same exercise. Repeat with a disposable media attachment and verify it remains. | Alert, template, media and history after relaunch | ___ | ___ |

Also verify discard on a separate disposable draft, unchanged completed history after restart, expired edit rejection, and clock or time-zone transitions on a lab phone. Never change the clock on a personal device. Actual save-fault trials require an isolated test harness.

### Paired Apple Watch Series 8

Use matching builds, an isolated test phone and Watch, and an explicitly authorized disposable Health environment. Create a uniquely named five-set strength template on iPhone, sync it, and record baseline history, attendance, awards and XP. Enable authorized workout export before starting the paired run if testing Health ownership. Avoid standalone tracking. If Health testing is unavailable, leave ownership pending. Use redacted test-only diagnostics for UUIDs and counts. UI appearance alone cannot prove event identity.

| Test and backlog | Preconditions | Actions | Expected | Evidence required | Actual result | PASS / FAIL |
| --- | --- | --- | --- | --- | --- | --- |
| WATCH-DEVICE-01 · WORKOUT-01 / WATCH-01 | Paired, reachable, template visible | On Watch choose Start workout → test template. Log 10 kg × 8 and 12 kg × 6. Open iPhone FitSync. | One paired session, same session ID, ordered logged sets on both. | Both views and matching redacted session ID | ___ | ___ |
| WATCH-DEVICE-02 · WORKOUT-01 / WATCH-01 | Active paired session | Isolate phone and Watch until Offline is visible. Log 10 kg × 5 and 8 kg × 4 if supported. Restore connectivity, foreground both and use Retry sync if offered. Never discard pending changes. | Supported queued sets arrive once and in order, queue clears. Unsupported or conflicted edits remain visible. | Offline indicator, queue before/after and four set values | ___ | ___ |
| WATCH-DEVICE-03 · WORKOUT-01 / WATCH-01 | Four acknowledged logged sets | Watch → End workout → Finish workout. Open phone History and reopen both apps. | One completed log, four sets, 234 kg, no active draft. | Watch completion and phone history count | ___ | ___ |
| WATCH-DEVICE-04 · WORKOUT-01 / WATCH-01 | Separate disposable run with logged sets and a supported pending finish | Finish offline if offered. Restore connection, tap Retry sync while pending, reopen both apps and Sync now. Use a controlled lost-reply harness if no retry is exposed. | Same event acknowledged once. One history row and linked attendance, no repeated award or XP grant. Refresh alone does not prove replay. | Same request ID on retry, counts and award/XP deltas | ___ | ___ |
| WATCH-DEVICE-05 · WORKOUT-01 / HEALTH-01 | Authorized paired export, no other recording, observe from start of WATCH-DEVICE-01 | Observe paired Watch tracking through completion. Inspect only the disposable activity in Health for source, time and linked ID. Check phone pending export and retry only after any mirror ends. | Paired Watch discards its live builder. Eligible phone export writes once. A blocked export must be visible and recoverable. No standalone duplicate. | Test source, link, count and pending state | ___ | ___ |
| WATCH-DEVICE-06 · DATA-03 / HEALTH-01 | Explicitly approved disposable linked log and separate same-date test control | In History open the test log, choose Delete Workout from FitSync, cancel and recheck. Repeat → Delete Local Workout. Relaunch and inspect control and test Health entry. In a separate controlled run attempt removal during export, then retry after completion. | Cancel changes nothing. Only selected local log, owned sets and linked stats/attendance disappear. Health and control remain. In-flight export blocks deletion with an error. External deletion unsupported. | Confirmation, failure message, retry outcome and before/after test counts | ___ | ___ |

Never delete a Health record in this procedure. If diagnostics, authorization or the retry path are unavailable, note that limitation instead of recording a pass.

## Core functionality and workout tracking

- [ ] **Block** WORKOUT-01 · Phone QA starts empty, quick, template and plan workouts, adds and removes exercises, logs strength and cardio, pauses, resumes, cancels and finishes. One history and attendance result per completed event, none on discard.
- [ ] **Block** DATA-01 · iOS engineer cancels edits, swipes away, forces save failure and relaunches. Original graph remains unchanged. Successful Save commits once.
- [ ] **Block** WORKOUT-01 · Device QA interrupts every terminal path and rest interval, reboots and reopens. Elapsed time excludes paused periods and a draft is recoverable.
- [ ] **Review** WORKOUT-02, WORKOUT-03, WORKOUT-04, WORKOUT-05 · QA verifies one-action completion, previous and next values, protected manual changes, decimal units, plate remainder, rest notification cancellation and recap.
- [ ] **Review** PLAN-01, PLAN-02, UI-01 · QA skips onboarding with permissions denied, edits preferences, returns, copies a schedule and checks targets, repeat week and preserved history after plan removal.

## Apple Watch

- [x] WATCH-02 · FitSyncWatch-Info.plist declares workout-processing and FitSyncWatchApp.swift includes recovery entry points.
- [ ] **Block** WATCH-01 · Paired hardware QA starts on each device, queues multiple offline sets, edits same draft, loses an acknowledgement, restarts each peer and reconnects. All accepted values converge exactly once. Rejected edits stay reviewable.
- [ ] **Block** WATCH-02 · Small-screen Watch QA tests wrist down, return settings, low power and competing sessions. Reopening reaches active logging with intact Crown values, timer and next set. No permanent display expectation.
- [ ] **Review** WATCH-03 · Watch engineer confirms independent start, retry, measured metrics, completion and manual linking without duplicate phone sessions.

## Apple Health

- [x] HEALTH-02 · Both shipping apps reference HealthKit entitlements and read/write descriptions in project settings.
- [ ] **Block** HEALTH-01 · Device lab uses synthetic activities, export off/on, denied reads, revocation, concurrent standalone activity and interruption after Health commit. Exactly one intended save or visible recoverable outcome, no double energy and no blocked local logging.
- [ ] **Block** HEALTH-03 · Health engineer verifies paused time versus actual end and correct sample alignment before enabling affected exports. Exclude inaccurate export if unresolved.
- [ ] **Review** HEALTH-02 · QA validates fallback types, body weight consent, indoor/outdoor labels, estimates, matching and explicit review of overlapping imports.

## Exercise library and exercise media

- [x] EXERCISE-02 · Current bundled union has 339 distinct IDs and normalized keys. Expansion template and plan references resolve statically.
- [ ] **Block** EXERCISE-01, EXERCISE-02 · Engineer tests referenced deletion and runs python3 -B scripts/validate_library.py and sh DesignSystemTests/run-registry.sh on release inputs. No orphan or alias duplication. Both must pass before library updates.
- [ ] **Review** PLAN-03, EXERCISE-03 · Upgrade fixture exposes skipped content and preserves custom collisions. Every launchable prescription resolves.
- [ ] **Block** MEDIA-02 · Movement reviewer approves each included demo for motion, equipment, framing and anatomy or excludes it. Missing slots show usable instruction. Full coverage is optional.
- [ ] **Review** MEDIA-03 · QA verifies intentional fallback for unavailable variants without mislabeling.

## Achievements

- [x] ACH-01 · 130 definitions match 130 unique tier PNGs with expected XP.
- [ ] **Block** ACH-02 · Engineer replays legacy, backfilled, edited, imported and synced logs twice after upgrade. One immutable grant per ID, XP and all rank boundaries stable.
- [ ] **Review** ACH-01, ACH-03 · QA loads each compiled badge, checks pins, reduced animation, goal progress, rest-friendly incentives, optional share fields and notification controls.

## Import/export, data integrity, backup and restore

- [ ] **Block** DATA-02 · Migration QA compares prior installed fixtures, failed staging, missing sidecars and low-storage retry. No replacement of original data or lost links.
- [ ] **Block** IMPORT-01, IMPORT-02 · Engineer runs valid and malformed v1 examples, ambiguous names, duplicate IDs, invalid versions and oversized input through exposed routes. No unintended writes or automatic execution.
- [ ] **Block** DATA-04 · QA restores supported workout JSON twice, injects failure and compares IDs and logged values. No duplicate or partial insert. UI states exclusions.
- [ ] **Review** DATA-03, PRIVACY-02 · Product owner verifies attendance versus workout deletion language and documents profile, file, retention and Health boundaries.

## Security, privacy, AI disclosure and licensing

- [ ] **Block** SECURITY-01 · Security reviewer checks release console, failure paths, repository inputs and distributable archive. No credential, query token, health detail or private photo in public logs or packaged fixtures.
- [ ] **Block** PRIVACY-01 · Release engineer reviews defaults and other required-reason APIs in all targets, declarations, SDK inventory, entitlements, ATS and archive privacy report against current Apple requirements. Record approved reasons and resolve warnings.
- [ ] **Block** PRIVACY-02, WIDGET-01 · Privacy reviewer inspects locked-device previews, app group, backup eligibility, export cleanup, deletion and retention. No unauthorized disclosure or unsupported health-data cloud storage.
- [ ] **Block** MEDIA-04 · Accessibility QA checks About and individual confirmed demos with VoiceOver. Exact warning available and unknown sources never acquire AI labels.
- [ ] **Block** MEDIA-01 · Rights owner verifies each shipped checksum, attribution and software notices including any applicable model license. Exclude uncertain outputs.

## Accessibility, performance and regression testing

- [ ] **Block** UI-02 · Accessibility QA completes setup, logging, finish and history in both appearances, VoiceOver, AX5 and Reduce Motion. No inaccessible essential action. Record measured contrast.
- [ ] **Block** PERF-01 · Device QA completes technical debt scenarios on oldest available supported phone and paired Watch. No hang, memory termination, runaway background work or lost data. Record installed size and energy.
- [ ] **Block** WIDGET-01 · QA checks lock screen, supported Island, expiry and weekly rollover. No stale active state after finish or detailed companion payload in the group.
- [ ] **Block** QA-01 · Build engineer reproduces clean Debug and Release products from reviewed revision with intended untracked inputs included. Run standalone registry, Watch, palette, award and deletion suites, snippets and discovered UI tests. Record exact counts, failures, OS and revision.
- [ ] **Review** UI-03 · QA covers en-CA, fr-CA and imperial input, calendar boundaries, long text, orientation and supported tablet sizes. Advertise only tested languages and devices.

## TestFlight and release documentation

- [x] RELEASE-01 · Shipping identifiers match the three expected values and build 14 / version 1.0 appears in project settings. Phone and Watch named icons decode.
- [ ] **Block** RELEASE-01 · Account owner confirms team, certificates, identifiers, capabilities, profiles, Watch embedding, extension versions and next available build. Signed archive validates and launch/icon inspection passes.
- [ ] **Block** QA-01, RELEASE-01 · Owner updates historical build 4 notes and TESTFLIGHT.md for the selected revision. State known gaps, device matrix, synthetic scenarios, redacted feedback channel, contact and rollback criteria.
- [ ] **Block** RELEASE-01 · Internal testers complete installation and upgrade, paired flows and crash triage. No unresolved blocker. External beta, if chosen, follows applicable beta review.
- [ ] **Review** RELEASE-01 · External coordinator records tester instructions, feedback, consent and regression outcome. No external distribution assumed.

## App Store metadata and App Review

- [ ] **Block** RELEASE-01 · Owner confirms listing name, free price, description, category, territories, keywords, age rating, current screenshots for marketed devices, release notes, support URL and privacy policy. Review optional preview video against current specifications if included.
- [ ] **Block** PRIVACY-01 · Owner verifies privacy declarations, health purposes, third-party content rights, export questions and accessibility claims against candidate behavior.
- [ ] **Block** RELEASE-01 · Reviewer packet covers no-account setup, optional Health, Watch pairing, local-only paths, AI limitations, sample import, contact and permission-denied behavior. Archive, metadata and build match.

## Post-release monitoring

- [ ] **Review** RELEASE-01 · Owner monitors consented crash reports, support and redacted sync failures after rollout. Pause distribution on confirmed history loss, repeat Health writes or private disclosure. Retain a compatible recovery build and avoid destructive rollback.

## Execution ledger

M1 build for testing passed on the simulator destination. The selected runs passed 40 Swift Testing functions and 2 UI tests. Six other UI tests were outside this run. No device or archive result is implied.

Original audit only — source inspection and read-only resource analysis completed. The Xcode build workflow was not established to isolate all project metadata and dependency effects. Suites and deployment scripts were left untouched. Device, signed archive and account validation are outstanding. Historical reports are supporting evidence only.

## M7.1 — Workout tracking

DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED

Use the existing isolated device protocol. Record evidence separately for every unchecked scenario.

- [ ] Adductor Rock Back on iPhone
- [ ] Adductor Rock Back on Apple Watch
- [ ] Unilateral exercise logging, left, right and both, including Kickbacks
- [ ] Bilateral logging without side controls
- [ ] Static stretching
- [ ] Dynamic stretching
- [ ] Isometric holds
- [ ] Loaded carries
- [ ] Assisted strength
- [ ] Distance-based cardio and unit changes
- [ ] Machine resistance
- [ ] Previous-set preparation and locked values
- [ ] Existing plans and templates
- [ ] AI-generated plan import
- [ ] Historical workout display and Cancel
- [ ] Apple Health integration and one workout writer
- [ ] Cross-device measurement consistency and offline replay
- [ ] Locked screen rest cancellation, pause, undo, resume and finish

- [ ] Verify one-handed set removal, reorder, current-row visibility, Next on carries and holds, and VoiceOver focus.
- [ ] Verify timed chair drills, the stretching sequence and Standing Hamstring Hinge after owner clarification.
- [ ] Verify Watch hold-load preparation, locked prescription duration, manual edits and delayed replay.
- [ ] Verify rest notification denial, reconnect and clock changes, then check paired plates and remainder in kg and lb.

## M2 release dependencies

- [ ] Obtain approval and verify an isolated post-M2 checkpoint restore before destructive or interruption trials.
- [ ] After DATA-02 historical migration validation, reconsider independent speed, within-set side splits and historical tracking snapshots. Recheck before release against integrity and product claims.
- [x] Owner authorized M3 implementation only. See [M2 results](FITSYNC_TRACKING_COMPATIBILITY_REPORT.md#final-m2-reconciliation).


## M3 automated gate and M7.1 paired queue

The [M3 report](FITSYNC_M3_IMPLEMENTATION_REPORT.md) records 71 passing functions including all 58 M1/M2 baseline functions. BuildProject with buildForTesting passed for FitSync, FitSyncWatch Watch App, FitSyncWidgetsExtension, shared code and FitSyncExchangeUITests. Release remains blocked. Preserve DEVICE-01–08, WATCH-DEVICE-01–06, all 22 workout tracking checks above and DATA-02. Their status remains DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED.

Run only in an approved disposable installation with synthetic workouts and a dedicated Health account. Record OS, build, device sizes, accessibility settings and redacted IDs with every result. Each row below extends the referenced earlier run. Reuse its setup and evidence. Test IDs are local to QA.

| Test | Backlog | Preconditions | Actions | Expected | Evidence | Actual | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| M3-D01 | WATCH-02 | WATCH-DEVICE-01, active template | Lower and raise wrist, leave and reopen, pause, resume and finish | When reopened, same exercise, values, rest and pause state until finish. System controls wake | Video, session ID and timing | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M3-D02 | WATCH-02 | Series 8 where available plus smallest and largest supported, long title | Enter 1200 seconds and 30 m, 500 m, 1.50 km, 5.25 km and imperial equivalents. Switch units repeatedly | 20:00 stays intact, no resistance on Treadmill. No stored drift. Log set remains reachable | Screens and canonical values | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M3-D03 | WATCH-02 | Same set and prepared next set | Use Crown, fine steps, plus/minus, Cancel and Done. Repeat at accessibility sizes, VoiceOver, increased contrast and reduced motion | Cancel preserves old value, focus and labels clear. One tap commits one prepared set | VoiceOver recording, screenshots and set count | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M3-D04 | WATCH-02 | Extend the M2 movement checks | Log weighted, added bodyweight, assistance, Adductor Rock Back, unilateral, bilateral, alternating, static, dynamic, hold, machine and carry sets. Navigate away and return | Only configured inputs. Optional omissions accepted. Per-hand and assistance labels correct. No doubled sets. Locks and manual values persist | Per-movement field list and paired values | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M3-D05 | WATCH-01 | Extend WATCH-DEVICE-01–04 | Start on phone and finish on Watch, then reverse. Log on both. Disconnect and edit same draft. Reconnect with delayed snapshots and repeated replies | One workout and ordered sets. Incompatible queued work stays for review. No repeated XP, awards, records or attendance | Redacted event sequence and before/after counts | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M3-D06 | WATCH-01 | Disposable pending edits with live and frozen rest | Kill Watch app, reboot Watch, restart phone, reconnect. Interrupt finish and retry. Repeat offline with manual rest, adjustment, pause, skip, undo and cancel | Edits and pending IDs recover. No stale alert or repeated haptic. Unrelated notifications survive | Journal IDs, deadlines, alerts and final history | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M3-D07 | HEALTH-01 / HEALTH-02 / HEALTH-03 | Extend WATCH-DEVICE-05 with permission subsets and separate category fixtures | Compare strength, walk, run, ride, rowing, flexibility, functional and mixed. Pause 5 min in 30. Interrupt export, retry with review off then on | One correct source and activity, 25 active minutes over 30. Unknown writes wait for reconciliation. Missing pulse and energy stay unavailable | Health link, activity, sample availability, timestamps and export state | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M3-D08 | WATCH-03 / HEALTH-01 | Disconnected standalone activity, disposable Health data | Observe heart rate and energy, interrupt with another workout, reopen, finish, reconnect, import once | Recover where supported. No invented sets or duplicate paired export. Uncertain ownership blocks save | Builder state, activity count and import link | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M3-D09 | WATCH-02 | Charged small and large Watch, fixed workout plan | Repeat a long session in normal and Low Power Mode with wrist down, Always On if available and intermittent connectivity | Responsive logging and stable recovery. Record battery change without assuming improvement | Start/end charge, duration, OS, lag and interruption log | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |

## M4 automated gate and M7.1 library queue

84 distinct selected checks passed including 71 retained baseline functions. FitSync build for testing succeeded. [M4 evidence, gaps and decision](FITSYNC_M4_IMPLEMENTATION_REPORT.md). This is not release approval. Keep DATA-02, the hinge decision, independent speed, within-set left/right values, complete historical tracking snapshots, MEDIA-01 rights and all existing 31 scenarios open. Extend M3-D04 for Watch compatibility. M7.2 follows physical verification.

| ID | Backlog | Preconditions | Actions | Expected | Evidence | Actual | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| M4-D01 | EXERCISE-03 | Seeded catalogue and custom long name | Search Bench Press, BB Bench Press and mixed case, combine primary, secondary, level, setting, gear and classification. Reset and repeat in both pickers | Exact result first, aliases converge, combined filters intersect, no redirects, clear empty state | Screens and result IDs | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M4-D02 | EXERCISE-03 | Two exercises with logged sets and one unlogged draft | Favorite twice across relaunch, remove, search favorites, sort recent and add to session | Unique IDs persist until removed, latest logged set first, draft excluded, selection adds once | Before and after IDs and timestamps | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M4-D03 | EXERCISE-03 | Disposable custom exercise with history | Try Pull Ups, rename a genuine variation, import incompatible metadata, change historical type and delete referenced exercise | Conflicts explained, no duplicate, no silent type or history changes | Import errors and before/after IDs | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M4-D04 | EXERCISE-02 / EXERCISE-03 | Bench family, assisted and weighted pulls, completed sets | Inspect related movements and add a chosen alternative separately. Extend M3-D04 on Watch | Equipment and tracking differences visible, no automatic substitution or copied assistance, original workout and sets intact | Detail and paired set comparison | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M4-D05 | EXERCISE-03 | Both avatar choices and representative muscle roles | Inspect front, back, primary, secondary, technique and long titles at maximum type and high contrast | Readable details, overlays align with reviewed movement, no percentages or clipped labels | Annotated captures and content review | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M4-D06 | MEDIA-02 | Airplane mode, mapped and missing exercises | Play both avatars, switch pages, background and return, test missing media and Reduce Motion | Offline loop fits, selection stable, no background motion, still or clearly marked illustration on fallback | Screen recording and selected filenames | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M4-D07 | MEDIA-02 / MEDIA-01 | Reviewed source ledger and all active takes | Compare start, midpoint, end and loop with each canonical exercise and avatar | Reviewer records correct motion or quarantines the exact checksum | Signed motion and license ledger | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M4-D08 | MEDIA-04 | Confirmed and unknown GIF, local photo, remote and video fixtures | Switch pages in detail and workout preview. Play video online. Open Settings → About and use VoiceOver | Only verified AI has the spoken label, single approved disclosure reachable, no misleading offline video claim | Audio and screenshots per asset key | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M4-D09 | MEDIA-02 / EXERCISE-03 | Large disposable history and library, small and large iPhone | Scroll rapidly, toggle recents, repeatedly open long GIFs and dismiss with VoiceOver | Controls named and reachable, list still, resources released, record stalls and peak memory | Instruments trace, OS and device | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M4-D10 | PLAN-03 | Fresh and upgraded disposable stores with title and custom ID collisions | Launch twice, inspect pending names, resolve title collision and reopen. Delete a successful template and retry another | No overwrite or duplicate, remaining conflicts visible, intentional deletion preserved | Pending keys and ID inventory | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |

## M5 · 28 December 2026 · IMPLEMENTED — VERIFICATION PENDING

100 unique checks passed. All affected builds passed. Retain all 41 previous checks and all outstanding M1–M4 gates. Release remains blocked by migration, rights and device acceptance.

| ID | Backlog | Preconditions | Actions | Expected | Evidence | Actual | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| M5-D01 | UI-01 | Fresh and returning synthetic profiles | Skip setup, interrupt, resume, edit legacy email, reset preferences | No forced contact or permission. Profile, grants, XP and history survive | Before and after profile and grant IDs | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M5-D02 | ACH-02 / ACH-03 | Near multiple thresholds and a level boundary | Finish workout, retry completion, reopen and dismiss grouped summary | One group and correct XP and rank. No timer or editor interruption | Event IDs, XP and video | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M5-D03 | ACH-02 | Sanitized supported upgrade fixture when available | Reopen twice, import twice, edit and delete qualifying history | Current progress changes, grants, timestamps and XP survive without replay alerts | Archive comparison and migration logs | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M5-D04 | ACH-03 | Earned, locked and unavailable rules | Open profile, inspect stars, rank and next milestone, search, filter category and tier, inspect series | Accurate counts, states and remaining values, stars denote favorites | Screens and ledger totals | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M5-D05 | ACH-03 | Six earned awards | Pin five, try sixth, reorder, remove and replace, relaunch, clear all | Only earned pins persist in order. Automatic selection returns | Ordered IDs | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M5-D06 | ACH-01 / ACH-03 | All badge tiers and both appearances | Inspect crest numerals, alpha, clipping and detail tilt and shine. Repeat with Reduce Motion | Correct artwork, legible states, static reduced presentation | Annotated captures | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M5-D07 | ACH-03 | Private synthetic profile | Preview share, inspect defaults, opt in, cancel, reopen | Emblem only, private fields initially off, no automatic publication | Redacted previews | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M5-D08 | ACH-02 / ACH-03 | Series 8 paired, extend M3-D05 | Edit measurements offline, reconnect, replay, toggle alerts and haptics | One phone grant, no in-workout award haptic, idle notice honors preferences | Event log and device video | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M5-D09 | ACH-03 | Small display, long titles | Use VoiceOver, maximum Dynamic Type and increased contrast throughout profile, collection and detail | Labels, lock state, progress and actions readable and reachable | Speech and screenshots | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M5-D10 | ACH-01 / ACH-03 | Full collection, charged phone and Watch | Scroll repeatedly, open and dismiss badges and compare motion settings | No sustained animation in grid, record memory, stalls and battery | Trace and charge log | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |


[Implementation, tests and acceptance](FITSYNC_M5_IMPLEMENTATION_REPORT.md)

## Post-M5 build evidence · 28 December 2026

[Build 17 simulator build for testing passed](FITSYNC_M5_IMPLEMENTATION_REPORT.md#r-build-17-and-preservation-review). The 100 passes remain historical. Verify and explicitly pin the simulator UUID before app or UI tests. All 51 manual cases remain deferred. Release blocked.

## M6 · 28 December 2026 · PARTIALLY COMPLETE

Original queue retained using M5’s 51-case accounting. The 22 tracking checks include earlier device coverage. Do not add overlapping DEVICE and WATCH-DEVICE rows again. The following 13 cases test M6-specific results. D09 and D13 extend existing workflows. Consolidated total 64. No manual checks executed. Public release remains blocked pending all previous migration, media, rights, Series 8, live Health and physical QA evidence.

| ID | Backlog | Preconditions | User actions | Expected | Evidence | Actual | Status |
| --- | --- | --- | --- | --- | --- | --- | --- |
| M6-D01 | ANALYTICS-03 | Finished and draft workouts spanning DST | Switch ranges, edit dates, check day totals and prior comparisons | Only finished starts counted, no invented baseline | Screens and hand totals | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M6-D02 | ANALYTICS-01 | Same-name IDs, kg/lb, warm-up, assisted and both-side sets | Select by alias, inspect 1, 10 and 11 reps, edit then remove a record | Separate trends, valid estimates, no duplicated XP or assistance volume | Input table, charts and ledger | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M6-D03 | ANALYTICS-02 | Both avatar preferences, timed movement and unmapped group | Select primary then secondary, choose groups and switch range | Correct front/rear bands, dates and text equivalents, no readiness claim | Both avatars and counted sets | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M6-D04 | ANALYTICS-03 | Two cardio modes with missing and paired measurements | Switch km/miles, inspect time, pace, speed and longest values | Paired totals per UUID, time-only rows excluded from pace | Manual ratios and captures | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M6-D05 | ANALYTICS-03 | Two workouts on one day, one overnight and a rest mark | Navigate month and day, open details then edit and remove a disposable workout | Correct local day, rest and missing states, refreshed history | Calendar before and after | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M6-D06 | ANALYTICS-03 | Repeated template and plan day with a substitution | Compare latest with previous and another eligible session | Only common UUIDs compared, missing movements identified | Both logs and comparison | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M6-D07 | ANALYTICS-02 / ANALYTICS-03 | Dated measurements and consecutive workouts | Inspect private trends, recovery text and weekly/monthly previews | No invented measurements or readiness, no private fields in summary | Redacted views and preview | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M6-D08 | DATA-04 | Isolated completed and draft sessions, legacy JSON and duplicate Health UUID | Back up and restore twice, interrupt a separate invalid restore | Scope visible, no duplicates or partial inserts | Counts, IDs and error evidence | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M6-D09 | IMPORT-01 / IMPORT-02 | Extend existing AI plan case with aliases, bad units, redirected URL and CSV formula | Preview, cancel, confirm valid file, inspect export and feedback defaults | No silent create, inert CSV, no raw Health or personal fields | Synthetic files, before/after counts | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M6-D10 | PLAN-01 / PLAN-02 | Personal multi-week copy and timed side template | Shift across DST, skip and finish a day, reorder, duplicate, launch and remove template | Source, rest days, completed links and historical sets survive | IDs and target comparison | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M6-D11 | ANALYTICS-01 / ANALYTICS-02 | Long labels and missing data | Use VoiceOver, largest text, Reduce Motion, contrast and both appearances | Readable axes, values, legend and selection without color alone | Speech and captures | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M6-D12 | ANALYTICS-03 | Large isolated multi-year history and charged devices | Repeat navigation, edit, import, sync, switch ranges and background | Fresh totals, responsive interaction and no sustained growth | Instruments trace, memory and charge log | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |
| M6-D13 | HEALTH-01 / HEALTH-02 / HEALTH-03 | Extend M3-D07–08 with measured and absent energy and external UUID replay | Review denied, revoked and restored access, pause, finish, retry, link and remove locally | Single authorized writer, correct intervals, no fabricated sample, local history usable | Redacted source, event and record counts | ___ | DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED |

Xcode BuildProject with buildForTesting passed for app, Watch app, widget, shared sources and UI target. Host checks passed with 54 persistence/analytics, 18 award, 8 registry, 24 Watch and 4 media tests. All 20 integrated UI tests passed on FitSync-QA11, including five Progress tests. Final distinct total 128 with zero failures or skips in selected tests. No production migration, distribution archive or TestFlight action.

[Implementation evidence and outstanding checks](FITSYNC_M6_IMPLEMENTATION_REPORT.md)

## M7 · 28 December 2026 · PARTIALLY COMPLETE

Public release remains blocked. [Evidence](FITSYNC_M7_IMPLEMENTATION_REPORT.md), [register](FITSYNC_RELEASE_BLOCKERS.md), [policy and questionnaire drafts](FITSYNC_PRIVACY_SECURITY_AUDIT.md) and [manual guide](FITSYNC_M7_1_MANUAL_VERIFICATION_GUIDE.md). The original 64 plus ten new cases remain deferred. Debug build-for-testing and Release simulator compilation succeeded. All three manifests packaged. Recheck the intermittent restart failure before acceptance.

- [ ] Approve signed archive privacy findings, reason codes, permission text, privacy answers, policy and support endpoints.
- [ ] Verify rights and motion, historical upgrade and restore, lock behavior, accessibility, energy, Watch and live Health.
- [ ] Complete final candidate regression, screenshots, metadata and explicit owner release decision. No distribution authorized.

## M7 stabilization · 28 December 2026

Keep release blocked. No physical acceptance, migration approval, archive privacy review or rights waiver. Retain the 74-case guide and 14 setup protocols. [Verified recovery receipt](FITSYNC_M7_IMPLEMENTATION_REPORT.md) and [investigation, stress results and acceptance](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md). Original restart cause unresolved. Permission wording corrected and per-call tracking validation reused. Physical privacy and performance gates remain open.

## M7-P0 persistence · 28 December 2026

Keep stabilization 9 and 10 blocked. Installation, physical recovery, privacy, accessibility, performance and all other release evidence remain required. [Verified post-stabilization recovery](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p0-post-stabilization-receipt--28-december-2026). [Failure evidence and 140-test regression](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p0-critical-persistence-amendment). No new production correction. Public release blocked.

## M7-P0.1 forensic review · 29 December 2026

Do not accept stabilization 9 or 10. Retain historical upgrade, backup, Watch, privacy, accessibility and performance gates. No writable migration or hardware testing authorized. [Capture, ledger and limits](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p01-failure-capture). [Preservation receipt](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p01-preservation-receipt--28-december-2026). Public release remains blocked.

## M7-P0.2 schema registration · 29 December 2026

Hold release and criteria 9 and 10. Require evidence for registration safety and preservation of parent-only links before durability sign-off. Keep historical installation, migration, measurement provenance, independent speed, within-set left/right values, tracking snapshots, active substitution, external formats, accessibility, physical iPhone/Watch, HealthKit, performance and battery gates. [Forensic findings, configuration matrix and execution ledger](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p02-schema-and-relationship-registration).

## M7-P0.3 · 29 December 2026

M7 remains partial at 23/25 stabilization criteria. History and active recovery remain blocked. Independent M7.1 testing awaits approval under the [Owner sequence](FITSYNC_M7_1_MANUAL_VERIFICATION_GUIDE.md#owner-sequence-for-m7-p03--29-december-2026) with 22 ready, 38 conditional and 14 blocked. No manual pass or release approval.
