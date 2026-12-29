import Foundation
import Testing
@testable import WatchState

@Suite(.serialized) struct WatchStateTests {
    let now = Date(timeIntervalSinceReferenceDate: 123456)
    let id = UUID()

    func request(_ action: WatchAction, after seconds: Double = 0) -> WatchRequest {
        WatchRequest(id: UUID(), created: now.addingTimeInterval(seconds), action: action)
    }

    func start() throws -> TrainingSnapshot {
        var snapshot = TrainingSnapshot(weekStart: now, weekEnd: now.addingTimeInterval(604800),
            days: 0, goal: 4, minutes: 0, workouts: 0, companion: WatchWorkout())
        let target = WatchWorkout.Target(exercise: UUID(), name: "Press", count: 3, reps: 10, seconds: nil, rest: 60)
        var event = request(.start(template: UUID(), workout: id))
        var row = target.instantiate()
        row.drafts[2].fill = 0
        row.drafts[2].weight = 12
        event.initial = [row, target.instantiate()]
        try #require((snapshot.project(event)) == true)
        #expect((!snapshot.project(event)) == true)
        return snapshot
    }

    @Test func offlineProgression() throws {
        var snapshot = try start()
        for number in 1...3 {
            let step = try #require(snapshot.companion?.step)
            #expect(step.number == number)
            let log = request(.log(session: id, original: step, weight: 20, reps: 8, unit: "kg"), after: Double(number))
            try #require((snapshot.project(log)) == true)
            #expect((!snapshot.project(log)) == true)
            snapshot = try JSONDecoder().decode(TrainingSnapshot.self, from: JSONEncoder().encode(snapshot))
            #expect(snapshot.active?.sets == number)
            if number == 1 {
                #expect(snapshot.companion?.step?.weight == 20)
                #expect(snapshot.companion?.step?.reps == 8)
            } else if number == 2 {
                #expect(snapshot.companion?.step?.weight == 12)
                #expect(snapshot.companion?.step?.reps == 10)
            }
        }
        #expect(snapshot.companion?.position == 2)
        #expect(snapshot.companion?.step?.number == 1)
        let finish = request(.finish(session: id, running: now, count: 3), after: 90)
        #expect((snapshot.project(finish)) == true)
        #expect((!snapshot.project(finish)) == true)
        #expect(snapshot.companion?.recap?.sets == 3)
    }

    @Test func restAndPause() throws {
        var snapshot = try start()
        let step = try #require(snapshot.companion?.step)
        let log = request(.log(session: id, original: step, weight: 20, reps: 8, unit: "kg"))
        try #require((snapshot.project(log)) == true)
        let end = try #require(snapshot.active?.restEnd)
        #expect(end == now.addingTimeInterval(60))
        #expect((snapshot.project(request(.adjust(session: id, deadline: end, seconds: 15)))) == true)
        #expect((!snapshot.project(request(.skipRest(session: id, deadline: end)))) == true)
        #expect((snapshot.project(request(.pause(session: id, running: now), after: 10))) == true)
        #expect(snapshot.companion?.frozenRest == 65)
        #expect(snapshot.active?.restEnd == nil)
        #expect((snapshot.project(request(.resume(session: id, elapsed: 10), after: 3600))) == true)
        #expect(snapshot.active?.restEnd == now.addingTimeInterval(3665))
        #expect(snapshot.active?.start == now.addingTimeInterval(3590))
    }

    @Test func phonePausedSnapshotResumesOffline() throws {
        var snapshot = try start()
        let pause = request(.pause(session: id, running: now), after: 12)
        try #require((snapshot.project(pause)) == true)
        snapshot.companion?.pausedStatus = snapshot.active
        snapshot.active = nil
        let resume = request(.resume(session: id, elapsed: 12), after: 72)
        #expect((snapshot.project(resume)) == true)
        #expect(snapshot.active?.start == now.addingTimeInterval(60))
        #expect(snapshot.companion?.paused == false)
    }

