# Exercise GIF integration

The catalog combines 118 canonical seed IDs and 221 library additions. Coverage counts bundled demonstrations resolved for canonical exercises. Remote media and retired alias files do not increase coverage.

| Metric | Before | After |
|---|---:|---:|
| Exercises | 339 | 339 |
| Male available | 115 | 211 |
| Female available | 115 | 115 |
| Missing male | 224 | 128 |
| Missing female | 224 | 224 |
| Both missing | 224 | 128 |
| Male coverage | 33.92% | 62.24% |
| Female coverage | 33.92% | 33.92% |
| All variant slots | 33.92% | 48.08% |

## Source inventory

The recursive scan found 55 loose files and 68 GIFs in 14 ZIPs. Archive members were extracted to temporary storage with flat-name and size checks. All 123 entries decoded with changing frames and infinite loops. No invalid files were skipped. Of these, 96 were imported (117.04 MiB), 15 were duplicate copies by SHA-256, 10 were held for review, one was unmatched and one was an alternate Band Good Morning take. The batch take was smaller. Two filenames had different takes, Band Good Morning and Band External Rotation. The loose external rotation was selected because the archive notes flag elbow drift.

All 246 original GIFs were preserved byte for byte. Of these, 230 resolve through canonical names. The other 16 use older stems for both sexes (calfraises, cyclingcardio, dumbbellrow, legcurl, pullups, seatedrow, skippingrope and tricepsropepushdown). Six of those are identical to canonical files, both variants of dumbbellrow, pullups and seatedrow. No active mapping conflicts, missing previously mapped files, corrupted animations or missing bundle files were found.

[ExerciseGIFAudit.csv](ExerciseGIFAudit.csv) starts with 678 catalog slots, then 27 unselected source entries. Filter on nonempty source_filename for all 123 source records. Source paths are relative to new-missed-exercise-gifs. ZIP members follow the archive name. For held entries the exercise is a filename candidate only. Loop 0 means infinite. Duration is the sum of encoded frame delays in milliseconds.

## Visual review

Sampled frames were inspected across all unique source GIFs. These five source names contradicted the visible movement. The selected destinations follow the movement. The numbered wall push-up suffix was normalized separately.

- wristcurl-male.gif → Zercher Squat
- waterwalking-male.gif → Wide Push-Up
- widepushup-male.gif → Wide-Grip Pull-Up
- widegrippullup-male.gif → World's Greatest Stretch
- warrioripose-male.gif → Water Walking

## Unmatched source

- Gemini_Generated_Gif_6d4ea07735163f35.gif — Walking with extended arms, no clear exercise

## Manual review

- FitSync_Male_Exercise_GIFs_Batch01.zip/armcircles-male.gif — Batch 01 cannot confirm circular motion
- FitSync_Male_Exercise_GIFs_Batch02.zip/bandchestpress-male.gif — Batch 02 unclear band path and extension
- FitSync_Male_Exercise_GIFs_Batch02.zip/bandexternalrotation-male.gif — Batch 02 flags elbow drift, separate loose version selected
- FitSync_Male_Exercise_GIFs_Batch03.zip/bandkickback-male.gif — Batch 03 unclear lateral versus backward motion
- FitSync_Male_Exercise_GIFs_Batch03.zip/bandpallofpress-male.gif — Batch 03 lateral drift during press
- need find name.gif — Shallow wall lean, unclear sit depth
- walkinglunge-male.gif — Shows short walking steps without a clear lunge
- wallsit-male.gif — Back against wall with arms moving, resembles Wall Angel
- wallslide-male.gif — Jack-like movement away from wall, unclear jack variant
- worldsgreateststretch-male.gif — Elbow curl at bench, not a stretch or isolated wrist curl

## Provenance and playback

Batch 13 and 14 README files explicitly identify all ten demonstrations as AI-generated. Their exact bundled filenames are verified in the existing manifest. The other 86 imports remain unknown. References to prompts, generated poses or avatar use alone were insufficient to verify AI authorship. No licensing or attribution records were replaced.

