import SwiftUI

// MARK: - Muscle Group Enum

enum MuscleGroup: String, CaseIterable {
    // Front
    case chest       = "Chest"
    case frontDelts  = "Front Delts"
    case biceps      = "Biceps"
    case forearms    = "Forearms"
    case abs         = "Abs"
    case obliques    = "Obliques"
    case quads       = "Quadriceps"
    case hipFlexors  = "Hip Flexors"
    // Back
    case traps       = "Traps"
    case rearDelts   = "Rear Delts"
    case lats        = "Lats"
    case rhomboids   = "Rhomboids"
    case triceps     = "Triceps"
    case lowerBack   = "Lower Back"
    case glutes      = "Glutes"
    case hamstrings  = "Hamstrings"
    case calves      = "Calves"
    // Shared
    case shoulders   = "Shoulders"
    case neck        = "Neck"
    case cardio      = "Full Body"

    /// Map a primaryMuscle string (from Exercise model) to muscle groups to highlight
    static func groups(for primaryMuscle: String) -> [MuscleGroup] {
        if let exact = allCases.first(where: { $0.rawValue.caseInsensitiveCompare(primaryMuscle) == .orderedSame }) {
            return [exact]
        }
        let m = primaryMuscle.lowercased()
        if m == "quads/glutes" { return [.quads, .glutes] }
        if m.contains("chest")                             { return [.chest] }
        if m.contains("lower back")                        { return [.lowerBack] }
        if m.contains("back") || m.contains("lat")         { return [.lats, .rhomboids, .rearDelts] }
        if m.contains("shoulder") || m.contains("delt")    { return [.frontDelts, .rearDelts, .shoulders] }
        if m.contains("bicep")                             { return [.biceps] }
        if m.contains("tricep")                            { return [.triceps] }
        if m.contains("forearm")                           { return [.forearms] }
        if m.contains("trap")                              { return [.traps] }
        if m.contains("quad") || m.contains("leg")         { return [.quads] }
        if m.contains("hamstring")                         { return [.hamstrings] }
        if m.contains("glute")                             { return [.glutes] }
        if m.contains("calf") || m.contains("calve")       { return [.calves] }
        if m.contains("oblique") { return [.obliques] }
        if m.contains("core") || m.contains("ab")          { return [.abs, .obliques] }
        if m.contains("hip")                               { return [.hipFlexors, .glutes] }
        if m.contains("full") || m.contains("cardio") || m.contains("plyometric") { return [.cardio] }
        return []
    }

    /// Whether this muscle is primarily visible on the front of the body
    var prefersFrontView: Bool {
        switch self {
        case .chest, .frontDelts, .biceps, .forearms, .abs, .obliques, .quads, .hipFlexors, .neck, .shoulders:
            return true
        default:
            return false
        }
    }
}

// MARK: - Gender / Side Enums

enum BodyGender: String, CaseIterable {
    // Neutral has no anatomical asset. Keep the existing switchable diagram default.
    static var profileChoice: Self {
        UserSettings.shared.profile?.appearance == .female ? .female : .male
    }

    case male   = "Male"
    case female = "Female"
}

enum BodySide: String, CaseIterable {
    case front = "Front"
    case back  = "Back"
}

// Shared by exercise details and the recovery panel.
struct MuscleFigure: View {
    let gender: BodyGender
    let side: BodySide
    let primary: Set<String>
    let secondary: Set<String>
    var low: Set<String> = []

    // The front layers were exported at different scales. Register each half
    // using its visible bounds in the 887 × 1774 source and a 256 × 512 body.
    private struct Layer {
        let group: MuscleGroup
        let name: String
        let source: CGRect?
        let target: CGRect?

        init(_ group: MuscleGroup, _ name: String, _ source: CGRect? = nil, _ target: CGRect? = nil) {
            self.group = group
            self.name = name
            self.source = source
            self.target = target
        }
    }

