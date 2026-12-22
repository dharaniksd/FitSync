# FitSync offline workout library

## Checkpoint and audit

The source snapshot and working tree both contained 125 unique seed labels, eight templates and nine built-in plans. DefaultPlansBuilder used 51 additional labels without exact seed matches. The app already had SwiftData and per-store LibrarySeed markers, a migration backup, FitnessProfile and onboarding, template and plan launchers, planned rest, history and personal records, awards, versioned FitExchange JSON and legacy importers. WatchConnectivity sends session exercise and set IDs. The phone owns the logged session. The Health adapter already tracks Health workout IDs, overlap and replay. The new content uses those pathways.

| Stage | Result |
|---|---|
| A–B | Audited the attached guide and live sources. Added a frozen ID map, normalized lookup and seven non-destructive redirects. |
| C | 118 retained legacy movements plus 221 additions give 339 canonical movements. |
| D | 154 new prescriptions plus eight original templates give 162. |
| E | 78 four-week programs plus nine original plans give 87. Every new training day links to a session by UUID. |
| F | Train → Plans → Recommended for You ranks installed four-week programs locally. Personal copies retain their own day IDs. |
| G | Reused the workout launcher, rest timer, Watch bridge, Health and awards. Explicit seconds, per-side targets and rests survive template exchange. |
| H | See WORKOUT_LIBRARY_QA.md for executed checks, evidence boundaries and pending review. |

## Content maintenance

Every update must satisfy the [exercise identity invariant](../ARCHITECTURE.md#exercise-identity-invariant). After regeneration, both `python3 -B scripts/validate_library.py` and `sh DesignSystemTests/run-registry.sh` must pass before merge. Extend the existing checks to reject new ways of violating the invariant.

The app reads FitSync/WorkoutLibrary.json offline. The four source tables under scripts are movements.txt, shortcuts.txt, sessions.txt and programs.txt. In movements.txt an @ row defines equipment, primary muscle, family, unit, level and impact for the following original cues. In sessions.txt a colon after a shortcut supplies explicit seconds. Plans use the stable session codes. Keep codes and identity inputs stable. For a rename preserve the published UUID in the generator. Never replace a released UUID with a newly derived one.

Run `python3 scripts/build_library.py` to compile a changed catalog. Then run `python3 scripts/validate_library.py`. Both use the standard library. Review the diff of the generated resource, media inventory and catalogs. For a new release update the resource version and install markers together and preserve existing rows. The installer skips conflicting personal names and dependent sessions. It never populates an incomplete session. Clean-store totals can therefore differ from an upgraded phone. Plans install on first opening Plans. Missing or malformed resources are not a reason to reset the database.

Training times include warm-up, cooldown, 30 seconds per transition, execution time and rests between sets. Reps are estimated at four seconds or eight seconds per bilateral pair for per-side work. Progress is conditional on recovery and technique. Guidance is advisory and never automatically raises the load. All new material is general adult fitness content requiring qualified fitness-professional review, particularly technical lifts, plyometrics, accessibility and recovery recommendations. It is not medical guidance.

## User workflow

Configure equipment and explicit movement exclusions in Recommended for You. The picker uses profile experience, goal, location, session length and dashboard days. The restrictions are local. Equipment categories follow the profile, so verify the specific machine and available supports in the preview. Free-form profile notes are not interpreted. Review warm-up and cooldown in template notes and the first plan entry. Select a plan to favorite it or create a personal copy. Edit that copy to change days, prescriptions and supported substitutions. Resume a paused plan from its detail. Individual completed workouts can be repeated from their week without changing prior logs. Favorites for templates use the card context menu.

FitExchange exports selected subsets. Version 1 retains numeric legacy reps and accepts explicit seconds and per-side strings plus optional rest seconds. Older readers may reject these additional template encodings. Duplicate titles require explicit version creation. A legacy cardio number with no declared unit remains available as a note, with elapsed time for the user to enter. Backup JSON includes optional movement ID and set distance in metres. The Watch measured action requires updated builds on both devices. There are no new Health permissions, network services or generated media.

## Changed files

- FitSync.xcodeproj/project.pbxproj registers FitSync/WorkoutLibrary.swift and FitSync/WorkoutLibrary.json.
- FitSync/FitSyncApp.swift, SeedData.swift and AwardStore.swift handle initialization, redirects and metric interpretation.
- FitSync/Models contains changes in Exercise.swift, SessionExercise.swift, SetEntry.swift, TemplateItem.swift and WorkoutPlan.swift.
- FitSync/Helpers contains changes in ExchangeStore.swift, ExchangeViews.swift, FitExchange.swift, HealthKitManager.swift, ImportManager.swift, WatchConnectivityManager.swift and WorkoutDataExporter.swift.
- FitSync/Views contains changes to GoalsAndAchievementsView.swift, Exercises/{AddEditExerciseView,ExerciseAnimationView,ExerciseDetailView,ExerciseStatsView,ExercisesView,ImportExercisesView,MuscleMapView}.swift, History/SessionDetailView.swift, Plans/{PlanDetailView,PlanWeekDetailView,PlanWorkoutLogView,WorkoutPlansView}.swift, Session/ActiveSessionView.swift, Templates/TemplatesView.swift and Today/TodayView.swift.
- FitSyncShared/{TrainingSnapshot,WorkoutCategory}.swift and FitSyncWatch Watch App/{ContentView,FitSyncWatchApp}.swift implement the shared action and Watch experience.
- DesignSystemTests/{RegistryCheck,ExchangeCheck,WatchBridgeCheck}.swift provide integration checks. scripts/{check_registry,build_library,validate_library}.py provide catalog tooling.
- Documentation contains this checkpoint, WORKOUT_LIBRARY_QA.md, EXERCISE_CANONICAL_REGISTRY.md, EXERCISE_DEDUPLICATION_REPORT.md, EXERCISE_ALIAS_MAPPING.md, EXERCISE_FAMILIES.md, EXERCISE_CATALOG.md, WORKOUT_TEMPLATE_CATALOG.md, WORKOUT_PLAN_CATALOG.md and MISSING_EXERCISE_MEDIA.md.

The current build supports repeating a completed week without resetting past sessions. The plan browser also filters by length and favorites. Registry unit checks live in DesignSystemTests/LibraryRegistryTests.swift and DesignSystemTests/run-registry.sh. Use the QA document for the verification record.
