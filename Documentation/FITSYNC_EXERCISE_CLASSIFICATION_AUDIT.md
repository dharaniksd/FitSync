# M2 · Exercise classification audit

27 December 2026 · P1 · WORKOUT-07, prerequisite for WORKOUT-02 and WORKOUT-03

## Finding

Adductor Rock Back retains UUID `f43cb4ac-a93f-50b5-80b4-af407ad9686d`. Its source cue says to extend one leg, rock back and switch legs. Its original family is stretch and its template prescribes 30 seconds. BundledLibrary.install mapped every seconds or metres unit to ExerciseType.cardio. SessionExercise.usesDuration also treated duration-only rows as a reason to switch the entire exercise to timed entry. The set card and Watch timed editor then exposed distance and level. Neither an alias collision nor an AI import was necessary to reproduce it.

The catalogue now carries an independent tracking dictionary. Exercise.tracking uses canonical UUIDs, then the registry's legacy seed ID lookup for older built-ins. Custom rows retain their own type. The movement family and interval prescription remain intact. Repetitions are required, side and elapsed time are optional. The existing 30 seconds may prefill time and never supplies a repetition count. No distance, resistance or load is requested.

## Scope and results

[Machine-readable matrix](FITSYNC_EXERCISE_TRACKING_MATRIX.csv) · [Compatibility and test evidence](FITSYNC_TRACKING_COMPATIBILITY_REPORT.md)

The audit combines 118 surviving seed IDs from 125 legacy names and 221 expansion IDs. The registry resolves aliases and keeps variations separate. The source audit compares equipment, cue, family, unit and seed type. The matrix includes direct plan references resolved through aliases and template targets from the JSON catalogue and literal seed calls. Counts describe source definitions, not sessions or installations. User stores were not opened. Custom, legacy and imported configurations were checked using synthetic fixtures.

| Mutually exclusive primary finding | Rows |
| --- | ---: |
| VALID | 103 |
| INCORRECT CLASSIFICATION | 93 |
| INCORRECT TRACKING CONFIGURATION | 123 |
| INCORRECT LATERALITY | 19 |
| AMBIGUOUS — REVIEW REQUIRED | 1 |
| Total | 339 |

235 confirmed rows required corrections against the original baseline. One profile remains provisional. The first M2 report recorded 229 confirmed and seven provisional. Reconciliation changed four field configurations and confirmed three as supplied. Across all rows, including provisional differences, 94 primary classifications changed, 217 measurement lists changed and 79 received side controls. Of those 79, 42 previously used a per-side template unit. Counts overlap. One invalid seed default was corrected. The second Plank prescription specified 45 seconds, but the seed hardcoded 30 for both templates. Fresh installs now preserve 30 and 45. Existing templates are never reseeded for this change.

| Before | Current rule |
| --- | --- |
| Adductor Rock Back, Ankle Rock, Open Book and Cat-Cow used cardio fields | Mobility reps with optional time. Side appears for the first three. |
| Wall Calf Stretch and Butterfly Stretch used cardio fields | Hold duration with side only for Wall Calf Stretch |
| Plank used strength inputs or inferred cardio | Strength hold without level or distance |
| Bird Dog and Dead Bug used generic strength inputs | Stability family, reps per side and optional added weight |
| Farmer's Walk used ordinary reps | Weight per hand and distance with optional time |
| Assisted Pull-Up used generic weight | Assistance and reps, excluded from lifted volume |
| Running and Rowing Machine shared a level picker | Both allow distance. Only the rower offers a level. |

The primary categories are strength (217), cardio (37), mobility (23), conditioning (23), stretch (16), plyometric (10), balance (8) and recovery (5). Equipment, family, hold and sided fields represent bodyweight, stability, isometric and dynamic variants. A profile without a side picker makes no assertion about the side used historically. Fields marked with a question mark in the matrix are optional. Weight is stored in kilograms and entered in kg or lb. Duration is stored in seconds and distance in whole metres. Level is dimensionless. No new exercise, alias, media or family was created.

## Final reconciliation of the seven provisional rows