    @Test func cancellationRequiresEmptyWorkout() throws {
        var empty = try start()
        let cancel = request(.cancelEmpty(session: id))
        #expect((empty.project(cancel)) == true)
        #expect(empty.active == nil)
        var logged = try start()
        let step = try #require(logged.companion?.step)
        let log = request(.log(session: id, original: step, weight: 10, reps: 5, unit: "kg"))
        try #require((logged.project(log)) == true)
        #expect((logged.project(cancel)) == false)
        #expect(logged.active?.sets == 1)
    }
}

extension WatchStateTests {
    @Test func mobilityAndLegacySteps() throws {
        var snapshot = try start()
        let legacy = try #require(snapshot.companion?.step)
        let data = try JSONEncoder().encode(legacy)
        let decoded = try JSONDecoder().decode(WatchWorkout.Step.self, from: data)
        #expect(decoded.fields == nil && decoded.supports("reps"))
        var rows = try #require(snapshot.companion?.movements)
        for index in 0...1 {
            rows[0].drafts[index].fields = ["reps", "duration", "side"]
            rows[0].drafts[index].fill = 15
        }
        snapshot.companion?.movements = rows
        snapshot.companion?.select(rows[0])
        let step = try #require(snapshot.companion?.step)
        #expect(!step.hasLoad && !step.supports("distance") && !step.supports("level"))
        var log = request(.log(session: id, original: step, weight: 0, reps: 10, unit: "kg"))
        log.side = 3
        log.interval = 25
        #expect(snapshot.project(log) == true)
        #expect(snapshot.active?.sets == 1 && snapshot.active?.volume == 0)
        #expect(snapshot.companion?.step?.side == 3)
        #expect(snapshot.companion?.step?.interval == 25)
    }
}

extension WatchStateTests {
    @Test func loadedHoldPreservesTimeAndPreparesLoad() throws {
        var state = TrainingSnapshot(weekStart: now, weekEnd: now.addingTimeInterval(604800),
                                     days: 0, goal: 4, minutes: 0, workouts: 0, companion: WatchWorkout())
        let target = WatchWorkout.Target(exercise: UUID(), name: "Farmer Hold", count: 2,
                                         reps: 0, seconds: 30, rest: 0, fields: ["perHand", "hold"], requiredLoad: true)
        var begin = request(.start(template: UUID(), workout: id))
        begin.initial = [target.instantiate()]
        try #require(state.project(begin) == true)
        let first = try #require(state.companion?.step)
        var logged = request(.timed(session: id, original: first, seconds: 45, level: 5))
        logged.holdWeight = 12
        logged.holdUnit = "kg"
        try #require(state.project(logged) == true)
        let next = try #require(state.companion?.step)
        #expect(next.weight == 12 && next.seconds == 30)
        #expect(next.level == nil && next.reps == 0 && state.active?.volume == 0)
    }
}

extension WatchStateTests {
    @Test func compactMeasurementFormatting() {
        #expect([45, 90, 1200, 3600, 86400].map(WorkoutMeasurement.clock) == ["00:45", "01:30", "20:00", "1:00:00", "24:00:00"])
        let english = Locale(identifier: "en_US")
        let german = Locale(identifier: "de_DE")
        typealias Unit = WorkoutMeasurement.Distance
        #expect(Unit.kilometers.display(1500, locale: english) == "1.50 km")
        #expect(Unit.kilometers.display(5250, locale: german) == "5,25 km")
        #expect(Unit.preferred(30, miles: false) == .meters)
        #expect(Unit.preferred(30, miles: true) == .feet)
        #expect(Unit.miles.display(1609, locale: english) == "1.00 mi")
        for unit in Unit.allCases {
            for meters in [30, 500, 1500, 1000000] {
                #expect(Int((Double(meters) / unit.scale * unit.scale).rounded()) == meters)
            }
        }
    }

