#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export GYM_RESOURCES="$PWD/FitSync"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/Sources/Awards" "$work/Tests/AwardsTests"
cp FitSync/AwardEngine.swift "$work/Sources/Awards/"
cp AwardTests/AwardTests.swift "$work/Tests/AwardsTests/"
cat > "$work/Package.swift" <<'PACKAGE'
// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "Awards", platforms: [.macOS(.v14)], targets: [
    .target(name: "Awards"), .testTarget(name: "AwardsTests", dependencies: ["Awards"])
])
PACKAGE
export CLANG_MODULE_CACHE_PATH="$work/cache"
swift test --package-path "$work" --disable-sandbox --cache-path "$work/cache" --config-path "$work/config" --security-path "$work/security"
