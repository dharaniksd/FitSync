# Watch workouts

## Baseline inspection

The watchOS 10 target already signs with FitSyncWatch.entitlements (HealthKit), supplies both Health usage descriptions and uses workout-processing in FitSyncWatch-Info.plist. FitSyncWatchApp installs recovery and activates TrainingReceiver. WatchHealthWorkout owns the live session, builder, recovery and optional mirrored metrics for separate Watch-only activities. ContentView replaces set logging with that panel during Health tracking.

For templates, TrainingSummaryPublisher observes SwiftData. WatchConnectivityManager publishes aggregates to widgets and paired-only TrainingSnapshot details via application context and interactive messages. TrainingReceiver caches one unsent request and blocks further edits. Only the current draft reaches Watch. Crown edits live in view state. Rest uses phone deadlines and foreground ticks. WatchWorkoutBridge validates exact drafts and uses TemplateWorkout, SmartLogging, WorkoutLog and LibraryWrite. WorkoutSession stores running segments, frozen rest, completion and last event. HealthKitManager exports completed phone logs with sync metadata and checks overlapping Health records when authorized.

## Design

Keep SwiftData authoritative and reuse the paired command stream. Project pending edits onto the same snapshot on Watch and persist both together. Keep iPhone as the only Health writer for paired logs to preserve export settings and overlap checks. Use the Watch builder for live readings and discard its temporary collection on paired completion. Separate standalone activities retain their existing Health save and mirroring path.

## Changes and configuration

- FitSyncShared/TrainingSnapshot.swift adds optional template targets, upcoming drafts, stable identifiers and local transitions for logging, exercise changes, pause, rest and completion. The fill mask follows SmartLogging. A Watch-started template supplies default reps. Plan-specific and edited targets remain fixed.
- FitSync/Helpers/WatchConnectivityManager.swift publishes these details only to the paired device, requests Watch launch for authorized workouts, validates canonical exercise references against the existing template and replays commands using event times. The existing lastWatchEvent is saved with each edit. Only one request is in flight. This allows a lost acknowledgement to be retried before the next event.
- FitSyncWatch Watch App/FitSyncWatchApp.swift restores the protected, atomically written snapshot, Crown draft, completed values and ordered outbox. It reads the old single-request format. Phone updates cannot replace unacknowledged work. On a conflict, inspect the pending changes and compare with iPhone before explicitly discarding anything.
- FitSyncWatch Watch App/WatchHealthWorkout.swift attaches the existing Health session and builder to paired logging, reconciles pause and completion and preserves standalone recovery. The paired builder supplies live heart rate. Its temporary data is discarded, so the exported record uses the existing phone estimates and matching logic. HealthKit mirroring remains for standalone sessions. Mirroring paired sessions would trip the phone's existing overlap guard and would not replace offline set delivery.
- FitSyncWatch Watch App/ContentView.swift adds the reduced-luminance layout, active status, local actions, pending review and a cancellable rest deadline alert.
- DesignSystemTests/WatchStateTests.swift and run-watch.sh cover shared transitions with Swift Testing. Run sh DesignSystemTests/run-watch.sh. WatchBridgeCheck.swift and WatchReceiverCheck.swift run as Xcode snippets in WatchConnectivityManager.swift and FitSyncWatchApp.swift respectively, using isolated storage.

No new signing or capability changes are required. Verify HealthKit on both targets and Background Modes → Workout processing on Watch when recreating signing configurations. Keep the existing Health descriptions and entitlement files. No SwiftData migration or exercise creation path is introduced.

## Operational limits

watchOS decides foreground return, wrist wake, Always On refresh, session recovery and haptic delivery. A competing workout, denied access, force quit or power restrictions can interrupt live tracking. Local logging remains available. Opening the app shows saved state. A successful HealthKit launch still requires delivery of the paired snapshot. An offline phone finish cannot stop a disconnected Watch until it receives the change.

Sync uses interactive WatchConnectivity when reachable. Open FitSync on both devices if delivery is delayed. The latest phone snapshot must have been received before an offline start. Large template libraries fall back to online selection for later templates. Extremely large active workouts or start requests can exceed WatchConnectivity payload limits. Concurrent edits, a deleted template or changed units can require manual reconciliation. Finish an offline workout and reconnect before starting another. Paired Health export waits for phone completion and requires the existing export setting and authorization.

