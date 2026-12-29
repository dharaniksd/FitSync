# FitSync M7.1 • Owner testing checklist

Work at your own pace. Start with A for a fresh setup or C if a disposable profile is ready. Prioritize phone logging and Series 8 controls. Skip unavailable steps, continue with independent checks and send one consolidated report when convenient. J stays blocked.

| Jump to batch | Ready | Conditional | Blocked | Total |
|---|---:|---:|---:|---:|
| [A · Installation, onboarding and profile](#batch-a) | 1 | 1 | 0 | 2 |
| [C · Workout Experience V2](#batch-c) | 0 | 13 | 1 | 14 |
| [D · Apple Watch Experience V2](#batch-d) | 0 | 9 | 0 | 9 |
| [B · Exercise library and media](#batch-b) | 4 | 4 | 0 | 8 |
| [E · Achievements and Profile V2](#batch-e) | 4 | 0 | 0 | 4 |
| [F · Analytics and progress](#batch-f) | 5 | 2 | 0 | 7 |
| [G · Import and export](#batch-g) | 0 | 2 | 0 | 2 |
| [H · Settings, privacy and accessibility](#batch-h) | 6 | 0 | 0 | 6 |
| [I · Widgets, performance and battery](#batch-i) | 2 | 6 | 0 | 8 |
| [J · Blocked persistence and historical acceptance](#batch-j) | 0 | 0 | 14 | 14 |
| **Total** | **22** | **37** | **15** | **74** |

All 74 are unperformed. Starting status is 59 NOT RUN and 15 BLOCKED, including TRACK-20 pending the hinge decision. Zero passes or failures. The 14 supporting protocols below do not add scenarios.

## Before you start

1. In Xcode choose FitSync and verify the destination is a new disposable iPhone **Simulator** by name, OS and identifier. Use normal launch with no UI test flags. Stop if the destination is generic or physical. Never uninstall, overwrite or reset an existing installation.
2. Use no personal account, synced files, real database, diagnostic archive or personal Health records. Decline Health access and keep export off. Use fictional profiles and local test files. Keep one empty environment and separate disposable copies for seeded data, writes and interruptions. Record the starting values before edits. If a required fixture is missing, skip that portion.
3. **Physical installation remains on hold.** Debug and Release share the app identity. A different scheme name alone does not isolate data. Require separate approval before deployment and verified isolation of the phone, Watch, widgets, shared storage, backups, preferences, pairing and Health writes. Never unpair or erase your Series 8. Simulators can provide layout observations only for hardware checks.
4. READY means independent on safe data. CONDITIONAL requires an isolated synthetic setup plus every stated prerequisite. BLOCKED means do not run. These rules override individual steps. Skip paired completion, recovery, migration, restore and live Health writes. Never change a personal device clock or fill its storage.

## Recording results

**Session** date ___ · model or simulator ID ___ · OS ___ · build ___ · units ___ · locale/time zone ___ · fixture ___

Edit each result line or send notes by ID. Use PASS only after all required checks on the indicated equipment, FAIL for a reproducible defect, BLOCKED for an unmet dependency and NOT RUN for untried or partial checks. Note any partial observations. Record redacted images for layout problems and short clips for motion when safe. Never include private identifiers. A successful sample reopen does not clear history or recovery acceptance.

**Stop immediately** on unexpected data loss, duplicate ownership or exposure of private information. Preserve a redacted timeline and report it without repeating the risky step. Continue only unrelated safe checks. Record persistence observations separately under CORE-01 / QA-01.

For ordinary feedback send the session details and changed rows together. Include the exact steps, expected and observed behavior and evidence filename. Reuse an existing defect ID for repeats. [Consolidated defect register](FITSYNC_MASTER_BACKLOG.md#m71-defect-register) · [Technical criteria](FITSYNC_M7_1_MANUAL_VERIFICATION_GUIDE.md).

## Batch A

### Installation, onboarding and profile

1. On a fresh simulator launch FitSync → Get Started. Use the name Alex, leave contact and photos blank, select Metric and enter 170 cm and 70 kg. Go Back and Continue. Check that entries and step progress remain consistent.
2. Choose a fitness goal, experience level, preferred days and session length. Background during setup and return. Verify the draft, skip connections, decline optional permissions if prompted and choose Start My Fitness Journey. No account or Health grant should be required.
3. Visit Today → Train → Progress → You. Check empty history and chart guidance without starting a workout. Open You → Edit Profile, change the goal and experience, switch to Imperial, Save and reopen. Expect about 154.3 lb for 70 kg and consistent distance preferences. Switch back and verify no duplicate profile.
4. Use a second fresh simulator for Skip Setup. Reserve legacy email, grant preservation and Reset All Settings for a separate prepared returning synthetic profile. Do not use Clear profile. M7-D02 requires a dedicated simulated failure environment. Never fill a personal device. Continue whenever convenient.

For M7-D02, simulated storage failure is optional until a dedicated harness is available. Include failed attendance creation and editing, a visible error, retry and exactly one saved row. Leave incomplete checks pending.

#### M5-D01 · iPhone · READY

**Setup** Fresh and returning synthetic profiles · UI-01 · P1  
**Try** Get Started → You → Edit Profile • Skip setup, interrupt, resume, edit legacy email, reset preferences  
**Expect** No forced contact or permission. Profile, grants, XP and history survive  
**Capture** Before and after profile and grant IDs  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M7-D02 · iPhone · CONDITIONAL

**Setup** Fresh install, separate low-space sandbox · CORE-01 · P1  
**Try** Fresh launch → setup • Interrupt setup and seeding, retry after unlock and freeing space  
**Expect** Actionable failure and one catalogue, profile and publisher  
**Capture** Recording, store counts, memory graph  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

## Batch C

### Workout Experience V2

1. Today → Quick Start → Empty session. Add a loaded lift, log 8 reps at 20 kg, edit to 10, then add a second set. Check prior values, locks, warm-up versus working labels, rest countdown, cancel, navigation and summary. Compare bodyweight alone, added load and assistance. Avoid paired completion.
2. Train → Plans or Templates. Inspect targets, start a disposable session and compare defaults with the chosen movement. Try each row below. Use 30 seconds for holds and mobility, 8 reps for dynamic movements and 1,200 m then 1.2 km for treadmill. Check relevant fields only, no treadmill resistance and no unintended changes after switching exercises.
3. Compare immediate values with the isolated saved result where safe. Record any missing links separately. No durability verdict, independent speed storage, separate within-set side values, historic snapshot or active substitution sign-off.

**Everyday check** • Start with TRACK-12, then TRACK-03/04, TRACK-09 and TRACK-10. Try a new exercise without a previous set. Log 10 kg × 8 and 12 kg × 6 on a separate test lift. Expect 152 kg total for those two working sets. Keep one value locked while editing the next set. Check that the keyboard never hides the current row. Try one-handed removal and reorder under TRACK-19 in H.

#### TRACK-13 · iPhone · CONDITIONAL

**Setup** Catalogue installed · PLAN-01 · P1  
**Try** Train → Plans or Templates • Existing plans and templates · compare saved result after reopening  
**Expect** References and targets intact  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-12 · iPhone · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-03 · P1  
**Try** Today → Quick Start → exercise • Previous-set preparation and locked values · compare saved result after reopening  
**Expect** No locked value overwritten  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-03 · iPhone · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-07 · P1  
**Try** Today → Quick Start → exercise • Unilateral exercise logging, left, right and both, including Kickbacks · compare saved result after reopening  
**Expect** Sides preserved without doubling  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-04 · iPhone · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-07 · P1  
**Try** Today → Quick Start → exercise • Bilateral logging without side controls · compare saved result after reopening  
**Expect** No side prompt  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-09 · iPhone · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-07 · P1  
**Try** Today → Quick Start → exercise • Assisted strength · compare saved result after reopening  
**Expect** Assistance excluded from volume  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-10 · iPhone · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-07 · P1  
**Try** Today → Quick Start → exercise • Distance-based cardio and unit changes · compare saved result after reopening  
**Expect** Same metres after switching  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-11 · iPhone · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-07 · P1  
**Try** Today → Quick Start → exercise • Machine resistance · compare saved result after reopening  
**Expect** Level never shown as kg  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-01 · iPhone · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-07 · P1  
**Try** Today → Quick Start → exercise • Adductor Rock Back on iPhone · compare saved result after reopening  
**Expect** Timed controls match catalogue  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-05 · iPhone · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-07 · P1  
**Try** Today → Quick Start → exercise • Static stretching · compare saved result after reopening  
**Expect** Hold duration retained  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-06 · iPhone · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-07 · P1  
**Try** Today → Quick Start → exercise • Dynamic stretching · compare saved result after reopening  
**Expect** Reps follow definition  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-07 · iPhone · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-07 · P1  
**Try** Today → Quick Start → exercise • Isometric holds · compare saved result after reopening  
**Expect** Hold time survives relaunch  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-08 · iPhone · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-07 · P1  
**Try** Today → Quick Start → exercise • Loaded carries · compare saved result after reopening  
**Expect** Load and distance preserved  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M6-D10 · iPhone · CONDITIONAL

**Setup** Personal multi-week copy and timed side template · PLAN-01 / PLAN-02 · P1  
**Try** Train → Plans • Shift across DST, skip and finish a day, reorder, duplicate, launch and remove template  
**Expect** Source, rest days, completed links and historical sets survive  
**Capture** IDs and target comparison  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-20 · iPhone · BLOCKED

**Setup** Owner decision on hinge · WORKOUT-07 · P1  
**Future check** Verify timed chair drills, the stretching sequence and Standing Hamstring Hinge after owner clarification. · compare saved result after reopening  
**Expect** Approved tracking fields only  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

## Batch D

### Apple Watch Experience V2

1. On the isolated Series 8 open FitSync → workout → Treadmill. Enter 20 minutes and 1,200 m, then 1.2 km. Photograph 20:00 with Log set reachable. Repeat with the smallest and largest supported displays when available. Hold full coverage if only one size is available.
2. Turn the Digital Crown, try plus/minus, cancel and confirm. Navigate exercises, inspect next-set values, rest, haptics, readability, VoiceOver and response lag. Check compact controls with a long name.
3. Lower and raise the wrist, leave and return. Observe native dimming and session presentation. Continuous illumination is not required. No offline completion or interruption verdict. M3-D07 requires a separate disposable Health environment and cleared writer dependencies. Skip affected writes.

**Series 8 priority** • Start with M3-D02 and M3-D03. Save a redacted image of the treadmill duration and the distance editor. Record any clipping, oversized digits, missed Crown steps or lag. Use the same movement on the phone for comparison. If the safe pair is unavailable, move to B. Leave any finish, replay, recovery or Health-dependent steps pending even where the original row includes them.

#### M3-D02 · iPhone + Series 8 · CONDITIONAL

**Setup** Series 8 where available plus smallest and largest supported, long title · WATCH-02 · P1  
**Try** Watch → FitSync → workout • Enter 1200 seconds and 30 m, 500 m, 1.50 km, 5.25 km and imperial equivalents. Switch units repeatedly  
**Expect** 20:00 stays intact, no resistance on Treadmill. No stored drift. Log set remains reachable  
**Capture** Screens and canonical values  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M3-D03 · iPhone + Series 8 · CONDITIONAL

**Setup** Same set and prepared next set · WATCH-02 · P1  
**Try** Watch → FitSync → workout • Use Crown, fine steps, plus/minus, Cancel and Done. Repeat at accessibility sizes, VoiceOver, increased contrast and reduced motion  
**Expect** Cancel preserves old value, focus and labels clear. One tap commits one prepared set  
**Capture** VoiceOver recording, screenshots and set count  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M3-D04 · iPhone + Series 8 · CONDITIONAL

**Setup** Extend the M2 movement checks · WATCH-02 · P1  
**Try** Watch → FitSync → workout • Log weighted, added bodyweight, assistance, Adductor Rock Back, unilateral, bilateral, alternating, static, dynamic, hold, machine and carry sets. Navigate away and return  
**Expect** Only configured inputs. Optional omissions accepted. Per-hand and assistance labels correct. No doubled sets. Locks and manual values persist  
**Capture** Per-movement field list and paired values  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-02 · iPhone + Series 8 · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-07 · P1  
**Try** Watch → FitSync → workout • Adductor Rock Back on Apple Watch · compare saved result after reopening  
**Expect** Same fields as phone  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-21 · iPhone + Series 8 · CONDITIONAL

**Setup** Catalogue installed · WATCH-02 · P1  
**Try** Watch → FitSync → workout • Verify Watch hold-load preparation, locked prescription duration, manual edits and delayed replay. · compare saved result after reopening  
**Expect** Draft survives delay and applies once  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-18 · iPhone + Series 8 · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-04 · P1  
**Try** Watch → FitSync → workout • Locked screen rest cancellation, pause, undo, resume and finish · compare saved result after reopening  
**Expect** Rest ends once and paused time excluded  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M3-D01 · iPhone + Series 8 · CONDITIONAL

**Setup** WATCH-DEVICE-01, active template · WATCH-02 · P1  
**Try** Watch → FitSync → workout • Lower and raise wrist, leave and reopen, pause, resume and finish  
**Expect** When reopened, same exercise, values, rest and pause state until finish. System controls wake  
**Capture** Video, session ID and timing  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-22 · iPhone + Series 8 · CONDITIONAL

**Setup** Catalogue installed · WORKOUT-04 / WORKOUT-05 · P1  
**Try** Watch → FitSync → workout • Verify rest notification denial, reconnect and clock changes, then check paired plates and remainder in kg and lb. · compare saved result after reopening  
**Expect** No repeated alert, unit-correct remainder  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M3-D07 · iPhone + Series 8 · CONDITIONAL

**Setup** Extend WATCH-DEVICE-05 with permission subsets and separate category fixtures · HEALTH-01 / HEALTH-02 / HEALTH-03 · P0  
**Try** Watch → FitSync → workout • Compare strength, walk, run, ride, rowing, flexibility, functional and mixed. Pause 5 min in 30. Interrupt export, retry with review off then on  
**Expect** One correct source and activity, 25 active minutes over 30. Unknown writes wait for reconciliation. Missing pulse and energy stay unavailable  
**Capture** Health link, activity, sample availability, timestamps and export state  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

## Batch B

### Exercise library and media

1. Train → Exercises. Browse categories, combine muscle and equipment filters, clear them and search an alias. Compare the selected canonical exercise and guidance.
2. Open detail, inspect muscles and switch available male/female demonstrations. Try an unavailable take and offline fallback. Check You → About for AI disclosure. Verify favorites and recents with seeded activity.
3. Use Add Exercise only on an isolated copy. Check blank and duplicate names, aliases and genuinely distinct variants. No new canonical record for an alias. Visual review does not clear rights or motion approval.

Use a newly named custom test lift. Compare search results before and after trying a duplicate. Never infer media rights, correct movement or a complete demonstration library from successful playback.

#### M4-D01 · iPhone · READY

**Setup** Seeded catalogue and custom long name · EXERCISE-03 · P1  
**Try** Train → Exercises → detail • Search Bench Press, BB Bench Press and mixed case, combine primary, secondary, level, setting, gear and classification. Reset and repeat in both pickers  
**Expect** Exact result first, aliases converge, combined filters intersect, no redirects, clear empty state  
**Capture** Screens and result IDs  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M4-D02 · iPhone · CONDITIONAL

**Setup** Two exercises with logged sets and one unlogged draft · EXERCISE-03 · P1  
**Try** Train → Exercises → detail • Favorite twice across relaunch, remove, search favorites, sort recent and add to session  
**Expect** Unique IDs persist until removed, latest logged set first, draft excluded, selection adds once  
**Capture** Before and after IDs and timestamps  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M4-D03 · iPhone · CONDITIONAL

**Setup** Disposable custom exercise with history · EXERCISE-03 · P1  
**Try** Train → Exercises → detail • Try Pull Ups, rename a genuine variation, import incompatible metadata, change historical type and delete referenced exercise  
**Expect** Conflicts explained, no duplicate, no silent type or history changes  
**Capture** Import errors and before/after IDs  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M4-D04 · iPhone · CONDITIONAL

**Setup** Bench family, assisted and weighted pulls, completed sets · EXERCISE-02 / EXERCISE-03 · P1  
**Try** Train → Exercises → detail • Inspect related movements and add a chosen alternative separately. Extend M3-D04 on Watch  
**Expect** Equipment and tracking differences visible, no automatic substitution or copied assistance, original workout and sets intact  
**Capture** Detail and paired set comparison  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M4-D05 · iPhone · READY

**Setup** Both avatar choices and representative muscle roles · EXERCISE-03 · P1  
**Try** Train → Exercises → detail • Inspect front, back, primary, secondary, technique and long titles at maximum type and high contrast  
**Expect** Readable details, overlays align with reviewed movement, no percentages or clipped labels  
**Capture** Annotated captures and content review  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M4-D06 · iPhone · READY

**Setup** Airplane mode, mapped and missing exercises · MEDIA-02 · P1  
**Try** Train → Exercises → detail • Play both avatars, switch pages, background and return, test missing media and Reduce Motion  
**Expect** Offline loop fits, selection stable, no background motion, still or clearly marked illustration on fallback  
**Capture** Screen recording and selected filenames  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M4-D08 · iPhone · READY

**Setup** Confirmed and unknown GIF, local photo, remote and video fixtures · MEDIA-04 · P1  
**Try** Train → Exercises → detail • Switch pages in detail and workout preview. Play video online. Open Settings → About and use VoiceOver  
**Expect** Only verified AI has the spoken label, single approved disclosure reachable, no misleading offline video claim  
**Capture** Audio and screenshots per asset key  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M4-D07 · iPhone · CONDITIONAL

**Setup** Reviewed source ledger and all active takes · MEDIA-02 / MEDIA-01 · P1  
**Try** Train → Exercises → detail • Compare start, midpoint, end and loop with each canonical exercise and avatar  
**Expect** Reviewer records correct motion or quarantines the exact checksum  
**Capture** Signed motion and license ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

## Batch E

### Achievements and Profile V2

1. You → Goals & Achievements. Compare empty and pre-seeded profiles, locked and earned badges, applicable bronze/silver/gold tiers, XP, progress, featured items and profile totals.
2. Preview celebration and notification presentation with a synthetic fixture. Repeat with Reduce Motion. Inspect share defaults and cancel. Grant replay and duplicate completion stay in J.

Use seeded award states only. Compare a locked badge and an earned badge with the same display settings. Avoid generating awards by retrying completion.

#### M5-D04 · iPhone · READY

**Setup** Earned, locked and unavailable rules · ACH-03 · P1  
**Try** You → Goals & Achievements • Open profile, inspect stars, rank and next milestone, search, filter category and tier, inspect series  
**Expect** Accurate counts, states and remaining values, stars denote favorites  
**Capture** Screens and ledger totals  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M5-D05 · iPhone · READY

**Setup** Six earned awards · ACH-03 · P1  
**Try** You → Goals & Achievements • Pin five, try sixth, reorder, remove and replace, relaunch, clear all  
**Expect** Only earned pins persist in order. Automatic selection returns  
**Capture** Ordered IDs  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M5-D06 · iPhone · READY

**Setup** All badge tiers and both appearances · ACH-01 / ACH-03 · P1  
**Try** You → Goals & Achievements • Inspect crest numerals, alpha, clipping and detail tilt and shine. Repeat with Reduce Motion  
**Expect** Correct artwork, legible states, static reduced presentation  
**Capture** Annotated captures  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M5-D07 · iPhone · READY

**Setup** Private synthetic profile · ACH-03 · P1  
**Try** You → Goals & Achievements • Preview share, inspect defaults, opt in, cancel, reopen  
**Expect** Emblem only, private fields initially off, no automatic publication  
**Capture** Redacted previews  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

## Batch F

### Analytics and progress

1. Progress → Charts & Records or Advanced Analytics. Compare empty, weekly and monthly ranges. Use one finished external-load working set of 60 kg × 5 and a separate draft. Expect 300 kg volume and 70 kg estimated 1RM for the finished set. Exclude drafts. Compare muscle highlights with the exercise definition.
2. Use a steady 2 km in 12 minutes with no pauses. Expect 10 km/h and 6:00/km. Inspect calendar, comparison, measurement history and local share preview. Recovery text is informational. Use isolated copies for edits. Synthetic results cannot prove historical provenance.

Write the expected figures down before opening the chart. Compare only the selected period and exercise. Skip any comparison whose input records cannot be verified independently.

#### M6-D01 · iPhone · READY

**Setup** Finished and draft workouts spanning DST · ANALYTICS-03 · P1  
**Try** Progress → charts or analytics • Switch ranges, edit dates, check day totals and prior comparisons  
**Expect** Only finished starts counted, no invented baseline  
**Capture** Screens and hand totals  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M6-D02 · iPhone · CONDITIONAL

**Setup** Same-name IDs, kg/lb, warm-up, assisted and both-side sets · ANALYTICS-01 · P1  
**Try** Progress → charts or analytics • Select by alias, inspect 1, 10 and 11 reps, edit then remove a record  
**Expect** Separate trends, valid estimates, no duplicated XP or assistance volume  
**Capture** Input table, charts and ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M6-D03 · iPhone · READY

**Setup** Both avatar preferences, timed movement and unmapped group · ANALYTICS-02 · P1  
**Try** Progress → charts or analytics • Select primary then secondary, choose groups and switch range  
**Expect** Correct front/rear bands, dates and text equivalents, no readiness claim  
**Capture** Both avatars and counted sets  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M6-D04 · iPhone · READY

**Setup** Two cardio modes with missing and paired measurements · ANALYTICS-03 · P1  
**Try** Progress → charts or analytics • Switch km/miles, inspect time, pace, speed and longest values  
**Expect** Paired totals per UUID, time-only rows excluded from pace  
**Capture** Manual ratios and captures  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M6-D05 · iPhone · CONDITIONAL

**Setup** Two workouts on one day, one overnight and a rest mark · ANALYTICS-03 · P1  
**Try** Progress → Calendar • Navigate month and day, open details then edit and remove a disposable workout  
**Expect** Correct local day, rest and missing states, refreshed history  
**Capture** Calendar before and after  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M6-D06 · iPhone · READY

**Setup** Repeated template and plan day with a substitution · ANALYTICS-03 · P1  
**Try** Progress → charts or analytics • Compare latest with previous and another eligible session  
**Expect** Only common UUIDs compared, missing movements identified  
**Capture** Both logs and comparison  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M6-D07 · iPhone · READY

**Setup** Dated measurements and consecutive workouts · ANALYTICS-02 / ANALYTICS-03 · P1  
**Try** Progress → charts or analytics • Inspect private trends, recovery text and weekly/monthly previews  
**Expect** No invented measurements or readiness, no private fields in summary  
**Capture** Redacted views and preview  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

## Batch G

### Import and export

1. Train → Templates → … → Import. Preview a supported structured plan and an AI-generated example with a known alias. Cancel and compare counts. Try a duplicate, invalid unit, malformed file and unsupported format. Expect clear feedback without silent insertion.
2. Confirm valid imports only on an isolated copy. Duplicate a template and inspect IDs, then Export. Check formatting, feedback redaction and CSV safety locally. Hold restore and broader external compatibility.

For M6-D09 use only local synthetic files. Include a fake marker note and measurement. Inspect preview, exported content, feedback defaults and clipboard. Cancel sharing. Skip unsafe links and do not restore.

#### TRACK-14 · iPhone · CONDITIONAL

**Setup** Catalogue installed · IMPORT-01 · P1  
**Try** Train → Templates → … → Import • AI-generated plan import · compare saved result after reopening  
**Expect** Preview before insertion, aliases resolve  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M6-D09 · iPhone · CONDITIONAL

**Setup** Extend existing AI plan case with aliases, bad units, redirected URL and CSV formula · IMPORT-01 / IMPORT-02 · P1  
**Try** Train → Templates → … → Import • Preview, cancel, confirm valid file, inspect export and feedback defaults  
**Expect** No silent create, inert CSV, no raw Health or personal fields  
**Capture** Synthetic files, before/after counts  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

## Batch H

### Settings, privacy and accessibility

1. You → settings sections → About. Inspect AI Content Disclosure, acknowledgments, privacy, units and permission-denied messages. Check error recovery with synthetic markers. Avoid real exports and personal permissions.
2. In system Settings → Accessibility enable VoiceOver, larger text and Reduce Motion one at a time. Revisit logging, awards and analytics. Compare light/dark contrast, labels, focus, touch targets and clipping. Record evidence in each appearance. Rights and formal accessibility acceptance remain separate.

For M7-D04 confirm any cleanup targets only disposable temporary files. Check the synthetic marker, clipboard, lock behavior and independent saved copy. Never clear app data or personal files.

#### M7-D04 · iPhone · READY

**Setup** Synthetic notes, saved external copy and temporary CSV and JSON · PRIVACY-02 · P0  
**Try** You → settings • Read Settings, cancel then confirm temporary clear, lock and reopen  
**Expect** Temporary exports gone, external copies and workouts unchanged  
**Capture** Sandbox diff and locked access result  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M7-D05 · iPhone · READY

**Setup** Synthetic marker in exercise name and failed image URL · SECURITY-01 · P0  
**Try** You → settings • Trigger failed load, export and notification denial, inspect release console  
**Expect** Only static diagnostic codes, no marker or path  
**Capture** Redacted console and marker scan  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-19 · iPhone · READY

**Setup** Catalogue installed · WORKOUT-02 · P1  
**Try** Today → Quick Start → set card • Verify one-handed set removal, reorder, current-row visibility, Next on carries and holds, and VoiceOver focus. · compare saved result after reopening  
**Expect** Focus remains on intended set  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M5-D09 · iPhone · READY

**Setup** Small display, long titles · ACH-03 · P1  
**Try** You → Goals & Achievements • Use VoiceOver, maximum Dynamic Type and increased contrast throughout profile, collection and detail  
**Expect** Labels, lock state, progress and actions readable and reachable  
**Capture** Speech and screenshots  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M6-D11 · iPhone · READY

**Setup** Long labels and missing data · ANALYTICS-01 / ANALYTICS-02 · P1  
**Try** Progress → Advanced Analytics • Use VoiceOver, largest text, Reduce Motion, contrast and both appearances  
**Expect** Readable axes, values, legend and selection without color alone  
**Capture** Speech and captures  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M7-D08 · iPhone + Series 8 · READY

**Setup** Long movement names, compact Watch and iPhone · UI-02 · P1  
**Try** Today → workout and Watch → workout • Log sets, inspect rest, privacy and import with VoiceOver, AX5, both appearances, contrast and reduced motion  
**Expect** State and units spoken, controls reachable without animation or color  
**Capture** Focus video and contrast readings  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

## Batch I

### Widgets, performance and battery

1. Home Screen → Add Widget → FitSync. Compare sizes with empty and dated fixtures, refresh, tap through and check private lock-screen presentation.
2. On charged isolated hardware record OS, build, model, starting charge, brightness, power mode, fixture size, network and elapsed time. Repeat identical scrolling, GIF, analytics and Watch workloads. Record actual latency, peak memory with instrument source if available, end charge and interruptions. Leave unavailable measurements blank. Run extended battery sessions separately. Hold draft recovery verdicts.

Pair M6-D12 with M7-D09 for large-history observations. For M3-D09 use comparable 90-minute runs on separate charges. Record reconnects and thermal warnings. Skip if safe isolation is unavailable.

Run ___ · minutes ___ · battery start/end ___ · peak memory/source ___ · response time ___ · interruptions ___ · thermal observations ___

#### M7-D06 · iPhone · READY

**Setup** Empty group then dated workouts and changed goal · WIDGET-01 · P1  
**Try** Home Screen → Widgets → FitSync • Install every size, edit and delete, cross week boundary, reboot  
**Expect** Fallback when missing, refreshed totals when delivered and no stale week  
**Capture** Timestamped timeline and group keys  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M7-D07 · iPhone · READY

**Setup** Lock Screen and Island capable phone · WIDGET-01 · P1  
**Try** Today → workout → Lock Screen • Run, pause, end and repeat with activities disabled and private previews hidden  
**Expect** No private details while hidden, activity ends or expires  
**Capture** Lock images and expiry times  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M4-D09 · iPhone · CONDITIONAL

**Setup** Large disposable history and library, small and large iPhone · MEDIA-02 / EXERCISE-03 · P1  
**Try** Train → Exercises • Scroll rapidly, toggle recents, repeatedly open long GIFs and dismiss with VoiceOver  
**Expect** Controls named and reachable, list still, resources released, record stalls and peak memory  
**Capture** Instruments trace, OS and device  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M7-D10 · iPhone · CONDITIONAL

**Setup** Alternating large GIF and thumbnail, pressure fixture · PERF-01 · P1  
**Try** Train → Exercises → detail • Scroll, open and dismiss 30 times, interrupt with lock, pressure and Reduce Motion  
**Expect** Correct stills and playback, bounded retained frames  
**Capture** Allocations, memory graph and playback video  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M7-D09 · iPhone · CONDITIONAL

**Setup** Charged phone, cold and warm synthetic stores · PERF-01 · P1  
**Try** Launch → Today • Trace ten launches and thirty resume cycles with a pending workout  
**Expect** No lost draft, record p50 and p95 against performance plan  
**Capture** App Launch trace, hardware and OS  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M6-D12 · iPhone · CONDITIONAL

**Setup** Large isolated multi-year history and charged devices · ANALYTICS-03 · P1  
**Try** Progress → Advanced Analytics • Repeat navigation, edit, import, sync, switch ranges and background  
**Expect** Fresh totals, responsive interaction and no sustained growth  
**Capture** Instruments trace, memory and charge log  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M5-D10 · iPhone + Series 8 · CONDITIONAL

**Setup** Full collection, charged phone and Watch · ACH-01 / ACH-03 · P1  
**Try** You → Goals & Achievements • Scroll repeatedly, open and dismiss badges and compare motion settings  
**Expect** No sustained animation in grid, record memory, stalls and battery  
**Capture** Trace and charge log  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M3-D09 · iPhone + Series 8 · CONDITIONAL

**Setup** Charged small and large Watch, fixed workout plan · WATCH-02 · P1  
**Try** Watch → workout • Repeat a long session in normal and Low Power Mode with wrist down, Always On if available and intermittent connectivity  
**Expect** Responsive logging and stable recovery. Record battery change without assuming improvement  
**Capture** Start/end charge, duration, OS, lag and interruption log  
**Actual** ___ · **Status** NOT RUN · **Defect or ID** ___ · **Screenshot / evidence** ___

## Batch J

### Blocked persistence and historical acceptance

Do not execute. Hold history integrity, active recovery, historical migration, paired completion, affected Health writes, award replay and production backup/restore. Require the original failure cause and first-model-access/schema trace, authorized matched builds and sanitized fixtures, verified rollback and both directions of session, exercise and set ownership by stable ID. Quarantine conflicts. Counts alone cannot clear these gates. No investigation is scheduled.

**Reference only.** The actions below describe future acceptance. Do not perform them during this round. Leave all 14 rows blocked.

#### M4-D10 · iPhone · BLOCKED

**Setup** Fresh and upgraded disposable stores with title and custom ID collisions · PLAN-03 · P0  
**Future check** Launch twice, inspect pending names, resolve title collision and reopen. Delete a successful template and retry another  
**Expect** No overwrite or duplicate, remaining conflicts visible, intentional deletion preserved  
**Capture** Pending keys and ID inventory  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M5-D03 · iPhone · BLOCKED

**Setup** Sanitized supported upgrade fixture when available · ACH-02 · P0  
**Future check** Reopen twice, import twice, edit and delete qualifying history  
**Expect** Current progress changes, grants, timestamps and XP survive without replay alerts  
**Capture** Archive comparison and migration logs  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M7-D01 · iPhone · BLOCKED

**Setup** Authorized oldest supported build and sanitized store · QA-01 / DATA-02 · P0  
**Future check** Upgrade in place twice, interrupt first open on a copy  
**Expect** No reset or changed IDs, counts, relationships or awards  
**Capture** Before and after ledger, schema hashes and launch log  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-15 · iPhone · BLOCKED

**Setup** Catalogue installed · DATA-01 · P1  
**Future check** Historical workout display and Cancel · compare saved result after reopening  
**Expect** No writes on cancel  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-17 · iPhone + Series 8 · BLOCKED

**Setup** Catalogue installed · WATCH-01 · P1  
**Future check** Cross-device measurement consistency and offline replay · compare saved result after reopening  
**Expect** One event per edit  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M3-D05 · iPhone + Series 8 · BLOCKED

**Setup** Extend WATCH-DEVICE-01–04 · WATCH-01 · P0  
**Future check** Start on phone and finish on Watch, then reverse. Log on both. Disconnect and edit same draft. Reconnect with delayed snapshots and repeated replies  
**Expect** One workout and ordered sets. Incompatible queued work stays for review. No repeated XP, awards, records or attendance  
**Capture** Redacted event sequence and before/after counts  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M3-D06 · iPhone + Series 8 · BLOCKED

**Setup** Disposable pending edits with live and frozen rest · WATCH-01 · P0  
**Future check** Kill Watch app, reboot Watch, restart phone, reconnect. Interrupt finish and retry. Repeat offline with manual rest, adjustment, pause, skip, undo and cancel  
**Expect** Edits and pending IDs recover. No stale alert or repeated haptic. Unrelated notifications survive  
**Capture** Journal IDs, deadlines, alerts and final history  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M5-D08 · iPhone + Series 8 · BLOCKED

**Setup** Series 8 paired, extend M3-D05 · ACH-02 / ACH-03 · P0  
**Future check** Edit measurements offline, reconnect, replay, toggle alerts and haptics  
**Expect** One phone grant, no in-workout award haptic, idle notice honors preferences  
**Capture** Event log and device video  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M7-D03 · iPhone · BLOCKED

**Setup** DEVICE-02 running draft · CORE-01 · P0  
**Future check** Cycle foreground and background ten times during rest  
**Expect** Single resume route, publisher and rest notification  
**Capture** Timeline, memory graph and draft IDs  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### TRACK-16 · iPhone + Series 8 · BLOCKED

**Setup** Health authorization · HEALTH-01 · P1  
**Future check** Apple Health integration and one workout writer · compare saved result after reopening  
**Expect** Exactly one authorized entry  
**Capture** Before/after screens and value ledger  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M3-D08 · iPhone + Series 8 · BLOCKED

**Setup** Disconnected standalone activity, disposable Health data · WATCH-03 / HEALTH-01 · P0  
**Future check** Observe heart rate and energy, interrupt with another workout, reopen, finish, reconnect, import once  
**Expect** Recover where supported. No invented sets or duplicate paired export. Uncertain ownership blocks save  
**Capture** Builder state, activity count and import link  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M6-D13 · iPhone + Series 8 · BLOCKED

**Setup** Extend M3-D07–08 with measured and absent energy and external UUID replay · HEALTH-01 / HEALTH-02 / HEALTH-03 · P0  
**Future check** Review denied, revoked and restored access, pause, finish, retry, link and remove locally  
**Expect** Single authorized writer, correct intervals, no fabricated sample, local history usable  
**Capture** Redacted source, event and record counts  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M5-D02 · iPhone · BLOCKED

**Setup** Near multiple thresholds and a level boundary · ACH-02 / ACH-03 · P1  
**Future check** Finish workout, retry completion, reopen and dismiss grouped summary  
**Expect** One group and correct XP and rank. No timer or editor interruption  
**Capture** Event IDs, XP and video  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

#### M6-D08 · iPhone · BLOCKED

**Setup** Isolated completed and draft sessions, legacy JSON and duplicate Health UUID · DATA-04 · P1  
**Future check** Back up and restore twice, interrupt a separate invalid restore  
**Expect** Scope visible, no duplicates or partial inserts  
**Capture** Counts, IDs and error evidence  
**Actual** ___ · **Status** BLOCKED · **Defect or ID** ___ · **Screenshot / evidence** ___

## Supporting protocols • reference only

These are the original setup and acceptance details. Use only safe setup portions for C and D. Full sequences remain on hold wherever they involve recovery, linked deletion, paired completion or Health. DEVICE-01 through 06 share one disposable draft in kg. Never replace a missing draft to continue. Watch setup requires matching isolated builds and a unique five-set synthetic template. Record baseline history, attendance, awards and XP. Never enable personal Health export.

| Protocol / backlog | Prerequisite | Original steps | Expected | Evidence | Actual | Result |
|---|---|---|---|---|---|---|
| DEVICE-01 · WORKOUT-01 | No unfinished workout | Today → Quick Start → Empty session. Add the test lift. Prepare at least four sets. Log 10 kg × 8 and 12 kg × 6. Background for 30 seconds and reopen. | Same draft, two logged sets, 152 kg, same next set. | Before and after set list and time | ___ | ___ |
| DEVICE-02 · WORKOUT-01 | DEVICE-01 saved | Swipe FitSync away in the app switcher. Relaunch, select the unfinished workout and resume. | One original draft with both sets and no history duplicate. | Resume prompt, set list and history count | ___ | ___ |
| DEVICE-03 · WORKOUT-01 | Recovered running session | Tap Pause. Note elapsed time. Quit, wait 60 seconds, relaunch and inspect before tapping Resume. Then resume. | Still paused. Paused time excluded, elapsed advances only after Resume. | Two elapsed readings and wall times | ___ | ___ |
| DEVICE-04 · WORKOUT-01 | Automatic rest enabled, duration 90 seconds, fourth set pending | Log set three at 10 kg × 5. Note rest deadline. Background for 30 seconds and reopen. Leave again until past deadline and reopen. | About 60 seconds remain on first return, then zero. No reset. Manually paused rest stays frozen. | Clock and countdown at each return | ___ | ___ |
| DEVICE-05 · WORKOUT-01 | Three logged sets, running | Note elapsed and next set. Restart the phone, unlock, open FitSync and inspect the recovered session. | Same single draft and three sets. Running time follows wall time and excludes prior pause. | Redacted pre/post restart values | ___ | ___ |
| DEVICE-06 · WORKOUT-01 | Recovered draft, fourth set unlogged | Finish workout and confirm. Inspect History and attendance. Quit and relaunch. | One completed log, three sets, 202 kg, no pending set or active draft, one linked attendance. | Recap, history and linked count after relaunch | ___ | ___ |
| DEVICE-07 · DATA-01 | DEVICE-06 within 48 hours | History → workout → Edit. Change first set to 11 kg × 9 and notes to M1-edit. Try swiping down, then Cancel → Discard Changes. Reopen. Repeat and Save, then relaunch. | Dirty swipe blocked. Cancel leaves original notes and 202 kg. Save retains 221 kg and M1-edit once. | Original, discarded and saved details after reopen | ___ | ___ |
| DEVICE-08 · EXERCISE-01 | Fresh unique custom lift without media | Exercises → Add Exercise. Save it to a test template and log a disposable workout with it. Attempt Delete from Exercises and confirm. Relaunch and open both links. | Explanation blocks removal. Both links resolve to the same exercise. Repeat with a disposable media attachment and verify it remains. | Alert, template, media and history after relaunch | ___ | ___ |
| WATCH-DEVICE-01 · WORKOUT-01 / WATCH-01 | Paired, reachable, template visible | On Watch choose Start workout → test template. Log 10 kg × 8 and 12 kg × 6. Open iPhone FitSync. | One paired session, same session ID, ordered logged sets on both. | Both views and matching redacted session ID | ___ | ___ |
| WATCH-DEVICE-02 · WORKOUT-01 / WATCH-01 | Active paired session | Isolate phone and Watch until Offline is visible. Log 10 kg × 5 and 8 kg × 4 if supported. Restore connectivity, foreground both and use Retry sync if offered. Never discard pending changes. | Supported queued sets arrive once and in order, queue clears. Unsupported or conflicted edits remain visible. | Offline indicator, queue before/after and four set values | ___ | ___ |
| WATCH-DEVICE-03 · WORKOUT-01 / WATCH-01 | Four acknowledged logged sets | Watch → End workout → Finish workout. Open phone History and reopen both apps. | One completed log, four sets, 234 kg, no active draft. | Watch completion and phone history count | ___ | ___ |
| WATCH-DEVICE-04 · WORKOUT-01 / WATCH-01 | Separate disposable run with logged sets and a supported pending finish | Finish offline if offered. Restore connection, tap Retry sync while pending, reopen both apps and Sync now. Use a controlled lost-reply harness if no retry is exposed. | Same event acknowledged once. One history row and linked attendance, no repeated award or XP grant. Refresh alone does not prove replay. | Same request ID on retry, counts and award/XP deltas | ___ | ___ |
| WATCH-DEVICE-05 · WORKOUT-01 / HEALTH-01 | Authorized paired export, no other recording, observe from start of WATCH-DEVICE-01 | Observe paired Watch tracking through completion. Inspect only the disposable activity in Health for source, time and linked ID. Check phone pending export and retry only after any mirror ends. | Paired Watch discards its live builder. Eligible phone export writes once. A blocked export must be visible and recoverable. No standalone duplicate. | Test source, link, count and pending state | ___ | ___ |
| WATCH-DEVICE-06 · DATA-03 / HEALTH-01 | Explicitly approved disposable linked log and separate same-date test control | In History open the test log, choose Delete Workout from FitSync, cancel and recheck. Repeat → Delete Local Workout. Relaunch and inspect control and test Health entry. In a separate controlled run attempt removal during export, then retry after completion. | Cancel changes nothing. Only selected local log, owned sets and linked stats/attendance disappear. Health and control remain. In-flight export blocks deletion with an error. External deletion unsupported. | Confirmation, failure message, retry outcome and before/after test counts | ___ | ___ |
