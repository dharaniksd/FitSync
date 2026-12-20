# FitSync awards

Run `sh AwardTests/run.sh` on macOS with Xcode. It runs the production evaluator in a temporary Swift Testing package against the app’s actual resources.

The local SwiftData store owns one award archive per profile scope. FitSync currently has a single local profile and no cloud workout sync. Each lifetime rule ID has one immutable grant with its original XP. Edits and deleted sessions recalculate progress. Revocation would require an explicit correction, and resetting preferences does not erase awards. A failed transaction leaves the previous archive intact. A subsequent refresh replays finished sessions in completion order.

The first evaluation freezes the profile timezone and week start. Start time determines the workout day. Weekly targets use distinct days and dated goals or recorded Profile target changes. The return week must meet the goal for the comeback milestone. HealthKit mass must be from the same local day at or before the workout. No current profile weight is backdated.

The evidence adapter in AwardStore supplies completed workouts, logged non-warmup sets, explicit goal completions and fully completed program days. Skipped days alone do not complete a program. Supply future distances in km by activity on AwardWorkout, personalized major groups and muscle counts by week start, and verified recovery results by week in AwardHistory. Missing evidence leaves the corresponding awards unavailable.

Add each replacement image set to GYM/Assets.xcassets using the exact assetName from achievements.json. Keep original rendering and alpha. Runtime lookup takes precedence over artworkStatus. Update the test fixture’s expected artwork count when adding images.

For the iOS integration check, run the contents of SwiftDataCheck.swift with Xcode RunCodeSnippet in the context of GYM/GYM/AwardStore.swift. It creates an isolated in-memory container. Expect one finished workout, one eligible set, 250 kg volume, 19 resolved images, identical XP on concurrent replay, no grants on deletion, retained favorite and an empty independent archive after deletion.
