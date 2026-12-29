#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/Sources/WatchState" "$work/Tests/WatchTests"
sed -e 's/^#if os(iOS) || os(watchOS)/#if true/' -e 's/^#if os(watchOS) || os(iOS)/#if true/' -e 's/^    #if os(iOS) || os(watchOS)/    #if true/' FitSyncShared/TrainingSnapshot.swift > "$work/Sources/WatchState/TrainingSnapshot.swift"
sed -n '/^enum WeightUnit:/,/^}$/p' FitSync/Helpers/UserSettings.swift >> "$work/Sources/WatchState/TrainingSnapshot.swift"
# Exercise the real journal and delivery logic without linking device frameworks.
{
    cat DesignSystemTests/WatchTransportFixture.swift
    echo '@MainActor'
    sed -n '/^@Observable$/,/^    nonisolated func session(/p' "FitSyncWatch Watch App/FitSyncWatchApp.swift" | sed -e '$d' -e 's/UserDefaults.standard/fixtureDefaults/g'
    echo '}'
} > "$work/Sources/WatchState/Receiver.swift"
{
    cat DesignSystemTests/WatchHealthFixture.swift
    sed -n '/^@MainActor @Observable$/,/^}$/p' "FitSyncWatch Watch App/WatchHealthWorkout.swift" | sed 's/UserDefaults.standard/fixtureDefaults/g'
} > "$work/Sources/WatchState/Health.swift"
cp DesignSystemTests/WatchStateTests.swift "$work/Tests/WatchTests/"
cat > "$work/Package.swift" <<'PACKAGE'
// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "WatchState", platforms: [.macOS(.v14)], targets: [
    .target(name: "WatchState"), .testTarget(name: "WatchTests", dependencies: ["WatchState"])
])
PACKAGE
export CLANG_MODULE_CACHE_PATH="$work/cache"
swift test --package-path "$work" --disable-sandbox --cache-path "$work/cache" --config-path "$work/config" --security-path "$work/security"