    @Test func derivedMetrics() {
        let average = WorkoutMeasurement.averages(meters: 1500, seconds: 1200, miles: false)
        #expect(average?.speed == 4.5)
        #expect(average?.pace == 800)
        #expect(WorkoutMeasurement.averages(meters: 0, seconds: 1200, miles: false) == nil)
        #expect(WorkoutMeasurement.averages(meters: 500, seconds: 0, miles: true) == nil)
    }

    @Test func manualRestReplay() throws {
        var snapshot = try start()
        let begin = request(.rest(session: id, previous: nil, frozen: 0, seconds: 60, pause: false))
        try #require(snapshot.project(begin) == true)
        #expect(snapshot.project(begin) == false)
        let end = try #require(snapshot.active?.restEnd)
        let pause = request(.rest(session: id, previous: end, frozen: 0, seconds: 40, pause: true), after: 20)
        try #require(snapshot.project(pause) == true)
        let data = try JSONEncoder().encode(snapshot)
        snapshot = try JSONDecoder().decode(TrainingSnapshot.self, from: data)
        #expect(snapshot.companion?.frozenRest == 40)
        #expect(snapshot.project(pause) == false)
        let resume = request(.rest(session: id, previous: nil, frozen: 40, seconds: 40, pause: false), after: 100)
        try #require(snapshot.project(resume) == true)
        #expect(snapshot.active?.restEnd == now.addingTimeInterval(140))
        #expect(snapshot.project(request(.skipRest(session: id, deadline: end), after: 110)) == false)
        let cancel = request(.rest(session: id, previous: snapshot.active?.restEnd, frozen: 0, seconds: 0, pause: false), after: 111)
        #expect(snapshot.project(cancel) == true)
        #expect(snapshot.active?.restEnd == nil)
    }

    @Test func treadmillReplay() throws {
        var snapshot = try start()
        let target = WatchWorkout.Target(exercise: UUID(), name: "Treadmill", count: 2, reps: 0,
                                         seconds: 1200, rest: 0, fields: ["duration", "distance"])
        let row = target.instantiate()
        snapshot.companion?.movements = [row]
        snapshot.companion?.select(row)
        let step = try #require(snapshot.companion?.step)
        #expect(!step.supports("level") && !step.supports("reps"))
        let log = request(.measured(session: id, original: step, seconds: 1200, level: 5, meters: 1500))
        try #require(snapshot.project(log) == true)
        #expect(snapshot.project(log) == false)
        #expect(snapshot.companion?.step?.distanceMeters == 1500)
        #expect(snapshot.companion?.step?.seconds == 1200)
        #expect(snapshot.companion?.step?.level == nil)
        #expect(snapshot.active?.sets == 1)
    }
}

extension WatchStateTests {
    @MainActor @Test func journalReconnectAndDelayedSnapshot() async throws {
        let url = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        var state = try start()
        state.publication = 1
        state.companion?.haptics = false
        let step = try #require(state.companion?.step)
        let first = TrainingReceiver(outbox: url)
        first.accept(try JSONEncoder().encode(state))
        first.edit(step, weight: 42, reps: 7)
        let second = TrainingReceiver(outbox: url)
        #expect(second.edit?.weight == 42 && second.edit?.reps == 7)
        let action = WatchAction.log(session: id, original: step, weight: 42, reps: 7, unit: "kg")
        second.send(action)
        second.send(action)
        let event = try #require(second.pending?.id)
        let receiver = TrainingReceiver(outbox: url)
        #expect(receiver.count == 1 && receiver.pending?.id == event)
        let mock = WCSession.default
        defer { mock.reply = nil; mock.requests = []; mock.isReachable = false }
        receiver.connect()
        mock.isReachable = true
        receiver.retryPending()
        mock.reply?(Data([0]))
        await Task.yield()
        #expect(receiver.conflict && receiver.count == 1)
        receiver.retryPending()
        #expect(mock.requests.map(\.id) == [event, event])
        mock.reply?(try JSONEncoder().encode(WatchReceipt(event: event, publication: 3, sentAt: now)))
        await Task.yield()
        #expect(receiver.count == 0)
        state.publication = 2
        state.sentAt = now.addingTimeInterval(3600)
        receiver.accept(try JSONEncoder().encode(state))
        #expect(receiver.snapshot?.active?.sets == 1)
        let restored = TrainingReceiver(outbox: url)
        #expect(restored.count == 0 && restored.snapshot?.active?.sets == 1)
    }
}

