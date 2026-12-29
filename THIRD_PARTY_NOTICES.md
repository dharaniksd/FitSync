# Third-party notices

- The exercise GIF generator references [Free Exercise DB](https://github.com/yuhonas/free-exercise-db) by yuhonas and contributors. The generator uses Pillow. Its source URLs alone do not establish the provenance or redistribution rights of each bundled GIF. Verify each asset against its original source before publication.
- Exercise previews can reference YouTube videos and thumbnails. Rights remain with the respective owners. FitSync grants no license to copy external videos.
- Apple frameworks, platform names and SF Symbols are subject to Apple’s applicable terms. Apple, iPhone and Apple Watch are trademarks of Apple Inc.

The [software license](LICENSE) and [asset terms](ASSET_LICENSE.md) do not replace third-party licenses. Preserve any applicable attribution and notices when redistributing material.

## LTX Video verification

LTX Video (Lightricks) is pending verification. The repository does not identify a checkpoint, version, or corresponding shipped outputs. Before attributing any asset to LTX Video, match the original generation record to the distributed file and check the license and attribution requirements for that exact checkpoint.

## Demonstration records

FitSync/ExerciseGIFs/provenance.json maps exact asset keys to reviewed records. Use `bundled:<filename including extension>`, `remoteImage:<exact URL>`, or `youtubeVideo:<video ID>`. Record `classification` (aiGenerated, manuallyCreated, licensed, or unknown) and set `isVerified` to true only after checking the asset against its source. Prompts and renderer names alone are insufficient. Recheck records when replacing files.

For licensed AI output use aiGenerated with separate licenseIdentifier and attribution fields. Optional generationMethod, toolName, modelVersion and sourceURL fields document the evidence. Keep the manifest empty until evidence is available.
