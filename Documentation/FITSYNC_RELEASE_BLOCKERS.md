# FitSync release blocker register · 29 December 2026

Public release blocked. All items below remain open. This register supplements every unchecked gate in the [release checklist](FITSYNC_RELEASE_CHECKLIST.md). M7.1 collects evidence only after approval, M7.2 owns subsequent fixes and final regression. Optional items cannot clear a mandatory gate.

| Class | Backlog | Affected feature and user impact | Integrity and privacy risk | Dependency, evidence and next gate |
|---|---|---|---|---|
| Critical release blocker | WATCH-01/02/03, WORKOUT-02 | [P0 Watch Weight and Reps freeze](bugs/WATCH_SET_EDIT_FREEZE.md) prevents reliable set logging | Interrupted or repeated set entry | Three build 18 allocation aborts confirmed on Series 8. Owner confirmed normal editing on build 20. No new crash reports. Complete [W01–W30](testing/WATCH_SET_EDIT_REGRESSION.md) including long session before clearance |
| Critical release blocker | DATA-02, QA-01, WORKOUT-01 | Historical install, startup and deletion across restart | Possible missing exercise link after restart, upgrade loss or orphaned drafts | Investigate intermittent DeletionTests.swift line 62 with seeded Push Day and saved object IDs before signoff. Owner must provide earliest supported distributed binary, exact schema and sanitized pre-upgrade store with sidecars, defaults, media, custom IDs and grants. Compare before and after interrupted and repeated upgrades in A and M7.2 |
| Critical release blocker | DATA-01/03/04, PRIVACY-02 | Edits, linked removal, restore and retention | Lost records, stale private copies or duplicate links | M7.1 DEVICE-07, WATCH-DEVICE-06, M6-D08 and M7-D04 with protected files locked. Scope complete erasure across recovery copies and journal before promising it |
| Critical release blocker | MEDIA-01/04, ACH-01 | Shipped images, badges, avatars, icons, notices and AI provenance | Unauthorized distribution and misleading attribution. No database impact | Rights owner must produce per-file source, terms and approvals matching hashes, resolve LTX evidence, approve or withhold assets before release |
| Mandatory acceptance requirement | MEDIA-02, EXERCISE-02/03, PLAN-03 | Motion, catalogue and seeded upgrades | Wrong demonstration or prescription | Human motion review, fallback verification, collision and alias ledger in H and A. Missing takes remain tracked separately |
| Critical release blocker | PRIVACY-01, SECURITY-01, RELEASE-01 | Privacy declaration, support, diagnostic and network behavior | Undisclosed processing or sensitive output | Release reviewer must approve actual archive report, external provider retention, permission wording, logs, policy and App Store answers. Owner supplies public contacts and URLs |
| Mandatory acceptance requirement | CORE-01, WORKOUT-01/02/04, WATCH-01/02/03 | Draft recovery, compact input, reconnection, haptics, battery | Lost or repeated edits, exposed notifications | Physical phone and paired Series 8, extended interruption and replay logs, memory graph and charge comparison in D–F and O |
| Mandatory acceptance requirement | HEALTH-01/02/03 | Permissions and measured energy | Duplicated, missing or misattributed sensitive records | Authorized synthetic live Health fixtures in G. Check denied, revoked and partial access, uncertain finish and linked removal |
| Mandatory acceptance requirement | WIDGET-01, UI-02, PERF-01 | Lock Screen, Island, accessibility and large histories | Private previews, stale totals, stalls or inaccessible actions | M7.1 M–O, M6-D11/12, M3-D09 and M5-D10. Physical contrast, VoiceOver, energy and allocation traces |
| Mandatory acceptance requirement | ACH-02/03, ANALYTICS-01/02/03 | XP, historical analytics, reports and private body trends | Duplicate grants, misleading metrics or accidental sharing | M5-D02/03/07, M6-D01/07 and M6 criteria 20, 22 and 34. Validate ledgers, private previews, units and upgrades |
| Mandatory acceptance requirement | IMPORT-01/02, DATA-04 | Advertised v1, legacy and backup support | Older files rejected or fields altered | M6 criterion 28 still not run for full matrix. Obtain representative approved exports and consumers. Test M6-D08/09 and round trips before claiming compatibility |
| Nonblocking known limitation | ANALYTICS-01/02/03, WORKOUT-07 | Missing historical provenance, speed, within-set sides and tracking snapshots | M6 criterion 6 remains blocked. Never infer missing values | Keep exclusions and disclose limits. Future schema requires DATA-02 evidence. Misleading supported calculations would block release |
| Owner decision required | WORKOUT-07, MEDIA-02 | Standing Hamstring Hinge and missing demos | Wrong tracking or instruction | Obtain movement definition before TRACK-20 and review which missing variants must ship. Keep accessible fallback |
| Optional future enhancement | WORKOUT-06, IMPORT-02 | Active substitution and additional third-party formats | No current acceptance inferred | Retain existing backlog and require design approval before expanding supported scope |
| Critical release blocker | QA-01, RELEASE-01 | Final candidate and distribution | Undetected regression or unintended packaged content | M7.2 reproducible signed candidate, complete regression, resolved failures, all required manual evidence and review. M8 requires separate approval for metadata, screenshots and distribution |

