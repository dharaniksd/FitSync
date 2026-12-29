# FitSync awards

Run `sh AwardTests/run.sh` on macOS with Xcode. It runs the production evaluator in a temporary Swift Testing package against the app’s actual resources.

The local SwiftData store owns one award archive per profile scope. FitSync currently has a single local profile and no cloud workout sync. Each lifetime rule ID has one immutable grant with its original XP. Edits and deleted sessions recalculate progress. Revocation would require an explicit correction, and resetting preferences does not erase awards. A failed transaction leaves the previous archive intact. A subsequent refresh replays finished sessions in completion order.

The first evaluation freezes the profile timezone and week start. Start time determines the workout day. Weekly targets use distinct days and dated goals or recorded Profile target changes. The return week must meet the goal for the comeback milestone. HealthKit mass must be from the same local day at or before the workout. No current profile weight is backdated.

The evidence adapter in AwardStore supplies completed workouts, logged non-warmup sets, explicit goal completions and fully completed program days. Skipped days alone do not complete a program. Measured distances use canonical activities or typed Health workouts. Weekly goals take effect next week. Recovery results require explicit confirmation after the scheduled week ends. Missing evidence leaves the corresponding awards unavailable.

Add each replacement image set to FitSync/Assets.xcassets using the exact assetName from achievements.json. Keep original rendering and alpha. Set artworkStatus to ready so the gallery loads the image. Inventory.csv records the source for every award.

For the iOS integration check, run the contents of SwiftDataCheck.swift with Xcode RunCodeSnippet in the context of FitSync/FitSync/AwardStore.swift. It creates an isolated in-memory container. Expect one finished workout, one eligible set, 250 kg volume, 130 resolved images, identical XP on concurrent replay, no grants on deletion, retained favorite and an empty independent archive after deletion.
