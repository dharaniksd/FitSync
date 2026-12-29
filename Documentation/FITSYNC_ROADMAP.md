# FitSync nepo — Roadmap

27 December 2026 · feature/recovered-authoritative-app · aef78bbbb5d18613c5fc51224bdce3262e7451b4 plus local changes

Scope covers remaining work in dependency order and an optional external media initiative. Milestones are delivery gates, independent of historical numbering. Evidence comes from the working tree, project settings, source, resource checks and dated reports cited below. Paths start at repository root. Historical results are separate from this static audit. The original audit did not run builds or tests. See the M1 results in the master backlog. No device, production data, signed archive or App Store Connect access.

Related documents · [feature audit](FITSYNC_FEATURE_AUDIT.md) · [master backlog](FITSYNC_MASTER_BACKLOG.md) · [asset audit](FITSYNC_ASSET_AUDIT.md) · [technical debt](FITSYNC_TECHNICAL_DEBT.md) · [release checklist](FITSYNC_RELEASE_CHECKLIST.md)

## Preserve the implementation history

Documentation/FitSyncPerformance/IMPLEMENTATION_TRACKER.md records Phases 0 audit, 1 design system, 2 navigation and Today, 3 training, 4 active workout, 5 profile, 6 progress, 7 Coach, 8 achievements, 9 Watch and 10 onboarding as complete in their original scope. Phase 11 QA and TestFlight remains open. PHASE_11_QA.md held build 4. Current settings show build 14. Do not carry historical release sign-off forward.

Keep ACHIEVEMENT_V2_PLAN.md and ACHIEVEMENT_V2_QA_REPORT.md numbering V2.1 through V2.9 delivered historically and V2.10 partial. Documentation/WatchWorkout.md supersedes its own single-request baseline with the local journal design. Documentation/WORKOUT_LIBRARY_QA.md and ExerciseGIFIntegrationReport.md supersede older counts. Root ROADMAP.md asks for fresh install, edited totals, awards, rights and sensitive-material checks. These map to QA-01, WIDGET-01, ACH-02, MEDIA-01 and SECURITY-01. The master backlog is the task authority.

## Minimum viable 1.0

Ship free offline logging with optional setup, stable plans and templates, clear set and rest state, recoverable history, safe workout exchange and restore boundaries, reviewed library content, reliable paired Watch return and replay, optional single-writer Health export, and accessible core progress and awards. Verify existing extension behavior if shipped. Exclude unapproved media or inaccurate optional surfaces. Missing variants alone do not hold release. Do not wait for expanded challenges, every exercise GIF, a new recommendation engine, translation, an account service or new platforms.

Start privacy and rights evidence alongside M1. QA-01 runs first as an early baseline and again at M7. M2 and M4 can overlap after identity and draft contracts stabilize. M5 depends on replay, M6 on identity and unit policy. Close every Block line of the release checklist before M8 regardless of task priority. M9 and M10 are discretionary. Within a milestone, follow task dependencies over list order.

## M0 — Baseline and reconciliation

**Objective and acceptance** — Six linked reports reconcile with unchanged pre-existing work.

**Available work** — Local changes, historical reports, asset inventories and identity rules identified.

**Entry and dependencies** — Read-only access and a recorded Git baseline.

**Effort and risk** — S / Low. **Exit evidence** — Reference, count, checksum and status comparison. Audit only. No remediation authorized.


## M1 — Core stability and data integrity

**Objective and acceptance** — Cancel and failed save are atomic, linked deletion safe, upgrade and repeated launch preserve records.

**Implemented — verification pending.** Automated checks passed for all five tasks. See the master backlog for the evidence and remaining gates. M2 is next only after M1 acceptance.

**Entry and dependencies** — Synthetic linked fixtures are available. Authorized prior-release store copies remain unavailable.

**Effort and risk** — L / High. **Exit evidence** — Fault injection, prior versions, reboot and interruption. Pass each in-scope task acceptance criterion in the master backlog.

| Order | Task | Remaining action | Depends on |
| --- | --- | --- | --- |
| 1 | DATA-01 | Verify process termination and actual persistent-store write failure on device | - |
| 2 | EXERCISE-01 | Confirm blocked and allowed actions in the full library UI and paired replay | - |
| 3 | DATA-02 | Obtain authorized release stores and rehearse interruption, missing WAL and device recovery | - |
| 4 | WORKOUT-01 | Test actual kill, reboot, clock changes and paired Watch replay on hardware | DATA-02 |
| 5 | DATA-03 | Review scope wording and verify real export concurrency on device. No external delete operation | DATA-01 |