@MainActor @Suite(.serialized) struct NativeWorkoutTests {
    @Test func pairedLifecycle() async throws {
        let health = WatchHealthWorkout()
        var detail = WatchWorkout(sessionID: UUID())
        health.update(detail)
        health.update(detail)
        for _ in 0..<30 where health.busy || health.session == nil { await Task.yield() }
        let session = try #require(health.session)
        #expect(session.state == .running)
        detail.paused = true
        health.update(detail)
        #expect(session.state == .paused)
        detail.paused = false
        health.update(detail)
        #expect(session.state == .running && health.session === session)
        await health.finish(.now)
        health.update(nil)
        health.update(nil)
        #expect(session.live.discarded && session.live.saves == 0)
    }

    @Test func standaloneRetryAndRecovery() async throws {
        let health = WatchHealthWorkout()
        await health.start(.running)
        let session = try #require(health.session)
        await health.start(.cycling)
        #expect(health.session === session)
        HKHealthStore.recoverable = session
        defer { HKHealthStore.recoverable = nil }
        session.pause()
        let recovered = WatchHealthWorkout()
        await recovered.recover()
        #expect(recovered.paused && recovered.pulse == nil && recovered.kcal == nil)
        session.live.samples = [.quantity(.heartRate): 112, .quantity(.activeEnergyBurned): 42]
        recovered.workoutBuilder(session.live, didCollectDataOf: [])
        await Task.yield()
        #expect(recovered.pulse == 112 && recovered.kcal == 42)
        session.live.failSave = true
        session.end()
        await recovered.finish(.now)
        #expect(recovered.needsRetry)
        session.live.failSave = false
        await recovered.finish()
        await recovered.finish(.now)
        #expect(session.live.saves == 1 && recovered.session == nil)
    }

    @Test func deniedUnavailableAndFailedStart() async {
        let health = WatchHealthWorkout()
        HKHealthStore.available = false
        await health.start(.strength)
        #expect(health.session == nil && !health.busy)
        HKHealthStore.available = true
        HKHealthStore.permission = .denied
        await health.start(.strength)
        #expect(health.session == nil && !health.message.isEmpty)
        HKHealthStore.permission = .sharingAuthorized
        HKHealthStore.failStart = true
        await health.start(.strength)
        HKHealthStore.failStart = false
        #expect(health.session == nil && !health.busy && health.builder == nil)
    }
}

extension WatchStateTests {
    @MainActor @Test func crownDraftDuringSnapshotRefresh() throws {
        let url = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        var state = try start()
        state.companion?.unit = "lb"
        state.companion?.step?.weight = 70
        state.companion?.step?.reps = 15
        let step = try #require(state.companion?.step)
        let watch = TrainingReceiver(outbox: url)
        watch.accept(try JSONEncoder().encode(state))
        let before = try Data(contentsOf: url)
        let limit = Double(Int32.max)
        var weight = WorkoutMeasurement.CrownDraft(initial: step.weight, minimum: 0, maximum: limit)
        for i in 1...10000 { weight.rotate(to: Double(i % 2), stride: 5) }
        weight.rotate(to: 1, stride: 5)
        #expect(weight.value == 75)
        #expect(watch.edit == nil && watch.count == 0)
        #expect(try Data(contentsOf: url) == before)
        state.publication = 2
        watch.accept(try JSONEncoder().encode(state))
        watch.edit(step) { $0.weight = weight.value }
        var reps = WorkoutMeasurement.CrownDraft(initial: 15, minimum: 0, maximum: limit)
        reps.rotate(to: -3, stride: 1)
        #expect(watch.edit?.reps == 15)
        watch.edit(step) { $0.reps = Int(reps.value) }
        watch.edit(step) { $0.weight = .infinity }
        watch.edit(step) { $0.reps = -1 }
        let restored = TrainingReceiver(outbox: url)
        #expect(restored.edit?.id == step.id)
        #expect(restored.edit?.weight == 75 && restored.edit?.reps == 12)
        #expect(restored.count == 0)
    }