## Stabilization amendment

Keep the first critical blocker open. [Investigation and test ledger](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md) distinguish the untraced original failure from missing inferred inverses and two crashes observed in parallel host diagnostics. Reject a candidate with any missing graph edge, duplicate completion, failed migration or interrupted test run. Require separate schema and relationship evidence before durability signoff. Retain every dependency above including the independent AI Generator boundary. Permission wording and attendance error handling changed, physical privacy, performance and historical proof remain outstanding.

## M7-P0 persistence · 28 December 2026

Preserve the entire register. Data integrity remains critical. Require a traced failing graph, evidence-supported correction and successful verification before accepting history, restore or paired completion. [Verified post-stabilization recovery](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p0-post-stabilization-receipt--28-december-2026). [Failure evidence and 140-test regression](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p0-critical-persistence-amendment). No new production correction. Public release blocked.

## M7-P0.1 forensic review · 29 December 2026

The first critical blocker now includes durable evidence of split session links under historical scheduling. Require controlled registration evidence and separate approval before writable compatibility work. No change to the remaining register. [Capture, ledger and limits](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p01-failure-capture). [Preservation receipt](FITSYNC_M7_IMPLEMENTATION_REPORT.md#m7-p01-preservation-receipt--28-december-2026). Public release remains blocked.

## M7-P0.2 schema registration · 29 December 2026

Production exposure unresolved. Split-schema synthetic inputs lost parent-only links under production registration. Require cold first-access evidence and historical compatibility fixtures. No supported repair verified. Criteria 9 and 10 and public release remain blocked. [Forensic findings, configuration matrix and execution ledger](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p02-schema-and-relationship-registration).

## M7-P0.3 · 29 December 2026

CORE-01 and QA-01 remain open. Five healthy order controls cannot establish failing process order or historical preservation. Require the [missing trace and matched historical evidence](FITSYNC_M7_PERSISTENCE_INVESTIGATION.md#m7-p03--29-december-2026). [Owner sequence](FITSYNC_M7_1_MANUAL_VERIFICATION_GUIDE.md#owner-sequence-for-m7-p03--29-december-2026) separates independent work from blocked verdicts. No release gate closed.

## M7.1 owner testing · 29 December 2026

Independent testing authorized. No release gate closed. No isolated paired QA identity verified. Hold physical installation on existing devices and personal Health access. See [environment requirements](FITSYNC_M7_1_MANUAL_VERIFICATION_GUIDE.md#environment-and-recording) and [defect register](FITSYNC_MASTER_BACKLOG.md#m71-defect-register).

Criteria 9 and 10, root cause, first access evidence, migration, directional ID preservation, paired completion and restore remain open. Retain measurement provenance, independent speed, separate within-set left/right values, historical tracking snapshots, active substitution, hinge clarification (TRACK-20 blocked), media rights, missing demonstrations, motion approval, external formats, physical devices, live HealthKit, accessibility, performance and battery acceptance.
