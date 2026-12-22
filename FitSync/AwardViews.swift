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
            .safeAreaInset(edge: .top, spacing: 0) {
                if !center.pending.isEmpty {
                    HStack {
                        if !center.historical, let state = center.snapshot,
                           let rule = state.catalog.achievements.first(where: { center.pending.contains($0.id) }) {
                            AwardArt(rule: rule, earned: true, celebrate: true)
                                .frame(width: 54).id(rule.id).accessibilityHidden(true)
                        }
                        Button { showing = true } label: {
                            Label(center.historical ? "Awards from history (\(center.pending.count))" : "Awards unlocked (\(center.pending.count))",
                                  systemImage: "trophy.fill")
                                .font(.headline)
                        }
                        .frame(minHeight: Performance.Size.target)
                        .tint(Performance.Ink.achievement)
                        Button("Dismiss awards", systemImage: "xmark.circle.fill") { center.pending = [] }
                            .labelStyle(.iconOnly)
                            .buttonStyle(PerformanceButtonStyle(kind: .icon))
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
                    .background(Performance.Ink.background)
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
            AwardGallery().navigationTitle("Trophy Room")
        } label: {
            HStack {
                if let state = center.snapshot {
                    if let favorite = state.catalog.achievements.first(where: { state.ledger.favorites.contains($0.id) }) {
                        AwardArt(rule: favorite, earned: true).frame(width: 64)
                            .accessibilityLabel(favorite.name)
                    }
                    AwardSummary(state: state)
                } else {
                    Label("Trophy Room", systemImage: "trophy.fill")
                }
            }
        }
    }
}

enum TrophyFilter: Int, CaseIterable {
    case all, earned, tracking, unavailable, favorites

    var title: LocalizedStringKey {
        switch self {
        case .all: "All awards"
        case .earned: "Earned"
        case .tracking: "In progress"
        case .unavailable: "Unavailable"
        case .favorites: "Favorites"
        }
    }

    func rules(in state: AwardSnapshot, category: String?) -> [AwardRule] {
        let ledger = state.ledger
        return state.catalog.achievements.filter { rule in
            let earned = ledger.grants[rule.id] != nil
            guard (rule.enabled || earned), category == nil || rule.category == category else { return false }
            let tracked = ledger.values[rule.id] != nil
            switch self {
            case .all: return true
            case .earned: return earned
            case .tracking: return !earned && tracked
            case .unavailable: return !earned && !tracked
            case .favorites: return earned && ledger.favorites.contains(rule.id)
            }
        }.sorted {
            let left = ledger.grants[$0.id]?.earnedAt ?? .distantPast
            let right = ledger.grants[$1.id]?.earnedAt ?? .distantPast
            if left != right { return left > right }
            let a = (ledger.values[$0.id] ?? -1) / $0.targetValue
            let b = (ledger.values[$1.id] ?? -1) / $1.targetValue
            return a == b ? $0.id < $1.id : a > b
        }
    }
}

private struct AwardSummary: View {
    let state: AwardSnapshot
    var expanded = false

    var body: some View {
        let xp = state.ledger.xp
        let rank = state.rewards.rank(xp)
        let rules = state.catalog.achievements.filter { $0.enabled || state.ledger.grants[$0.id] != nil }
        let count = rules.filter { state.ledger.grants[$0.id] != nil }.count
        VStack(alignment: .leading, spacing: Performance.Space.xs) {
            Label(expanded ? "Your collection" : "Trophy Room", systemImage: "trophy.fill")
                .foregroundStyle(Performance.Ink.achievement).font(.headline)
            if let rank {
                Text("Level \(rank.level) · \(rank.name)")
                    .font(expanded ? Performance.TypeStyle.section : .headline)
            }
            Text("\(xp) XP").font(expanded ? Performance.TypeStyle.statistic : .subheadline.bold())
            if let next = state.rewards.next(xp) {
                let base = rank?.minimumXP ?? 0
                ProgressView(value: Double(xp - base), total: Double(next.minimumXP - base))
                    .tint(Performance.Ink.achievement)
                    .accessibilityLabel("Progress toward \(next.name)")
                Text("\(next.minimumXP - xp) XP to \(next.name)").font(.footnote).foregroundStyle(Performance.Ink.secondary)
            } else {
                Text("Highest rank")
            }
            if expanded { Divider() }
            Text("\(count) of \(rules.count) awards earned").font(.subheadline.bold())
            if expanded {
                ProgressView(value: Double(count), total: Double(max(1, rules.count)))
                    .tint(Performance.Ink.accentText).accessibilityLabel("Collection progress")
            }
        }
    }
}

