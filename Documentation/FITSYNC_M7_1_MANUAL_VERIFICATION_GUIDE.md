# FitSync M7.1 manual verification guide

Independent owner testing authorized · 29 December 2026. **Work independently in A → C → D → B → E → F → G → H → I order, skipping unavailable steps. Keep J blocked.** [Consolidated owner checklist](FITSYNC_M7_1_CHECKLIST.md) · [Defect register](FITSYNC_MASTER_BACKLOG.md#m71-defect-register) · [14 original protocols](FITSYNC_RELEASE_CHECKLIST.md).

## Owner sequence for M7-P0.3 · 29 December 2026

The earlier 22 ready, 38 conditional and 14 blocked routes are superseded here. TRACK-20 moves to blocked pending the Standing Hamstring Hinge decision. All 64 inherited and ten M7 scenarios remain. Batch letters now follow the owner sequence below. Run P0 first within a dependency chain.

### Environment and recording

- Use a new disposable iPhone simulator with no personal account, synced data, Watch or Health permissions. In Xcode select the FitSync scheme and explicitly check the simulator name, OS and identifier before Run. Stop if a real phone or generic destination is selected. Use normal launch for setup. Never remove or replace an existing installation.
- Debug screen fixtures use in-memory containers via -libraryUITests, -setCardUITests, -progressUITests, -historyDraftUITests, -trophyUITests or -exchangeUITests. They bypass normal startup and do not isolate preferences, shared storage, Health or pairing. Use only for relevant previews on disposable simulators. Never count them as full device runs.
- Debug and Release share com.fitsync.workouttracker and the phone/widget group group.com.fitsync.workouttracker. No separate paired QA scheme found. Hold owner hardware until an isolated test pair is available or the owner separately approves and verifies distinct QA phone, Watch and widget identifiers, companion mapping, signing, app group, preferences, store and backup locations, pairing isolation and disabled Health writes. Never install over FitSync. Use the owner's Series 8 only after isolation is verified. Never unpair or reset it for this checklist. Live Health needs a separately consented disposable environment. Deny personal Health access throughout.
- READY means independent on a safe fixture. CONDITIONAL requires a separate synthetic environment and the listed prerequisites. BLOCKED means skip. The technical tables track execution as NOT RUN until performed. The owner checklist displays BLOCKED for held rows. Enter PASS only after owner confirmation of every required step and FAIL for a reproducible defect. For partial observations leave NOT RUN and record scope. An isolated reopen cannot clear a durability gate. Retain device-only verdicts until actual hardware evidence.
- Record date, build, device, OS, language, units, time zone, fixture and expected IDs. Follow the batch steps, then each row in order. Capture screenshots for visual checks and failures, short recordings for motion, and the listed evidence otherwise. Redact identifiers and personal information. Stop affected steps on data loss, duplicate ownership or privacy exposure, preserve evidence and report immediately without repeating a risky action. Record persistence observations separately against CORE-01 / QA-01.
- DEVICE-01–08 and WATCH-DEVICE-01–06 remain supporting protocols only. Use safe setup portions for C/D, defer recovery, linked deletion, completion and Health-dependent portions to J. No diagnostic archive on a device. Never use real history, personal Health data or an external sharing destination.

## Batch A

### Installation, onboarding and profile

1. On a fresh simulator launch FitSync → Get Started. Use the name Alex, leave contact and photos blank, select Metric and enter 170 cm and 70 kg. Go Back and Continue. Check that entries and step progress remain consistent.
2. Choose a fitness goal, experience level, preferred days and session length. Background during setup and return. Verify the draft, skip connections, decline optional permissions if prompted and choose Start My Fitness Journey. No account or Health grant should be required.
3. Visit Today → Train → Progress → You. Check empty history and chart guidance without starting a workout. Open You → Edit Profile, change the goal and experience, switch to Imperial, Save and reopen. Expect about 154.3 lb for 70 kg and consistent distance preferences. Switch back and verify no duplicate profile.
4. Use a second fresh simulator for Skip Setup. Reserve legacy email, grant preservation and Reset All Settings for a separate prepared returning synthetic profile. Do not use Clear profile. M7-D02 requires a dedicated simulated failure environment. Never fill a personal device. Continue whenever convenient.

| ID | Backlog | Priority | Device | Preconditions | Fixture | Actions | Expected | Evidence | Actual | Route | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|
| M5-D01 | UI-01 | P1 | iPhone | Fresh and returning synthetic profiles | Synthetic records matching prerequisites | Get Started → You → Edit Profile • Skip setup, interrupt, resume, edit legacy email, reset preferences | No forced contact or permission. Profile, grants, XP and history survive | Before and after profile and grant IDs | ___ | READY | NOT RUN |
| M7-D02 | CORE-01 | P1 | iPhone | Fresh install, separate low-space sandbox | Fresh install, separate low-space sandbox | Fresh launch → setup • Interrupt setup and seeding, retry after unlock and freeing space | Actionable failure and one catalogue, profile and publisher | Recording, store counts, memory graph | ___ | CONDITIONAL | NOT RUN |

## Batch B

### Exercise library and media

1. Train → Exercises. Browse categories, combine muscle and equipment filters, clear them and search an alias. Compare the selected canonical exercise and guidance.
2. Open detail, inspect muscles and switch available male/female demonstrations. Try an unavailable take and offline fallback. Check You → About for AI disclosure. Verify favorites and recents with seeded activity.
3. Use Add Exercise only on an isolated copy. Check blank and duplicate names, aliases and genuinely distinct variants. No new canonical record for an alias. Visual review does not clear rights or motion approval.

| ID | Backlog | Priority | Device | Preconditions | Fixture | Actions | Expected | Evidence | Actual | Route | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|
| M4-D01 | EXERCISE-03 | P1 | iPhone | Seeded catalogue and custom long name | Synthetic records matching prerequisites | Train → Exercises → detail • Search Bench Press, BB Bench Press and mixed case, combine primary, secondary, level, setting, gear and classification. Reset and repeat in both pickers | Exact result first, aliases converge, combined filters intersect, no redirects, clear empty state | Screens and result IDs | ___ | READY | NOT RUN |
| M4-D02 | EXERCISE-03 | P1 | iPhone | Two exercises with logged sets and one unlogged draft | Synthetic records matching prerequisites | Train → Exercises → detail • Favorite twice across relaunch, remove, search favorites, sort recent and add to session | Unique IDs persist until removed, latest logged set first, draft excluded, selection adds once | Before and after IDs and timestamps | ___ | CONDITIONAL | NOT RUN |
| M4-D03 | EXERCISE-03 | P1 | iPhone | Disposable custom exercise with history | Synthetic records matching prerequisites | Train → Exercises → detail • Try Pull Ups, rename a genuine variation, import incompatible metadata, change historical type and delete referenced exercise | Conflicts explained, no duplicate, no silent type or history changes | Import errors and before/after IDs | ___ | CONDITIONAL | NOT RUN |
| M4-D04 | EXERCISE-02 / EXERCISE-03 | P1 | iPhone | Bench family, assisted and weighted pulls, completed sets | Synthetic records matching prerequisites | Train → Exercises → detail • Inspect related movements and add a chosen alternative separately. Extend M3-D04 on Watch | Equipment and tracking differences visible, no automatic substitution or copied assistance, original workout and sets intact | Detail and paired set comparison | ___ | CONDITIONAL | NOT RUN |
| M4-D05 | EXERCISE-03 | P1 | iPhone | Both avatar choices and representative muscle roles | Synthetic records matching prerequisites | Train → Exercises → detail • Inspect front, back, primary, secondary, technique and long titles at maximum type and high contrast | Readable details, overlays align with reviewed movement, no percentages or clipped labels | Annotated captures and content review | ___ | READY | NOT RUN |
| M4-D06 | MEDIA-02 | P1 | iPhone | Airplane mode, mapped and missing exercises | Synthetic records matching prerequisites | Train → Exercises → detail • Play both avatars, switch pages, background and return, test missing media and Reduce Motion | Offline loop fits, selection stable, no background motion, still or clearly marked illustration on fallback | Screen recording and selected filenames | ___ | READY | NOT RUN |
| M4-D08 | MEDIA-04 | P1 | iPhone | Confirmed and unknown GIF, local photo, remote and video fixtures | Synthetic records matching prerequisites | Train → Exercises → detail • Switch pages in detail and workout preview. Play video online. Open Settings → About and use VoiceOver | Only verified AI has the spoken label, single approved disclosure reachable, no misleading offline video claim | Audio and screenshots per asset key | ___ | READY | NOT RUN |
| M4-D07 | MEDIA-02 / MEDIA-01 | P1 | iPhone | Reviewed source ledger and all active takes | Synthetic records matching prerequisites | Train → Exercises → detail • Compare start, midpoint, end and loop with each canonical exercise and avatar | Reviewer records correct motion or quarantines the exact checksum | Signed motion and license ledger | ___ | CONDITIONAL | NOT RUN |

## Batch C

### Workout Experience V2

1. Today → Quick Start → Empty session. Add a loaded lift, log 8 reps at 20 kg, edit to 10, then add a second set. Check prior values, locks, warm-up versus working labels, rest countdown, cancel, navigation and summary. Compare bodyweight alone, added load and assistance. Avoid paired completion.
2. Train → Plans or Templates. Inspect targets, start a disposable session and compare defaults with the chosen movement. Try each row below. Use 30 seconds for holds and mobility, 8 reps for dynamic movements and 1,200 m then 1.2 km for treadmill. Check relevant fields only, no treadmill resistance and no unintended changes after switching exercises.
3. Compare immediate values with the isolated saved result where safe. Record any missing links separately. No durability verdict, independent speed storage, separate within-set side values, historic snapshot or active substitution sign-off.

| ID | Backlog | Priority | Device | Preconditions | Fixture | Actions | Expected | Evidence | Actual | Route | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|
| TRACK-13 | PLAN-01 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Train → Plans or Templates • Existing plans and templates · compare saved result after reopening | References and targets intact | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-12 | WORKOUT-03 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Today → Quick Start → exercise • Previous-set preparation and locked values · compare saved result after reopening | No locked value overwritten | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-03 | WORKOUT-07 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Today → Quick Start → exercise • Unilateral exercise logging, left, right and both, including Kickbacks · compare saved result after reopening | Sides preserved without doubling | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-04 | WORKOUT-07 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Today → Quick Start → exercise • Bilateral logging without side controls · compare saved result after reopening | No side prompt | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-09 | WORKOUT-07 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Today → Quick Start → exercise • Assisted strength · compare saved result after reopening | Assistance excluded from volume | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-10 | WORKOUT-07 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Today → Quick Start → exercise • Distance-based cardio and unit changes · compare saved result after reopening | Same metres after switching | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-11 | WORKOUT-07 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Today → Quick Start → exercise • Machine resistance · compare saved result after reopening | Level never shown as kg | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-01 | WORKOUT-07 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Today → Quick Start → exercise • Adductor Rock Back on iPhone · compare saved result after reopening | Timed controls match catalogue | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-05 | WORKOUT-07 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Today → Quick Start → exercise • Static stretching · compare saved result after reopening | Hold duration retained | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-06 | WORKOUT-07 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Today → Quick Start → exercise • Dynamic stretching · compare saved result after reopening | Reps follow definition | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-07 | WORKOUT-07 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Today → Quick Start → exercise • Isometric holds · compare saved result after reopening | Hold time survives relaunch | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-08 | WORKOUT-07 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Today → Quick Start → exercise • Loaded carries · compare saved result after reopening | Load and distance preserved | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| M6-D10 | PLAN-01 / PLAN-02 | P1 | iPhone | Personal multi-week copy and timed side template | Synthetic records matching prerequisites | Train → Plans • Shift across DST, skip and finish a day, reorder, duplicate, launch and remove template | Source, rest days, completed links and historical sets survive | IDs and target comparison | ___ | CONDITIONAL | NOT RUN |
| TRACK-20 | WORKOUT-07 | P1 | iPhone | Owner decision on hinge | Synthetic plan and paired values | Verify timed chair drills, the stretching sequence and Standing Hamstring Hinge after owner clarification. · compare saved result after reopening | Approved tracking fields only | Before/after screens and value ledger | ___ | BLOCKED | NOT RUN |

## Batch D

### Apple Watch Experience V2

1. On the isolated Series 8 open FitSync → workout → Treadmill. Enter 20 minutes and 1,200 m, then 1.2 km. Photograph 20:00 with Log set reachable. Repeat with the smallest and largest supported displays when available. Hold full coverage if only one size is available.
2. Turn the Digital Crown, try plus/minus, cancel and confirm. Navigate exercises, inspect next-set values, rest, haptics, readability, VoiceOver and response lag. Check compact controls with a long name.
3. Lower and raise the wrist, leave and return. Observe native dimming and session presentation. Continuous illumination is not required. No offline completion or interruption verdict. M3-D07 requires a separate disposable Health environment and cleared writer dependencies. Skip affected writes.

| ID | Backlog | Priority | Device | Preconditions | Fixture | Actions | Expected | Evidence | Actual | Route | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|
| M3-D02 | WATCH-02 | P1 | iPhone + Series 8 | Series 8 where available plus smallest and largest supported, long title | Synthetic records matching prerequisites | Watch → FitSync → workout • Enter 1200 seconds and 30 m, 500 m, 1.50 km, 5.25 km and imperial equivalents. Switch units repeatedly | 20:00 stays intact, no resistance on Treadmill. No stored drift. Log set remains reachable | Screens and canonical values | ___ | CONDITIONAL | NOT RUN |
| M3-D03 | WATCH-02 | P1 | iPhone + Series 8 | Same set and prepared next set | Synthetic records matching prerequisites | Watch → FitSync → workout • Use Crown, fine steps, plus/minus, Cancel and Done. Repeat at accessibility sizes, VoiceOver, increased contrast and reduced motion | Cancel preserves old value, focus and labels clear. One tap commits one prepared set | VoiceOver recording, screenshots and set count | ___ | CONDITIONAL | NOT RUN |
| M3-D04 | WATCH-02 | P1 | iPhone + Series 8 | Extend the M2 movement checks | Synthetic records matching prerequisites | Watch → FitSync → workout • Log weighted, added bodyweight, assistance, Adductor Rock Back, unilateral, bilateral, alternating, static, dynamic, hold, machine and carry sets. Navigate away and return | Only configured inputs. Optional omissions accepted. Per-hand and assistance labels correct. No doubled sets. Locks and manual values persist | Per-movement field list and paired values | ___ | CONDITIONAL | NOT RUN |
| TRACK-02 | WORKOUT-07 | P1 | iPhone + Series 8 | Catalogue installed | Synthetic plan and paired values | Watch → FitSync → workout • Adductor Rock Back on Apple Watch · compare saved result after reopening | Same fields as phone | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-21 | WATCH-02 | P1 | iPhone + Series 8 | Catalogue installed | Synthetic plan and paired values | Watch → FitSync → workout • Verify Watch hold-load preparation, locked prescription duration, manual edits and delayed replay. · compare saved result after reopening | Draft survives delay and applies once | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| TRACK-18 | WORKOUT-04 | P1 | iPhone + Series 8 | Catalogue installed | Synthetic plan and paired values | Watch → FitSync → workout • Locked screen rest cancellation, pause, undo, resume and finish · compare saved result after reopening | Rest ends once and paused time excluded | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| M3-D01 | WATCH-02 | P1 | iPhone + Series 8 | WATCH-DEVICE-01, active template | Synthetic records matching prerequisites | Watch → FitSync → workout • Lower and raise wrist, leave and reopen, pause, resume and finish | When reopened, same exercise, values, rest and pause state until finish. System controls wake | Video, session ID and timing | ___ | CONDITIONAL | NOT RUN |
| TRACK-22 | WORKOUT-04 / WORKOUT-05 | P1 | iPhone + Series 8 | Catalogue installed | Synthetic plan and paired values | Watch → FitSync → workout • Verify rest notification denial, reconnect and clock changes, then check paired plates and remainder in kg and lb. · compare saved result after reopening | No repeated alert, unit-correct remainder | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| M3-D07 | HEALTH-01 / HEALTH-02 / HEALTH-03 | P0 | iPhone + Series 8 | Extend WATCH-DEVICE-05 with permission subsets and separate category fixtures | Extend WATCH-DEVICE-05 with permission subsets and separate category fixtures | Watch → FitSync → workout • Compare strength, walk, run, ride, rowing, flexibility, functional and mixed. Pause 5 min in 30. Interrupt export, retry with review off then on | One correct source and activity, 25 active minutes over 30. Unknown writes wait for reconciliation. Missing pulse and energy stay unavailable | Health link, activity, sample availability, timestamps and export state | ___ | CONDITIONAL | NOT RUN |

## Batch E

### Achievements and Profile V2

1. You → Goals & Achievements. Compare empty and pre-seeded profiles, locked and earned badges, applicable bronze/silver/gold tiers, XP, progress, featured items and profile totals.
2. Preview celebration and notification presentation with a synthetic fixture. Repeat with Reduce Motion. Inspect share defaults and cancel. Grant replay and duplicate completion stay in J.

| ID | Backlog | Priority | Device | Preconditions | Fixture | Actions | Expected | Evidence | Actual | Route | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|
| M5-D04 | ACH-03 | P1 | iPhone | Earned, locked and unavailable rules | Synthetic records matching prerequisites | You → Goals & Achievements • Open profile, inspect stars, rank and next milestone, search, filter category and tier, inspect series | Accurate counts, states and remaining values, stars denote favorites | Screens and ledger totals | ___ | READY | NOT RUN |
| M5-D05 | ACH-03 | P1 | iPhone | Six earned awards | Synthetic records matching prerequisites | You → Goals & Achievements • Pin five, try sixth, reorder, remove and replace, relaunch, clear all | Only earned pins persist in order. Automatic selection returns | Ordered IDs | ___ | READY | NOT RUN |
| M5-D06 | ACH-01 / ACH-03 | P1 | iPhone | All badge tiers and both appearances | Synthetic records matching prerequisites | You → Goals & Achievements • Inspect crest numerals, alpha, clipping and detail tilt and shine. Repeat with Reduce Motion | Correct artwork, legible states, static reduced presentation | Annotated captures | ___ | READY | NOT RUN |
| M5-D07 | ACH-03 | P1 | iPhone | Private synthetic profile | Synthetic records matching prerequisites | You → Goals & Achievements • Preview share, inspect defaults, opt in, cancel, reopen | Emblem only, private fields initially off, no automatic publication | Redacted previews | ___ | READY | NOT RUN |

## Batch F

### Analytics and progress

1. Progress → Charts & Records or Advanced Analytics. Compare empty, weekly and monthly ranges. Use one finished external-load working set of 60 kg × 5 and a separate draft. Expect 300 kg volume and 70 kg estimated 1RM for the finished set. Exclude drafts. Compare muscle highlights with the exercise definition.
2. Use a steady 2 km in 12 minutes with no pauses. Expect 10 km/h and 6:00/km. Inspect calendar, comparison, measurement history and local share preview. Recovery text is informational. Use isolated copies for edits. Synthetic results cannot prove historical provenance.

| ID | Backlog | Priority | Device | Preconditions | Fixture | Actions | Expected | Evidence | Actual | Route | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|
| M6-D01 | ANALYTICS-03 | P1 | iPhone | Finished and draft workouts spanning DST | Synthetic records matching prerequisites | Progress → charts or analytics • Switch ranges, edit dates, check day totals and prior comparisons | Only finished starts counted, no invented baseline | Screens and hand totals | ___ | READY | NOT RUN |
| M6-D02 | ANALYTICS-01 | P1 | iPhone | Same-name IDs, kg/lb, warm-up, assisted and both-side sets | Synthetic records matching prerequisites | Progress → charts or analytics • Select by alias, inspect 1, 10 and 11 reps, edit then remove a record | Separate trends, valid estimates, no duplicated XP or assistance volume | Input table, charts and ledger | ___ | CONDITIONAL | NOT RUN |
| M6-D03 | ANALYTICS-02 | P1 | iPhone | Both avatar preferences, timed movement and unmapped group | Synthetic records matching prerequisites | Progress → charts or analytics • Select primary then secondary, choose groups and switch range | Correct front/rear bands, dates and text equivalents, no readiness claim | Both avatars and counted sets | ___ | READY | NOT RUN |
| M6-D04 | ANALYTICS-03 | P1 | iPhone | Two cardio modes with missing and paired measurements | Synthetic records matching prerequisites | Progress → charts or analytics • Switch km/miles, inspect time, pace, speed and longest values | Paired totals per UUID, time-only rows excluded from pace | Manual ratios and captures | ___ | READY | NOT RUN |
| M6-D05 | ANALYTICS-03 | P1 | iPhone | Two workouts on one day, one overnight and a rest mark | Synthetic records matching prerequisites | Progress → Calendar • Navigate month and day, open details then edit and remove a disposable workout | Correct local day, rest and missing states, refreshed history | Calendar before and after | ___ | CONDITIONAL | NOT RUN |
| M6-D06 | ANALYTICS-03 | P1 | iPhone | Repeated template and plan day with a substitution | Synthetic records matching prerequisites | Progress → charts or analytics • Compare latest with previous and another eligible session | Only common UUIDs compared, missing movements identified | Both logs and comparison | ___ | READY | NOT RUN |
| M6-D07 | ANALYTICS-02 / ANALYTICS-03 | P1 | iPhone | Dated measurements and consecutive workouts | Synthetic records matching prerequisites | Progress → charts or analytics • Inspect private trends, recovery text and weekly/monthly previews | No invented measurements or readiness, no private fields in summary | Redacted views and preview | ___ | READY | NOT RUN |

## Batch G

### Import and export

1. Train → Templates → … → Import. Preview a supported structured plan and an AI-generated example with a known alias. Cancel and compare counts. Try a duplicate, invalid unit, malformed file and unsupported format. Expect clear feedback without silent insertion.
2. Confirm valid imports only on an isolated copy. Duplicate a template and inspect IDs, then Export. Check formatting, feedback redaction and CSV safety locally. Hold restore and broader external compatibility.

| ID | Backlog | Priority | Device | Preconditions | Fixture | Actions | Expected | Evidence | Actual | Route | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|
| TRACK-14 | IMPORT-01 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Train → Templates → … → Import • AI-generated plan import · compare saved result after reopening | Preview before insertion, aliases resolve | Before/after screens and value ledger | ___ | CONDITIONAL | NOT RUN |
| M6-D09 | IMPORT-01 / IMPORT-02 | P1 | iPhone | Extend existing AI plan case with aliases, bad units, redirected URL and CSV formula | Synthetic records matching prerequisites | Train → Templates → … → Import • Preview, cancel, confirm valid file, inspect export and feedback defaults | No silent create, inert CSV, no raw Health or personal fields | Synthetic files, before/after counts | ___ | CONDITIONAL | NOT RUN |

## Batch H

### Settings, privacy and accessibility

1. You → settings sections → About. Inspect AI Content Disclosure, acknowledgments, privacy, units and permission-denied messages. Check error recovery with synthetic markers. Avoid real exports and personal permissions.
2. In system Settings → Accessibility enable VoiceOver, larger text and Reduce Motion one at a time. Revisit logging, awards and analytics. Compare light/dark contrast, labels, focus, touch targets and clipping. Record evidence in each appearance. Rights and formal accessibility acceptance remain separate.

| ID | Backlog | Priority | Device | Preconditions | Fixture | Actions | Expected | Evidence | Actual | Route | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|
| M7-D04 | PRIVACY-02 | P0 | iPhone | Synthetic notes, saved external copy and temporary CSV and JSON | Synthetic notes, saved external copy and temporary CSV and JSON | You → settings • Read Settings, cancel then confirm temporary clear, lock and reopen | Temporary exports gone, external copies and workouts unchanged | Sandbox diff and locked access result | ___ | READY | NOT RUN |
| M7-D05 | SECURITY-01 | P0 | iPhone | Synthetic marker in exercise name and failed image URL | Synthetic marker in exercise name and failed image URL | You → settings • Trigger failed load, export and notification denial, inspect release console | Only static diagnostic codes, no marker or path | Redacted console and marker scan | ___ | READY | NOT RUN |
| TRACK-19 | WORKOUT-02 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Today → Quick Start → set card • Verify one-handed set removal, reorder, current-row visibility, Next on carries and holds, and VoiceOver focus. · compare saved result after reopening | Focus remains on intended set | Before/after screens and value ledger | ___ | READY | NOT RUN |
| M5-D09 | ACH-03 | P1 | iPhone | Small display, long titles | Synthetic records matching prerequisites | You → Goals & Achievements • Use VoiceOver, maximum Dynamic Type and increased contrast throughout profile, collection and detail | Labels, lock state, progress and actions readable and reachable | Speech and screenshots | ___ | READY | NOT RUN |
| M6-D11 | ANALYTICS-01 / ANALYTICS-02 | P1 | iPhone | Long labels and missing data | Synthetic records matching prerequisites | Progress → Advanced Analytics • Use VoiceOver, largest text, Reduce Motion, contrast and both appearances | Readable axes, values, legend and selection without color alone | Speech and captures | ___ | READY | NOT RUN |
| M7-D08 | UI-02 | P1 | iPhone + Series 8 | Long movement names, compact Watch and iPhone | Long movement names, compact Watch and iPhone | Today → workout and Watch → workout • Log sets, inspect rest, privacy and import with VoiceOver, AX5, both appearances, contrast and reduced motion | State and units spoken, controls reachable without animation or color | Focus video and contrast readings | ___ | READY | NOT RUN |

## Batch I

### Widgets, performance and battery

1. Home Screen → Add Widget → FitSync. Compare sizes with empty and dated fixtures, refresh, tap through and check private lock-screen presentation.
2. On charged isolated hardware record OS, build, model, starting charge, brightness, power mode, fixture size, network and elapsed time. Repeat identical scrolling, GIF, analytics and Watch workloads. Record actual latency, peak memory with instrument source if available, end charge and interruptions. Leave unavailable measurements blank. Run extended battery sessions separately. Hold draft recovery verdicts.

| ID | Backlog | Priority | Device | Preconditions | Fixture | Actions | Expected | Evidence | Actual | Route | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|
| M7-D06 | WIDGET-01 | P1 | iPhone | Empty group then dated workouts and changed goal | Empty group then dated workouts and changed goal | Home Screen → Widgets → FitSync • Install every size, edit and delete, cross week boundary, reboot | Fallback when missing, refreshed totals when delivered and no stale week | Timestamped timeline and group keys | ___ | READY | NOT RUN |
| M7-D07 | WIDGET-01 | P1 | iPhone | Lock Screen and Island capable phone | Lock Screen and Island capable phone | Today → workout → Lock Screen • Run, pause, end and repeat with activities disabled and private previews hidden | No private details while hidden, activity ends or expires | Lock images and expiry times | ___ | READY | NOT RUN |
| M4-D09 | MEDIA-02 / EXERCISE-03 | P1 | iPhone | Large disposable history and library, small and large iPhone | Large disposable history and library, small and large iPhone | Train → Exercises • Scroll rapidly, toggle recents, repeatedly open long GIFs and dismiss with VoiceOver | Controls named and reachable, list still, resources released, record stalls and peak memory | Instruments trace, OS and device | ___ | CONDITIONAL | NOT RUN |
| M7-D10 | PERF-01 | P1 | iPhone | Alternating large GIF and thumbnail, pressure fixture | Alternating large GIF and thumbnail, pressure fixture | Train → Exercises → detail • Scroll, open and dismiss 30 times, interrupt with lock, pressure and Reduce Motion | Correct stills and playback, bounded retained frames | Allocations, memory graph and playback video | ___ | CONDITIONAL | NOT RUN |
| M7-D09 | PERF-01 | P1 | iPhone | Charged phone, cold and warm synthetic stores | Charged phone, cold and warm synthetic stores | Launch → Today • Trace ten launches and thirty resume cycles with a pending workout | No lost draft, record p50 and p95 against performance plan | App Launch trace, hardware and OS | ___ | CONDITIONAL | NOT RUN |
| M6-D12 | ANALYTICS-03 | P1 | iPhone | Large isolated multi-year history and charged devices | Large isolated multi-year history and charged devices | Progress → Advanced Analytics • Repeat navigation, edit, import, sync, switch ranges and background | Fresh totals, responsive interaction and no sustained growth | Instruments trace, memory and charge log | ___ | CONDITIONAL | NOT RUN |
| M5-D10 | ACH-01 / ACH-03 | P1 | iPhone + Series 8 | Full collection, charged phone and Watch | Full collection, charged phone and Watch | You → Goals & Achievements • Scroll repeatedly, open and dismiss badges and compare motion settings | No sustained animation in grid, record memory, stalls and battery | Trace and charge log | ___ | CONDITIONAL | NOT RUN |
| M3-D09 | WATCH-02 | P1 | iPhone + Series 8 | Charged small and large Watch, fixed workout plan | Charged small and large Watch, fixed workout plan | Watch → workout • Repeat a long session in normal and Low Power Mode with wrist down, Always On if available and intermittent connectivity | Responsive logging and stable recovery. Record battery change without assuming improvement | Start/end charge, duration, OS, lag and interruption log | ___ | CONDITIONAL | NOT RUN |

## Batch J

### Blocked persistence and historical acceptance

Do not execute. Hold history integrity, active recovery, historical migration, paired completion, affected Health writes, award replay and production backup/restore. Require the original failure cause and first-model-access/schema trace, authorized matched builds and sanitized fixtures, verified rollback and both directions of session, exercise and set ownership by stable ID. Quarantine conflicts. Counts alone cannot clear these gates. No investigation is scheduled.

| ID | Backlog | Priority | Device | Preconditions | Fixture | Actions | Expected | Evidence | Actual | Route | Result |
|---|---|---|---|---|---|---|---|---|---|---|---|
| M4-D10 | PLAN-03 | P0 | iPhone | Fresh and upgraded disposable stores with title and custom ID collisions | Fresh and upgraded disposable stores with title and custom ID collisions | Launch twice, inspect pending names, resolve title collision and reopen. Delete a successful template and retry another | No overwrite or duplicate, remaining conflicts visible, intentional deletion preserved | Pending keys and ID inventory | ___ | BLOCKED | NOT RUN |
| M5-D03 | ACH-02 | P0 | iPhone | Sanitized supported upgrade fixture when available | Sanitized supported upgrade fixture when available | Reopen twice, import twice, edit and delete qualifying history | Current progress changes, grants, timestamps and XP survive without replay alerts | Archive comparison and migration logs | ___ | BLOCKED | NOT RUN |
| M7-D01 | QA-01 / DATA-02 | P0 | iPhone | Authorized oldest supported build and sanitized store | Authorized oldest supported build and sanitized store | Upgrade in place twice, interrupt first open on a copy | No reset or changed IDs, counts, relationships or awards | Before and after ledger, schema hashes and launch log | ___ | BLOCKED | NOT RUN |
| TRACK-15 | DATA-01 | P1 | iPhone | Catalogue installed | Synthetic plan and paired values | Historical workout display and Cancel · compare saved result after reopening | No writes on cancel | Before/after screens and value ledger | ___ | BLOCKED | NOT RUN |
| TRACK-17 | WATCH-01 | P1 | iPhone + Series 8 | Catalogue installed | Synthetic plan and paired values | Cross-device measurement consistency and offline replay · compare saved result after reopening | One event per edit | Before/after screens and value ledger | ___ | BLOCKED | NOT RUN |
| M3-D05 | WATCH-01 | P0 | iPhone + Series 8 | Extend WATCH-DEVICE-01–04 | Synthetic records matching prerequisites | Start on phone and finish on Watch, then reverse. Log on both. Disconnect and edit same draft. Reconnect with delayed snapshots and repeated replies | One workout and ordered sets. Incompatible queued work stays for review. No repeated XP, awards, records or attendance | Redacted event sequence and before/after counts | ___ | BLOCKED | NOT RUN |
| M3-D06 | WATCH-01 | P0 | iPhone + Series 8 | Disposable pending edits with live and frozen rest | Synthetic records matching prerequisites | Kill Watch app, reboot Watch, restart phone, reconnect. Interrupt finish and retry. Repeat offline with manual rest, adjustment, pause, skip, undo and cancel | Edits and pending IDs recover. No stale alert or repeated haptic. Unrelated notifications survive | Journal IDs, deadlines, alerts and final history | ___ | BLOCKED | NOT RUN |
| M5-D08 | ACH-02 / ACH-03 | P0 | iPhone + Series 8 | Series 8 paired, extend M3-D05 | Synthetic records matching prerequisites | Edit measurements offline, reconnect, replay, toggle alerts and haptics | One phone grant, no in-workout award haptic, idle notice honors preferences | Event log and device video | ___ | BLOCKED | NOT RUN |
| M7-D03 | CORE-01 | P0 | iPhone | DEVICE-02 running draft | DEVICE-02 running draft | Cycle foreground and background ten times during rest | Single resume route, publisher and rest notification | Timeline, memory graph and draft IDs | ___ | BLOCKED | NOT RUN |
| TRACK-16 | HEALTH-01 | P1 | iPhone + Series 8 | Health authorization | Synthetic plan and paired values | Apple Health integration and one workout writer · compare saved result after reopening | Exactly one authorized entry | Before/after screens and value ledger | ___ | BLOCKED | NOT RUN |
| M3-D08 | WATCH-03 / HEALTH-01 | P0 | iPhone + Series 8 | Disconnected standalone activity, disposable Health data | Disconnected standalone activity, disposable Health data | Observe heart rate and energy, interrupt with another workout, reopen, finish, reconnect, import once | Recover where supported. No invented sets or duplicate paired export. Uncertain ownership blocks save | Builder state, activity count and import link | ___ | BLOCKED | NOT RUN |
| M6-D13 | HEALTH-01 / HEALTH-02 / HEALTH-03 | P0 | iPhone + Series 8 | Extend M3-D07–08 with measured and absent energy and external UUID replay | Extend M3-D07–08 with measured and absent energy and external UUID replay | Review denied, revoked and restored access, pause, finish, retry, link and remove locally | Single authorized writer, correct intervals, no fabricated sample, local history usable | Redacted source, event and record counts | ___ | BLOCKED | NOT RUN |
| M5-D02 | ACH-02 / ACH-03 | P1 | iPhone | Near multiple thresholds and a level boundary | Synthetic records matching prerequisites | Finish workout, retry completion, reopen and dismiss grouped summary | One group and correct XP and rank. No timer or editor interruption | Event IDs, XP and video | ___ | BLOCKED | NOT RUN |
| M6-D08 | DATA-04 | P1 | iPhone | Isolated completed and draft sessions, legacy JSON and duplicate Health UUID | Synthetic records matching prerequisites | Back up and restore twice, interrupt a separate invalid restore | Scope visible, no duplicates or partial inserts | Counts, IDs and error evidence | ___ | BLOCKED | NOT RUN |

## Supporting protocols and prior decisions

Historical references below use the former section letters. Follow the current batch headings and safety restrictions above.

## Stabilization dependencies · preparation only

Keep 74 distinct rows and 14 setup protocols. These steps extend their existing IDs. No hardware checks have started. After separate approval use disposable synthetic data. Stop and preserve a redacted timeline if any link, set, completion or grant differs.

- Hold persistence acceptance under CORE-01 and QA-01. Extend M7-D03 with a saved partial set and paused draft. Force quit after the explicit save, reopen, compare session, exercise and set IDs, values, rest and timestamps. Repeat after ten background cycles. Finish once, edit history, relaunch, reboot phone and compare the completed graph and unrelated history. Verify one completion and one XP grant. Include template, plan, quick start and restored backup. Under M7-D02 test failed attendance create and edit, visible failure, retry and one saved row.
- Keep M3-D05/06 and TRACK-17 together. Finish offline, reconnect, retry the acknowledgement and compare both ordered graphs after restart. Hold durability verdicts including M6-D08 and award replay pending investigation. Require an approved pair. G also requires separate Health consent.
- After approval, independent synthetic onboarding, library fallback, accessibility, layout and widget previews can proceed. Extend M7-D04 and M6-D09 with marker notes and body data. Inspect preview, shared file, clipboard, lock behavior and temporary cleanup separately. Pair M6-D12 with M7-D09 for large-history timings and M3-D09 for 90-minute logging, reconnect, charge and thermal observations.
- Upgrade comparisons in A depend on historical builds and sanitized stores. TRACK-20 depends on the hinge decision. Distribution review for H and I requires rights evidence. Missing demonstrations, independent speed, separate sides, provenance and tracking snapshots, substitution, whole-app erasure and unsupported formats cannot pass through fallback checks. All other existing prerequisites still apply.

## M7-P0 persistence · 28 December 2026

Preparation only. Preserve all 74 scenarios and 14 setup protocols. Hold M7-D03, M3-D05/06 and M6-D08 durability verdicts. Synthetic success cannot approve an upgrade, live Health or paired recovery. Independent checks still require owner approval. [Verified post-stabilization recovery](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p0-post-stabilization-receipt--28-december-2026). [Failure evidence and 140-test regression](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p0-critical-persistence-amendment). No new production correction. Public release blocked.

## M7-P0.1 forensic review · 29 December 2026

Preparation only. Keep 74 cases and 14 supporting protocols. Hold durability verdicts in M7-D03, M3-D05/06 and M6-D08. Compare both link directions on approved synthetic fixtures. Never install diagnostic stores on owner devices. No manual scenario executed. [Capture, ledger and limits](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p01-failure-capture). [Preservation receipt](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p01-preservation-receipt--28-december-2026). Public release remains blocked.

## M7-P0.2 schema registration · 29 December 2026

Preparation only. Recounted 74 scenarios and 14 setup protocols. Keep M7-D03, M3-D05/06 and M6-D08 durability holds. Preserve an untouched baseline before any separately approved upgrade trial. Compare ordered movement IDs in both directions and set ownership, even when totals agree. Stop on divergence. No physical work authorized. [Forensic findings, configuration matrix and execution ledger](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p02-schema-and-relationship-registration).
