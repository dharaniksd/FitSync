import OSLog
import HealthKit
import SwiftUI
import WatchKit

@MainActor @Observable
final class WatchHealthWorkout: NSObject, HKWorkoutSessionDelegate, HKLiveWorkoutBuilderDelegate {
    static let shared = WatchHealthWorkout()
    private let store = HKHealthStore()
    private var lastSent = Date.distantPast
    private var sending = false
    private(set) var session: HKWorkoutSession?
    private(set) var builder: HKLiveWorkoutBuilder?
    private(set) var busy = false
    private(set) var paused = false
    private(set) var message = ""
    private(set) var pulse: Double?
    private(set) var average: Double?
    private(set) var kcal: Double?
    private(set) var meters: Double?
    private var failedEnd: Date?
    var needsRetry: Bool { failedEnd != nil }

    private var receivedState = false
    private var desired: WatchWorkout?
    private var attempted: UUID?
    private var pairedID: UUID? {
        get { UserDefaults.standard.string(forKey: "pairedWorkout").flatMap(UUID.init(uuidString:)) }
        set { UserDefaults.standard.set(newValue?.uuidString, forKey: "pairedWorkout") }
    }
    var standalone: Bool { session != nil && pairedID == nil }

    func update(_ detail: WatchWorkout?) {
        receivedState = true
        desired = detail
        guard !busy, !standalone else { return }
        if let pairedID, pairedID != detail?.sessionID {
            discard()
            attempted = nil
        }
        guard let id = detail?.sessionID else { attempted = nil; return }
        if let session {
            if detail?.paused == true && session.state == .running { session.pause() }
            if detail?.paused == false && session.state == .paused { session.resume() }
        } else if detail?.paused == false, attempted != id {
            attempted = id
            let category = detail?.category.flatMap(WorkoutCategory.init(rawValue:)) ?? .strength
            Task {
                guard self.desired?.sessionID == id else { return }
                await self.start(category, paired: id)
                self.update(self.desired)
            }
        }
    }

    func retryTracking() {
        attempted = nil
        update(desired)
    }

    func recover() async {
        WorkoutDiagnostics.health.info("Checking for active Health session")
        guard session == nil, !busy, HKHealthStore.isHealthDataAvailable() else { return }
        busy = true
        defer { busy = false; if receivedState { update(desired) } }
        if let active = try? await store.recoverActiveWorkoutSession(), active.state != .ended {
            let metadata = active.associatedWorkoutBuilder().metadata
            if metadata["FitSyncWatchStandalone"] as? Bool == true {
                pairedID = nil
            } else if let value = metadata["FitSyncPairedSession"] as? String, let id = UUID(uuidString: value) {
                pairedID = id
            }
            attach(active)
            paused = active.state == .paused
            message = String(localized: "Recovered workout")
            collect()
        }
    }

