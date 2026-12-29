#!/bin/sh
set -eu
umask 077
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/Sources/Library" "$work/Tests/LibraryTests"
for model in Exercise ExerciseMedia SessionExercise SetEntry WorkoutSession WorkoutPlan DefaultPlansBuilder WorkoutTemplate TemplateItem PersonalRecord AttendanceRecord; do
    cp "FitSync/Models/$model.swift" "$work/Sources/Library/"
done
# Keep interval and export receipts inside the disposable fixture directory.
export TMPDIR="$work/"
sed -i '' 's/URL.applicationSupportDirectory.appendingPathComponent("intervals-/URL.temporaryDirectory.appendingPathComponent("intervals-/' "$work/Sources/Library/WorkoutSession.swift"
export FITSYNC_TRACKING="$PWD/FitSync/WorkoutLibrary.json"
cp FitSync/Helpers/FitExchange.swift FitSync/Helpers/ExchangeStore.swift FitSync/SeedData.swift "$work/Sources/Library/"
sed '/^struct AchievementDefinition/,$d' FitSync/Models/WorkoutGoal.swift > "$work/Sources/Library/Goals.swift"
cp FitSync/Helpers/AppLogger.swift FitSync/Helpers/CalorieBurnCalculator.swift "$work/Sources/Library/"
cp AwardTests/M1Tests.swift AwardTests/DeletionTests.swift "$work/Tests/LibraryTests/"
# Compile the app's registration order without opening its default store.
{
    echo 'func launchSchema() -> Schema {'
    sed -n '/^        let schema = Schema(\[/,/^        \])/p' FitSync/FitSyncApp.swift
    echo '    return schema'
    echo '}'
} >> "$work/Tests/LibraryTests/M1Tests.swift"
# Compile the production installer and filters with the repository catalogue in the disposable store.
sed -e '/^struct LibraryPreferences/,$d' -e 's/Bundle.main.url(forResource: "WorkoutLibrary", withExtension: "json")/ProcessInfo.processInfo.environment["FITSYNC_TRACKING"].map({ URL(fileURLWithPath: $0) })/' FitSync/WorkoutLibrary.swift > "$work/Sources/Library/BundledLibrary.swift"
sed '/^struct ExercisePreferences/,$d' FitSync/Views/Exercises/ExercisesView.swift > "$work/Sources/Library/ExerciseFilter.swift"
cp AwardTests/M4Tests.swift "$work/Tests/LibraryTests/"
cat > "$work/Sources/Library/TestSupport.swift" <<'SUPPORT'
import Foundation
import SwiftData

struct FitnessProfile {
    struct MeasurementEntry: Codable {
        let date: Date?
        let heightCm: Double?
        let weightKg: Double?
        let fat: Double?
    }
    let goal = FitnessGoal.overallFitness
    let experience = ExpertiseLevel.beginner
    let sessionMinutes = 45
    let equipment: [WeightUnit] = []
    let limitations = "private-limitation"
    let heightCm: Double? = 177
    let bodyFatPercent: Double? = 23
    let measurements: [MeasurementEntry]? = nil
}
struct UserSettings {
    static let shared = UserSettings()
    let profile: FitnessProfile? = FitnessProfile()
    let currentKg: Double? = 75
    let weightUnit = WeightUnit.kg
}