### M1.6 — Final verification and post-M1 checkpoint

**Implemented — verification pending.** Build 15 compiled. Pre-M1 bundle checksum and restored Git integrity verified. The verified post-M2 snapshot preserves the M1 work alongside M2. DATA-02 release evidence and the physical iPhone and Series 8 matrix in the release checklist remain open. M2 implementation evidence follows. The historical release fixture is still outstanding.

## M2 — Workout Experience V2

**Objective and acceptance** — Audit and correct the canonical tracking profiles before editing or preparing sets. Prepared set completes in one action, manual values persist and stale rest alerts stop.

**Available work** — SmartLogging, set cards, timer deadlines, plate calculator and recap.

**Entry and dependencies** — M1 durable log fixtures available.

**Effort and risk** — M / Medium. **Exit evidence** — UI, decimal locale, plan targets, mixed sets and device lock. Pass each in-scope task acceptance criterion in the master backlog.

| Order | Task | Remaining action | Depends on |
| --- | --- | --- | --- |
| 0 | WORKOUT-07 | Confirm Standing Hamstring Hinge intent and retain catalogue checks | WORKOUT-01, EXERCISE-01 |
| 1 | WORKOUT-02 | Verify field visibility and stable set IDs on hardware | WORKOUT-07 |
| 2 | WORKOUT-03 | Verify compatible preparation and locked targets on hardware | WORKOUT-02, WORKOUT-07 |
| 3 | WORKOUT-04 | Trace rest ownership through pause, undo, finish and resume | WORKOUT-01 |
| 4 | WORKOUT-05 | Verify symmetric loading, rounding and impossible totals | - |

[M2 verification and compatibility](FITSYNC_TRACKING_COMPATIBILITY_REPORT.md) records simulator evidence and limitations. M3 implementation was authorized on 27 December 2026.

### M2 exit review

