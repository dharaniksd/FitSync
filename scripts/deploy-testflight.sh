#!/bin/bash
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."

usage() { echo "Usage: scripts/deploy-testflight.sh [--dry-run]"; }
dry=false
if (( $# > 1 )); then usage; exit 2; fi
case "${1:-}" in
    --dry-run) dry=true ;;
    --help|-h) usage; exit 0 ;;
    "") ;;
    *) usage; exit 2 ;;
esac

base="${FITSYNC_DEPLOY_DIR:-$HOME/Library/Logs/FitSync/TestFlight}"
mkdir -p "$base"
base=$(cd "$base" && pwd)
out=$(mktemp -d "$base/$(date +%Y%m%d-%H%M%S).XXXXXX")
log="$out/deploy.log"
echo "Deployment directory: $out"
lock=$(git rev-parse --git-path fitsync-deploy.lock)
mkdir "$lock" || { echo "Check for another deployment or stale lock: $lock"; exit 1; }
step=preflight
finish() {
    code=$?
    rmdir "$lock" || true
    if (( code )); then
        echo "Failed during $step (exit $code). See $log" | tee -a "$log" >&2
    fi
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
stage() {
    step=$1
    echo "$(date '+%F %T')  $step" | tee -a "$log"
}
run() { "$@" >>"$log" 2>&1; }
helper=scripts/testflight.py
for tool in python3 xcodebuild swift codesign security openssl ditto; do
    command -v "$tool" >/dev/null || { echo "Missing $tool"; exit 1; }
done
metadata=$(python3 "$helper" prepare "$out" 2>>"$log")
read -r version build <<< "$metadata"
stage "Preparing FitSync $version ($build), dry run = $dry"
git rev-parse HEAD >>"$log"
notes="$out/WhatToTest.txt"
if [[ -n ${NOTES_SINCE:-} ]]; then
    ref=$(git rev-parse --verify "${NOTES_SINCE}^{commit}")
    git log --no-merges --format='- %s' "$ref..HEAD" -- FitSync FitSyncWidgets 'FitSyncWatch*' >"$notes"
else
    git log -5 --no-merges --format='- %s' -- FitSync FitSyncWidgets 'FitSyncWatch*' >"$notes"
fi
git diff --name-only HEAD -- FitSync FitSyncWidgets 'FitSyncWatch*' |
    awk '/\.swift$/ { sub(/^.*\//,""); sub(/\.swift$/,""); print "- Check changes in " $0 }' >>"$notes"
if [[ ! -s "$notes" ]]; then echo "Check workout logging and Watch sync." >"$notes"; fi

stage "Award tests"
run sh AwardTests/run.sh
stage "Persistence tests"
run sh AwardTests/run-deletion.sh

# Dry runs use local profiles only. Xcode reads credentials from its account and Keychain.
provision=()
if ! $dry; then
    provision=(-allowProvisioningUpdates)
fi
archive="$out/FitSync.xcarchive"
stage "Clean Release archive"
run xcodebuild -project FitSync.xcodeproj -scheme FitSync -configuration Release \
    -destination generic/platform=iOS -derivedDataPath "$out/DerivedData" \
    -archivePath "$archive" ${provision[@]+"${provision[@]}"} CURRENT_PROJECT_VERSION="$build" clean archive
stage "Archive signing verification"
run python3 "$helper" verify "$archive/Products/Applications" "$build" archive
export_archive() {
    run xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$out/$1.plist" \
        -exportPath "$out/$1" ${provision[@]+"${provision[@]}"}
}
stage "Local App Store Connect export"
export_archive export
stage "Distribution signing verification"
run ditto -xk "$out/export/FitSync.ipa" "$out/check"
run python3 "$helper" verify "$out/check/Payload" "$build" distribution
if $dry; then
    stage "Dry run passed. No project edits or upload."
    exit 0
fi
stage "Recording build $build"
run python3 "$helper" increment "$build"
stage "App Store Connect validation and TestFlight upload"
export_archive upload
stage "Upload succeeded. Check processing in App Store Connect."
