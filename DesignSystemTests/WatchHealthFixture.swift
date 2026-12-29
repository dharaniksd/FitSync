import OSLog
// Minimal HealthKit surface for the macOS Swift Testing package. No device access.
import Foundation
import Observation

protocol HKWorkoutSessionDelegate {}
protocol HKLiveWorkoutBuilderDelegate {}
enum HKWorkoutSessionState { case running, paused, ended, prepared }
enum HKQuantityTypeIdentifier: Hashable { case heartRate, activeEnergyBurned, distanceCycling, distanceWalkingRunning }
enum HKObjectType: Hashable {
    case workout, quantity(HKQuantityTypeIdentifier)
    static func workoutType() -> Self { .workout }
}
typealias HKSampleType = HKObjectType
func HKQuantityType(_ id: HKQuantityTypeIdentifier) -> HKObjectType { .quantity(id) }
enum Permission { case denied, sharingAuthorized }
enum WorkoutCategory: String {
    case strength, cycling, running, walking, hiking
    var activity: Self { self }
    var activityType: Self { self }
    var configuration: Self { self }
}
let HKMetadataKeyExternalUUID = "uuid"
let HKMetadataKeySyncIdentifier = "sync"
let HKMetadataKeySyncVersion = "version"

@MainActor final class HKHealthStore {
    static var available = true
    static var permission = Permission.sharingAuthorized
    static var failStart = false
    static var recoverable: HKWorkoutSession?
    static func isHealthDataAvailable() -> Bool { available }
    func recoverActiveWorkoutSession() async throws -> HKWorkoutSession? { Self.recoverable }
    func requestAuthorization(toShare: Set<HKSampleType>, read: Set<HKObjectType>) async throws {}
    func authorizationStatus(for type: HKObjectType) -> Permission { Self.permission }
}

@MainActor final class HKWorkoutSession {
    let workoutConfiguration: WorkoutCategory
    var state = HKWorkoutSessionState.prepared
    weak var delegate: WatchHealthWorkout?
    let live = HKLiveWorkoutBuilder()
    init(healthStore: HKHealthStore, configuration: WorkoutCategory) throws {
        guard !HKHealthStore.failStart else { throw CocoaError(.fileWriteUnknown) }
        workoutConfiguration = configuration
    }
    func associatedWorkoutBuilder() -> HKLiveWorkoutBuilder { live }
    func startActivity(with date: Date) { state = .running }
    func pause() { state = .paused }
    func resume() { state = .running }
    func end() { state = .ended }
    func startMirroringToCompanionDevice(_ completion: (Bool, Error?) -> Void) {}
    func sendToRemoteWorkoutSession(data: Data) async throws {}
}

struct HKUnit {
    static func count() -> Self { Self() }
    static func minute() -> Self { Self() }
    static func kilocalorie() -> Self { Self() }
    static func meter() -> Self { Self() }
    func unitDivided(by unit: Self) -> Self { Self() }
}
struct FixtureStatistic {
    var value: Double
    func mostRecentQuantity() -> Self? { self }
    func sumQuantity() -> Self? { self }
    func averageQuantity() -> Self? { self }
    func doubleValue(for unit: HKUnit) -> Double { value }
}
struct HKLiveWorkoutDataSource {
    let healthStore: HKHealthStore
    let workoutConfiguration: WorkoutCategory
}
@MainActor final class HKLiveWorkoutBuilder {
    var dataSource: HKLiveWorkoutDataSource?
    weak var delegate: WatchHealthWorkout?
    var metadata: [String: Any] = [:]
    var endDate: Date?
    var saves = 0
    var discarded = false
    var failSave = false
    var samples: [HKObjectType: Double] = [:]
    func beginCollection(at date: Date) async throws {}
    func addMetadata(_ values: [String: Any]) async throws { metadata = values }
    func discardWorkout() { discarded = true }
    func endCollection(at date: Date) async throws { endDate = date }
    func finishWorkout() async throws -> UUID? {
        guard !failSave else { throw CocoaError(.fileWriteUnknown) }
        saves += 1
        return UUID()
    }
    func statistics(for type: HKObjectType) -> FixtureStatistic? { samples[type].map(FixtureStatistic.init) }
}

@MainActor let fixtureDefaults = UserDefaults(suiteName: UUID().uuidString) ?? .standard