The existing folder resource and name resolver required no project or Swift changes. The library and template rows use aspect-fit thumbnails. Detail and workout previews share DemonstrationPager, which checks the selected asset for disclosure. Active sessions, plan week details and plan logging use ExercisePreviewSheet. Existing fallback, frame timing, background loading and thumbnail downsampling remain intact.

## Verification

- Xcode BuildProject succeeded for FitSync Debug on iOS. All 342 GIFs and the manifest matched the built app byte for byte.
- A standalone Swift harness used the project resolver and provenance code with the built app bundle substituted for Bundle.main. All 339 names returned the expected lists including empty fallbacks. ImageIO decoded first, middle and last frames and thumbnails for all 326 resolved assets. Ten disclosure flags were true.
- Pillow decoded every frame and compared rendered pixels. The validator reported zero errors. Replaying the import copied zero files.
- Both python3 -B scripts/validate_library.py and sh DesignSystemTests/run-registry.sh passed. Six Swift tests passed. The library check covered 339 exercises, 162 sessions and 87 plans.
- No changes to IDs, female assets, registry, history, templates, plans, persistence or signing. No live user database was inspected. The Xcode snippet did not return a usable result. Continuous playback, disclosure rendering on each screen, memory use and trainer approval remain unverified. Batch notes recommend trainer review before release.

## Files and repeat checks

- FitSync/ExerciseGIFs/ contains the 96 new files listed below and the updated provenance.json.
- scripts/validate_gifs.py uses Python 3 and Pillow. Run from the repository root. Known missing slots and old alias files are reported separately from errors.
- Documentation/ExerciseGIFAudit.csv and Documentation/ExerciseGIFIntegrationReport.md record this integration.

```sh
python3 -B scripts/validate_gifs.py --bundle /path/to/FitSync.app
python3 -B scripts/validate_gifs.py --import-from ../gym-workouts-images/new-missed-exercise-gifs
```

The second command restores missing reviewed GIFs using the CSV checksums. It refuses changed files and never overwrites an existing asset.

## Newly integrated exercises