    private var front: [Layer] {
        let male = gender == .male
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
            CGRect(x: x, y: y, width: w, height: h)
        }
        return [
            male ? Layer(.neck, "neck", box(255,340,188,217), box(98,69,30,30))
                 : Layer(.neck, "neck", box(279,213,164,215), box(104,68,24,29)),
            male ? Layer(.chest, "chest", box(204,382,239,208), box(81,98,47,48))
                 : Layer(.chest, "chest", box(281,359,162,154), box(91,100,37,48)),
            male ? Layer(.frontDelts, "front_delts", box(199,335,151,157), box(60,98,30,35))
                 : Layer(.frontDelts, "front_delts", box(217,330,118,141), box(70,97,24,35)),
            male ? Layer(.biceps, "biceps", box(158,484,138,229), box(53,129,28,49))
                 : Layer(.biceps, "biceps", box(153,562,109,286), box(66,128,21,48)),
            Layer(.forearms, "forearms", box(135,584,134,289),
                  male ? box(42,171,29,70) : box(53,170,26,68)),
            male ? Layer(.obliques, "obliques", box(215,580,162,433), box(89,146,18,65))
                 : Layer(.obliques, "obliques", box(277,645,112,305), box(95,157,14,44)),
            Layer(.abs, "abs"),
            male ? Layer(.quads, "quads", box(217,822,208,405), box(72,247,51,101))
                 : Layer(.quads, "quads", box(217,756,195,451), box(78,237,46,91)),
            male ? Layer(.hipFlexors, "hip_flexors", box(276,668,113,356), box(83,210,33,60))
                 : Layer(.hipFlexors, "hip_flexors", box(251,566,143,457), box(87,200,30,53))
        ]
    }

    private static let back = [
        Layer(.lats, "lats"), Layer(.lowerBack, "lower_back"),
        Layer(.traps, "traps"), Layer(.rhomboids, "rhomboids"),
        Layer(.rearDelts, "rear_delts"), Layer(.triceps, "triceps"),
        Layer(.forearms, "forearms_back"), Layer(.hamstrings, "hamstrings"),
        Layer(.calves, "calves"), Layer(.glutes, "glutes")
    ]

    private func draw(_ layer: Layer, in context: inout GraphicsContext, bounds: CGRect) {
        if layer.group == .glutes {
            // The supplied rear sets omit the glutes. Follow the shorts on each body.
            let male = gender == .male
            for right in [false, true] {
                var side = context
                if right {
                    side.translateBy(x: bounds.width, y: 0)
                    side.scaleBy(x: -1, y: 1)
                }
                if !male {
                    side.translateBy(x: -3, y: 8)
                    side.scaleBy(x: 1.02, y: 0.94)
                }
                var contour = Path()
                contour.move(to: CGPoint(x: 127, y: 225))
                contour.addCurve(to: CGPoint(x: 89, y: 212),
                                 control1: CGPoint(x: 117, y: 218), control2: CGPoint(x: 99, y: 209))
                contour.addCurve(to: CGPoint(x: 80, y: 253),
                                 control1: CGPoint(x: 84, y: 222), control2: CGPoint(x: 76, y: 240))
                contour.addCurve(to: CGPoint(x: 125, y: 262),
                                 control1: CGPoint(x: 85, y: 271), control2: CGPoint(x: 115, y: 276))
                contour.addQuadCurve(to: CGPoint(x: 127, y: 225), control: CGPoint(x: 129, y: 247))
                side.clip(to: contour)
                side.opacity = 0.88
                side.fill(contour, with: .radialGradient(
                    Gradient(colors: [Color(red: 1, green: 0.32, blue: 0.25),
                                      Color(red: 0.64, green: 0.05, blue: 0.04), .red]),
                    center: CGPoint(x: 99, y: 239), startRadius: 0, endRadius: 39))
                for y in stride(from: CGFloat(195), through: 265, by: 1.6) {
                    var fiber = Path()
                    fiber.move(to: CGPoint(x: 128, y: y))
                    fiber.addQuadCurve(to: CGPoint(x: 78, y: y + 23),
                                       control: CGPoint(x: 95, y: y + 6))
                    side.stroke(fiber, with: .color(.white.opacity(0.16)), lineWidth: 0.6)
                }
            }
            return
        }
        let prefix = layer.name == "forearms" ? "" : gender.rawValue.lowercased() + "_"
        let image = Image("Recovery_" + prefix + layer.name)
        guard let source = layer.source, let target = layer.target else {
            context.draw(image, in: bounds)
            return
        }
        let sx = target.width / source.width
        let sy = target.height / source.height
        for right in [false, true] {
            var half = context
            let x = right ? bounds.width - target.maxX : target.minX
            let sourceX = right ? 887 - source.maxX : source.minX
            half.clip(to: Path(CGRect(x: x, y: target.minY, width: target.width, height: target.height)))
            half.draw(image, in: CGRect(x: x - sourceX * sx, y: target.minY - source.minY * sy,
                                        width: 887 * sx, height: 1774 * sy))
        }
    }

    var body: some View {
        let layers = side == .front ? front : Self.back
        Image("Recovery_\(gender.rawValue.lowercased())_\(side.rawValue.lowercased())")
            .resizable()
            .aspectRatio(0.5, contentMode: .fit)
            .overlay {
                Canvas { context, size in
                    context.scaleBy(x: size.width / 256, y: size.height / 512)
                    // Draw primary highlights last where adjacent muscles overlap.
                    for level in [1, 2, 3] {
                        let isPrimary = level == 3
                        var pass = context
                        if !isPrimary {
                            var orange = ColorMatrix()
                            orange.g1 = 0.46
                            orange.g2 = 0.36
                            orange.r1 = 1.22
                            pass.addFilter(.colorMatrix(orange))
                        }
                        for layer in layers {
                            let ids = layer.group.svgIDs
                            guard !(isPrimary ? primary : level == 2 ? secondary : low).isDisjoint(with: ids) else { continue }
                            if level == 1 { pass.opacity = 0.35 }
                            draw(layer, in: &pass, bounds: CGRect(x: 0, y: 0, width: 256, height: 512))
                        }
                    }
                }
            }
            .accessibilityHidden(true)
    }

}

