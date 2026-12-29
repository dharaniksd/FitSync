#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
python3 -B scripts/validate_library.py
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/Sources/Registry" "$work/Tests/RegistryTests"
# Exercise resolution depends on SwiftData. Run those checks in RegistryCheck.swift.
{
    echo 'import Foundation'
    sed -n '/^enum ExerciseRegistry {/,/^    static func resolve(/p' FitSync/Models/Exercise.swift | sed '$d'
    echo '}'
} > "$work/Sources/Registry/Registry.swift"
sed -n '/^struct MediaProvenance:/,$p' FitSync/Models/ExerciseMedia.swift >> "$work/Sources/Registry/Registry.swift"
cp FitSync/Helpers/YouTubeHelper.swift "$work/Sources/Registry/"
cp DesignSystemTests/MediaProvenanceTests.swift DesignSystemTests/LibraryRegistryTests.swift "$work/Tests/RegistryTests/"
cat > "$work/Package.swift" <<'PACKAGE'
// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "Registry", platforms: [.macOS(.v14)], targets: [
    .target(name: "Registry"), .testTarget(name: "RegistryTests", dependencies: ["Registry"])
])
PACKAGE
export CLANG_MODULE_CACHE_PATH="$work/cache"
swift test --package-path "$work" --disable-sandbox --cache-path "$work/cache" --config-path "$work/config" --security-path "$work/security"