    private func attach(_ active: HKWorkoutSession) {
        let live = active.associatedWorkoutBuilder()
        live.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: active.workoutConfiguration)
        active.delegate = self
        live.delegate = self
        session = active
        builder = live
    }

    func start(_ category: WorkoutCategory, paired: UUID? = nil) async {
        guard session == nil, !busy else { return }
        guard HKHealthStore.isHealthDataAvailable() else {
            message = String(localized: "Health is unavailable. You can still log paired sets.")
            return
        }
        busy = true
        defer { busy = false }
        message = ""
        do {
            let type = HKObjectType.workoutType()
            let energy = HKQuantityType(.activeEnergyBurned)
            var share: Set<HKSampleType> = [type, energy]
            var read: Set<HKObjectType> = [HKQuantityType(.heartRate), energy]
            let distance: HKQuantityTypeIdentifier? = switch category.activity {
            case .walking, .running, .hiking: .distanceWalkingRunning
            case .cycling: .distanceCycling
            default: nil
            }
            if let distance {
                let quantity = HKQuantityType(distance)
                share.insert(quantity)
                read.insert(quantity)
            }
            try await store.requestAuthorization(toShare: share, read: read)
            guard store.authorizationStatus(for: type) == .sharingAuthorized else {
                message = String(localized: "Allow workout sharing in Health or use phone logging.")
                return
            }
            // Authorization can outlive the workout or a pause request.
            if let paired {
                guard desired?.sessionID == paired, desired?.paused == false else {
                    attempted = nil
                    return
                }
            } else if desired?.sessionID != nil { return }
            let active = try HKWorkoutSession(healthStore: store, configuration: category.configuration)
            pairedID = paired
            attach(active)
            guard let builder else { return }
            let now = Date.now
            paused = false
            pulse = nil
            average = nil
            kcal = nil
            meters = nil
            active.startActivity(with: now)
            try await builder.beginCollection(at: now)
            // The phone owns export and matching for paired logs.
            if let paired {
                try await builder.addMetadata(["FitSyncPairedSession": paired.uuidString])
                return
            }
            let id = UUID().uuidString
            try await builder.addMetadata(["FitSyncWatchStandalone": true, HKMetadataKeyExternalUUID: id,
                                           HKMetadataKeySyncIdentifier: id, HKMetadataKeySyncVersion: 1])
            active.startMirroringToCompanionDevice { _, _ in }
        } catch {
            pairedID = nil
            session?.delegate = nil
            session?.end()
            builder?.discardWorkout()
            session = nil
            builder = nil
            message = String(localized: "Couldn’t start. Check Health permissions and finish any other active workout first.")
        }
    }

    func discard() {
        WorkoutDiagnostics.health.info("Discarding temporary workout collection")
        pairedID = nil
        pulse = nil
        average = nil
        kcal = nil
        meters = nil
        session?.delegate = nil
        session?.end()
        builder?.discardWorkout()
        session = nil
        builder = nil
        failedEnd = nil
        message = ""
    }

    func finish(_ date: Date? = nil) async {
        guard pairedID == nil, !busy, let builder, let end = date ?? failedEnd else { return }
        guard builder.metadata["FitSyncWatchStandalone"] as? Bool == true else {
            message = String(localized: "Health ownership is unclear. Review this workout on iPhone before saving.")
            failedEnd = end
            return
        }
        busy = true
        defer { busy = false }
        do {
            if builder.endDate == nil { try await builder.endCollection(at: end) }
            guard try await builder.finishWorkout() != nil else { throw CocoaError(.fileWriteUnknown) }
            message = String(localized: "Saved to Health. Review in iPhone Health settings to import.")
            session = nil
            self.builder = nil
            failedEnd = nil
        } catch {
            failedEnd = end
            message = String(localized: "Save failed. Check permissions and retry before closing.")
        }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo state: HKWorkoutSessionState,
                                    from old: HKWorkoutSessionState, date: Date) {
        Task { @MainActor in
            guard self.session === workoutSession else { return }
            self.paused = state == .paused
            if state == .ended {
                if self.pairedID != nil {
                    self.discard()
                    self.message = String(localized: "Live tracking ended. Sets are still saved.")
                } else { await self.finish(date) }
            } else if state == .running, self.desired?.paused == true, self.pairedID != nil {
                workoutSession.pause()
            }
        }
    }

    nonisolated func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        Task { @MainActor in
            guard self.session === workoutSession else { return }
            if self.pairedID != nil { self.discard() }
            self.message = String(localized: "Workout interrupted. Check for another active workout.")
        }
    }

    nonisolated func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    nonisolated func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf types: Set<HKSampleType>) {
        Task { @MainActor in self.collect() }
    }

    private func collect() {
        guard let builder else { return }
        let rate = builder.statistics(for: HKQuantityType(.heartRate))
        let bpm = HKUnit.count().unitDivided(by: .minute())
        pulse = rate?.mostRecentQuantity()?.doubleValue(for: bpm)
        average = rate?.averageQuantity()?.doubleValue(for: bpm)
        kcal = builder.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity()?.doubleValue(for: .kilocalorie())
        let distance: HKQuantityTypeIdentifier? = switch session?.workoutConfiguration.activityType {
        case .cycling: .distanceCycling
        case .running, .walking, .hiking: .distanceWalkingRunning
        default: nil
        }
        meters = distance.flatMap { builder.statistics(for: HKQuantityType($0))?.sumQuantity()?.doubleValue(for: .meter()) }
        guard pairedID == nil, UserDefaults.standard.bool(forKey: "sendLiveMetrics"), let session, session.state == .running,
              !sending, Date.now.timeIntervalSince(lastSent) >= 5 else { return }
        let metrics = WatchMetrics(date: .now, pulse: pulse, average: average, kcal: kcal, meters: meters)
        guard let data = try? JSONEncoder().encode(metrics) else { return }
        lastSent = .now
        sending = true
        Task {
            defer { sending = false }
            try? await session.sendToRemoteWorkoutSession(data: data)
        }
    }
}

