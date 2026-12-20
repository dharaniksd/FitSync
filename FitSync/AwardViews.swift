import SwiftUI
import SwiftData

struct AwardHost: ViewModifier {
    let center: AwardCenter
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var phase
    @AppStorage("dashboardTrainingDays") private var target = 4
    @State private var showing = false

    func body(content: Content) -> some View {
        content
            .task { await center.refresh(context.container) }
            .task {
                for await note in NotificationCenter.default.notifications(named: ModelContext.didSave) {
                    guard let source = note.object as? ModelContext, source.container === context.container else { continue }
                    let keys: [ModelContext.NotificationKey] = [.insertedIdentifiers, .updatedIdentifiers, .deletedIdentifiers]
                    let ids = keys.flatMap { key -> [PersistentIdentifier] in
                        let info = note.userInfo?[key.rawValue] ?? note.userInfo?[key]
                        if let values = info as? Set<PersistentIdentifier> { return Array(values) }
                        return info as? [PersistentIdentifier] ?? []
                    }
                    // Ignore ledger writes and unrelated saves. A missing change list requires a refresh.
                    let relevant = ["WorkoutSession","SessionExercise","SetEntry","Exercise","WorkoutGoal",
                                    "WorkoutPlan","PlanWeek","PlanDay","PlanExerciseEntry"]
                    if ids.isEmpty || ids.contains(where: { relevant.contains($0.entityName) }) {
                        center.schedule(context.container)
                    }
                }
            }
            .onChange(of: phase, initial: true) { _, phase in
                if phase == .active { center.syncHealth(context.container) }
            }
            .task {
                for await _ in NotificationCenter.default.notifications(named: .awardHealthChanged) {
                    center.syncHealth(context.container)
                }
            }
            .onChange(of: target) { center.schedule(context.container) }
            .overlay(alignment: .top) {
                if !center.pending.isEmpty {
                    HStack {
                        if !center.historical, let state = center.snapshot,
                           let rule = state.catalog.achievements.first(where: { center.pending.contains($0.id) }) {
                            AwardArt(rule: rule, earned: true, celebrate: true)
                                .frame(width: 54).accessibilityHidden(true)
                        }
                        Button { showing = true } label: {
                            Label(center.historical ? "Awards from history (\(center.pending.count))" : "Awards unlocked (\(center.pending.count))",
                                  systemImage: "trophy.fill")
                                .font(.headline)
                        }
                        Button("Dismiss", systemImage: "xmark.circle.fill") { center.pending = [] }
                            .labelStyle(.iconOnly)
                            .padding(.leading)
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
                    .padding(.horizontal)
                }
            }
            .sensoryFeedback(.success, trigger: center.pulse)
            .sheet(isPresented: $showing, onDismiss: { center.pending = [] }) {
                NavigationStack {
                    ScrollView {
                        if let state = center.snapshot {
                            LazyVStack(spacing: 24) {
                                ForEach(state.catalog.achievements.filter { center.pending.contains($0.id) }) { rule in
                                    NavigationLink { AwardDetail(rule: rule) } label: {
                                        AwardCard(rule: rule, ledger: state.ledger, celebrating: !center.historical)
                                    }.buttonStyle(.plain)
                                }
                            }.padding()
                        }
                    }
                    .navigationTitle(center.historical ? "From your history" : "Awards unlocked")
                    .toolbar { Button("Done") { showing = false } }
                }
            }
    }
}

struct AwardProfile: View {
    @Environment(AwardCenter.self) private var center
    var body: some View {
        NavigationLink {
            AwardGallery().navigationTitle("Achievements")
        } label: {
            HStack {
                if let state = center.snapshot {
                    if let favorite = state.catalog.achievements.first(where: { state.ledger.favorites.contains($0.id) }) {
                        AwardArt(rule: favorite, earned: true).frame(width: 64)
                            .accessibilityLabel(favorite.name)
                    }
                    AwardSummary(state: state)
                } else {
                    Label("Achievements", systemImage: "trophy.fill")
                }
            }
        }
    }
}

private struct AwardSummary: View {
    let state: AwardSnapshot
    var body: some View {
        let xp = state.ledger.xp
        let rank = state.rewards.rank(xp)
        VStack(alignment: .leading, spacing: 7) {
            Text("\(rank?.name ?? "") · \(xp) XP").font(.headline)
            Text("\(state.ledger.grants.count) of \(state.catalog.achievements.count) awards").font(.subheadline)
            if let next = state.rewards.next(xp) {
                let base = rank?.minimumXP ?? 0
                ProgressView(value: Double(xp - base), total: Double(next.minimumXP - base)).tint(.indigo)
                Text("\(next.minimumXP - xp) XP to \(next.name)").font(.caption).foregroundStyle(.secondary)
            } else {
                Text("Highest rank")
            }
        }
    }
}

struct AwardGallery: View {
    @Environment(AwardCenter.self) private var center
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var size
    @State private var filter = 0