Six of seven catalogue decisions are resolved. The remaining owner decision concerns Standing Hamstring Hinge. WORKOUT-02 through WORKOUT-05 and WORKOUT-07 have separate [evidence and verification gates](FITSYNC_TRACKING_COMPATIBILITY_REPORT.md#final-m2-reconciliation). DATA-02 gates the three reserved schema enhancements. The [post-M2 recovery checkpoint](FITSYNC_TRACKING_COMPATIBILITY_REPORT.md#checkpoint-plan) was created and verified on 27 December 2026 at 20:47 Atlantic time. It preserves the complete M1 and M2 working tree and Git index without a new commit. M3 implementation followed this checkpoint. See the status below. Historical DATA-02 evidence, Standing Hamstring Hinge clarification and M7.1 device acceptance remain open.

## M3 — Apple Watch Experience V2

**P0 open** — [Watch set editing freeze](bugs/WATCH_SET_EDIT_FREEZE.md) passed the owner’s initial build 20 retest. M2/M3 paired sync and endurance acceptance remain open. Track paired evidence under WATCH-01/02/03 in the [release register](FITSYNC_RELEASE_BLOCKERS.md).

**IMPLEMENTED — VERIFICATION PENDING** · 27 December 2026. [Implementation and acceptance](FITSYNC_M3_IMPLEMENTATION_REPORT.md) and [paired verification queue](FITSYNC_RELEASE_CHECKLIST.md#m3-automated-gate-and-m71-paired-queue). WATCH-02 includes Compact Workout Logging UI V2. The table retains the original exit checks. M1 and M2 remain verification pending. M7.1 physical checks and M7.2 fixes and regression remain required. The owner subsequently authorized the post-M3 checkpoint only.

**Recovery verified · 28 December 2026** — [Checkpoint receipt and recovery procedure](FITSYNC_M3_IMPLEMENTATION_REPORT.md#p-verified-post-m3-recovery-checkpoint). Build 16 and all local changes were preserved. All 1,160 manifest entries and strict Git verification passed. M4 was authorized after this receipt. Follow the [permanent simulator safeguard](FitSyncPerformance/UI_QA_CHECKLIST.md#permanent-simulator-safeguard) before automated application or UI tests. All 31 M7.1 checks remain deferred, including Series 8, live HealthKit, accessibility and battery acceptance. DATA-02, Standing Hamstring Hinge and the three schema-dependent enhancements remain open.

**Objective and acceptance** — Reopening shows the same active workout. Offline replay converges. One authorized Health record has correct time and source.

**Available work** — Projected FIFO, recovery handler, standalone builder and phone export.

**Entry and dependencies** — M1 completion baseline and M2 draft semantics agreed.

**Effort and risk** — L / High. **Exit evidence** — Paired device matrix, lost acknowledgement, conflicting edits, denied reads, sleep and recovery. Pass each in-scope task acceptance criterion in the master backlog.

| Order | Task | Remaining action | Depends on |
| --- | --- | --- | --- |
| 1 | WATCH-01 | Prove ordered replay and retain rejected work for explicit reconciliation | WORKOUT-01 |
| 2 | HEALTH-01 | Verify writer handoff, pending retry and explicit overlap review | WATCH-01 |
| 3 | WATCH-02 | Validate quick return and preserve pending Crown edits | WATCH-01 |
| 4 | WATCH-03 | Prove standalone recovery and reconciliation | HEALTH-01 |
| 5 | HEALTH-02 | Validate mixed activities, explicit fallback and permission changes | - |
| 6 | HEALTH-03 | Define wall-clock and active-duration semantics with pause events | HEALTH-01 |

## M4 — Library and Media V2

**PARTIALLY COMPLETE · 28 December 2026** · [M4 evidence, gaps and decision](FITSYNC_M4_IMPLEMENTATION_REPORT.md). Catalogue and bundle gates passed. Previously approved GIFs were already installed. Rights, motion review, historical install ambiguity and the consolidated M7.1 checks remain open. Keep M1–M3 verification pending. **Post-M4 recovery verified · 28 December 2026** · [Private checkpoint receipt and recovery](FITSYNC_M4_IMPLEMENTATION_REPORT.md#r-verified-post-m4-recovery-checkpoint). All 1,164 entries passed. Manifest SHA-256 `6064bb7c22114b81a72c1e7e719f620dff63b4732735f34d9bf12c2b1981f31f`. The 84 passing checks remain prior evidence. M5 was subsequently authorized.

**Objective and acceptance** — No orphaned references. Each included demo cleared and reviewed. Remaining gaps have useful fallback.

**Available work** — 339 canonical records, 326 mapped variants and confirmed-only AI gate.

**Entry and dependencies** — Registry snapshot frozen and clearance work underway.

**Effort and risk** — L / High. **Exit evidence** — Registry gates, upgrade collision, compiled resource and spoken disclosure checks. Pass each in-scope task acceptance criterion in the master backlog.

| Order | Task | Remaining action | Depends on |
| --- | --- | --- | --- |
| 1 | MEDIA-01 | Obtain source-by-source clearance or exclude uncleared files with fallback | - |
| 2 | PLAN-03 | Surface skipped dependencies and make repair idempotent | EXERCISE-02 |
| 3 | EXERCISE-02 | Retain registry and require both project validators on change | - |
| 4 | EXERCISE-03 | Route all creation checks through registry and require distinguishing variation detail | EXERCISE-02 |
| 5 | MEDIA-02 | Validate existing takes first, integrate approved missing files only | MEDIA-01 |
| 6 | MEDIA-04 | Exercise all media routes with exact provenance and unknown fallback | MEDIA-01 |

## M5 — Achievements and Profile V2

**IMPLEMENTED — VERIFICATION PENDING** · [M5 evidence and acceptance](FITSYNC_M5_IMPLEMENTATION_REPORT.md). All 100 selected checks passed. M4 remains partially complete. M6 was authorized after this baseline.

The [read-only dependency assessment](FITSYNC_M4_IMPLEMENTATION_REPORT.md#q-m5-dependency-assessment) found no direct M4 obstacle to implementation using existing models. DATA-02 historical upgrade proof, WATCH-01 replay and QA-01 candidate checks still gate acceptance. Physical acceptance remains with M7.1 and final regression with M7.2.

**Objective and acceptance** — Repeated history awards XP once, optional setup skips and showcase respects privacy.

**Available work** — Existing ledger, 130 badges, rank thresholds, featured awards and local profile.

**Entry and dependencies** — M1 migration and M3 replay fixtures ready. QA-01 baseline available.

**Effort and risk** — M / Medium. **Exit evidence** — Replay, boundary, legacy profile, sharing, VoiceOver and reduced motion. Pass each in-scope task acceptance criterion in the master backlog.

| Order | Task | Remaining action | Depends on |
| --- | --- | --- | --- |
| 1 | UI-01 | Minimize optional fields and explain reset scope | DATA-02 |
| 2 | ACH-01 | Preserve catalog and compare compiled resources | QA-01 |
| 3 | ACH-02 | Replay synthetic history before and after update | DATA-02,WATCH-01 |
| 4 | ACH-03 | Verify five pins, share privacy, recovery-friendly copy and notification preferences | ACH-02 |

**Post-M5 recovery verified** · [Receipt and recovery](FITSYNC_M5_IMPLEMENTATION_REPORT.md#t-verified-post-m5-recovery-checkpoint). All 1,168 entries passed. Manifest SHA-256 `c68fc5ceaa958d4b5f2c294f294fc42a236bd9918a1b488f0c7def0d53986de5`.

## M6 — Analytics and interoperability

**PARTIALLY COMPLETE · 28 December 2026** · [M6 evidence and open acceptance](FITSYNC_M6_IMPLEMENTATION_REPORT.md). Owner authorized M6 after the [M5 dependency review](FITSYNC_M5_IMPLEMENTATION_REPORT.md#s-m6-dependency-assessment). Keep all eight exit checks below. Performance, migration, transaction and device evidence remain open. M1–M3 and M5 remain verification pending. M4 stays partially complete. Release remains blocked. No M7 work authorized here.

**Objective and acceptance** — ID-based trends reconcile. Malformed imports leave no changes. Supported restore round-trips.

**Available work** — Existing calendar, charts, PDF, exchange schema, prompt and restore.

**Entry and dependencies** — M1 identity safety, M2 logging rules and M4 catalog baseline.

**Effort and risk** — L / High. **Exit evidence** — Unit, date, eligibility, alias, schema and transactional fault matrix. Pass each in-scope task acceptance criterion in the master backlog.

| Order | Task | Remaining action | Depends on |
| --- | --- | --- | --- |
| 1 | PLAN-01 | Exercise copy, edit, reschedule, skip and completion without changing source | EXERCISE-01 |
| 2 | PLAN-02 | Round-trip all fields through editor and copy | EXERCISE-01 |
| 3 | ANALYTICS-01 | Use canonical ID and shared eligibility rules for trends, PRs and advice | DATA-01,EXERCISE-02 |
| 4 | ANALYTICS-02 | Document inclusion and label estimates. Review taxonomy and overlay alignment | ANALYTICS-01 |
| 5 | ANALYTICS-03 | Reconcile period definitions and stale derived records | ANALYTICS-01 |
| 6 | IMPORT-01 | Validate every payload and require explicit resolution before commit | EXERCISE-02 |
| 7 | IMPORT-02 | Bound transfer and validate source, preview and inert CSV text | IMPORT-01 |
| 8 | DATA-04 | Label exact scope and version future archive independently | DATA-02,IMPORT-01 |

## M7 — Privacy, performance and release QA

**M7 authorized · PARTIALLY COMPLETE. Public release blocked.** [Verified post-M6 recovery receipt](FITSYNC_M6_IMPLEMENTATION_REPORT.md#t-verified-post-m6-recovery-checkpoint). All 1,174 manifest entries passed. Manifest SHA-256 `27827ca4f7a7053b587a5230365c37edf86590eddca3c5c9f087eb54dea4d2dd`.

[Read-only post-M6 dependency assessment](FITSYNC_M6_IMPLEMENTATION_REPORT.md#s-m7-dependency-assessment--read-only). The [M7 report](FITSYNC_M7_IMPLEMENTATION_REPORT.md) supersedes the entry assessment. M0 remains complete. M1, M2, M3 and M5 remain implemented with verification pending. M4 and M6 remain partially complete. Retain all historical, schema, media, licensing and physical acceptance gates. Keep M7.1 manual verification and M7.2 defect resolution and final regression separate. Public release remains blocked. Preserve the independent AI Generator initiative.

Before every app or UI test inspect available destinations, verify simulator platform and unique ID, and explicitly pin both in the command. Never fall back to hardware.

**Objective and acceptance** — All blocking QA gates have candidate-specific evidence and no critical privacy or usability defect.

**Available work** — Existing test harnesses, design system and extension snapshots.

**Entry and dependencies** — Start clean candidate checks after M1. Repeat after M2–M6 scoped work.

**Effort and risk** — L / High. **Exit evidence** — Release build, app group, lock screen, accessibility, Instruments, archive privacy report. Pass each in-scope task acceptance criterion in the master backlog.

| Order | Task | Remaining action | Depends on |
| --- | --- | --- | --- |
| 1 | PRIVACY-01 | Inventory APIs per binary and supply justified declarations where required | - |
| 2 | SECURITY-01 | Remove dynamic identifiers and restrict messages to safe codes | - |
| 3 | QA-01 | Reproduce from curated clean candidate including resources and tests | WORKOUT-01 |
| 4 | CORE-01 | Trace activation, cancellation and duplicate callbacks before extracting seams | WORKOUT-01 |
| 5 | PRIVACY-02 | Map protection and deletion scopes including media, journal and shares | DATA-02 |
| 6 | WIDGET-01 | Exercise timeline invalidation and redaction | WORKOUT-04 |
| 7 | UI-02 | Scale text and test critical routes in both appearances | WORKOUT-02,WATCH-02 |
| 8 | PERF-01 | Profile before changing caching, queries or media format | QA-01 |

### M7.1 — Device verification

DEFERRED TO M7.1 — MANUAL VERIFICATION REQUIRED. Use the [release checklist](FITSYNC_RELEASE_CHECKLIST.md#m71--workout-tracking) for all M2 paired and physical-device scenarios.

## M8 — FitSync 1.0 public release

**Objective and acceptance** — Signed build and listing agree, internal beta accepted and all release blockers closed by owner.

**Available work** — Beta text, launch configuration and signing references exist.

**Entry and dependencies** — M1–M7 release scope accepted and remaining optional work recorded.

**Effort and risk** — M / High. **Exit evidence** — Signed archive validation, physical upgrade, review packet and feedback triage. Pass each in-scope task acceptance criterion in the master backlog.

| Order | Task | Remaining action | Depends on |
| --- | --- | --- | --- |
| 1 | RELEASE-01 | Freeze reviewed inputs and complete release checklist | QA-01,PRIVACY-01,SECURITY-01,MEDIA-01,HEALTH-01,DATA-01,EXERCISE-01 |

## M9 — Smart Coach and planning

**Objective and acceptance** — Optional explanations work offline, honor limitations and never silently change weights or rest.

**Available work** — Local deterministic analysis, chat, equipment scoring and goals.

**Entry and dependencies** — Stable release and reconciled eligibility rules.

**Effort and risk** — L / Medium. **Exit evidence** — Synthetic beginner and experienced scenarios, sparse history, restricted equipment and replay. Pass each in-scope task acceptance criterion in the master backlog.

| Order | Task | Remaining action | Depends on |
| --- | --- | --- | --- |
| 1 | EXERCISE-04 | Review cues and family alternatives without changing IDs | EXERCISE-02 |
| 2 | COACH-01 | Consolidate conservative explainable rules with opt-out | ANALYTICS-01,EXERCISE-04 |
| 3 | QA-02 | Make isolated repeatable checks independent of deployment | QA-01 |
| 4 | PLAN-04 | Extend preferences and offer reversible suggested schedule shifts | PLAN-01,COACH-01 |

## M10 — Optional ecosystem expansion

**Objective and acceptance** — Each accepted pilot independently reversible and useful with permissions off. Deferred items stay outside commitments.

**Available work** — Shared snapshots, PDF, sharing, localization primitives and profile fields.

**Entry and dependencies** — Product demand, privacy review and sustainable support budget.

**Effort and risk** — XL / Medium. **Exit evidence** — Availability, language, device-family, opt-out and failure tests. Pass each in-scope task acceptance criterion in the master backlog.

| Order | Task | Remaining action | Depends on |
| --- | --- | --- | --- |
| 1 | WORKOUT-06 | Add only selected modes with reversible defaults | WORKOUT-03 |
| 2 | MEDIA-03 | Defer remaining variants until reviewed sources exist | MEDIA-02 |
| 3 | WIDGET-02 | Consider explicit safe start and optional goal or trophy widget | WIDGET-01,WATCH-01 |
| 4 | COACH-02 | Evaluate optional wording only on supported systems | COACH-01 |
| 5 | ACH-04 | Build optional local summaries and recovery-friendly challenges only on demand | ACH-03,ANALYTICS-03 |
| 6 | UI-03 | Audit English extraction, French plurals and resizable layouts | UI-02 |
| 7 | CORE-02 | Defer those initiatives, hydration, sleep feeds and extra SDKs pending clear benefit | - |

## Parallel initiative — FitSync AI Generator

GENERATOR-01 · M9 planning gate · L effort, medium integration risk, high rights exposure. Existing avatars, Blender folders, local ComfyUI workflow and sample reviews provide inputs. Entry depends on EXERCISE-02 and MEDIA-01. M4 reconciled the 123 source entries. In parallel with future milestones, preserve reviewed checksums, prepare missing male demonstrations under MEDIA-02, verify provenance and per-asset redistribution rights under MEDIA-01, and review motion before integration. Future optimization stays under MEDIA-02 and requires measured playback and quality evidence. Then validate rig, prompt version, silhouette, equipment, joint motion, muscle masks and loop seam. Compare optimized candidates on device. Exit when a dry run proposes zero unchanged regenerations, every new output carries canonical and license evidence, and manual reviewers accept each distributed take. Never require generation to run inside FitSync.

## Technology and scope decisions

- COACH-01 extends AIWorkoutAnalysisService and CoachContext. Use deterministic explanations, conservative holds on missing data, opt-in suggestions and reversible plan adjustments. COACH-02 may evaluate FoundationModels on supported iOS 26+ systems only behind OS, framework and [model availability](https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel) checks. Keep iOS 17 and unsupported devices fully functional. No external inference required.
- PLAN-04 can extend existing equipment sets and personal scheduling. ACH-04 can reuse local progress, recovery and share rendering. UI-03 starts with English/French extraction and adaptive iPad checks. WIDGET-02 requires an explicit, validated routing contract.
- CORE-02 is a decision hold. Accounts, authentication servers, microservices, paid cloud AI, social feeds, leaderboards, live camera correction, full nutrition, Android and unnecessary SDKs add recurring expense, moderation or sensitive data obligations. Revisit only with demonstrated demand and a costed privacy design. Hydration, more sleep data, private photo timelines and other platforms remain optional. Current profile photos and sleep check-ins already supply a limited foundation.

## M7 · 28 December 2026 · PARTIALLY COMPLETE

[Implementation and evidence](FITSYNC_M7_IMPLEMENTATION_REPORT.md) · [74 deferred scenarios](FITSYNC_M7_1_MANUAL_VERIFICATION_GUIDE.md). Investigate intermittent persistence and remaining privacy and performance gaps. M7.1, M7.2 and M8 remain unstarted and separately gated. Earlier milestone statuses and parallel generator unchanged.

## M7 stabilization · 28 December 2026

M7 partial. Owner approval required for independent M7.1 cases. Hold durability acceptance. M7.2, M8, M9 and the separate generator remain outside scope. [Verified recovery receipt](FITSYNC_M7_IMPLEMENTATION_REPORT.md) and [investigation, stress results and acceptance](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md). Original restart cause unresolved. Permission wording corrected and per-call tracking validation reused. Physical privacy and performance gates remain open.

## M7-P0 persistence · 28 December 2026

M7 partial. No M7.1, M7.2, M8 or M9 work begun. Independent AI Generator remains outside scope. [Verified post-stabilization recovery](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p0-post-stabilization-receipt--28-december-2026). [Failure evidence and 140-test regression](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p0-critical-persistence-amendment). No new production correction. Public release blocked.

## M7-P0.1 forensic review · 29 December 2026

M7 remains partial. Failure evidence captured, root cause investigation open. M7.1 awaits separate approval. M7.2, M8, M9 and the external generator remain outside scope. [Capture, ledger and limits](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p01-failure-capture). [Preservation receipt](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p01-preservation-receipt--28-december-2026). Public release remains blocked.

## M7-P0.2 schema registration · 29 December 2026

M7 partially complete. M7.1 awaits owner approval with durability blocked. M7.2, M8 and M9 have not started. Public release remains blocked. The independent FitSync AI Generator workstream is unchanged. [Forensic findings, configuration matrix and execution ledger](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p02-schema-and-relationship-registration).

## M7-P0.3 · 29 December 2026

M7 remains partial at 23/25 stabilization criteria. History and active recovery remain blocked. Independent M7.1 testing awaits approval under the [Owner sequence](FITSYNC_M7_1_MANUAL_VERIFICATION_GUIDE.md#owner-sequence-for-m7-p03--29-december-2026) with 22 ready, 38 conditional and 14 blocked. No manual pass or release approval.

## M7.1 independent testing authorized · 29 December 2026

[Owner checklist and current progress](FITSYNC_M7_1_CHECKLIST.md). All ten batches are prepared for consolidated feedback. Independent checks can proceed without batch sign-off. Batch J remains blocked. No hardware acceptance recorded. M7-P0.3 complete, stabilization 23/25. M7.2 and M9 Smart Coach unstarted, M8 public release blocked. FitSync AI Generator remains independent and unchanged.