// MARK: - AnimatedMuscleMapView (main entry point)

struct AnimatedMuscleMapView: View {
    let exercise: Exercise

    @State private var gender = BodyGender.profileChoice
    @State private var side: BodySide     = .front

    private var targets: [MuscleGroup] {
        let name = exercise.primaryMuscle.trimmingCharacters(in: .whitespacesAndNewlines)
        if let group = MuscleGroup.allCases.first(where: {
            $0.rawValue.caseInsensitiveCompare(name) == .orderedSame
        }) {
            return [group]
        }
        return MuscleGroup.groups(for: name)
    }
    private var primaryIDs: [String] {
        targets.flatMap { $0.svgIDs }
    }
    private var secondaryIDs: [String] {
        // For full-body / cardio: highlight everything lightly
        if targets.contains(.cardio) {
            return MuscleGroup.allCases.flatMap { $0.svgIDs }
        }
        if let names = BundledLibrary.movements[exercise.id]?.secondary {
            return names.flatMap { MuscleGroup.groups(for: $0) }.flatMap { $0.svgIDs }
        }
        return targets.flatMap { $0.secondarySvgIDs }
    }

    var body: some View {
        VStack(spacing: 14) {
            // ── Header ────────────────────────────────────────
            HStack(spacing: 8) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)
                Text("Muscle Map")
                    .font(.headline)
                Spacer()
                if !exercise.primaryMuscle.isEmpty {
                    Text(exercise.primaryMuscle)
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.red.opacity(0.85), in: Capsule())
                }
            }

            Text("Illustrative muscle groups · Activation is not measured.")
                .font(.footnote)
            // ── Pickers ───────────────────────────────────────
            HStack(spacing: 10) {
                Picker("Body diagram", selection: $gender) {
                    ForEach(BodyGender.allCases, id: \.self) { g in
                        Label(g.rawValue,
                              systemImage: g == .male ? "person" : "person.fill")
                            .tag(g)
                    }
                }
                .pickerStyle(.segmented)

                Picker("Side", selection: $side) {
                    Text("Front").tag(BodySide.front)
                    Text("Back").tag(BodySide.back)
                }
                .pickerStyle(.segmented)
            }

            // ── Body diagram + muscle list ────────────────────
            HStack(alignment: .top, spacing: 16) {
                MuscleFigure(
                    gender: gender,
                    side: side,
                    primary: Set(primaryIDs),
                    secondary: Set(secondaryIDs).subtracting(primaryIDs)
                )
                .frame(width: 150, height: 300)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(.systemBackground))
                        .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 2)
                )

                // Muscle list + legend
                VStack(alignment: .leading, spacing: 10) {
                    if targets.isEmpty {
                        Text("No muscle data")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("PRIMARY")
                            .font(.caption2.bold())
                            .foregroundStyle(.secondary)

                        ForEach(targets, id: \.self) { muscle in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(Color.red.opacity(0.85))
                                    .frame(width: 9, height: 9)
                                Text(muscle.rawValue)
                                    .font(.subheadline.weight(.medium))
                            }
                        }
                    }

                    Divider().padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 6) {
                        legendRow(color: .red.opacity(0.85),              label: "Targeted")
                        legendRow(color: .orange.opacity(0.65),           label: "Secondary")
                        legendRow(color: Color(.systemFill).opacity(0.8), label: "Rest")
                    }

                    Spacer()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .onAppear {
            // Auto-select the best side for the exercise
            let hasFrontMuscle = targets.contains(where: { $0.prefersFrontView })
            side = hasFrontMuscle ? .front : .back
        }
    }

    private func legendRow(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 14, height: 10)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Preview

#Preview("Chest – Male Front") {
    let ex = Exercise(name: "Bench Press", primaryMuscle: "Chest", equipment: "Barbell")
    return ScrollView {
        AnimatedMuscleMapView(exercise: ex)
            .padding()
    }
    .background(Color(.systemGroupedBackground))
}

#Preview("Back – Female") {
    let ex = Exercise(name: "Deadlift", primaryMuscle: "Back")
    return ScrollView {
        AnimatedMuscleMapView(exercise: ex)
            .padding()
    }
    .background(Color(.systemGroupedBackground))
}

#Preview("Quads") {
    let ex = Exercise(name: "Barbell Back Squat", primaryMuscle: "Quadriceps")
    return ScrollView {
        AnimatedMuscleMapView(exercise: ex)
            .padding()
    }
    .background(Color(.systemGroupedBackground))
}