enum HealthOptions {
    static let export = false
    static func enabled(_ key: String, default fallback: Bool = true) -> Bool { fallback }
}
struct HealthKitManager {
    static let shared = HealthKitManager()
    let isAuthorized = false
    let mirror: Bool? = nil
}
SUPPORT
# Compile the actual production transitions without SwiftUI or device services.
{
    sed -n '/^enum PlateCalculator {/,/^}/p' FitSync/Views/Session/PlateCalculatorView.swift
    sed -n '/^enum WeightUnit:/,/^}/p' FitSync/Helpers/UserSettings.swift
    echo '@MainActor'
    sed -n '/^enum SmartLogging {/,/^}/p; /^enum SetInput {/,/^}/p' FitSync/Views/Session/ActiveSessionView.swift
    sed -n '/^private struct PhaseThreeDay {/,/^}/p' FitSync/Views/Today/TodayView.swift | sed 's/^private struct/struct/'
    echo '@MainActor struct QuickFixture { let context: ModelContext'
    sed -n '/^    private func populate(_ session: WorkoutSession, from day:/,/^    }$/p' FitSync/Views/Today/TodayView.swift | sed 's/private func/func/'
    echo '}'
    for spec in 'WorkoutLog Session/ActiveSessionView' 'TemplateWorkout Today/TodayView' 'PlannedWorkout Plans/PlanWorkoutLogView'; do
        echo '@MainActor'
        sed -n "/^enum ${spec%% *} {/,/^}/p" "FitSync/Views/${spec#* }.swift"
    done
} >> "$work/Sources/Library/TestSupport.swift"
# Exercise the real archive actor against synthetic SwiftData, with local test resources.
cp FitSync/AwardEngine.swift "$work/Sources/Library/"
cp FitSync/Helpers/ExchangePrompt.swift FitSync/Helpers/WorkoutDataExporter.swift "$work/Sources/Library/"
{
    sed -n '/^struct ProgressPeriod {/,/^}/p' FitSync/Views/ProgressChartsView.swift
    sed -n '/^extension WorkoutPlan {/,/^}/p' FitSync/WorkoutLibrary.swift
    sed -n '/^enum WorkoutCategory:/,/^    var activity:/ { /^    var activity:/!p; }; /^    static func classify(/,/^}/p' FitSyncShared/WorkoutCategory.swift
    echo '@MainActor enum SyntheticHealth {'
    sed -n '/^    static func canWrite(/,/^    }$/p' FitSync/Helpers/HealthKitManager.swift
    sed -n '/^    static func overlaps(/,/^    }$/p; /^    struct Activity {/,/^    }$/p; /^    static func attach(_ workout: Activity,/,/^    }$/p' FitSync/Helpers/HealthKitManager.swift
    echo '}'
} >> "$work/Sources/Library/TestSupport.swift"
# Inject only the transport and final disk failure into temporary source copies.
sed -e 's/configuration: .ephemeral/configuration: LocalPlanStub.configuration/' FitSync/Helpers/ImportManager.swift > "$work/Sources/Library/ImportManager.swift"
sed -i '' '/^        try context.save()$/i\
        if RestoreFault.enabled { throw CocoaError(.fileWriteOutOfSpace) }
' "$work/Sources/Library/WorkoutDataExporter.swift"
cat >> "$work/Sources/Library/TestSupport.swift" <<'FIXTURES'

enum RestoreFault {
    @TaskLocal static var enabled = false
}

final class LocalPlanStub: URLProtocol, @unchecked Sendable {
    static var configuration: URLSessionConfiguration {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [LocalPlanStub.self]
        return config
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        guard let url = request.url else { return }
        let scenario = url.lastPathComponent
        var headers = [String: String]()
        if scenario == "oversize" { headers["Content-Length"] = "4194305" }
        if scenario == "redirect" { headers["Location"] = "https://example.invalid/valid" }
        guard let response = HTTPURLResponse(url: url, statusCode: scenario == "redirect" ? 302 : 200,
                                             httpVersion: "HTTP/1.1", headerFields: headers) else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        let body = scenario == "unknown" ? #"{"version":99,"title":"Plan","exercises":[{"name":"Bench"}]}"# :
            #"{"title":"Plan","exercises":[{"name":"Bench","defaultSets":3,"defaultReps":8}]}"#
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}
FIXTURES
cp AwardTests/M6Tests.swift AwardTests/M7Tests.swift "$work/Tests/LibraryTests/"
cp AwardTests/M5Tests.swift "$work/Tests/LibraryTests/"
export GYM_RESOURCES="$PWD/FitSync"
sed -e '/^@Observable @MainActor/,$d' -e 's/Bundle.main.url(forResource: name, withExtension: "json")/ProcessInfo.processInfo.environment["GYM_RESOURCES"].map({ URL(fileURLWithPath: $0).appendingPathComponent(name + ".json") })/' FitSync/AwardStore.swift > "$work/Sources/Library/AwardStore.swift"
sed -n '/^struct WeightDataPoint:/,/^}/p' FitSync/Helpers/HealthKitManager.swift >> "$work/Sources/Library/TestSupport.swift"
sed -n '/^private nonisolated struct StoreBackup/,$p' FitSync/FitSyncApp.swift | sed 's/private nonisolated struct StoreBackup/struct StoreBackup/' >> "$work/Sources/Library/TestSupport.swift"
cat > "$work/Package.swift" <<'PACKAGE'
// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "Library", platforms: [.macOS(.v15)], targets: [
    .target(name: "Library"), .testTarget(name: "LibraryTests", dependencies: ["Library"])
])
PACKAGE
export CLANG_MODULE_CACHE_PATH="$work/cache"
# Reuse one build but launch a fresh test process for each repetition.
runs=${FITSYNC_TEST_RUNS:-1}
case "$runs" in
    ''|*[!0-9]*) echo "Expected 1 to 100 runs" >&2; exit 2 ;;
esac
[ "$runs" -ge 1 ] && [ "$runs" -le 100 ] || exit 2
# Instrument only the temporary host package. Keep the app sources and schema intact.
cp AwardTests/StoreTrace.swift "$work/Sources/Library/"
sed -i '' 's/try context.save()/try context.tracedSave()/g' \
    "$work/Sources/Library/WorkoutTemplate.swift" "$work/Sources/Library/WorkoutDataExporter.swift"
python3 -B AwardTests/capture_persistence.py "$work" "$runs" "$@"
