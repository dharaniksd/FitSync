#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/Sources/Library" "$work/Tests/LibraryTests"
for model in Exercise ExerciseMedia SessionExercise SetEntry WorkoutSession WorkoutPlan DefaultPlansBuilder WorkoutTemplate TemplateItem; do
    cp "FitSync/Models/$model.swift" "$work/Sources/Library/"
done
cp FitSync/SeedData.swift "$work/Sources/Library/"
cp AwardTests/DeletionTests.swift "$work/Tests/LibraryTests/"
cat > "$work/Package.swift" <<'PACKAGE'
// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "Library", platforms: [.macOS(.v15)], targets: [
    .target(name: "Library"), .testTarget(name: "LibraryTests", dependencies: ["Library"])
])
PACKAGE
export CLANG_MODULE_CACHE_PATH="$work/cache"
swift test --package-path "$work" --disable-sandbox --cache-path "$work/cache" --config-path "$work/config" --security-path "$work/security"