struct AwardGallery: View {
    @Environment(AwardCenter.self) private var center
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var size
    @State private var filter = TrophyFilter.all
    @State private var category: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Performance.Space.md) {
                if let message = center.message {
                    PerformanceState(kind: .failure, title: "Couldn’t update trophies", detail: Text(message),
                                     actionTitle: "Retry", action: { Task { await center.refresh(context.container) } })
                        .performanceCard()
                }
                if let state = center.snapshot {
                    AwardSummary(state: state, expanded: true).performanceCard()
                    controls(state)
                    let rules = filter.rules(in: state, category: category)
                    if rules.isEmpty {
                        PerformanceState(kind: .empty(symbol: "medal"), title: "No matching trophies",
                            detail: filter == .favorites ? Text("Open an earned trophy to add it to favorites.") : Text("Try another category or award status."),
                            actionTitle: "Show all awards", action: { category = nil; filter = .all })
                            .performanceCard()
                    } else {
                        Text("\(rules.count) matching awards").font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                        let columns = size.isAccessibilitySize ? [GridItem(.flexible())] :
                            [GridItem(.adaptive(minimum: 130), spacing: Performance.Space.sm, alignment: .top)]
                        LazyVGrid(columns: columns, spacing: Performance.Space.sm) {
                            ForEach(rules) { rule in
                                NavigationLink { AwardDetail(rule: rule) } label: {
                                    AwardCard(rule: rule, ledger: state.ledger)
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                } else if center.message == nil {
                    PerformanceState(kind: .loading, title: "Checking workout history…").performanceCard()
                }
            }.padding(.vertical, Performance.Space.md)
        }
        .performanceScreen()
        .simultaneousGesture(DragGesture(minimumDistance: 35).onEnded { gesture in
            let delta = gesture.translation
            guard abs(delta.width) > 2 * abs(delta.height), abs(delta.width) > 70 else { return }
            if let next = TrophyFilter(rawValue: filter.rawValue + (delta.width < 0 ? 1 : -1)) { filter = next }
        })
        .refreshable { await center.refresh(context.container) }
    }

    private func controls(_ state: AwardSnapshot) -> some View {
        let all = state.catalog.achievements.filter { $0.enabled || state.ledger.grants[$0.id] != nil }
        let groups = Dictionary(grouping: all, by: \.category)
        return VStack(alignment: .leading, spacing: 0) {
            Picker("Category", selection: $category) {
                Text("All categories").tag(String?.none)
                ForEach(groups.keys.sorted(), id: \.self) { key in
                    let items = groups[key] ?? []
                    let earned = items.filter { state.ledger.grants[$0.id] != nil }.count
                    let name = key.replacingOccurrences(of: "_", with: " ").capitalized
                    Text("\(name) · \(earned)/\(items.count)").tag(Optional(key))
                }
            }
            .frame(maxWidth: .infinity, minHeight: Performance.Size.target, alignment: .leading)
            Divider()
            Picker("Status", selection: $filter) {
                ForEach(TrophyFilter.allCases, id: \.self) { option in Text(option.title).tag(option) }
            }.frame(maxWidth: .infinity, minHeight: Performance.Size.target, alignment: .leading)
        }
        .pickerStyle(.menu)
        .performanceCard()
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
            if ledger.favorites.contains(rule.id) {
                Label("Favorite", systemImage: "star.fill").font(.caption.bold()).foregroundStyle(Performance.Ink.achievement)
            }
            Text(rule.name).font(detail ? .title.bold() : .headline).fixedSize(horizontal: false, vertical: true)
            Text("\(rule.tier.capitalized) · \(grant?.xp ?? rule.xpReward) XP").font(.subheadline.weight(.medium))
            if let grant {
                Label("Earned \(grant.earnedAt, style: .date)", systemImage: "checkmark.seal.fill")
                    .font(.caption.bold()).foregroundStyle(Performance.Ink.achievement)
            } else {
                Label(ledger.values[rule.id] == nil ? "Unavailable" : "Locked", systemImage: "lock.fill").font(.caption)
            }
            if let value = ledger.values[rule.id], grant == nil || detail {
                if grant != nil && value < rule.targetValue {
                    Text("Current history").font(.caption.bold())
                }
                ProgressView(value: min(1,max(0,value / rule.targetValue)))
                    .tint(Performance.Ink.achievement).accessibilityLabel("Milestone progress")
                Text("\(amount(value)) / \(amount(rule.targetValue))").font(.caption)
                if grant == nil { Text("\(amount(max(0,rule.targetValue - value))) left").font(.caption) }
            } else if grant == nil { Text("Target · \(amount(rule.targetValue))").font(.caption) }
        }
        .multilineTextAlignment(.center)
        .padding(12)
        .frame(maxWidth: .infinity)
        .foregroundStyle(Performance.Ink.text)
        .background(Performance.Ink.surface, in: RoundedRectangle(cornerRadius: Performance.Radius.card))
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
                    Text(rule.requirement).font(.body).fixedSize(horizontal: false, vertical: true)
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
                        }.buttonStyle(PerformanceButtonStyle(kind: .secondary))
                    }
                    Text("Lifetime awards and XP stay earned when workout history changes.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.multilineTextAlignment(.center).padding()
            }
        }
        .background(Performance.Ink.background)
        .navigationTitle("Trophy details").navigationBarTitleDisplayMode(.inline)
    }
}

