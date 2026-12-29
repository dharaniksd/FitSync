# M7 performance evidence · PERF-01 · 28 December 2026

Apple silicon arm64, macOS 27.3.1, Xcode 27.3 (27C47). Run `sh AwardTests/run-deletion.sh` for historyScalingAndInvalidation in a temporary Debug Swift package. Compare the M6 implementation with this test added against the separate final candidate. Same local host with other tests running, no controlled thermal state. ContinuousClock spans MovementResult.history including sorting, excludes fixture creation and assertions. Three loaded exercises with two completed sets each at 30 kg × 8 per daily session. Every row must have volume 480, edited row 560, trailing 29 days 87 rows. Short history is intentionally smaller than the full M6 device protocol.

| Sessions | Before ms, three trials | Candidate ms, three trials | Median before → after | Result |
|---|---|---|---|---|
| 100 | 89.34, 77.35, 87.87 | 34.52, 33.68, 32.20 | 87.87 → 33.68 | Faster, correct fixture |
| 1,000 | 709.77, 692.81, 666.82 | 289.92, 311.48, 312.46 | 692.81 → 311.48 | Faster, rendering excluded |
| 5,000 | 3385.37, 3318.23, 3343.52 | 1449.56, 1464.44, 1548.55 | 3343.52 → 1464.44 | Faster, too slow for synchronous interaction |

Reused resolved rules per movement, avoided repeated relationship reads and redundant multiplication. No persistent cache or schema change. ProgressChartsView and AdvancedAnalyticsView still compute on demand from broad queries. All-time aggregation can block UI. No p95 conclusion from three samples, mixed-history chart timings, import and Watch invalidation or device acceptance. Test does not measure database fetch or actual store deletion.

Run the report’s pinned XCUI command. ProgressUITests.testAccessibleEmptyLaunch uses XCTApplicationLaunchMetric, AX5 and an empty in-memory Debug route on FitSync-QA11 iOS 27.3. First run 1.898, 1.810, 1.963 s. Independent candidate 1.899, 1.842, 1.801 s. Means 1.891 and 1.847 s. Both post-change. No pre-change production launch measurement or claimed launch speedup. Store backup, migration, seeding, warm resume and Watch activation are bypassed by this fixture. WorkoutStore guards opening and prepares copies off actor. Keep recovery first.

Release simulator .app contained 467,042,599 logical bytes, including nested products. GIFs alone account for 200,529,730 source bytes. Debug app allocated 465 MiB. Neither predicts App Store download size. Lists retain a 144-pixel still. Detail decoding now receives cancellation between frames and on dismantle. Full arrays and remote response sizes remain risks. Award grid uses a 32-entry image cache. Validate badges, Canvas overlays and share rendering under pressure. No media re-encoding. Measure a reviewed sample as looping video before any format decision.

Watch uses 60-second dimmed refresh and 1-second standalone or active-rest cadence. Review whole TimelineView cost, queue size, retry and haptics under disconnection. No measured memory, device frame time, battery or thermal result. No device profiling authorized.

## Provisional targets inherited from M6

On matched Release hardware use 100, 1,000 and 10,000 sessions at 20 sets with mixed cardio, holds, missing fields, aliases and DST. Record ten cold and 30 warm repetitions with Instruments App Launch, SwiftUI, Hangs, Time Profiler, Allocations, Leaks and energy tools. Target p95 launch ≤2 s, set feedback ≤100 ms, warm range ≤500 ms at 1,000 and ≤2 s at 10,000. Investigate any main-thread stall over 250 ms, retained memory more than 10% above warm after ten settled cycles or relative energy regression over 10% in matched 90-minute Series 8 sessions. Require exact ledger agreement and zero stale results. Include date changes, exercise selection, calendar, heatmaps, edit, delete, import and reconnect. These are proposals, not approved release thresholds. M6-D12 remains open.

## Stabilization measurements and open benchmarks · PERF-01

Same host and Debug fixture as above. MovementResult.history repeatedly resolved the same exercise profile and validated identical rules for each movement. The first trial reused profiles only and still took 1,384 ms median at 5,000 versus 1,384 before. The final implementation validates each resolved instance once per call and uses its category directly. Retaining the instance for the call keeps object identity valid. No stored fields, cross-call cache, new background SwiftData access or sampling. The new tracking change test verifies fresh strength and cardio readings across calls. All reported history timing tests passed their own numeric assertions, including in suites with unrelated failures.

| Sessions | Isolated baseline ms | Isolated candidate ms | Median before → after ms |
|---|---|---|---|
| 100 | 75.95, 44.99, 36.17 | 30.27, 23.26, 22.57 | 44.99 → 23.26 |
| 1,000 | 299.15, 245.64, 229.52 | 222.46, 218.36, 217.95 | 245.64 → 218.36 |
| 5,000 | 1320.49, 2604.66, 2044.52 | 1134.52, 1153.88, 1320.70 | 2044.52 → 1153.88 |

Filtered historyScalingAndInvalidation in separate processes, same main-actor test, swapping only the checkpoint SessionExercise.swift into the temporary package for baseline. Concurrent builds, stress and simulator activity varied. The 5,000-session result still exceeds the proposed stall budget. Full-suite medians before isolation, before versus final algorithm, were 33.35 → 28.95, 297.07 → 240.07 and 1383.77 → 1135.12 ms (three baseline samples and nine candidate samples). No causal percentage, UI latency, memory or battery conclusion.

| Outstanding case | Environment, dataset and proposed budget | Result, impact and release action |
|---|---|---|
| Cold/warm launch and database | Empty AX5 simulator then matched hardware tiers above, p95 cold ≤2 s, stalls ≤250 ms | First amendment simulator mean 1.693 s. Real copies, seed, migration, unlock, interrupted startup and warm resume unmeasured. Trace M7-D02/09 before tuning durability |
| Logging and history | Hardware mixed 100/1k/10k, feedback ≤100 ms, range ≤500 ms/2 s at 1k/10k | Raw host figures omit fetch and draw. Long calculations can delay input. Measure M6-D12 edits, restore, imports and sync. Profile query and redraw work before choosing bounded projections |
| GIF, remote still, badges, overlays and share rendering | Hardware ten settled cycles, retained growth ≤10%, stalls ≤250 ms | No allocations or frame trace. Full arrays, response size and image caches can cause pressure. Measure M7-D10 and M5-D10, review pixel limits and teardown before changing formats |
| Watch queue, logging and energy | Series 8 matched 90 minutes, energy regression ≤10%, feedback ≤100 ms | Disconnection retries, haptics, timeline cost, thermal effects and battery unmeasured. Trace M3-D05/06/09 with charge logs |
| Widget generation, refresh and activities | Empty and loaded week, timer expiry and rollover on phone. No approved generation threshold | Projection tests only. Measure publish cost and system scheduling separately in M7-D06/07. Stale totals and locked previews remain risks |

All hardware rows remain release gates. No physical profiling performed.

Final pinned XCUI empty AX5 launch samples were 1.648, 1.621 and 1.631 seconds (mean 1.633). Different host load and only three observations preclude a production launch claim.
