# FitSync nepo TestFlight deployment

Run from the repository root on macOS with full Xcode selected, the iOS and watchOS SDKs installed, Python 3.9 or newer, and Git. Use the existing Apple Developer account in Xcode Settings → Accounts. The account needs access to the FitSync team, signing resources and App Store Connect uploads. Unlock the login Keychain before starting. No passwords, tokens or private keys belong in this repository or command line.

## Rehearse

```sh
scripts/deploy-testflight.sh --dry-run
```

The rehearsal runs both Swift Testing suites, cleans a dedicated build directory, archives the Release scheme for generic iOS including the Watch app and widget, and exports a local App Store Connect IPA. It uses the next build number as an Xcode override. It writes logs and artifacts, leaves the project version unchanged, skips provisioning updates and never uploads. Local signing identities and cached development and distribution profiles are required. Apple’s server-side upload checks only run during a live deployment.

## Upload to TestFlight

Review the working tree, including uncommitted changes, since Xcode builds local files. Check that the local build number is at least the latest build in App Store Connect for the same marketing version. Coordinate across machines to avoid duplicate numbers.

```sh
scripts/deploy-testflight.sh
```

Both modes check the signatures, bundle IDs, companion relationship, versions, team, profile expiry and signing certificates in the archive and local export. The live run permits Xcode’s automatic provisioning updates. After local checks pass, it records the increment in all six Debug and Release settings and asks Xcode to validate and upload the archive. Xcode’s automatic build renumbering is disabled. Commit the updated project file to share the new number.

The script never submits a production release. The upload allows internal and external TestFlight testing. Check processing in App Store Connect → FitSync → TestFlight, review the notes, and manage tester groups there. External distribution may require Beta App Review. Existing automatic tester distribution settings still apply.

## Notes, logs and recovery

Each invocation prints a private timestamped directory under `~/Library/Logs/FitSync/TestFlight`. Set `FITSYNC_DEPLOY_DIR` to choose a different parent outside the repository. Keep logs and signed artifacts private. Remove old run directories when no longer needed, as they include DerivedData, the archive and unpacked IPA.

- `deploy.log` contains the revision, stages, test output, Xcode output and signing checks. A nonzero exit stops the workflow. Review the failed stage before retrying.
- `WhatToTest.txt` is a local draft based on five recent app commits and tracked Swift edits. Set `NOTES_SINCE` to a previous release commit or tag to select a range, for example `NOTES_SINCE=HEAD~2 scripts/deploy-testflight.sh --dry-run`. Review for internal details and paste the edited draft into TestFlight.
- If signing fails, check Xcode account access, certificates and profiles for all three targets. Refresh local profiles in Xcode before repeating a rehearsal.
- A failed or interrupted upload retains the increment because Apple may already have received the package. Check TestFlight before retrying. Another live run increments again.
- A lock prevents simultaneous runs in this checkout. After a forced termination, confirm no deployment is running before removing the empty lock directory with `rmdir "$(git rev-parse --git-path fitsync-deploy.lock)"`.

The companion helper `scripts/testflight.py` expects the current three targets, two configurations per target, one team, and synchronized integer build numbers. Review it when adding targets or changing how Xcode stores versions.
