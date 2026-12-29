# Exercise media audit · 29 December 2026

All 339 canonical exercises received an inventory and structural review. Semantic review remains open. [Per-reference evidence](EXERCISE_MEDIA_AUDIT.csv) describes the original state and the resolution separately.

## Scope and counts

The working tree started at aef78bb with 351 status entries including staged and unstaged owner work. The audit used that working copy. ExerciseRegistry defines 118 legacy identities. SeedData skips seven redirects among 125 tuples. WorkoutLibrary.json adds 221 movements. The registry checks found no conflicting canonical IDs. Templates, plans, tracking and exchange fixtures are consumers of exercise identity. Neither the historical GIF mapping nor generator jobs are extra exercises.

| Original source | References | Findings |
| --- | ---: | --- |
| YouTube | 101 | 77 IDs. 24 unavailable links, 12 conflicting tutorials, 65 unverified |
| Derived YouTube previews | 101 | 77 decoded references, 24 HTTP 404 responses |
| Unsplash stills | 101 | 41 URLs. 93 decoded references, 64 conflicts, eight repeated 404s, eight illustrative matches, 21 open |
| Hosted GIFs | 101 | All matched local SHA-256. 33 conflicts |
| Active bundle | 326 | 211 male and 115 female. No identical active binaries |
| Retired bundle | 16 | Outside canonical resolution, preserved |
| Anatomy | 39 PNGs and 339 computed maps | All files decoded. Five legacy secondary mappings corrected |
| Missing variant slots | 352 | 128 male and 224 female. 128 exercises lack both variants |

The 1,476 CSV rows comprise 730 original exercise media references including previews, 352 vacant slots, 16 retired files, 39 shared PNGs and 339 computed maps. Blank exercise IDs indicate shared or unmapped files only. 241 image references include the PNGs. 450 physical GIFs were decoded across the bundle and legacy directory, including seven legacy copies for skipped redirects. Hosted copies are counted once in the CSV.

Sixteen video IDs occur on 40 exercises, or 24 uses beyond the first. Photos have 60 extra uses across 27 shared URLs. Hosted GIFs have 13 extra uses by digest. These counts overlap content findings. Reuse does not establish a duplicate within one exercise. No identical active exercise and video pair was repeated in the source.

## Evidence and limitations

Two network passes returned 59 player OK and 18 explicit unavailable results with matching oEmbed failures. No watch redirects were observed. The host did not distinguish deletion from privacy or region restrictions. Titles and preview images identified conflicting tutorials. No video footage was downloaded or played. No video earned semantic approval. Regional, account, age and device playback remain untested. HTTP failure alone was inconclusive for video. Three distinct photo paths returned 404 repeatedly.

All GIF frames were decoded and checked for changing pixels. First and midpoint frames were visually screened, with additional frames for selected movements. The two-frame legacy files were compared with the hosted payloads. No corrupt or static files surfaced. Sampled images cannot establish continuous movement quality. Photo and diagram contact sheets supported visual triage. Eight photo matches indicate activity relevance only, without rights clearance or technique endorsement.

The supplied new-missed-exercise-gifs inventory matched [the owner ledger](ExerciseGIFAudit.csv) by digest and multiplicity, including 55 loose files and 68 entries in 14 ZIPs, 108 unique takes. The existing reconciliation lists 96 integrated takes. Other sibling workout batches and muscle artwork were inventoried by path, without exhaustive review of every external source. No new take was approved.

The app uses SwiftData ExerciseMedia, Documents/FitSyncMedia, cached remote images, the ExerciseGIFs folder, provenance.json, generated thumbnails, ExerciseAnimationView fallback illustrations, MuscleFigure and muscle ID tables. Exercise details and session guides share demonstrations. The Watch target has no equivalent instructional gallery. Private stores, user uploads, caches and synchronized history were outside the repository audit.