    private func visible(_ state: AwardSnapshot) -> [AwardRule] {
        let ledger = state.ledger
        return state.catalog.achievements.filter {
            guard $0.enabled else { return false }
            let earned = ledger.grants[$0.id] != nil
            let available = ledger.values[$0.id] != nil
            switch filter {
            case 1: return earned
            case 2: return !earned && available
            case 3: return !earned && !available
            default: return true
            }
        }.sorted {
            let left = ledger.grants[$0.id]?.earnedAt ?? .distantPast
            let right = ledger.grants[$1.id]?.earnedAt ?? .distantPast
            if left != right { return left > right }
            return (ledger.values[$0.id] ?? -1) / $0.targetValue > (ledger.values[$1.id] ?? -1) / $1.targetValue
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let message = center.message {
                    Text(message)
                    Button("Retry") { Task { await center.refresh(context.container) } }
                }
                if let state = center.snapshot {
                    AwardSummary(state: state)
                    Picker("Show awards", selection: $filter) {
                        Text("All").tag(0)
                        Text("Earned").tag(1)
                        Text("In progress").tag(2)
                        Text("Unavailable").tag(3)
                    }.pickerStyle(.menu)
                    let rules = visible(state)
                    if rules.isEmpty { ContentUnavailableView("No matching awards", systemImage: "medal") }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: size.isAccessibilitySize ? 280 : 154), spacing: 12)], spacing: 12) {
                        ForEach(rules) { rule in
                            NavigationLink { AwardDetail(rule: rule) } label: {
                                AwardCard(rule: rule, ledger: state.ledger)
                            }.buttonStyle(.plain)
                        }
                    }
                } else if center.message == nil { ProgressView("Checking workout history…") }
            }.padding()
        }
        .simultaneousGesture(DragGesture(minimumDistance: 35).onEnded { gesture in
            let delta = gesture.translation
            guard abs(delta.width) > 2 * abs(delta.height), abs(delta.width) > 70 else { return }
            filter = min(3,max(0,filter + (delta.width < 0 ? 1 : -1)))
        })
        .refreshable { await center.refresh(context.container) }
    }
}

private struct AwardCard: View {
    let rule: AwardRule
    let ledger: AwardLedger
    var celebrating = false
    var detail = false

    private func amount(_ value: Double) -> String {
        let pounds = rule.unit == "kg" && UserSettings.shared.weightUnit == .lb
        let number = pounds ? value / 0.45359237 : value
        if rule.kind == .bestRelativeLoadImprovement {
            return value.formatted(.percent.precision(.fractionLength(0...2)))
        }
        var unit = pounds ? "lb" : rule.unit
        if number == 1 {
            if unit == "categories" { unit = "category" }
            else if unit.hasSuffix("s") { unit.removeLast() }
        }
        return number.formatted(.number.precision(.fractionLength(0...3))) + (unit == "ratio" ? "×" : " " + unit)
    }

