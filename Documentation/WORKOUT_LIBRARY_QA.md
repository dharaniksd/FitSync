# Workout library QA · 2026-12-21

| Executed check | Observed result |
|---|---|
| python3 -B scripts/validate_library.py | Passed uniqueness, aliases, canonical references, target units, rest, sets, session time arithmetic, equipment, beginner limits and weekly schedules. |
| sh DesignSystemTests/run-registry.sh | Four Swift Testing tests passed, including eight normalization inputs. |
| sh AwardTests/run.sh | Six award engine tests passed. |
| RegistryCheck.swift in SeedData.swift | Repeated fresh installation and simulated upgrade passed. 339 canonical exercises, 162 templates and 87 plans. Verified 78 new four-week schedules, personal copies, all template and new plan payloads, home, seated, advanced gym and exclusion filters. |
| Seven-pair SwiftData fixture | Seven history and seven plan links migrated. Seven PRs and seven media links retained. One custom exercise retained. No row deletion. Counts describe the fixture only. |
| ExchangeCheck.swift in ExchangeViews.swift | Passed parsing, ambiguity, duplicate/version handling, backup restore, privacy and original plan checks. |
| WatchBridgeCheck.swift in WatchConnectivityManager.swift | 22 checks passed including timed templates, measured distance round trip, replay rejection, rest, reopening the store and single attendance. |
| HealthLoggingCheck.swift in HealthKitManager.swift | Passed classification, import, overlap, linking, replay, optional measurements and workout logging checks. |
| Xcode BuildProject | FitSync on iPhone 18 Pro simulator and FitSyncWatch Watch App on Apple Watch SE 3 (40mm) simulator built successfully. Original iPhone destination restored. |
| Xcode RunAllTests | UI runner authentication canceled before initialization. All three UI tests reported no result. |
| git diff --check | Passed. |

Run the Swift integration files with Xcode RunCodeSnippet in the named sources. They use isolated fixture stores. No personal database was inspected. The upgrade fixture uses legacy rows in the current schema. Opening an archived earlier schema on disk, paired physical-device synchronization, live HealthKit writes, VoiceOver, text-size extremes and screenshot review remain unverified. No production record or XP counts can be inferred from these fixtures.

## Review before distribution

- Four legacy labels require selection in a personal copy. See EXERCISE_ALIAS_MAPPING.md. The missing media inventory covers 448 bundled GIF variants for 224 exercises. Remote still availability and demonstration correctness have not been independently verified.
- Recommendations cover the 78 new programs. Original plans remain browsable. The profile groups machines by category. Check the actual machine list and accessible supports. Only explicit selected restrictions drive matching. Always review substitutions with the user.
- Programs use conditional coaching cues rather than automatic load changes. Advanced techniques, accessible workouts, timing estimates and exercise guidance require qualified professional review.
- Older template readers may reject explicit time and per-side strings. Use current paired builds for distance. The Watch bridge keeps its own session and set UUIDs separate from catalog IDs.
- Run the three UI tests after Xcode UI automation authentication is available. Check small-screen template editing and the new plan copy, pause, reschedule and repeat-week controls manually.