    @Test func crownReversesAtLimitsAndIgnoresInvalidInput() {
        var draft = WorkoutMeasurement.CrownDraft(initial: .nan, minimum: 0, maximum: 10)
        draft.rotate(to: -1000, stride: 1)
        draft.rotate(to: -999, stride: 1)
        #expect(draft.value == 1)
        draft.rotate(to: .infinity, stride: 1)
        draft.advance(1, stride: .nan)
        #expect(draft.value == 1)
        draft.rotate(to: 2000, stride: 1)
        draft.rotate(to: 1999, stride: 2.5)
        #expect(draft.value == 7.5)
    }

    @Test func thirtyEditedSetsWithReplay() throws {
        var state = TrainingSnapshot(weekStart: now, weekEnd: now.addingTimeInterval(604800),
            days: 0, goal: 4, minutes: 0, workouts: 0, companion: WatchWorkout(unit: "lb"))
        var begin = request(.start(template: UUID(), workout: id))
        begin.initial = (0..<10).map { _ in
            WatchWorkout.Target(exercise: UUID(), name: "Press", count: 3, reps: 15,
                                seconds: nil, rest: 30).instantiate()
        }
        try #require(state.project(begin) == true)
        var ids = Set<UUID>()
        for index in 1...30 {
            let step = try #require(state.companion?.step)
            #expect(ids.insert(step.id).inserted)
            var draft = WorkoutMeasurement.CrownDraft(initial: 70, minimum: 0, maximum: Double(Int32.max))
            draft.rotate(to: 1, stride: 5)
            let action = WatchAction.log(session: id, original: step, weight: draft.value, reps: 12, unit: "lb")
            let event = request(action, after: Double(index * 180))
            try #require(state.project(event) == true)
            #expect(state.project(event) == false)
            #expect(state.active?.sets == index)
        }
    }

    @Test func crownBounds() {
        #expect(WorkoutMeasurement.adjusted(base: 0, ticks: 15, stride: 100, minimum: 0, maximum: 1000000) == 1500)
        #expect(WorkoutMeasurement.adjusted(base: 3, ticks: -2, stride: 5, minimum: 0, maximum: 86400) == 0)
        #expect(WorkoutMeasurement.adjusted(base: 9, ticks: 2, stride: 1, minimum: 1, maximum: 10) == 10)
        #expect(WorkoutMeasurement.adjusted(base: 22.25, ticks: 2, stride: 1.25, minimum: 0, maximum: 1000) == 24.75)
    }

    @MainActor @Test func navigationPreservesDraftAndRestReceipt() throws {
        let url = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        var state = try start()
        let end = now.addingTimeInterval(120)
        state.active?.restEnd = end
        let receiver = TrainingReceiver(outbox: url)
        receiver.accept(try JSONEncoder().encode(state))
        #expect(receiver.claimRestAlert(end))
        let restored = TrainingReceiver(outbox: url)
        #expect(!restored.claimRestAlert(end))
        let first = try #require(restored.snapshot?.companion?.exerciseID)
        let step = try #require(restored.snapshot?.companion?.step)
        restored.edit(step, weight: 60, reps: 10)
        restored.send(.move(session: id, exercise: first, direction: 1))
        let other = try #require(restored.snapshot?.companion?.exerciseID)
        #expect(other != first && restored.edit == nil)
        restored.send(.move(session: id, exercise: other, direction: -1))
        #expect(restored.edit?.weight == 60 && restored.edit?.reps == 10)
    }
}

