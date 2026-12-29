import Foundation
import SwiftData
import Observation

extension Notification.Name {
    static let awardHealthChanged = Notification.Name("FitSync.awardHealthChanged")
}

@Model
final class AwardArchive {
    @Attribute(.unique) var account: String
    var payload: Data

    init(account: String, payload: Data) {
        self.account = account
        self.payload = payload
    }
}

struct AwardSnapshot: Sendable {
    let catalog: AwardCatalog
    let rewards: AwardCatalog.Rewards
    let ledger: AwardLedger
    let newIDs: [String]
    let historical: Bool
}

actor AwardRepository {
    private let engine: any AwardEvaluating
    private let account: String
    private var resources: (AwardCatalog, AwardCatalog.Rewards)?
    private var evaluated: (history: AwardHistory, ledger: AwardLedger)?

    init(account: String = "local", engine: any AwardEvaluating = AwardEngine()) {
        self.account = account
        self.engine = engine
    }

    func update(_ container: ModelContainer, target: Int?, firstDay: Int, favorite: String?, weights: [WeightDataPoint], feature: String? = nil, prioritize: String? = nil, planChange: TrophyPlanChange? = nil) throws -> AwardSnapshot {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let accountID = account
        let archive = try context.fetch(FetchDescriptor<AwardArchive>(predicate: #Predicate { $0.account == accountID })).first
        let decoder = JSONDecoder()
        var prior = try archive.map { try decoder.decode(AwardLedger.self, from: $0.payload) } ?? AwardLedger()
        if archive == nil { prior.firstWeekday = firstDay }
        let before = prior
        let now = Date()
        if let target, (1...7).contains(target), prior.targets.max(by: { $0.key < $1.key })?.value != target {
            prior.targets[now] = target
        }
        func resource(_ name: String) throws -> Data {
            guard let url = Bundle.main.url(forResource: name, withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
            return try Data(contentsOf: url)
        }
        if resources == nil {
            resources = try AwardCatalog.decode(resource("achievements"), rewards: resource("xp_ranks"))
        }
        guard let (catalog, rewards) = resources else { throw CocoaError(.fileReadCorruptFile) }
        if let planChange { prior.apply(planChange, now: now) }
        var evidence: AwardHistory?
        var result = prior
        let available = Set(catalog.achievements.filter(\.enabled).map(\.id))
        if let prioritize, available.contains(prioritize) {
            result.prioritizeFeature(prioritize)
        } else if let feature, available.contains(feature) {
            result.toggleFeatured(feature)
        } else if let favorite {
            if prior.grants[favorite] != nil && !result.favorites.insert(favorite).inserted {
                result.favorites.remove(favorite)
            }
        } else {
            let input = try history(context, ledger: prior, weights: weights)
            // Draft edits trigger saves but do not change completed workout evidence.
            if evaluated?.history != input || evaluated?.ledger != prior {
                result = engine.evaluate(input, catalog: catalog, prior: prior, now: now)
                evidence = input
            }
        }
        if archive == nil || before != result {
            let data = try JSONEncoder().encode(result)
            if let archive { archive.payload = data }
            else { context.insert(AwardArchive(account: account, payload: data)) }
            try context.save()
        }
        if let evidence { evaluated = (evidence, result) }
        let ids = result.grants.keys.filter { before.grants[$0] == nil }.sorted()
        let recent = ids.contains { result.grants[$0]?.isRecent(at: now) == true }
        return AwardSnapshot(catalog: catalog, rewards: rewards, ledger: result, newIDs: ids,
                             historical: archive == nil || !recent)
    }

    private func history(_ context: ModelContext, ledger: AwardLedger, weights: [WeightDataPoint]) throws -> AwardHistory {
        var history = AwardHistory()
        let sessions = try context.fetch(FetchDescriptor<WorkoutSession>(predicate: #Predicate { $0.isFinished }))
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(identifier: ledger.zone) ?? .gmt
        let measurements = Dictionary(grouping: weights.filter { $0.weight.isFinite && $0.weight > 0 }) {
            calendar.startOfDay(for: $0.date)
        }
        var completedDays = [UUID:Date]()
        let now = Date()
        var seenSessions = Set<UUID>()
        var seenHealthWorkouts = Set<UUID>()
        var estimatedDays = Set<UUID>()
        for session in sessions.sorted(by: { ($0.date, $0.id.uuidString) < ($1.date, $1.id.uuidString) }) {
            guard session.duration.isFinite, session.duration >= 0, session.runningSince == nil,
                  session.date <= now else { continue }
            let end = session.completedAt ?? session.date.addingTimeInterval(max(0,session.duration))
            guard end >= session.date, end <= now else { continue }
            var distances = [String: Int]()
            var work = [AwardWorkout.Work]()
            var seen = Set<UUID>()
            for item in session.sessionExercises where !item.isSkipped {
                guard let exercise = item.exercise else { continue }
                let canonical = exercise.isUserCreated ? nil :
                    BundledLibrary.movements[exercise.id]?.name ?? ExerciseRegistry.namesByID[exercise.id]
                let rules = item.tracking
                let mode = canonical.flatMap { AwardEngine.distanceMode($0) }
                for entry in item.sets where entry.isLogged && entry.setType != .warmup {
                    // Apply the same measurement contract as history editing before counting evidence.
                    let row = HistoryDraft.Row(id: entry.id, number: entry.setNumber, weight: entry.weight,
                                               reps: entry.reps, seconds: entry.durationSeconds, level: entry.cardioLevel,
                                               distance: entry.distanceMeters, notes: "", side: entry.side)
                    guard rules.isValid, row.valid(for: rules), seen.insert(entry.id).inserted else { continue }
                    if exercise.isCardio, exercise.tracking.supports("distance"), let mode, let meters = entry.distanceMeters, (1...1_000_000).contains(meters) {
                        distances[mode, default: 0] += meters
                    }
                    work.append(.init(exercise: exercise.id, name: (canonical ?? (exercise.isUserCreated ? "" : exercise.name)).lowercased(),
                                      muscle: exercise.primaryMuscle.lowercased(), equipment: exercise.equipment.lowercased(),
                                      cardio: exercise.isCardio, kg: item.tracking.volume ? entry.weight : 0, reps: item.tracking.supports("reps") ? Double(entry.totalRepetitions) : 0,
                                      seconds: item.tracking.duration ? Double(entry.durationSeconds) : 0, category: item.tracking.category,
                                      distance: rules.supports("distance") ? entry.distanceMeters : nil,
                                      assisted: rules.supports("assistance")))
                }
            }
            // Use only a measured mass on the same local day, at or before workout start.
            let mass = measurements[calendar.startOfDay(for: session.date)]?
                .filter { $0.date <= session.date }.max { $0.date < $1.date }?.weight
            // Linked workouts can contain both Health and set distances. Use one source.
            let healthName = session.healthWorkoutID == nil ? nil : session.healthCategory ?? session.savedWorkoutName
            let healthMode = healthName.flatMap(AwardEngine.distanceMode)
            var kilometers = distances.mapValues { Double($0) / 1000 }
            if kilometers.isEmpty, let healthMode, let meters = session.measuredMeters,
               meters.isFinite, meters > 0 {
                kilometers[healthMode] = meters / 1000
            }
            let cardioOnly = work.isEmpty && (healthMode != nil || ["Mixed cardio", "Rowing", "Rowing machine",
                "Outdoor rowing", "Elliptical", "Stairs", "Swimming"].contains(healthName ?? ""))
            // A time-only activity is valid. A list of unconfirmed or invalid rows is not.
            guard !work.isEmpty || (session.duration > 0 && (session.sessionExercises.isEmpty || cardioOnly)),
                  seenSessions.insert(session.id).inserted else { continue }
            if let healthID = session.healthWorkoutID, !seenHealthWorkouts.insert(healthID).inserted { continue }
            if let day = session.sourcePlanDayId, session.sourcePlanId != nil,
               end < (completedDays[day] ?? .distantFuture) {
                completedDays[day] = end
                if session.completedAt == nil { estimatedDays.insert(day) }
                else { estimatedDays.remove(day) }
            }
            history.workouts.append(.init(id: session.id, start: session.date, end: end, duration: session.duration, sets: work, bodyMassKg: mass,
                                          distancesKm: kilometers, standaloneCardio: cardioOnly, estimatedEnd: session.completedAt == nil))
        }
        for goal in try context.fetch(FetchDescriptor<WorkoutGoal>()) where goal.targetValue > 0 {
            if goal.status == .completed, let date = goal.completedAt, date <= now { history.goals[goal.id] = date }
            if goal.goalType == .weeklyFrequency && (1...7).contains(goal.targetValue) {
                history.weeklyTargets[goal.createdAt] = Int(goal.targetValue.rounded(.up))
                if let end = goal.completedAt ?? goal.deadline { history.weeklyTargets[end] = 0 }
            }
        }
        for plan in try context.fetch(FetchDescriptor<WorkoutPlan>()) {
            let days = plan.weeks.flatMap(\.trainingDays)
            let dates = days.compactMap { day in [day.manuallyCompletedAt,completedDays[day.id]].compactMap { $0 }.min() }
            if days.count == dates.count, let date = dates.max(), date <= now {
                history.programs[plan.id] = date
                if days.contains(where: { estimatedDays.contains($0.id) && completedDays[$0.id] == date && $0.manuallyCompletedAt != date }) {
                    history.estimatedPrograms.insert(plan.id)
                }
            }
        }
        ledger.addPlanEvidence(to: &history)
        return history
    }
}

@Observable @MainActor
final class AwardCenter {
    private let repository = AwardRepository()
    var snapshot: AwardSnapshot?
    var message: String?
    var pending = [String]()
    var historical = false
    var pulse = 0
    var levelUp: AwardCatalog.Rank?
    private var weights: [WeightDataPoint] = []

    @ObservationIgnored private var healthRefresh: Task<Void, Never>?

    func syncHealth(_ container: ModelContainer) {
        // Permission dismissal and scene activation can arrive in either order.
        // Let SwiftUI finish the transition and run one refresh for the pair.
        healthRefresh?.cancel()
        healthRefresh = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
            let health = HealthKitManager.shared
            guard !health.isRequestingAccess else { return }
            health.refreshAuthorization()
            let points = await withCheckedContinuation { continuation in
                health.fetchWeightData(allHistory: true) { continuation.resume(returning: $0) }
            }
            guard !Task.isCancelled, let self else { return }
            self.weights = points
            self.schedule(container)
        }
    }

    private var refreshTask: Task<Void,Never>?

    func schedule(_ container: ModelContainer) {
        refreshTask?.cancel()
        refreshTask = Task {
            do { try await Task.sleep(for: .milliseconds(420)) } catch { return }
            await refresh(container)
        }
    }

    func refresh(_ container: ModelContainer, favorite: String? = nil, feature: String? = nil, prioritize: String? = nil, planChange: TrophyPlanChange? = nil) async {
        do {
            let state = try await repository.update(container,
                target: UserDefaults.standard.object(forKey: "dashboardTrainingDays") as? Int,
                firstDay: UserSettings.shared.weekStartDay, favorite: favorite, weights: weights, feature: feature, prioritize: prioritize, planChange: planChange)
            let now = Date()
            let fresh = state.historical ? [] : state.newIDs.filter { state.ledger.grants[$0]?.isRecent(at: now) == true }
            if let prior = snapshot, !fresh.isEmpty {
                var newLevel: AwardCatalog.Rank?
                if let rank = state.rewards.rank(state.ledger.xp),
                   rank.level > (state.rewards.rank(prior.ledger.xp)?.level ?? 1) {
                    levelUp = rank
                    newLevel = rank
                }
                let newRecords = state.ledger.records.subtracting(prior.ledger.records)
                var alerts = [String]()
                if HealthOptions.enabled("watchRecords"), !newRecords.isEmpty {
                    alerts.append(String(localized: "New personal records: \(newRecords.count)"))
                }
                if HealthOptions.enabled("watchAwards") {
                    let xp = fresh.reduce(0) { $0 + (state.ledger.grants[$1]?.xp ?? 0) }
                    if fresh.count == 1, let rule = state.catalog.achievements.first(where: { $0.id == fresh.first }) {
                        alerts.append(String(localized: "\(rule.name) · \(rule.tier.capitalized) · \(xp) XP"))
                    } else {
                        alerts.append(String(localized: "Achievements unlocked: \(fresh.count) · \(xp) XP"))
                    }
                    if let newLevel { alerts.append(String(localized: "Level \(newLevel.level)")) }
                }
                if !alerts.isEmpty { WatchConnectivityManager.shared.announce(alerts.joined(separator: " · ")) }
            }
            snapshot = state
            message = nil
            if !fresh.isEmpty {
                pending.append(contentsOf: fresh.filter { !pending.contains($0) })
                pulse += 1
            }
        } catch {
            message = String(localized: "Couldn’t update awards. Your workout history is safe.")
        }
    }
}