struct WatchHealthPanel: View {
    @Environment(WatchHealthWorkout.self) private var live
    @State private var category = WorkoutCategory.outdoorWalk
    @AppStorage("sendLiveMetrics") private var share = false
    let miles: Bool
    @State private var starting = false
    @State private var ending = false
    @State private var discarding = false

    var body: some View {
        VStack(alignment: .leading) {
            if live.busy { ProgressView() }
            if !live.message.isEmpty { Text(live.message) }
            if live.needsRetry {
                Button("Retry Health save") { Task { await live.finish() } }
            } else if let session = live.session {
                Text("Watch · Apple Health").font(.headline)
                let elapsed = live.builder?.elapsedTime
                if let elapsed { Text(WorkoutMeasurement.clock(Int(elapsed))).monospacedDigit() }
                if let pulse = live.pulse { Text("\(Int(pulse)) bpm") }
                if let average = live.average { Text("Average \(Int(average)) bpm") }
                if let energy = live.kcal { Text("\(Int(energy)) active kcal") }
                if let meters = live.meters, meters > 0 {
                    let distance = meters / (miles ? 1609.344 : 1000)
                    Text("\(distance.formatted(.number.precision(.fractionLength(2)))) \(miles ? "mi" : "km")")
                    if let elapsed, elapsed > 0 {
                        Text("Avg \(distance * 3600 / elapsed, format: .number.precision(.fractionLength(1))) \(miles ? "mph" : "km/h")")
                        Text("Pace \(WorkoutMeasurement.clock(Int((elapsed / distance).rounded()))) / \(miles ? "mi" : "km")")
                    }
                }
                Button(live.paused ? "Resume" : "Pause") { live.paused ? session.resume() : session.pause() }
                Button("Finish") { ending = true }
                Button("Discard", role: .destructive) { discarding = true }
            } else {
                Button("Watch-only activity") { starting = true }
            }
        }
        .disabled(live.busy)
        .sheet(isPresented: $starting) {
            ScrollView {
                Text("For a separate Health workout. Finish other workouts first. Import later on iPhone.")
                Picker("Activity", selection: $category) {
                    ForEach([WorkoutCategory.outdoorWalk, .indoorWalk, .outdoorRun, .indoorRun, .indoorRide, .outdoorRide,
                             .strength, .functional, .rowing, .elliptical, .hiking, .yoga, .hiit], id: \.self) {
                        Text($0.rawValue)
                    }
                }.frame(height: 100)
                Toggle("Share live metrics with paired iPhone", isOn: $share)
                Button("Start") { starting = false; Task { await live.start(category) } }
            }
        }
        .confirmationDialog("Save workout?", isPresented: $ending) {
            Button("Finish and save") { live.session?.end() }
        }
        .confirmationDialog("Discard this workout?", isPresented: $discarding) {
            Button("Discard", role: .destructive) { live.discard() }
        }
    }
}