extension NativeWorkoutTests {
    @Test func unexpectedEndAndUnknownOwnership() async throws {
        let health = WatchHealthWorkout()
        let detail = WatchWorkout(sessionID: UUID())
        health.update(detail)
        for _ in 0..<30 where health.busy || health.session == nil { await Task.yield() }
        let active = try #require(health.session)
        health.workoutSession(active, didFailWithError: CocoaError(.fileReadUnknown))
        await Task.yield()
        #expect(health.session == nil && active.live.discarded && active.live.saves == 0)
        let unknown = try HKWorkoutSession(healthStore: HKHealthStore(), configuration: .strength)
        HKHealthStore.recoverable = unknown
        defer { HKHealthStore.recoverable = nil }
        let recovered = WatchHealthWorkout()
        await recovered.recover()
        await recovered.finish(.now)
        #expect(unknown.live.saves == 0 && recovered.needsRetry)
        recovered.discard()
    }
}

extension WatchStateTests {
    @MainActor @Test func awardReceiptsSurviveReplayWithoutWorkoutFeedback() throws {
        let url = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let receiver = TrainingReceiver(outbox: url)
        var state = try start()
        let first = UUID()
        state.publication = 1
        state.companion?.alertID = first
        state.companion?.alertText = "First Step · 50 XP"
        let baseline = WKInterfaceDevice.feedbackCount
        receiver.accept(try JSONEncoder().encode(state))
        #expect(receiver.notice == "First Step · 50 XP")
        #expect(WKInterfaceDevice.feedbackCount == baseline)
        state.publication = 2
        state.active = nil
        state.companion = WatchWorkout()
        state.companion?.alertID = UUID()
        state.companion?.alertText = "Second"
        receiver.accept(try JSONEncoder().encode(state))
        #expect(WKInterfaceDevice.feedbackCount == baseline + 1)
        let restored = TrainingReceiver(outbox: url)
        state.publication = 3
        state.companion?.alertID = first
        state.companion?.alertText = "Replayed"
        restored.accept(try JSONEncoder().encode(state))
        #expect(restored.notice != "Replayed")
        #expect(WKInterfaceDevice.feedbackCount == baseline + 1)
    }
}

extension WatchStateTests {
    @Test func weightPrecisionAndUnitSwitching() {
        let english = Locale(identifier: "en_US")
        for (input, expected) in [(90.000107, "90"), (70.000001, "70"), (22.5000001, "22.5"),
                                  (12.2500001, "12.25"), (0, "0"), (17.5, "17.5")] {
            #expect(WorkoutMeasurement.weight(input, locale: english) == expected)
            var pounds = input
            for _ in 0..<1000 {
                pounds = WeightUnit.kg.convert(WeightUnit.lb.convert(pounds, to: .kg), to: .lb)
            }
            #expect(abs(pounds - input) < 1e-10)
        }
        #expect(WorkoutMeasurement.weight(12.25, locale: Locale(identifier: "fr_CA")) == "12,25")
        #expect(abs(WeightUnit.lb.convert(1, to: .kg) - 0.45359237) < 1e-12)
    }

