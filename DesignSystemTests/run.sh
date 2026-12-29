#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/Sources/Palette" "$work/Tests/PaletteTests"
cp FitSync/DesignSystem/PerformancePalette.swift "$work/Sources/Palette/"
cp DesignSystemTests/PaletteTests.swift "$work/Tests/PaletteTests/"
cat > "$work/Package.swift" <<'PACKAGE'
// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "Palette", platforms: [.macOS(.v14)], targets: [
    .target(name: "Palette"), .testTarget(name: "PaletteTests", dependencies: ["Palette"])
])
PACKAGE
export CLANG_MODULE_CACHE_PATH="$work/cache"
swift test --package-path "$work" --disable-sandbox --cache-path "$work/cache" --config-path "$work/config" --security-path "$work/security"