| Exercise | New file |
|---|---|
| Adductor Rock Back | adductorrockback-male.gif |
| Ankle Rock | anklerock-male.gif |
| Band Bridge | bandbridge-male.gif |
| Band Curl | bandcurl-male.gif |
| Band External Rotation | bandexternalrotation-male.gif |
| Band Good Morning | bandgoodmorning-male.gif |
| Band Lat Pulldown | bandlatpulldown-male.gif |
| Band Lateral Raise | bandlateralraise-male.gif |
| Band Pressdown | bandpressdown-male.gif |
| Band Pull-Apart | bandpullapart-male.gif |
| Band Row | bandrow-male.gif |
| Band Shoulder Press | bandshoulderpress-male.gif |
| Band Side Step | bandsidestep-male.gif |
| Band Squat | bandsquat-male.gif |
| Band-Assisted Pull-Up | bandassistedpullup-male.gif |
| Barbell Front Squat | barbellfrontsquat-male.gif |
| Barbell Rack Pull | barbellrackpull-male.gif |
| Barbell Shrug | barbellshrug-male.gif |
| Battle Rope Waves | battleropewaves-male.gif |
| Beach Volleyball | beachvolleyball-male.gif |
| Bent-Knee Curl-Up | bentkneecurlup-male.gif |
| Bent-Over Dumbbell Row | bentoverdumbbellrow-male.gif |
| Bodyweight Squat | bodyweightsquat-male.gif |
| Chest Opener Stretch | chestopenerstretch-male.gif |
| Chest-Supported Dumbbell Row | chestsupporteddumbbellrow-male.gif |
| Chest-Supported Machine Row | chestsupportedmachinerow-male.gif |
| Child's Pose | childspose-male.gif |
| Chin-Up | chinup-male.gif |
| Clamshell | clamshell-male.gif |
| Clock Reach | clockreach-male.gif |
| Cone Drills (5-10-5) | conedrills5105-male.gif |
| Cone Weave | coneweave-male.gif |
| Cossack Squat | cossacksquat-male.gif |
| Cross-Body Hammer Curl | crossbodyhammercurl-male.gif |
| Curtsy Lunge | curtsylunge-male.gif |
| Dead Bug | deadbug-male.gif |
| Decline Push-Up | declinepushup-male.gif |
| Deep Squat Hold | deepsquathold-male.gif |
| Diamond Push-Up | diamondpushup-male.gif |
| Donkey Kick | donkeykick-male.gif |
| Downward Dog | downwarddog-male.gif |
| Dumbbell Bench Press | dumbbellbenchpress-male.gif |
| Dumbbell Cuban Rotation | dumbbellcubanrotation-male.gif |
| Dumbbell Deadlift | dumbbelldeadlift-male.gif |
| Dumbbell Floor Press | dumbbellfloorpress-male.gif |
| Dumbbell Lateral Lunge | dumbbelllaterallunge-male.gif |
| Dumbbell Pullover | dumbbellpullover-male.gif |
| Dumbbell Reverse Lunge | dumbbellreverselunge-male.gif |
| Dumbbell Romanian Deadlift | dumbbellromaniandeadlift-male.gif |
| Dumbbell Scaption | dumbbellscaption-male.gif |
| Dumbbell Split Squat | dumbbellsplitsquat-male.gif |
| Dumbbell Squat | dumbbellsquat-male.gif |
| Dumbbell Squeeze Press | dumbbellsqueezepress-male.gif |
| Dumbbell Step-Up | dumbbellstepup-male.gif |
| Farmer Hold | farmerhold-male.gif |
| Fast Feet | fastfeet-male.gif |
| Fire Hydrant | firehydrant-male.gif |
| Foam Roll – Full Body | foamrollfullbody-male.gif |
| Glute Bridge March | glutebridgemarch-male.gif |
| Glute Drive Machine | glutedrivemachine-male.gif |
| Goblet Squat | gobletsquat-male.gif |
| Hamstring Stretch | hamstringstretch-male.gif |
| Hamstring Walkout | hamstringwalkout-male.gif |
| Hang Snatch | hangsnatch-male.gif |
| Heel Dig | heeldig-male.gif |
| Heel Slide | heelslide-male.gif |
| Heel Touch | heeltouch-male.gif |
| High Cable Fly | highcablefly-male.gif |
| High Plank | highplank-male.gif |
| Hill Running | hillrunning-male.gif |
| Hip Abduction Machine | hipabductionmachine-male.gif |
| Hip Adduction Machine | hipadductionmachine-male.gif |
| Hip Circles | hipcircles-male.gif |
| Hip Flexor Stretch | hipflexorstretch-male.gif |
| Hip Switches | hipswitches-male.gif |
| Hollow Hold | hollowhold-male.gif |
| Inchworm | inchworm-male.gif |
| Incline Push-Up | inclinepushup-male.gif |
| Sun Salutation A | sunsalutationa-male.gif |
| Thread the Needle | threadtheneedle-male.gif |
| Trap Bar Deadlift | trapbardeadlift-male.gif |
| Treadmill Run | treadmillrun-male.gif |
| Treadmill Run/Walk | treadmillrunwalk-male.gif |
| Treadmill Walk | treadmillwalk-male.gif |
| Tuck Jump | tuckjump-male.gif |
| Underhand Pulldown | underhandpulldown-male.gif |
| Upper Back Foam Roll | upperbackfoamroll-male.gif |
| Wall Angel | wallangel-male.gif |
| Wall Calf Stretch | wallcalfstretch-male.gif |
| Wall Push-Up | wallpushup-male.gif |
| Water Walking | waterwalking-male.gif |
| Wide Push-Up | widepushup-male.gif |
| Wide-Grip Pull-Up | widegrippullup-male.gif |
| World's Greatest Stretch | worldsgreateststretch-male.gif |
| Zercher Squat | zerchersquat-male.gif |
| Zottman Curl | zottmancurl-male.gif |