    @MainActor @Test func sevenExercisesAlternatingDevicesAndLostReplies() throws {
        let names = ["Press", "Row", "Squat", "Hanging Knee Raise", "Cable Crunch", "Pull-up", "Bike"]
        var phone = TrainingSnapshot(weekStart: now, weekEnd: now.addingTimeInterval(604800),
            days: 0, goal: 4, minutes: 0, workouts: 0, publication: 1, companion: WatchWorkout(haptics: false, unit: "lb"))
        var begin = request(.start(template: UUID(), workout: id))
        begin.initial = names.map { name in
            WatchWorkout.Target(exercise: UUID(), name: name, count: 3, reps: name == "Bike" ? 0 : 10,
                seconds: name == "Bike" ? 60 : nil, rest: 30,
                fields: name == "Bike" ? ["duration", "level"] : name == "Hanging Knee Raise" ? ["reps"] : nil).instantiate()
        }
        try #require(phone.project(begin) == true)
        let url = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let encoder = JSONEncoder()
        var watch = TrainingReceiver(outbox: url)
        watch.accept(try encoder.encode(phone))
        for i in 0..<21 {
            let old = try encoder.encode(phone)
            let step = try #require(watch.snapshot?.companion?.step)
            #expect(step.number == i % 3 + 1)
            #expect(watch.snapshot?.companion?.exerciseName == names[i / 3])
            let action: WatchAction = step.seconds == nil
                ? .log(session: id, original: step, weight: step.hasLoad ? (i >= 12 ? 70 : 90) : 0, reps: 10, unit: "lb")
                : .timed(session: id, original: step, seconds: 60, level: 4)
            var operation = request(action, after: Double(i * 270))
            if i.isMultiple(of: 2) {
                watch.send(action)
                operation = try #require(watch.pending)
                watch = TrainingReceiver(outbox: url)
                #expect(watch.pending?.id == operation.id)
                phone.companion?.lastEvent = operation.id
            }
            try #require(phone.project(operation) == true)
            phone.publication = i + 2
            let data = try encoder.encode(phone)
            watch.accept(data)
            watch.accept(old, cached: true)
            watch.accept(data)
            #expect(watch.pending == nil && watch.snapshot?.active?.sets == i + 1)
            #expect(watch.snapshot?.companion?.step == phone.companion?.step)
            if i == 12 { #expect(watch.snapshot?.companion?.step?.weight == 70) }
        }
        #expect(Set(phone.companion?.completedSetIDs ?? []).count == 21)
        #expect(phone.companion?.completedExerciseIDs?.count == 7)
    }

    @MainActor @Test func simultaneousSetAndDisconnectedPhoneFinish() throws {
        var phone = try start()
        phone.publication = 1
        let url = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let watch = TrainingReceiver(outbox: url)
        let encoder = JSONEncoder()
        watch.accept(try encoder.encode(phone))
        let step = try #require(phone.companion?.step)
        watch.send(.log(session: id, original: step, weight: 70, reps: 7, unit: "kg"))
        let operation = try #require(watch.pending)
        try #require(phone.project(request(.log(session: id, original: step, weight: 90, reps: 8, unit: "kg"))) == true)
        phone.publication = 2
        watch.accept(try encoder.encode(phone))
        #expect(watch.count == 0 && watch.snapshot?.active?.sets == 1)
        #expect(watch.review.first?.id == operation.id)
        watch.send(.pause(session: id, running: now))
        #expect(watch.count == 1)
        let stale = phone
        try #require(phone.project(request(.finish(session: id, running: now, count: 1), after: 5400)) == true)
        phone.companion?.endedSessionID = id
        phone.publication = 3
        watch.accept(try encoder.encode(phone), cached: true)
        let restored = TrainingReceiver(outbox: url)
        var delayed = stale
        delayed.publication = 4
        restored.accept(try encoder.encode(delayed))
        #expect(restored.count == 0 && restored.snapshot?.active == nil)
        #expect(restored.snapshot?.companion?.recap?.sets == 1)
        #expect(restored.review.count == 2)
    }

    @Test func skipAndEditedDraft() throws {
        var state = try start()
        let first = try #require(state.companion?.exerciseID)
        let old = try #require(state.companion?.step)
        try #require(state.project(request(.move(session: id, exercise: first, direction: 0))) == true)
        #expect(state.companion?.movements?.first?.skipped == true)
        #expect(state.companion?.position == 2)
        #expect(state.project(request(.log(session: id, original: old, weight: 20, reps: 8, unit: "kg"))) == false)
        var edited = try #require(state.companion?.step)
        edited.weight = 30
        #expect(state.project(request(.log(session: id, original: edited, weight: 20, reps: 8, unit: "kg"))) == false)
    }
}

extension WatchStateTests {
    @MainActor @Test func backgroundTransferAndDuplicateReceipt() throws {
        let mock = WCSession.default
        let prior = mock.isReachable
        defer {
            mock.isReachable = prior
            mock.outstandingUserInfoTransfers = []
        }
        mock.isReachable = false
        let watch = TrainingReceiver(outbox: nil)
        let phone = try start()
        watch.accept(try JSONEncoder().encode(phone))
        watch.connect()
        let step = try #require(phone.companion?.step)
        watch.send(.log(session: id, original: step, weight: 10, reps: 8, unit: "kg"))
        let event = try #require(watch.pending?.id)
        watch.retryPending()
        #expect(mock.outstandingUserInfoTransfers.filter { $0.userInfo["event"] as? String == event.uuidString }.count == 1)
        let reply = try JSONEncoder().encode(WatchReceipt(event: event, publication: 5, sentAt: now))
        watch.backgroundReply(reply, event: UUID())
        #expect(watch.count == 1)
        watch.backgroundReply(reply, event: event)
        watch.backgroundReply(reply, event: event)
        watch.accept(try JSONEncoder().encode(phone), cached: true)
        #expect(watch.count == 0 && watch.snapshot?.active?.sets == 1)
    }

