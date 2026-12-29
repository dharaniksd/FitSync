# Validate exercise media

From the repository root use Python 3.9 or newer with Pillow, curl for network mode, and Xcode with Swift Testing for app checks.

```sh
python3 -B scripts/validate_library.py
sh DesignSystemTests/run-registry.sh
python3 -B scripts/test_media_inventory.py
python3 -B scripts/test_audit_exercise_media.py
python3 -B scripts/audit_exercise_media.py
python3 -B scripts/audit_exercise_media.py --network
```

The default audit reads the working tree without changing reports or contacting external services. It reconciles seed tuples, redirects, canonical UUIDs, alias-based filenames, the existing manifest, legacy mapping, exclusions and anatomy assets. It decodes GIF frames and checks changing pixels, duration, file integrity, checksums and duplicates. It reports missing source or license evidence, shared video IDs, retired files and empty variant slots. Known gaps are informational. Lost previously mapped assets, decoding failures, invalid mappings, malformed source URLs and checksum changes fail validation. Investigate errors before refreshing any owner manifest.

Network mode contacts the seeded image hosts and YouTube metadata, thumbnail and watch pages, including excluded historical pairs. It prints evidence without saving videos. Timeouts, access challenges, redirects, unexpected responses and missing metadata require review. Compare explicit player errors against oEmbed and preview results. Repeat failed image probes independently. A successful player response cannot certify footage. Do not automatically change exclusions based on network output.

The CSV is a dated review snapshot. Preserve its original evidence. For changes, compare fresh output by canonical ID and exact value, review full motion and stills separately, then update the ledger and ReviewedMedia pairs together. Use ExerciseRegistry for identity and the existing approved delivery process for new media. Keep the two registry gates green before library updates.

Build in Xcode. On a disposable store check Tennis with the excluded ID, a repeated permitted ID and the old GIF. Verify the court photo, one permitted link and unchanged saved rows. Check Ski Erg and Rowing Machine separately. Exercise malformed URLs, offline launch, thumbnail failure, Safari return, Reduce Motion, both diagram sides and session preview. Compare history IDs and relationships on a disposable fixture before and after launch. Check Watch sync separately on paired devices.