@MainActor
enum TrophyImages {
    private static let cache: NSCache<NSString, UIImage> = {
        let images = NSCache<NSString, UIImage>()
        images.totalCostLimit = 16 * 1024 * 1024
        images.countLimit = 32
        return images
    }()

    static func load(_ name: String, pixels: Int) async -> UIImage? {
        let key = "\(name)-\(pixels)" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        guard !Task.isCancelled, let source = UIImage(named: name) else { return nil }
        let size = CGSize(width: pixels, height: pixels)
        guard let image = await source.byPreparingThumbnail(ofSize: size) else { return source }
        guard !Task.isCancelled else { return nil }
        let cost = image.cgImage.map { $0.bytesPerRow * $0.height } ?? pixels * pixels * 4
        cache.setObject(image, forKey: key, cost: cost)
        return image
    }
}

struct AwardArt: View {
    let rule: AwardRule
    let earned: Bool
    var interactive = false
    var celebrate = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.displayScale) private var scale
    @State private var thumbnail: UIImage?
    @State private var tilt = CGSize.zero
    @State private var appeared = false

    static func motionAllowed(interactive: Bool, celebrate: Bool, reduced: Bool) -> Bool {
        !reduced && (interactive || celebrate)
    }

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
        if let image = thumbnail {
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
            let motion = Self.motionAllowed(interactive: interactive, celebrate: celebrate, reduced: reduceMotion)
            let x = motion ? tilt.width : 0
            let y = motion ? tilt.height : 0
            let lift = celebrate && !appeared && motion
            let badge = face(width)
                .overlay {
                    if earned && (interactive || celebrate) && !opaque {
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
                .shadow(color: earned && interactive ? metal.opacity(0.18) : .clear, radius: 5, y: 3)
                .rotation3DEffect(.degrees(-12 * y), axis: (1,0,0), perspective: 0.55)
                .rotation3DEffect(.degrees(lift ? -12 : 12 * x), axis: (0,1,0), perspective: 0.55)
                .scaleEffect(lift ? 0.88 : 1)
                .offset(y: lift ? 8 : 0)
            if interactive && motion {
                badge.contentShape(Rectangle()).simultaneousGesture(DragGesture(minimumDistance: 8)
                    .onChanged { drag in
                        tilt = CGSize(width: min(1,max(-1,2 * drag.location.x / width - 1)),
                                      height: min(1,max(-1,2 * drag.location.y / width - 1)))
                    }.onEnded { _ in withAnimation(.spring(duration: 0.32)) { tilt = .zero } })
            } else { badge }
        }
        .aspectRatio(1, contentMode: .fit)
        .task(id: rule.assetName) {
            thumbnail = nil
            guard rule.artworkStatus == "ready" else { return }
            let pixels = Int((interactive ? 330 : 160) * scale)
            let image = await TrophyImages.load(rule.assetName, pixels: pixels)
            if !Task.isCancelled { thumbnail = image }
        }
        .onDisappear { thumbnail = nil }
        .onChange(of: reduceMotion) { _, reduced in
            if reduced {
                tilt = .zero
                appeared = true
            }
        }
        .onAppear {
            if celebrate && !reduceMotion {
                withAnimation(.spring(duration: 0.55, bounce: 0.18)) { appeared = true }
            } else {
                appeared = true
            }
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

struct TodayAwards: View {
    let openGallery: () -> Void
    @Environment(AwardCenter.self) private var center
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: openGallery) {
            VStack(alignment: .leading, spacing: Performance.Space.sm) {
                HStack {
                    Label("Trophy Room", systemImage: "trophy.fill")
                        .font(Performance.TypeStyle.section)
                        .foregroundStyle(Performance.Ink.achievement)
                    Spacer()
                    Image(systemName: "chevron.right").accessibilityHidden(true)
                }
                if let state = center.snapshot {
                    let earned = state.ledger.grants
                    let latest = state.catalog.achievements.filter { earned[$0.id] != nil }.max {
                        (earned[$0.id]?.earnedAt ?? .distantPast) < (earned[$1.id]?.earnedAt ?? .distantPast)
                    }
                    let first = state.catalog.achievements.first { $0.enabled && $0.kind == .totalCompletedWorkouts }
                    if let rule = latest ?? first {
                        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: Performance.Space.md))
                        layout {
                            AwardArt(rule: rule, earned: latest != nil)
                                .frame(width: 72, height: 72).accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: Performance.Space.xxs) {
                                Text(latest == nil ? "First milestone" : "Latest unlock")
                                    .font(.footnote).foregroundStyle(Performance.Ink.secondary)
                                Text(rule.name).font(.headline)
                                if let grant = earned[rule.id] {
                                    Text(grant.earnedAt, format: .dateTime.month().day().year())
                                        .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                                } else if rule.targetValue == 1 {
                                    Text("Complete your first workout.").font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                                } else {
                                    Text(rule.description).font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                                }
                            }
                        }
                    }
                    Text("\(earned.count) of \(state.catalog.achievements.count) awards · \(state.ledger.xp) XP")
                        .font(.subheadline.weight(.medium))
                } else if let message = center.message {
                    Text(message).foregroundStyle(Performance.Ink.secondary)
                } else {
                    ProgressView("Loading achievements…")
                }
            }
            .performanceCard()
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
    }
}