    var body: some View {
        let grant = ledger.grants[rule.id]
        VStack(spacing: 8) {
            AwardArt(rule: rule, earned: grant != nil, interactive: detail || celebrating, celebrate: celebrating)
                .frame(maxWidth: detail ? 330 : celebrating ? 215 : 160)
                .accessibilityHidden(true)
            Text(rule.name).font(detail ? .title.bold() : .headline)
            Text("\(rule.tier.capitalized) · \(grant?.xp ?? rule.xpReward) XP").font(.subheadline.weight(.medium))
            if let grant {
                Label(grant.earnedAt.formatted(date: .abbreviated, time: .omitted), systemImage: "checkmark.seal.fill")
                    .font(.caption)
            } else {
                Label(ledger.values[rule.id] == nil ? "Unavailable" : "Locked", systemImage: "lock.fill").font(.caption)
            }
            if let value = ledger.values[rule.id], grant == nil || detail {
                ProgressView(value: min(1,max(0,value / rule.targetValue))).tint(.indigo)
                Text("\(amount(value)) / \(amount(rule.targetValue))").font(.caption)
                if grant == nil { Text("\(amount(max(0,rule.targetValue - value))) left").font(.caption) }
            } else if grant == nil { Text("Target · \(amount(rule.targetValue))").font(.caption) }
        }
        .multilineTextAlignment(.center)
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        .overlay { RoundedRectangle(cornerRadius: 20).stroke(.secondary.opacity(0.2)) }
        .accessibilityElement(children: .combine)
    }
}

