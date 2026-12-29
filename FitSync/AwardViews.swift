import SwiftUI
import SwiftData
import Charts

struct AwardHost: ViewModifier {
    let center: AwardCenter
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var phase
    @AppStorage("dashboardTrainingDays") private var target = 4
    @AppStorage("awardCelebrations") private var celebrations = true
    @AppStorage("awardHaptics") private var haptics = true
    @State private var showing = false
    @Query(filter: #Predicate<WorkoutSession> { !$0.isFinished }) private var active: [WorkoutSession]

    private func dismissAwards() {
        center.pending = []
        center.levelUp = nil
    }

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
                if celebrations && active.isEmpty && !center.pending.isEmpty {
                    HStack {
                        if !center.historical, let state = center.snapshot,
                           let rule = state.catalog.achievements.first(where: { center.pending.contains($0.id) }) {
                            AwardArt(rule: rule, earned: true, celebrate: true)
                                .frame(width: 54).id(rule.id).accessibilityHidden(true)
                        }
                        Button { showing = true } label: {
                            VStack {
                                if let rank = center.levelUp {
                                    Text("Level \(rank.level) · \(rank.name)").font(.headline)
                                        .foregroundStyle(Performance.Ink.achievement)
                                }
                                if let state = center.snapshot {
                                    let xp = center.pending.reduce(0) { $0 + (state.ledger.grants[$1]?.xp ?? 0) }
                                    Text("+\(xp) XP").font(.subheadline.bold())
                                }
                                Label(center.historical ? "Awards from history (\(center.pending.count))" : "Awards unlocked (\(center.pending.count))",
                                  systemImage: "trophy.fill")
                                .font(.headline)
                            }
                        }
                        .frame(minHeight: Performance.Size.target)
                        .tint(Performance.Ink.achievement)
                        Button("Dismiss awards", systemImage: "xmark.circle.fill") { dismissAwards() }
                            .labelStyle(.iconOnly)
                            .buttonStyle(PerformanceButtonStyle(kind: .icon))
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
                    .padding(.horizontal)
                }
            }
            .sensoryFeedback(.success, trigger: center.pulse) { _, _ in haptics && celebrations && active.isEmpty }
            .onChange(of: center.pending) { if !celebrations { dismissAwards() } }
            .onChange(of: celebrations) { if !celebrations { dismissAwards() } }
            .sheet(isPresented: $showing, onDismiss: { dismissAwards() }) {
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
            VStack(alignment: .leading, spacing: 12) {
                if let state = center.snapshot {
                    AwardSummary(state: state)
                    if let count = state.ledger.values["workout_0001"] {
                        Label("\(Int(count)) completed workouts", systemImage: "figure.strengthtraining.traditional")
                            .font(.subheadline)
                    }
                    Label("\(state.ledger.records.count) personal record improvements", systemImage: "chart.line.uptrend.xyaxis")
                        .font(.subheadline)
                    let stars = state.timeline.filter { state.ledger.favorites.contains($0.id) }.count
                    Label("\(stars) starred favorites", systemImage: "star.fill")
                        .font(.subheadline)
                    TrophyStrip(state: state)
                    if let next = state.ledger.recommendations(in: state.catalog).first,
                       let value = state.ledger.values[next.id] {
                        Divider()
                        Text("Next milestone · \(next.name)").font(.headline)
                        ProgressView(value: value, total: next.targetValue)
                            .tint(Performance.Ink.achievement)
                            .accessibilityLabel("Next milestone progress")
                        Text("\(next.displayValue(next.targetValue - value).formatted(.number.rounded(rule: .up).precision(.fractionLength(0...2)))) \(next.displayUnit) remaining")
                            .font(.subheadline)
                        Text("Follow your own schedule. Rest days are welcome.").font(.footnote)
                    } else {
                        Text("Milestones appear as you log progress.").font(.footnote)
                    }
                    if let latest = state.timeline.first {
                        Text("Latest · \(latest.name)").font(.subheadline)
                    }
                    if let best = state.highest.first {
                        Text("Highest tier · \(best.tier.capitalized) · \(best.name)").font(.subheadline)
                    }
                } else {
                    Label("Trophy Room", systemImage: "trophy.fill")
                }
            }
        }
    }
}

