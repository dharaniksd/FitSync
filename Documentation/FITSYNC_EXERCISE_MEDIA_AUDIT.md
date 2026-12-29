# M4 exercise media audit · 28 December 2026

The [slot inventory](FITSYNC_EXERCISE_MEDIA_MANIFEST.csv) joins the M2 matrix, runtime filename convention, [source ledger](ExerciseGIFAudit.csv), exact provenance and actual bundle. The source ledger remains authoritative for alternate and rejected takes. Technical validity means decodable, animated, expected checksum and mapped to a canonical slot. It conveys neither movement approval nor redistribution rights.

| Measurement | Result |
| --- | --- |
| Distinct canonical exercises | 339 |
| Male and female available | 115 |
| Male only | 96 |
| Female only | 0 |
| Neither | 128 |
| Mapped GIFs | 326, totaling 195,363,704 bytes |
| Physical GIFs | 342, totaling 200,529,730 bytes before and after |
| Retired stems | 16, including six redundant copies by SHA-256. Zero duplicate active mappings |
| Unfilled slots | 128 male and 224 female |
| Corrupt animated files | 0 |
| New or replaced GIFs and videos | 0 |
| Confirmed AI | 10 mapped, confirmed by Batch 13 and 14 README records |
| Unknown | 316 mapped plus 16 retired files. Zero confirmed licensed or manual |
| Final movement review | 326 mapped pending, 16 retired excluded from playback mapping |
| Per-file rights evidence pending | 342 packaged files |

The supplied new-missed-exercise-gifs directory contained 55 loose GIFs and 68 archive GIFs across 14 ZIPs. All 123 SHA-256 values including multiplicity match the previous review. No archive was extracted. One unrelated package was not executed. Of 108 distinct takes, 96 approved integration copies are already present, one alternate was superseded, one unmatched and ten uncertain. Seven missing exercises have a possible take on hold. Zero additional valid approved takes were found. See [visual findings](ExerciseGIFIntegrationReport.md#visual-review) for the five previously corrected filenames and individual reasons. The matching bytes allow reuse of that sampled review. No new motion sign-off was performed.

The iOS source tree has 188 PNGs and no MP4, MOV, WebP or JPEG files. Asset catalog artwork and anatomical overlays are separate from demonstrations. The ExerciseGIFs folder resource packages one set. Rows derive stills at runtime. ExerciseMedia also supports user-local photos, cached remote images and optional YouTube IDs. Those are store-specific, excluded from guaranteed offline coverage. No personal cache or database was opened. No exercise GIFs were present in the built watchOS app.

| Sample | GIF bytes | Pixels | Frames | ms | Approximate full RGBA bytes |
| --- | --- | --- | --- | --- | --- |
| Bench Press male | 476410 | 440 × 440 | 8 | 4000 | 6195200 |
| Goblet Squat male | 378533 | 440 × 440 | 36 | 2400 | 27878400 |
| High Plank male | 370928 | 440 × 440 | 63 | 4200 | 48787200 |

The final column is width × height × 4 × frames, excluding allocator and decoder overhead. A single 144 × 144 RGBA row image is at most 82,944 pixel bytes. These are estimates, not measured process memory. Previously the thumbnail loop appended every frame. It now returns the first successful still. Full presentations still decode whole animations. UIImage spreads the total duration over frames, so irregular timing needs human review. Detached decoding can finish after cancellation. URLSession's existing cache remains in use. No decoded library cache was introduced.

No bundled video comparator was available. ffmpeg, PyAV, OpenCV and imageio-ffmpeg were unavailable. Apple's avconvert could not read benchpress-male.gif with PresetHighestQuality. No conversion or MP4 size claim. Existing YouTube playback requires connectivity. Release requires rights review or explicit exclusion and another fallback test. See [intake guide](FITSYNC_MEDIA_INTEGRATION_GUIDE.md).