private struct AwardDetail: View {
    let rule: AwardRule
    @Environment(AwardCenter.self) private var center
    @Environment(\.modelContext) private var context
    var body: some View {
        ScrollView {
            if let ledger = center.snapshot?.ledger {
                VStack(spacing: 18) {
                    AwardCard(rule: rule, ledger: ledger, detail: true)
                    Text(rule.category.replacingOccurrences(of: "_", with: " ").capitalized).font(.headline)
                    Text(rule.requirement)
                    if ledger.values[rule.id] == nil {
                        switch rule.kind {
                        case .bestLoggedLoadToBodyweightRatio: Text("Requires a bodyweight measurement in Apple Health on the same day, at or before the workout.")
                        case .bestSingleSessionDistanceKm, .totalActivityDistanceKm: Text("Requires recorded distance and activity type. Timed sets have no distance.")
                        case .bestMuscleGoalStreak, .weeksAllMajorMuscleGroups: Text("Requires dated, personalized muscle targets.")
                        case .bestRecoveryPlanStreak: Text("Requires a recovery schedule with recorded weekly results.")
                        case .bestWeeklyGoalStreak, .weeklyGoalAfterInactivity: Text("Set a weekly training target in Profile to start tracking qualifying weeks.")
                        default: Text("This rule needs data unavailable in this version.")
                        }
                    }
                    if rule.kind == .equipmentWorkoutCount {
                        Text("One logged working set with this equipment counts the workout once.")
                    }
                    if rule.kind == .weeklyGoalAfterInactivity { Text("Meet your weekly target during the week you return.") }
                    if ledger.grants[rule.id] != nil {
                        let saved = ledger.favorites.contains(rule.id)
                        Button(saved ? "Remove favorite" : "Add favorite", systemImage: saved ? "star.fill" : "star") {
                            Task { await center.refresh(context.container, favorite: rule.id) }
                        }.buttonStyle(.borderedProminent)
                    }
                    Text("Lifetime awards and XP stay earned when workout history changes.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.multilineTextAlignment(.center).padding()
            }
        }.navigationTitle("Award").navigationBarTitleDisplayMode(.inline)
    }
}

private struct AwardArt: View {
    let rule: AwardRule
    let earned: Bool
    var interactive = false
    var celebrate = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @State private var tilt = CGSize.zero
    @State private var appeared = false

    private var metal: Color {
        switch rule.tier {
        case "bronze": .orange
        case "silver": .gray
        case "gold": .yellow
        case "platinum": .indigo
        default: .cyan
        }
    }

    private var symbol: String {
        switch rule.category {
        case "cardio": "figure.run"
        case "active_days", "consistency": "calendar"
        case "personal_record": "trophy.fill"
        case "workout_duration": "stopwatch.fill"
        case "recovery": "leaf.fill"
        case "muscle_group": "figure.strengthtraining.traditional"
        case "exercise_exploration": "safari.fill"
        case "repetitions", "sets": "repeat"
        case "strength", "training_volume": "dumbbell.fill"
        default: "medal.fill"
        }
    }

    @ViewBuilder private func face(_ width: CGFloat) -> some View {
        if let image = UIImage(named: rule.assetName) {
            Image(uiImage: image).renderingMode(.original).resizable().scaledToFit()
        } else {
            ZStack {
                Circle().fill(LinearGradient(colors: [metal,.white,metal,.black,metal], startPoint: .topLeading, endPoint: .bottomTrailing))
                Circle().fill(.black.gradient).padding(width * 0.075)
                Circle().stroke(metal.gradient,lineWidth: width * 0.018).padding(width * 0.108)
                VStack(spacing: 3) {
                    Image(systemName: symbol).font(.system(size: width * 0.24))
                    Text(rule.targetValue.formatted()).font(.system(size: width * 0.13, weight: .black, design: .rounded))
                        .lineLimit(1).minimumScaleFactor(0.5).frame(width: width * 0.59)
                }.foregroundStyle(metal.gradient)
            }.padding(width * 0.04)
        }
    }

    var body: some View {
        GeometryReader { geo in
            let width = max(1,geo.size.width)
            let x = reduceMotion ? 0 : tilt.width
            let y = reduceMotion ? 0 : tilt.height
            let lift = celebrate && !appeared && !reduceMotion
            let badge = face(width)
                .overlay {
                    if earned && !opaque {
                        ZStack {
                            LinearGradient(colors: [.clear,.white.opacity(0.36),.clear], startPoint: .leading, endPoint: .trailing)
                                .frame(width: width * 0.34).rotationEffect(.degrees(25))
                                .offset(x: width * (lift ? -0.65 : 0.2 + x * 0.44))
                            RadialGradient(colors: [.white.opacity(0.32),.clear], center: UnitPoint(x: 0.35 + x * 0.3, y: 0.25 + y * 0.22), startRadius: 0, endRadius: width * 0.26)
                        }.mask { face(width) }
                    }
                }
                .saturation(earned ? 1 : 0.15)
                .brightness(earned ? 0 : -0.16)
                .shadow(color: earned ? metal.opacity(0.25) : .clear, radius: 7, y: 5)
                .rotation3DEffect(.degrees(-12 * y), axis: (1,0,0), perspective: 0.55)
                .rotation3DEffect(.degrees(lift ? -12 : 12 * x), axis: (0,1,0), perspective: 0.55)
                .scaleEffect(lift ? 0.74 : 1)
                .offset(y: lift ? 16 : 0)
            if interactive && !reduceMotion {
                badge.contentShape(Rectangle()).gesture(DragGesture(minimumDistance: 4)
                    .onChanged { drag in
                        tilt = CGSize(width: min(1,max(-1,2 * drag.location.x / width - 1)),
                                      height: min(1,max(-1,2 * drag.location.y / width - 1)))
                    }.onEnded { _ in withAnimation(.spring(duration: 0.32)) { tilt = .zero } })
            } else { badge }
        }
        .aspectRatio(1, contentMode: .fit)
        .onAppear {
            if celebrate && !reduceMotion { withAnimation(.spring(duration: 0.75)) { appeared = true } }
        }
    }
}

private extension AwardRule {
    // Keep the supplied catalog intact while correcting singular display copy.
    var requirement: String {
        guard targetValue == 1 else { return description }
        switch kind {
        case .totalCompletedWorkouts: return String(localized: "Complete one workout.")
        case .uniqueActiveDays: return String(localized: "Record one active workout day.")
        case .bestWeeklyGoalStreak: return String(localized: "Meet your personal workout target for one week.")
        case .bestUnassistedSetReps: return String(localized: "Log one unassisted pull-up.")
        case .totalPersonalRecordImprovements: return String(localized: "Improve a prior personal record once.")
        case .totalWorkoutDurationHours: return String(localized: "Log one hour of workout time.")
        default: return description
        }
    }
}
