import Foundation
import HealthKit

class HealthKitManager: NSObject, ObservableObject {
    @MainActor @Published var isAuthorized = false
    @MainActor @Published var syncError: String?
    @MainActor @Published var weightData: [WeightDataPoint] = []

    private let healthStore = HKHealthStore()
    nonisolated(unsafe) static let shared = HealthKitManager()

    nonisolated override init() {
        super.init()
    }

    @MainActor @Published private(set) var isRequestingAccess = false

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    @MainActor
    func refreshAuthorization() {
        isAuthorized = isAvailable &&
            healthStore.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized

    }

    @MainActor
    func connect() async {
        guard isAvailable, !isRequestingAccess else { return }
        syncError = nil
        isRequestingAccess = true
        defer { isRequestingAccess = false }

        let workout = HKObjectType.workoutType()
        let energy = HKQuantityType(.activeEnergyBurned)
        do {
            try await healthStore.requestAuthorization(
                toShare: [workout, energy],
                read: [HKQuantityType(.bodyMass)]
            )
            // A completed request can still mean the user declined workout sharing.
            refreshAuthorization()
            NotificationCenter.default.post(name: .awardHealthChanged, object: nil)
            if !isAuthorized {
                syncError = String(localized: "To sync workouts, allow FitSync to write workouts in Apple Health. You can keep logging without it.")
            }
        } catch {
            syncError = error.localizedDescription
        }
    }

    @MainActor @Published private(set) var savingSession: UUID?
    @MainActor @Published private(set) var savedSession: UUID?

    @MainActor
    func saveWorkout(_ session: WorkoutSession) {
        guard isAuthorized, session.duration > 0, !session.sessionExercises.isEmpty,
              savingSession != session.id, savedSession != session.id else { return }
        let id = session.id
        let start = session.date
        let end = start.addingTimeInterval(session.duration)
        let calories = session.estimatedCaloriesBurned
        let config = HKWorkoutConfiguration()
        let cardio = session.sessionExercises.filter { $0.exercise?.isCardio == true }.count
        config.activityType = cardio == 0 ? .traditionalStrengthTraining : .mixedCardio
        let builder = HKWorkoutBuilder(healthStore: healthStore, configuration: config, device: .local())
        savingSession = id
        syncError = nil
        Task {
            defer { if savingSession == id { savingSession = nil } }
            do {
                try await builder.beginCollection(at: start)
                try await builder.addMetadata([HKMetadataKeyExternalUUID: id.uuidString])
                let energy = HKQuantityType(.activeEnergyBurned)
                if calories > 0, healthStore.authorizationStatus(for: energy) == .sharingAuthorized {
                    let sample = HKQuantitySample(type: energy, quantity: HKQuantity(unit: .kilocalorie(), doubleValue: calories),
                                                  start: start, end: end)
                    try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                        builder.add([sample]) { success, error in
                            if success { continuation.resume() }
                            else { continuation.resume(throwing: error ?? CocoaError(.fileWriteUnknown)) }
                        }
                    }
                }
                try await builder.endCollection(at: end)
                _ = try await builder.finishWorkout()
                savedSession = id
            } catch {
                syncError = String(localized: "Workout saved locally. Apple Health sync failed. \(error.localizedDescription)")
            }
        }
    }

    @MainActor
    func fetchWeightData(allHistory: Bool = false, completion: @escaping ([WeightDataPoint]) -> Void) {
        guard isAuthorized else { completion([]); return }

        let weightType = HKQuantityType.quantityType(forIdentifier: .bodyMass)!
        let calendar = Calendar.current
        let startDate = calendar.date(byAdding: .month, value: -3, to: Date())!

        let predicate = HKQuery.predicateForSamples(withStart: allHistory ? nil : startDate, end: Date())
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)

        let query = HKSampleQuery(
            sampleType: weightType,
            predicate: predicate,
            limit: HKObjectQueryNoLimit,
            sortDescriptors: [sortDescriptor]
        ) { _, samples, _ in
            let dataPoints = (samples as? [HKQuantitySample])?.map { sample in
                WeightDataPoint(
                    date: sample.startDate,
                    weight: sample.quantity.doubleValue(for: HKUnit.gramUnit(with: .kilo))
                )
            } ?? []

            DispatchQueue.main.async {
                completion(dataPoints)
            }
        }

        healthStore.execute(query)
    }
}

struct WeightDataPoint: Identifiable {
    let id = UUID()
    let date: Date
    let weight: Double
}
