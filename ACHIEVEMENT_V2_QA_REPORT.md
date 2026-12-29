# Achievement V2 progress and QA

Verified 26 December 2026. No publication or external sharing occurred.

| Phase | Status | Implementation and verification |
|---|---|---|
| V2.1 | Complete | The original catalog and supplied archives were compared with 130 transparent imagesets. All names resolve in the compiled app. See ACHIEVEMENT_ASSET_AUDIT.md and AwardTests/Inventory.csv. |
| V2.2 | Complete | The existing actor and grant ledger now cache unchanged evaluations and support canonical distance, Health cardio, dated muscle goals and recovery check-ins. Replays, imports, edits, historical grants and repository restarts passed. |
| V2.3 | Complete | Trophy Room adds percentage, showcase, highlights, search, tier and status filters, sorting, history and settings. Tested locked and unlocked details, filters, light appearance and dark accessibility-size previews. |
| V2.4 | Complete | Profile displays the collection, recent and highest tier results. Up to five pins persist separately from favorites. Removing all restores tier and recency ordering. Locked and sixth pins were rejected. |
| V2.5 | Complete | All 100 boundaries and their preceding XP values passed. All rewards sum to 40,250 XP. A 2,000-workout synthetic replay reached the 20,000 XP cap for levels without optional data. XP continues accumulating. |
| V2.6 | Complete | Existing tilt, shine, spring and tier colors now include scaled glow, a consolidated level announcement and opt-out controls. Reduce Motion and nonanimating grid checks passed. Physical haptic feel was not evaluated. |
| V2.7 | Complete | Up to five distinct categories are ranked by progress, remaining effort and relevant profile goals. Candidates require positive reliable progress. The list may contain fewer than three. No prompts to increase loads, skip rest or extend streaks. |
| V2.8 | Complete | Native Charts, category and tier totals, week/month/year counts, recent awards and timeline use the saved ledger. First detection and qualifying dates are separate. Simulator history and empty-store checks passed. |
| V2.9 | Complete | On-device card rendering and native sharing verified through the share sheet. Name, profile goal, workout count, date and level are opt-in. Locked awards have no share action. No card was sent. |
| V2.10 | Partial | Builds, automated regression checks, phone simulator and isolated Watch bridge passed. Paired Watch runtime, physical-device memory and interruption testing remain open. |

## Test results

- Xcode BuildProject succeeded with FitSync, FitSyncWatch Watch App and FitSyncWidgetsExtension.
- Swift Testing passed all 11 award tests, 4 deletion tests, 2 palette tests and 4 registry tests. Library validation passed for 339 movements, 162 sessions and 87 plans.
- Xcode RunAllTests passed all five UI tests. The first run had two existing navigation failures caused by the simulator exposing the system Back item as Other. The tests now use the edge gesture. Both subsequent runs passed.
- DesignSystemTests/TrophyCheck.swift passed on an isolated SwiftData store, including all 130 decoded thumbnails, filter coverage, unlocked-only pins, favorites, persistence after reopen and deletion, privacy defaults, historical Health restore and duplicate restore.
- DesignSystemTests/WatchBridgeCheck.swift passed including serialized finish delivery delayed two hours, original finish time, duplicate actions, stale edits, reopening, single attendance, measured sets and unchanged grants after repository restart.
- An iPhone simulator verified dashboard, history, details, share preview and native share sheet. Light and dark accessibility-size Xcode previews were inspected. Full VoiceOver traversal, all locales and physical haptics remain unverified.

## Migration and synchronization limits

Pre-V2 payloads omit the new optional fields. Decoding and round trips preserve grant identity, first detection, qualifying dates, XP and favorites. The SwiftData schema is unchanged. Retries rebuild from saved completed workouts and preserve grants even after deletion. Older sessions without completion timestamps retain the existing start-plus-duration eligibility convention. First award time always comes from detection. The tests simulate interrupted delivery and reopening, without forcing process termination during a physical database write.

The Watch build passed. The Watch-only receiver snippet could not launch on the selected iPhone destination. A paired Watch should still verify disconnect, queued finish, restart, reconnect and lost acknowledgement. A pending set must sync before a finish can occupy the same outbox slot. The phone remains authoritative.

## Memory and size

The grid remains lazy. Thumbnail caching has a 16 MiB cost limit and 32-entry limit. The largest decoded 160-pixel thumbnail measured 102,400 bytes. Larger device scales, UIKit source caching and rendering a share image can add memory. No peak RSS, energy or sustained scrolling trace was captured.

The 19 original PNGs total 44,105,193 bytes. All 130 total 299,925,334 bytes. V2 added no artwork bytes. To isolate the earlier integration, the 19-award catalog was recompiled in a temporary directory with the iPhone16,1 device build settings. Assets.car measured 42,325,640 bytes versus 226,558,312 bytes for all awards, an increase of 175.7 MiB. Holding all other files constant gives a reconstructed 171,615,773-byte baseline versus a measured 355,848,445-byte Debug device bundle at the measurement checkpoint. These figures do not predict App Store download size. The phone catalog is only in the iOS resource phase. The embedded simulator Watch app measured 8.4 MiB.