enum TrophyFilter: Int, CaseIterable {
    case all, earned, tracking, unavailable, favorites, locked, recent

    var title: LocalizedStringKey {
        switch self {
        case .locked: "Locked"
        case .recent: "Recently unlocked"
        case .all: "All awards"
        case .earned: "Earned"
        case .tracking: "In progress"
        case .unavailable: "Unavailable"
        case .favorites: "Favorites"
        }
    }

    func rules(in state: AwardSnapshot, category: String?) -> [AwardRule] {
        let ledger = state.ledger
        if self == .recent {
            return Array(state.timeline.filter { category == nil || $0.category == category }.prefix(5))
        }
        return state.catalog.achievements.filter { rule in
            let earned = ledger.grants[rule.id] != nil
            guard (rule.enabled || earned), category == nil || rule.category == category else { return false }
            let tracked = ledger.values[rule.id] != nil
            switch self {
            case .locked: return !earned
            case .recent: return false
            case .all: return true
            case .earned: return earned
            case .tracking: return !earned && (ledger.values[rule.id] ?? 0) > 0
            case .unavailable: return !earned && !tracked
            case .favorites: return earned && ledger.favorites.contains(rule.id)
            }
        }.sorted {
            let left = ledger.grants[$0.id]?.detectedAt ?? .distantPast
            let right = ledger.grants[$1.id]?.detectedAt ?? .distantPast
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
            Text("\(xp) lifetime XP").font(expanded ? Performance.TypeStyle.statistic : .subheadline.bold())
            if let next = state.rewards.next(xp) {
                let base = rank?.minimumXP ?? 0
                ProgressView(value: Double(xp - base), total: Double(next.minimumXP - base))
                    .tint(Performance.Ink.achievement)
                    .accessibilityLabel("Progress toward \(next.name)")
                Text("\(next.minimumXP - xp) XP to level \(next.level) · \((Double(xp - base) / Double(next.minimumXP - base)).formatted(.percent.precision(.fractionLength(0...1))))").font(.footnote).foregroundStyle(Performance.Ink.secondary)
            } else {
                Text("Maximum level")
            }
            if expanded { Divider() }
            Text("\(count) of \(rules.count) awards earned").font(.subheadline.bold())
            Text("\((Double(count) / Double(max(1, rules.count))).formatted(.percent.precision(.fractionLength(0...1)))) complete").font(.caption)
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
    @State private var tier: String?
    @State private var query = ""
    @State private var sort = TrophySort.progress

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
                    if query.isEmpty && filter == .all && category == nil && tier == nil {
                        TrophyStrip(state: state)
                        TrophyHighlights(state: state)
                    }
                    controls(state)
                    let rules = sort.apply(filter.rules(in: state, category: category), tier: tier, query: query)
                    if rules.isEmpty {
                        PerformanceState(kind: .empty(symbol: "medal"), title: "No matching trophies",
                            detail: filter == .favorites ? Text("Open an earned trophy to add it to favorites.") : Text("Try another category or award status."),
                            actionTitle: "Show all awards", action: { category = nil; tier = nil; query = ""; filter = .all })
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
        .searchable(text: $query, prompt: "Search trophies")
        .toolbar {
            NavigationLink { TrophyHistory() } label: {
                Label("Award history", systemImage: "chart.bar.fill")
            }
            NavigationLink { TrophySettings() } label: {
                Label("Award settings", systemImage: "slider.horizontal.3")
            }
        }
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
            Picker("Tier", selection: $tier) {
                Text("All tiers").tag(String?.none)
                ForEach(AwardRule.tiers, id: \.self) { Text($0.capitalized).tag(Optional($0)) }
            }.frame(minHeight: Performance.Size.target)
            Picker("Sort", selection: $sort) {
                Text("Progress and recent wins").tag(TrophySort.progress)
                Text("Name").tag(TrophySort.name)
                Text("Highest tier").tag(TrophySort.tier)
            }.frame(minHeight: Performance.Size.target)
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
        let number = rule.displayValue(value)
        if rule.kind == .bestRelativeLoadImprovement {
            return value.formatted(.percent.precision(.fractionLength(0...2)))
        }
        var unit = rule.displayUnit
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
                Group {
                    if let date = grant.qualificationDate {
                        Label("Earned \(date, style: .date)", systemImage: "checkmark.seal.fill")
                    } else {
                        Label("Earned · Date unknown", systemImage: "checkmark.seal.fill")
                    }
                }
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
                        case .bestSingleSessionDistanceKm, .totalActivityDistanceKm: Text("Log measured distance for a supported walking, running or cycling exercise.")
                        case .bestMuscleGoalStreak, .weeksAllMajorMuscleGroups: Text("Requires dated, personalized muscle targets.")
                        case .bestRecoveryPlanStreak: Text("Requires a recovery schedule with recorded weekly results.")
                        case .bestWeeklyGoalStreak, .weeklyGoalAfterInactivity: Text("Set a weekly training target in Profile to start tracking qualifying weeks.")
                        default: Text("This rule needs data unavailable in this version.")
                        }
                    }
                    if let kind = rule.kind, [AwardMetric.bestRecoveryPlanStreak, .bestMuscleGoalStreak, .weeksAllMajorMuscleGroups].contains(kind) {
                        NavigationLink("Weekly goals and recovery") { TrophyPlanEditor() }
                    }
                    if rule.kind == .equipmentWorkoutCount {
                        Text("One logged working set with this equipment counts the workout once.")
                    }
                    if rule.kind == .weeklyGoalAfterInactivity { Text("Meet your weekly target during the week you return.") }
                    if let snapshot = center.snapshot {
                        let path = snapshot.catalog.achievements.filter {
                            $0.enabled && $0.metric == rule.metric && $0.parameters.key == rule.parameters.key
                        }.sorted { $0.targetValue < $1.targetValue }
                        if path.count > 1 {
                            DisclosureGroup("Milestones in this series") {
                                ForEach(path) { step in
                                    let earned = ledger.grants[step.id] != nil
                                    HStack {
                                        Image(systemName: earned ? "checkmark.seal.fill" : "lock")
                                            .accessibilityLabel(earned ? "Earned" : "Locked")
                                        Text(step.name)
                                        Spacer()
                                        Text(step.tier.capitalized).font(.caption.bold())
                                    }
                                    .accessibilityElement(children: .combine)
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                    }
                    if let grant = ledger.grants[rule.id] {
                        Text("Recorded \(grant.detectedAt, style: .date)").font(.footnote)
                        let pinned = ledger.featured?.contains(rule.id) == true
                        Button(pinned ? "Remove from showcase" : "Feature trophy", systemImage: pinned ? "pin.slash" : "pin") {
                            Task { await center.refresh(context.container, feature: rule.id) }
                        }
                        .buttonStyle(PerformanceButtonStyle(kind: .secondary))
                        .disabled(!pinned && (ledger.featured?.count ?? 0) >= 5)
                        if pinned && ledger.featured?.first != rule.id {
                            Button("Move to first position", systemImage: "arrow.up.to.line") {
                                Task { await center.refresh(context.container, prioritize: rule.id) }
                            }
                        }
                        Text("Feature up to five trophies. Remove all pins to restore automatic selection.").font(.caption)
                        NavigationLink("Share achievement") { TrophyShare(rule: rule, grant: grant) }
                            .accessibilityIdentifier("award.share")
                            .buttonStyle(PerformanceButtonStyle(kind: .secondary))

                        let saved = ledger.favorites.contains(rule.id)
                        Button(saved ? "Remove favorite" : "Add favorite", systemImage: saved ? "star.fill" : "star") {
                            Task { await center.refresh(context.container, favorite: rule.id) }
                        }.buttonStyle(PerformanceButtonStyle(kind: .secondary))
                    }
                    if ledger.grants[rule.id] == nil, ledger.values[rule.id] != nil {
                        Text("Follow your usual plan and log completed sessions. Take rest days as needed.").font(.footnote)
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
                    Text(rule.displayValue(rule.targetValue).formatted()).font(.system(size: width * 0.13, weight: .black, design: .rounded))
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
                .shadow(color: earned && interactive ? metal.opacity(0.12 + Double(max(0, rule.priority)) * 0.055) : .clear, radius: 5, y: 3)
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
    var displayUnit: String {
        unit == "kg" ? UserSettings.shared.weightUnit.rawValue : unit
    }

    func displayValue(_ value: Double) -> Double {
        unit == "kg" ? WeightUnit.kg.convert(value, to: UserSettings.shared.weightUnit) : value
    }

    var requirement: String {
        if kind == .totalExternalLoadVolumeKg {
            let target = displayValue(targetValue).formatted(.number.precision(.fractionLength(0...3)))
            return String(localized: "Log \\(target) \\(displayUnit) of cumulative external-load training volume.")
        }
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
                        (earned[$0.id]?.detectedAt ?? .distantPast) < (earned[$1.id]?.detectedAt ?? .distantPast)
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
                                    Text(grant.detectedAt, format: .dateTime.month().day().year())
                                        .font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                                } else if rule.targetValue == 1 {
                                    Text("Complete your first workout.").font(.subheadline).foregroundStyle(Performance.Ink.secondary)
                                } else {
                                    Text(rule.requirement).font(.subheadline).foregroundStyle(Performance.Ink.secondary)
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
struct TrophyPreview: View {
    @Environment(\.modelContext) private var context
    var useTestStore = false
    @State private var center = AwardCenter()
    var detail = false
    var locked = false

    var body: some View {
        NavigationStack {
            if useTestStore && ProcessInfo.processInfo.arguments.contains("-verifyAwardAssets"),
               let state = center.snapshot {
                let count = state.catalog.achievements.filter { UIImage(named: $0.assetName) != nil }.count
                Text("\(count) compiled badges").accessibilityIdentifier("award.assetCount")
            } else if useTestStore && ProcessInfo.processInfo.arguments.contains("-awardProfile") {
                List { AwardProfile() }
            } else if detail, let state = center.snapshot, let rule = state.catalog.achievements.first(where: { !locked || state.ledger.grants[$0.id] == nil }) {
                AwardDetail(rule: rule)
            } else {
                AwardGallery().navigationTitle("Trophy Room")
            }
        }
        .environment(center)
        .task {
            if useTestStore {
                guard center.snapshot == nil else { return }
                let now = Date.now
                context.insert(WorkoutSession(date: now.addingTimeInterval(-900), duration: 900, isFinished: true, completedAt: now))
                do {
                    try context.save()
                    await center.refresh(context.container)
                } catch { center.message = error.localizedDescription }
                return
            }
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

private extension AwardRule {
    static let tiers = ["bronze", "silver", "gold", "platinum", "diamond"]
    var priority: Int { Self.tiers.firstIndex(of: tier) ?? -1 }
}

enum TrophySort: Hashable {
    case progress, name, tier

    func apply(_ rules: [AwardRule], tier: String?, query: String) -> [AwardRule] {
        let matches = rules.filter {
            (tier == nil || tier == $0.tier) && (query.isEmpty || $0.name.localizedStandardContains(query)
                || $0.requirement.localizedStandardContains(query))
        }
        switch self {
        case .progress: return matches
        case .name: return matches.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        case .tier: return matches.sorted { $0.priority > $1.priority }
        }
    }
}

extension AwardSnapshot {
    var timeline: [AwardRule] {
        catalog.achievements.filter { ledger.grants[$0.id] != nil }.sorted {
            let a = ledger.grants[$0.id]?.detectedAt ?? .distantPast
            let b = ledger.grants[$1.id]?.detectedAt ?? .distantPast
            return a == b ? $0.id < $1.id : a > b
        }
    }

    var highest: [AwardRule] { timeline.sorted { $0.priority > $1.priority } }

    var showcase: [AwardRule] {
        let earned = Dictionary(uniqueKeysWithValues: timeline.filter(\.enabled).map { ($0.id, $0) })
        var seen = Set<String>()
        let pins = (ledger.featured ?? []).compactMap { seen.insert($0).inserted ? earned[$0] : nil }
        return Array((pins.isEmpty ? highest.filter(\.enabled) : pins).prefix(5))
    }
}

private struct TrophyStrip: View {
    let state: AwardSnapshot
    var body: some View {
        let selection = state.showcase
        if !selection.isEmpty {
            VStack(alignment: .leading) {
                Text("Featured trophies").font(.headline)
                HStack {
                    ForEach(selection) { rule in
                        AwardArt(rule: rule, earned: true)
                            .frame(maxWidth: 84)
                            .accessibilityLabel(rule.name)
                    }
                }
            }
        }
    }
}

private struct TrophySettings: View {
    @AppStorage("awardCelebrations") private var celebrations = true
    @AppStorage("awardHaptics") private var haptics = true
    var body: some View {
        Form {
            NavigationLink("Weekly goals and recovery") { TrophyPlanEditor() }
            Toggle("Unlock and level celebrations", isOn: $celebrations)
            Toggle("Celebration haptics", isOn: $haptics).disabled(!celebrations)
            Text("Awards and XP are saved even when celebrations are off.").font(.footnote)
        }.navigationTitle("Award settings")
    }
}

private struct TrophyHighlights: View {
    let state: AwardSnapshot
    private var preference: String? {
        switch UserSettings.shared.profile?.goal {
        case .endurance: "cardio"
        case .flexibility: "recovery"
        case .strength, .muscleGain: "personal_record"
        default: nil
        }
    }

    var body: some View {
        let next = state.ledger.recommendations(in: state.catalog, preferredCategory: preference)
        let recent = state.timeline.prefix(3)
        VStack(alignment: .leading, spacing: 12) {
            if !recent.isEmpty {
                Text("Recently unlocked").font(.headline)
                ForEach(recent) { rule in row(rule) }
            }
            Text("Within reach").font(.headline)
            if next.isEmpty {
                Text("Nearby milestones appear here as you log progress.").foregroundStyle(.secondary)
            } else {
                ForEach(next) { rule in row(rule) }
                Text("Progress at your own pace. Rest days count as part of your plan.").font(.footnote)
            }
        }.performanceCard()
    }

    private func row(_ rule: AwardRule) -> some View {
        let grant = state.ledger.grants[rule.id]
        return NavigationLink {
            AwardDetail(rule: rule)
        } label: {
            HStack {
                AwardArt(rule: rule, earned: grant != nil).frame(width: 50, height: 50).accessibilityHidden(true)
                VStack(alignment: .leading) {
                    Text(rule.name).font(.subheadline.bold())
                    if let grant {
                        Text(grant.detectedAt, style: .date).font(.caption)
                    } else if let current = state.ledger.values[rule.id] {
                        Text("\(rule.displayValue(max(0, rule.targetValue - current)).formatted(.number.rounded(rule: .up).precision(.fractionLength(0...2)))) \(rule.displayUnit) remaining")
                            .font(.caption)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").accessibilityHidden(true)
            }
        }.buttonStyle(.plain)
    }
}

private struct TrophyHistory: View {
    @Environment(AwardCenter.self) private var center

    var body: some View {
        ScrollView {
            if let state = center.snapshot {
                LazyVStack(alignment: .leading, spacing: 16) {
                    AwardSummary(state: state).performanceCard()
                    let dates = state.ledger.grants.values.map(\.detectedAt)
                    VStack(alignment: .leading) {
                        Text("First awarded").font(.headline)
                        Text("This week · \(count(dates, .weekOfYear))")
                        Text("This month · \(count(dates, .month))")
                        Text("This year · \(count(dates, .year))")
                    }.performanceCard()
                    breakdown(state, by: \.tier, title: "By tier", keys: AwardRule.tiers)
                    breakdown(state, by: \.category, title: "By category", keys: Array(Set(state.catalog.achievements.map(\.category))).sorted())
                    TrophyHighlights(state: state)
                    Text("Award timeline").font(.title2.bold())
                    if dates.isEmpty { Text("Your first award will appear here.") }
                    ForEach(state.timeline) { rule in
                        if let grant = state.ledger.grants[rule.id] {
                            NavigationLink { AwardDetail(rule: rule) } label: {
                                VStack(alignment: .leading) {
                                    Text("\(rule.name) · \(grant.xp) XP").font(.headline)
                                    Text("Awarded \(grant.detectedAt, style: .date)")
                                    if let date = grant.qualificationDate, !Calendar.current.isDate(date, inSameDayAs: grant.detectedAt) {
                                        Text("Qualified \(date, style: .date)").foregroundStyle(.secondary)
                                    }
                                }.font(.subheadline).performanceCard()
                            }.buttonStyle(.plain)
                        }
                    }
                }.padding(.vertical)
            }
        }.performanceScreen().navigationTitle("Award history")
    }

    private func count(_ dates: [Date], _ component: Calendar.Component) -> Int {
        guard let period = Calendar.current.dateInterval(of: component, for: .now) else { return 0 }
        return dates.filter { $0 >= period.start && $0 < period.end }.count
    }

    private func breakdown(_ state: AwardSnapshot, by key: KeyPath<AwardRule, String>,
                           title: LocalizedStringKey, keys: [String]) -> some View {
        let groups = Dictionary(grouping: state.catalog.achievements, by: { $0[keyPath: key] })
        return VStack(alignment: .leading) {
            Text(title).font(.headline)
            ForEach(keys, id: \.self) { name in
                let rules = groups[name] ?? []
                let unlocked = rules.filter { state.ledger.grants[$0.id] != nil }.count
                let label = name.replacingOccurrences(of: "_", with: " ").capitalized
                Text("\(label) · \(unlocked)/\(rules.count)").font(.subheadline)
                Chart {
                    BarMark(x: .value("Available", rules.count)).foregroundStyle(.secondary.opacity(0.15))
                    BarMark(x: .value("Unlocked", unlocked), stacking: .unstacked).foregroundStyle(Performance.Ink.achievement)
                }.chartXAxis(.hidden).chartYAxis(.hidden).frame(height: 10).accessibilityHidden(true)
            }
        }.performanceCard()
    }
}

struct TrophyShareOptions: Equatable {
    var date = false
    var level = false
    var name = false
    var goal = false
    var workouts = false
}

private struct TrophyShare: View {
    let rule: AwardRule
    let grant: AwardLedger.Grant
    @Environment(AwardCenter.self) private var center
    @State private var options = TrophyShareOptions()

    var body: some View {
        Form {
            if let state = center.snapshot {
                let image = render(state)
                if let image {
                    Image(uiImage: image).resizable().scaledToFit()
                        .accessibilityLabel("\(rule.name), \(rule.tier). \(rule.requirement)")
                }
                Section("Include on card") {
                    Toggle("Date recorded", isOn: $options.date)
                    Toggle("XP level", isOn: $options.level)
                    if let profile = UserSettings.shared.profile {
                        if !profile.displayName.isEmpty { Toggle("My name", isOn: $options.name) }
                        Toggle("Profile goal", isOn: $options.goal)
                    }
                    if state.ledger.values["workout_0001"] != nil {
                        Toggle("Completed workouts", isOn: $options.workouts)
                    }
                }
                if let image {
                    let item = Image(uiImage: image)
                    ShareLink(item: item, preview: SharePreview(rule.name, image: item)) {
                        Label("Share card", systemImage: "square.and.arrow.up")
                    }
                } else { Text("Couldn’t render the card.") }
            } else { Text("Artwork unavailable.") }
        }.navigationTitle("Share achievement")
    }

    private func render(_ state: AwardSnapshot) -> UIImage? {
        let card = VStack(spacing: 14) {
            Text("FitSync nepo").font(.title2.bold()).foregroundStyle(.yellow)
            // Badge redistribution is unverified. Draw the share emblem locally.
            ZStack {
                Circle().stroke(.yellow, lineWidth: 6)
                Circle().inset(by: 12).stroke(.yellow.opacity(0.55), lineWidth: 2)
                Text("FS").font(.system(size: 84, weight: .black, design: .rounded)).foregroundStyle(.yellow)
            }
            .frame(width: 210, height: 210)
            Text(rule.tier.capitalized).font(.headline).foregroundStyle(.yellow)
            Text(rule.name).font(.largeTitle.bold())
            Text(rule.requirement).font(.title3)
            if options.date { Text(grant.detectedAt, style: .date) }
            if options.level, let rank = state.rewards.rank(state.ledger.xp) {
                Text("Level \(rank.level) · \(rank.name)")
            }
            if let profile = UserSettings.shared.profile {
                if options.name { Text(profile.displayName) }
                if options.goal { Text(profile.goal.rawValue) }
            }
            if options.workouts, let count = state.ledger.values["workout_0001"] {
                Text("\(Int(count)) completed workouts")
            }
        }
        .multilineTextAlignment(.center).foregroundStyle(.white)
        .padding(32).frame(width: 480).frame(minHeight: 600)
        .background(LinearGradient(colors: [.indigo, .black], startPoint: .topLeading, endPoint: .bottomTrailing))
        .environment(\.dynamicTypeSize, .large)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 2.25
        return renderer.uiImage
    }
}

private struct TrophyPlanEditor: View {
    @Environment(AwardCenter.self) private var center
    @Environment(\.modelContext) private var context
    @State private var draft = TrophyPlan()
    @State private var saved = false
    @State private var busy = false

    var body: some View {
        Form {
            if let ledger = center.snapshot?.ledger,
               let week = ledger.awardCalendar.dateInterval(of: .weekOfYear, for: .now) {
                Section("Weekly muscle goals") {
                    Text("Set workout counts for all major muscle groups that apply to you. Leave other groups at zero.")
                    ForEach(Set(AwardEngine.group.values).sorted(), id: \.self) { group in
                        Stepper("\(group.capitalized) · \(draft.muscles[group] ?? 0)", value: Binding(
                            get: { draft.muscles[group] ?? 0 },
                            set: { draft.muscles[group] = $0 == 0 ? nil : $0 }
                        ), in: 0...7)
                    }
                }
                Section("Weekly recovery plan") {
                    TextField("Scheduled rest days or recovery activities", text: $draft.recovery, axis: .vertical)
                    Text("After each week ends, return here to record whether you followed your plan.").font(.footnote)
                }
                Section {
                    Button("Save starting \(week.end, style: .date)") {
                        draft.recovery = draft.recovery.trimmingCharacters(in: .whitespacesAndNewlines)
                        submit(.schedule(draft))
                    }
                    if saved { Text("Plan saved for next week.") }
                    if let error = center.message { Text(error) }
                }
                ForEach(1...4, id: \.self) { offset in
                    if let start = ledger.awardCalendar.date(byAdding: .weekOfYear, value: -offset, to: week.start),
                       let plan = ledger.plan(for: start), !plan.recovery.isEmpty {
                        Section {
                            Text(plan.recovery)
                            if let met = ledger.recoveryResults?[start] {
                                Text(met ? "Plan followed" : "Plan missed")
                            } else {
                                Button("I followed this plan") { submit(.confirm(week: start, followed: true)) }
                                Button("I missed this plan") { submit(.confirm(week: start, followed: false)) }
                            }
                        } header: { Text("Week of \(start, style: .date)") }
                    }
                }
            }
        }
        .disabled(busy)
        .navigationTitle("Weekly goals")
        .onAppear {
            if let ledger = center.snapshot?.ledger,
               let next = ledger.awardCalendar.dateInterval(of: .weekOfYear, for: .now)?.end {
                draft = ledger.plan(for: next) ?? TrophyPlan()
            }
        }
        .onChange(of: draft) { saved = false }
    }

    private func submit(_ change: TrophyPlanChange) {
        busy = true
        Task {
            await center.refresh(context.container, planChange: change)
            if case .schedule = change { saved = center.message == nil }
            busy = false
        }
    }
}
