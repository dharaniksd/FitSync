# FitSync media intake v1

Use the repository root. The M2 matrix and ExerciseRegistry define identity. Run the following with Python 3 and the existing Pillow installation.

```sh
python3 -B scripts/validate_library.py
sh DesignSystemTests/run-registry.sh
python3 -B scripts/media_inventory.py --external ../gym-workouts-images/new-missed-exercise-gifs
python3 -B scripts/test_media_inventory.py
python3 -B scripts/validate_gifs.py
```

The external switch compares all loose and archived GIF checksums against the historical source ledger before writing reports. Any change requires review. Omit it for a repository-only refresh. The output [generator queue](FITSYNC_AI_GENERATOR_MANIFEST.json) contains missing male slots only. Priority 1 has existing template or plan references, priority 2 has none. Hold means inspect an existing take or obtain the Standing Hamstring Hinge decision first. Never submit hold rows automatically. Instructions are catalogue cues for human review. Unknown cameras and prompts stay unspecified. Do not infer approvals from names. Female generation is deferred.

Use UUID for assignment. Resolve reviewed aliases once, lowercase and strip punctuation from the canonical name, retain the inclinetreadmill exception, append -male.gif or -female.gif. Do not replace originals. Preserve prior source spelling and archive member in ExerciseGIFAudit.csv. Compare representative beginning, intermediate and ending frames, implements, laterality, muscle overlays, avatar, camera, motion, seam and any apparent watermark against the approved movement. Reject unclear takes. No paid service, model download or generator execution is part of this process.

## Return contract

Place one JSON record beside its GIF in a private review directory. Required example structure with placeholder values follows.

```json
{"schemaVersion":1,"id":"canonical UUID","filename":"canonicalstem-male.gif","format":"gif","width":440,"height":440,"frame_count":30,"duration_ms":3000,"source":"aiGenerated","model":"exact checkpoint and version","assetVersion":"1","sha256":"64 lowercase hex characters","validation":"pending review","license":"evidence reference","attribution":"required credit or documented none"}
```

Run `python3 -B scripts/media_inventory.py --delivery /path/to/record.json`. It checks the exact missing slot, GIF signature through Pillow, changing frames, trailer, infinite loop, dimensions, duration, frame count, hash, duplicates and required evidence fields. It never installs. Only GIF is accepted for new bundled loops. Reject other formats pending renderer and packaging tests. Manually created and licensed records use manuallyCreated and licensed. Unknown records are quarantined. Check actual license documents, source ownership, avatar, textures, Blender inputs, model versions including any LTX checkpoint, output conditions and attribution separately. A populated field cannot prove rights. Preserve reviewed records with generation logs outside the distributed app.

After human approval, copy only the approved slot to FitSync/ExerciseGIFs, update the source ledger and exact bundled:filename key in provenance.json, and retain original source and SHA-256. Use aiGenerated and isVerified only with exact evidence. Keep rights independent. Existing verified copies can be restored with the reviewed importer in validate_gifs.py. Regenerate reports, review the diff, rerun all gates and use `python3 -B scripts/validate_gifs.py --bundle /path/to/FitSync.app`. Check the Watch bundle separately. Confirm offline detail, preview, still, VoiceOver, Reduce Motion and disclosure on the selected page. Do not distribute uncleared media.