The first M2 matrix used no side selector for any of these seven. The table records that baseline and the resulting recommendation. Only these seven definitions were reconsidered. Original exercise descriptions are reproduced from the two catalogue sources.

| Exercise and canonical UUID | Description and equipment | First M2 classification and fields | Evidence, ambiguity and alternative | Final recommendation and confidence |
| --- | --- | --- | --- | --- |
| Kickbacks · `8125c179-b151-5b68-aafe-14463590751d` | Hinge at hips and extend elbow to drive weight back, isolating triceps. Dumbbell/Cable | Strength · external load and reps | The equipment allows a bilateral version. Both bundled demonstrations show one working arm with the other hand supporting the torso. | Strength · external load, reps per side and optional side selector. High. |
| Squats · `b3a9f8ea-667f-5149-ae99-2c8f51881e92` | Squat with a full range of motion to load the quads and glutes. Keep chest up and knees tracking toes. Barbell/Bodyweight | Strength · reps, optional added load | A dedicated loaded squat could require weight. Both demonstrations show unloaded setup and the seed supports bodyweight as well as barbell. | Strength · bilateral reps and optional added load. High. |
| Battle Ropes · `2ec19e07-29a7-5a1c-aa0a-75284b284cbd` | Use heavy ropes for conditioning waves and slams. Ropes | Conditioning · duration | Slams can be counted. The Battle Rope alias resolves here and the plan specifies 30 seconds. The separate Battle Rope Waves ID stays distinct. | Conditioning · elapsed interval without side selection. High. |
| Stretching · `0dea319e-a625-56c7-ab61-0a783b453c9a` | Move gently through comfortable stretches and breathe steadily. Bodyweight | Stretch · hold | A single static stretch could use a hold. The cue describes multiple stretches and the plan specifies five minutes. The demo only illustrates one movement. | Stretch · elapsed sequence duration, no assumed side. High. |
| Seated Punches · `26a2cd4b-91ee-5896-ba96-f62b72edb28c` | Sit with hands near chest. Reach alternate fists forward without snapping elbows. Chair | Mobility · reps, optional time | Chair Cardio could imply conditioning. The family is mobility and the chair templates use 30, 30 and 90 seconds. The cue explicitly alternates fists. | Mobility · timed alternating interval, no separate side selection. Medium. |
| Supported Weight Shift · `0b29b647-327a-58a9-a632-4550c8310474` | Hold a fixed chair. Transfer weight between feet slowly without lifting heels. Chair | Balance · duration | Counting shifts is possible. All four chair and balance prescriptions use 30 seconds and the cue describes continuous transfer between feet. | Balance · duration across both feet. High. |
| Standing Hamstring Hinge · `4055a9d6-e604-5ac6-b0a0-4048a4d640a6` | Set one heel forward with toes up. Hinge over that leg with a long spine and switch. Bodyweight | Mobility · reps, optional time | The cue specifies switching legs but gives no cadence or sustained hold. Three 30-second sessions and the stretch family support timing. No matching bundled demonstration was found. | Stretch · elapsed time with optional side. Low confidence on static versus repeated technique. Owner review open. |

### Owner decision

| Definition | Safe interim behavior | Decision needed |
| --- | --- | --- |
| Standing Hamstring Hinge | Retain the original 30 seconds, allow side selection and never invent a count. Unspecified side means the original interval. | Choose sustained stretch with hold time or dynamic hinge with repetitions per side and optional time. Confirm whether 30 seconds applies to the whole interval or each leg. |

Four unresolved legacy plan labels remain in the separate [alias report](EXERCISE_ALIAS_MAPPING.md). They are outside the 339 canonical rows. No plan targets were inferred for ambiguous names.

## Reproduction and migration

Run `python3 -B scripts/tracking.py` after reviewing source changes, then `python3 -B scripts/validate_library.py` and `sh DesignSystemTests/run-registry.sh`. The library generator also emits the profiles and matrix. Validation compares generated definitions, keys, fields, units, positive template targets and references. The Swift loader requires exact canonical coverage. No SwiftData schema, store version, exercise ID, seed marker or relationship changes. Existing and interrupted sessions resolve current fields without a bulk write. DATA-02 still needs historical release evidence.