#if DEBUG
private struct TrophyPreview: View {
    @State private var center = AwardCenter()
    var detail = false
    var locked = false

    var body: some View {
        NavigationStack {
            if detail, let state = center.snapshot, let rule = state.catalog.achievements.first(where: { !locked || state.ledger.grants[$0.id] == nil }) {
                AwardDetail(rule: rule)
            } else {
                AwardGallery().navigationTitle("Trophy Room")
            }
        }
        .environment(center)
        .task {
            guard let catalogURL = Bundle.main.url(forResource: "achievements", withExtension: "json"),
                  let rewardsURL = Bundle.main.url(forResource: "xp_ranks", withExtension: "json"),
                  let (catalog, rewards) = try? AwardCatalog.decode(Data(contentsOf: catalogURL), rewards: Data(contentsOf: rewardsURL)) else { return }
            let now = Date.now
            var history = AwardHistory()
            history.workouts = [AwardWorkout(id: UUID(), start: now.addingTimeInterval(-900), end: now, duration: 900, sets: [])]
            let ledger = AwardEngine().evaluate(history, catalog: catalog, prior: AwardLedger(), now: now)
            center.snapshot = AwardSnapshot(catalog: catalog, rewards: rewards, ledger: ledger, newIDs: [], historical: true)
        }
    }
}
#Preview("Trophy Room · Dark") { TrophyPreview().preferredColorScheme(.dark) }
#Preview("Trophy Room · Light") { TrophyPreview().frame(width: 320).preferredColorScheme(.light) }
#Preview("Trophy Room · Larger text") { TrophyPreview().dynamicTypeSize(.accessibility2).preferredColorScheme(.dark) }
#Preview("Trophy · Locked") {
    TrophyPreview(detail: true, locked: true).preferredColorScheme(.light)
}
#Preview("Trophy · Detail") { TrophyPreview(detail: true).preferredColorScheme(.dark) }
#endif