## Physical QA checklist

Record model, OS versions, authorization, Return to Clock settings, battery mode and outcomes. Repeat on Series 8 where available.

- [ ] Sync a two-exercise template. Start on Watch, grant Health access and check exercise and set positions, elapsed time and pulse. Repeat with heart rate denied.
- [ ] Edit weight and reps with Crown, reopen, log once and double tap. Verify one saved set, haptic, default carry-forward and preservation of explicit per-set targets.
- [ ] Lower the wrist during rest. Raise it and verify the active screen, remaining seconds, add/subtract, skip, completion haptic and ready next set. Repeat with Always On enabled and disabled and with large text and VoiceOver.
- [ ] Finish an exercise, verify automatic advancement, navigate back and forward, and check timed and measured entries.
- [ ] Pause during rest, background both apps, resume and compare clocks. Interrupt and relaunch during active tracking. Verify session identity, drafts, sets and the deadline. Repeat after a recoverable crash.
- [ ] Disconnect iPhone before start and mid-session. Log multiple sets and finish offline. Relaunch before reconnecting. Reconnect, retry after a lost acknowledgement and verify a single workout with the correct timestamps and set IDs.
- [ ] Edit the same draft on the phone while disconnected. Confirm the Watch retains conflicting entries for review and the phone edit survives.
- [ ] Start on iPhone, verify supported Watch launch, then pause, resume and finish from each device. Cancel the end confirmation once. Check that tracking ends and normal return behavior resumes.
- [ ] Check Health with export on and off, with an overlapping native workout, and after reconnecting twice. Expect at most one export. Check standalone Watch save and import separately.
- [ ] Compare history, analytics, attendance, awards, widget and Live Activity against recorded sets. Run a multi-hour workout and check battery use and behavior under Low Power Mode.

## M3 architecture and gap matrix

27 December 2026. This section supersedes the initial discovery notes above. The existing weekly widget and phone Live Activity remain separate. No dedicated complication or workout deep link was found. No new capability, mirroring channel or wake workaround was added.

| Task | Existing path and limitation | Correction and dependency | Integrity and Health impact | Automation | Manual gate |
| --- | --- | --- | --- | --- | --- |
| WATCH-01 | TrainingReceiver FIFO and lastWatchEvent. Date-only publication ordering allowed stale context after a reply | Add optional publication counter, receipt floor, closed IDs and bounded retries on WORKOUT-01 | Pending edits take precedence. A rejected head stays on disk. No change of writer | journalReconnectAndDelayedSnapshot, WatchBridgeCheck | WATCH-DEVICE-01–04, M3-D05–06 |
| HEALTH-01 | Phone save and sync UUID. Missing local acknowledgement could trigger another write | Protected saving and saved receipts after WATCH-01 | Reattach returned UUID, defer indeterminate save | exportReceiptRecovery, pairedLifecycle | WATCH-DEVICE-05–06, M3-D07 |
| WATCH-02 | Raw steppers and view-local edits. Only load and reps survived | Per-set drafts, compact editors, paired rest and haptic receipts on WATCH-01 | Original revision retained, no separate exercise record or writer | formatting, Crown, draft, rest and tracking tests | M3-D01–04, D09 |
| WATCH-03 | Standalone builder recovery previously inferred writer solely from defaults | Read builder identity and require standalone metadata to finalize after HEALTH-01 | Unknown owner cannot export. No fabricated local sets | standaloneRetryAndRecovery, unexpectedEndAndUnknownOwnership | M3-D08 |
| HEALTH-02 | Category derived differently for cached starts and final export | Share HealthOptions.category(for:) across plans and logged exercises | Mixed categories map to cross training. Tracking rules still determine inputs | category snippet, deniedUnavailableAndFailedStart | M3-D07–08 |
| HEALTH-03 | Start plus active time shortened the exported interval | Record running intervals alongside WORKOUT-01 transitions, validate before HEALTH-01 export | Pause events represent gaps. Missing evidence blocks export only | pausedExportIntervals, restAndPause | M3-D07 |

### Runtime paths