    @MainActor @Test func rejectedActionDoesNotBlockFreshPhoneProgress() throws {
        var phone = try start()
        phone.publication = 8
        let watch = TrainingReceiver(outbox: nil)
        watch.accept(try JSONEncoder().encode(phone))
        let step = try #require(phone.companion?.step)
        watch.send(.log(session: id, original: step, weight: 70, reps: 8, unit: "kg"))
        let event = try #require(watch.pending?.id)
        watch.backgroundReply(Data([0]), event: event)
        #expect(watch.conflict)
        phone.publication = 9
        let row = try #require(phone.companion?.exerciseID)
        try #require(phone.project(request(.move(session: id, exercise: row, direction: 0))) == true)
        watch.accept(try JSONEncoder().encode(phone), refreshed: true)
        #expect(!watch.conflict && watch.count == 0)
        #expect(watch.review.first?.id == event)
        #expect(watch.snapshot?.companion?.position == 2)
    }
}

@Test func widgetBoundaryAndExpiry() throws {
    let now = Date()
    let status = WorkoutStatus(id: UUID(), start: now, exercises: 3, sets: 4, volume: 325, unit: "kg")
    let source = TrainingSnapshot(weekStart: now, weekEnd: now.addingTimeInterval(600),
                                  days: 1, goal: 3, minutes: 22, workouts: 2, active: status)
    let data = try JSONEncoder().encode(WeeklyWidgetData(source))
    let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    #expect(Set(object.keys) == ["weekStart", "weekEnd", "days", "goal", "minutes", "workouts", "start"])
    let decoded = try JSONDecoder().decode(WeeklyWidgetData.self, from: data)
    #expect(decoded.current(at: now).minutes == 22)
    #expect(decoded.current(at: source.weekEnd).workouts == 0)
    #expect(decoded.current(at: status.expires).start == nil)
}

@Test func malformedWatchEnvelope() {
    #expect(WatchRequest.decodeBounded(Data("{}".utf8)) == nil)
    #expect(WatchRequest.decodeBounded(Data(count: WatchRequest.maximumBytes + 1)) == nil)
}
