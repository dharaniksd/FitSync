# FitSync award evaluation and recovery

## Authority and evidence

AwardHost watches relevant saves and schedules a local refresh. AwardCenter uses one AwardRepository actor. A fresh ModelContext reads the existing AwardArchive and completed workout, goal and plan records. The actor evaluates changed evidence before one archive save. The cache advances only after the save. An unreadable archive fails closed. A later refresh recomputes evidence after interruption. There is no separate reward database, Watch evaluator or GIF dependency.

The adapter checks finished state, inactive timer, chronological nonfuture timestamps and finite nonnegative duration. Positive-duration time-only sessions remain eligible. An exercise session requires valid logged work or independent standalone cardio evidence. A skipped movement, warm-up or unlogged draft row does not establish work. HistoryDraft.Row validates M2 required fields. The adapter deduplicates workout and linked Health UUIDs, then set UUIDs within each session. It never collapses separate workouts by similar title or date. An import with entirely new identifiers cannot safely be recognized as the same event without further evidence.

Use the saved exercise UUID and canonical label where available. No automatic custom name matching for named strength records. Use kg, recorded repetitions, seconds and measured metres converted to km. Assistance cannot qualify as external load or unassisted performance. Body mass is never substituted for lifted load. Mobility and stretching remain separate from cardio and strength volume. Comparable performance starts with a baseline and uses exercise, equipment and matching context. The profile's record count uses the award engine's current improvement keys. The workout editor and award reevaluation never need to rewrite each other's records.

Session start determines the calendar day using the ledger's time zone and first weekday. Count distinct active days and documented weekly goals. Inactivity alone cannot confirm a recovery plan. Bodyweight ratios require a positive measured value from the same local day at or before the workout. Measured set distances take precedence over linked totals. Completed goal timestamps and all required plan days provide independent evidence. Edited and deleted workouts update current totals. Missing historical tracking snapshots limit reconstruction, so preserve existing grants.

## Grants and presentation

Each qualifying rule ID gets one permanent grant with original XP, source where available, catalogue version and detection time. No revocation policy is enabled. Each tier is a distinct grant. Lifetime XP sums grants, independently of current progress. The current rank is the last threshold at or below XP. The next rank is the first above it. At level 100 the UI shows maximum level while XP can continue accumulating. Stars are favorites, independent of five manually ordered featured IDs. Removing all pins restores automatic selection.

An optional estimatedDate flag in the existing Codable grant payload distinguishes a derived time from a known qualification date. Older grants decode without that flag and retain their evidence. The internal ordering time is kept for replay. Unknown qualification dates are shown as unknown and never drive live celebrations. Initial archive creation and historical backfill are silent. Exact grants less than 60 seconds old may trigger grouped feedback once. A very recent import is indistinguishable from a live event for this time rule. Dismissing a banner never deletes grants. Foreground workout controls take priority. No queued reward must interrupt a set or rest timer.

The phone publishes a compact message through the existing companion alert fields. Watch accepts the existing publication and journal rules, remembers the last 32 alert IDs across launches and honors the previous single receipt. It avoids award haptics during an active session. Delivery is best effort. The receipt window bounds presentation deduplication. XP deduplication remains permanent in the phone ledger. No Watch art catalogue was added.

Native sharing requires an explicit preview and share action. The default typographic card includes no personal fields or bundled badge artwork. Name, goal, date recorded, workout total and XP level require individual opt-in. No automatic upload. No new Health or motion permission.

## Compatibility limits

No SwiftData model or persistent field changes. Concurrent requests are serialized within the existing actor. Cross-process exactly-once delivery is not promised. Workout and award saves remain separate, recoverable operations. Preserve authentic migration, older award payload, physical Watch, accessibility and licensing gates. See [M5 report](FITSYNC_M5_IMPLEMENTATION_REPORT.md) for evidence and commands.