1. On iPhone, WorkoutLog.start and resume create the authoritative draft. TrainingSummaryPublisher observes SwiftData. WatchConnectivityManager publishes companion detail and can request a Watch launch for an authorized running workout.
2. On Watch, FitSyncWatchApp restores TrainingReceiver and asks WatchHealthWorkout to recover. A cached template start assigns one workout UUID and instantiates movement and set IDs. WatchWorkoutBridge checks the template, canonical exercises and counts before populating those IDs on iPhone. A separate Watch-only activity is a Health activity without a paired template log.
3. WatchWorkoutBridge.describe supplies tracking fields, required load, fill mask and edit token. SmartLogging prepares phone sets. TrainingSnapshot.project uses the existing offline projection of those masks. SetControls edits a copy. Done persists that draft. Cancellation leaves the original untouched.
4. Watch logging uses the original step plus values in WatchRequest. The protected atomic journal commits projection and event before haptics. Phone apply validates current workout, movement, set ID, revision, units, values and fill ownership, then saves the logging transition and last event together.
5. Phone edits publish through the same observer. A matching uncommitted Watch draft stays local by set ID and revision. A different phone revision wins over a draft. Incompatible units invalidate cached edits. A queued completion remains available for conflict review. Undo requires a reachable phone and exact last set.
6. Offline, logging, navigation, pause, resume, rest, supported starts and finish use that same FIFO. The screen distinguishes saved-on-Watch work from acknowledgements. Refresh and application context are snapshots only.
7. Reconnection retries one head at a time. Temporary delivery failure gets two delayed attempts at 2 and 6 seconds while reachable, then foreground, reachability or manual retry. Rejection retains the event until explicit retry or confirmed discard. Acknowledgement removes only the matching head by atomic replacement. Older date and byte replies remain readable. The phone persists publication numbers in defaults. The Watch tracks acknowledged minimum publication and up to 64 recently closed workout IDs. A reset phone installation may require reconciliation. No exactly-once transport guarantee.
8. Workout pause freezes elapsed and remaining rest. Resume starts another running interval and respects manual rest pause. Session ID and prior deadline or frozen value guard rest transitions. NotificationManager cancels only rest_timer. A cancellable deadline task claims a persisted Watch haptic receipt before feedback. Phone notifications and OS routing still require paired checks.
9. Finish requires the current start and logged count. The phone uses WorkoutLog.finish and existing attendance, stats and award processing. Repeated finish cannot find an unfinished matching row. Empty cancellation retains confirmation. The Watch ends and discards its paired collection.
10. HealthKitManager exports eligible completed paired logs with stable sync and external UUID, regardless of which device initiated finish. Watch-only collection keeps its own builder, UUID and optional mirroring. No ownership transfer on disconnection. The paired builder supplies live observations only. HealthOptions honors explicit mapping, user fallback, family and category. Mixed activity uses cross training. Strength, walking, running, cycling, rowing, flexibility and functional training use WorkoutCategory. No per-set Health records.
11. WKApplicationDelegate recovery and startup attempt native reattachment. Preparing and recovering use busy state, running, pause and resume follow native callbacks and the desired paired state. Authorization is rechecked against the desired session after suspension. Ending uses the delegate and guarded builder finish. Failures retain local logging or present a retry. A failed standalone save can retry while the builder survives. If watchOS returns no builder, local paired data remains usable. Check Health before starting a replacement standalone activity. System wake, foreground, wrist-down display, Low Power Mode and termination remain system controlled.

### Timing and durability boundaries

WorkoutIntervals records actual running segments in protected Application Support JSON per UUID. It is outside SwiftData. Active time includes rest and excludes workout pauses. Export uses the recorded date and completedAt, inserts pause and resume events around gaps, and requires segment totals within 0.01 seconds of active time. An unpaused exact interval needs no sidecar. A failed sidecar write or unverifiable historical gap leaves the local workout intact and export pending. Retry of a rolled-back finish replaces the same segment. The file and export receipt are cleared after successful linking or local removal.

The export receipt marks submission before finishWorkout and retains the returned Health UUID and source before local acknowledgement. An explicit failure permits retry with the same sync identifier. An interrupted submission without a result requires a visible matching sample. Read denial cannot prove absence. Overlaps visible through opt-in review require manual linking. Live sample values are optional, including during recovery. No direct access to real records was used for automated validation.