## Remaining missing male GIFs

- Arm Circles
- Badminton
- Band Chest Press
- Band Kickback
- Band Pallof Press
- Basketball
- Bear Crawl
- Bear Hover
- Bird Dog
- Box Squat
- Broad Jump
- Butterfly Stretch
- Cable Lift
- Cable Overhead Extension
- Cable Pallof Press
- Cable Wood Chop
- Cat-Cow Stretch
- Chair Squat
- Football (Soccer)
- Kettlebell Deadlift
- Kettlebell Goblet Squat
- Kettlebell Halo
- Kettlebell Rack Carry
- Kettlebell Row
- Kettlebell Strict Press
- Kickstand Deadlift
- Knee Plank
- Knee Push-Up
- Lateral Bound
- Lateral Lunge
- Lateral Shuffle
- Lateral Step-Up
- Leg Press Calf Raise
- Low Cable Fly
- Low-Impact Jack
- Machine Biceps Curl
- Machine High Row
- Machine Lateral Raise
- Machine Shoulder Press
- Machine Triceps Extension
- Med Ball Chest Pass
- Medicine Ball Slam
- Neutral-Grip Pull-Up
- Open Book
- Overhead Triceps Stretch
- Pickleball
- Pigeon Pose
- Pike Push-Up
- Plank Knee Drive
- Plank Shoulder Tap
- Pogo Jump
- Power Clean
- Prone Back Extension
- Quad Foam Roll
- Reactive Jump
- Recumbent Cycling
- Reverse Barbell Curl
- Reverse Crunch
- Reverse Lunge
- Reverse Wrist Curl
- Reverse-Grip Pushdown
- Rotational Medicine Ball Throw
- Rowing Machine Sprint
- Scapular Pull-Up
- Scapular Push-Up
- Seated Ankle Circles
- Seated Arm Circles
- Seated Breathing
- Seated Heel Raise
- Seated Knee Extension
- Seated March
- Seated Overhead Reach
- Seated Pelvic Tilt
- Seated Punches
- Seated Side Bend
- Seated Toe Raise
- Seated Trunk Turn
- Shadow Boxing
- Shoulder Cross-Body Stretch
- Shoulder Rolls
- Side Plank
- Side Shuffle Walk
- Side-Lying External Rotation
- Side-Lying Hip Abduction
- Side-Lying Hip Adduction
- Single Leg Box Jump
- Single-Arm Cable Row
- Single-Leg Balance
- Single-Leg Glute Bridge
- Single-Leg Romanian Deadlift
- Sit to Stand
- Split Squat
- Sprint 40m
- Stability Ball Crunch
- Stability Ball Leg Curl
- Stability Ball Rollout
- Standing Breathing
- Standing Cable Chest Press
- Standing Cross Crunch
- Standing Hamstring Hinge
- Standing Hip Flexor Stretch
- Standing Knee Lift
- Standing Torso Rotation
- Step Touch
- Step-Up
- Straight-Arm Pulldown
- Suitcase Carry
- Sumo Deadlift
- Sumo Squat
- Supine Figure Four
- Supine Toe Tap
- Supported Heel Raise
- Supported Hip Abduction
- Supported Hip Extension
- Supported Single-Leg Stand
- Supported Tandem Stand
- Supported Weight Shift
- Suspension Chest Press
- Suspension Row
- Suspension Squat
- Tandem Walk
- Tennis
- Thoracic Spine Rotation
- Walking Lunge
- Wall Sit
- Wall Slide
- Warrior I Pose
- Wrist Curl
