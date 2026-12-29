import SwiftUI

// MARK: - Exercise Animation View
// Renders a looping animated illustration for an exercise based on its muscle group.
// Used as a fallback when no custom image/video media has been added.

struct ExerciseAnimationView: View {
    let exercise: Exercise
    var size: CGFloat = 48

    var body: some View {
        let config = AnimationConfig.config(for: exercise)
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                .fill(config.background)
            config.animation(size)
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
    }
}

// MARK: - Animation Config

private struct AnimationConfig {
    let background: AnyShapeStyle
    let animation: (CGFloat) -> AnyView

    static func config(for exercise: Exercise) -> AnimationConfig {
        if BundledLibrary.movements[exercise.id] != nil {
            return AnimationConfig(background: AnyShapeStyle(Color.secondary.opacity(0.1))) { size in
                AnyView(Image(systemName: "figure.strengthtraining.functional")
                    .font(.system(size: size * 0.45)).foregroundStyle(.secondary)
                    .accessibilityLabel("Demonstration unavailable"))
            }
        }
        let muscle = exercise.primaryMuscle.lowercased()
        let isCardio = exercise.isCardio

        if isCardio || muscle.hasPrefix("cardio") {
            return cardioConfig()
        } else if muscle.contains("chest") {
            return chestConfig()
        } else if muscle.contains("back") || muscle.contains("lat") {
            return backConfig()
        } else if muscle.contains("shoulder") || muscle.contains("delt") {
            return shoulderConfig()
        } else if muscle.contains("bicep") {
            return bicepsConfig()
        } else if muscle.contains("tricep") {
            return tricepsConfig()
        } else if muscle.contains("quad") || muscle.contains("leg") {
            return quadsConfig()
        } else if muscle.contains("hamstring") {
            return hamstringConfig()
        } else if muscle.contains("glute") {
            return gluteConfig()
        } else if muscle.contains("calf") || muscle.contains("calve") {
            return calvesConfig()
        } else if muscle.contains("core") || muscle.contains("ab") {
            return coreConfig()
        } else if muscle.contains("trap") {
            return trapConfig()
        } else if muscle.contains("full") || muscle.contains("plyometric") {
            return fullBodyConfig()
        } else {
            return defaultConfig()
        }
    }

    // MARK: Individual Configs

    static func cardioConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.pink.opacity(0.25), Color.red.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(CardioAnimation(size: size)) }
        )
    }
    static func chestConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.blue.opacity(0.2), Color.cyan.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(ChestAnimation(size: size)) }
        )
    }
    static func backConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.indigo.opacity(0.2), Color.purple.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(BackAnimation(size: size)) }
        )
    }
    static func shoulderConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.orange.opacity(0.22), Color.yellow.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(ShoulderAnimation(size: size)) }
        )
    }
    static func bicepsConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.green.opacity(0.22), Color.mint.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(BicepsAnimation(size: size)) }
        )
    }
    static func tricepsConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.teal.opacity(0.22), Color.cyan.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(TricepsAnimation(size: size)) }
        )
    }
    static func quadsConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.purple.opacity(0.2), Color.indigo.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(QuadsAnimation(size: size)) }
        )
    }
    static func hamstringConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.brown.opacity(0.22), Color.orange.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(HamstringAnimation(size: size)) }
        )
    }
    static func gluteConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.pink.opacity(0.22), Color.purple.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(GluteAnimation(size: size)) }
        )
    }
    static func calvesConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.mint.opacity(0.22), Color.green.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(CalvesAnimation(size: size)) }
        )
    }
    static func coreConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.yellow.opacity(0.22), Color.orange.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(CoreAnimation(size: size)) }
        )
    }
    static func trapConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.gray.opacity(0.22), Color.blue.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(TrapAnimation(size: size)) }
        )
    }
    static func fullBodyConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(LinearGradient(colors: [Color.red.opacity(0.2), Color.orange.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing)),
            animation: { size in AnyView(FullBodyAnimation(size: size)) }
        )
    }
    static func defaultConfig() -> AnimationConfig {
        AnimationConfig(
            background: AnyShapeStyle(Color(.secondarySystemFill)),
            animation: { size in AnyView(DefaultExerciseAnimation(size: size)) }
        )
    }
}

// MARK: - Shared Stick Figure Helper

private struct StickFigure: View {
    let size: CGFloat
    let color: Color
    var armAngle: Double = 0      // degrees arm raised
    var legAngle: Double = 0      // degrees leg spread
    var bodyOffsetY: CGFloat = 0

    var body: some View {
        let unit = size / 10
        Canvas { ctx, _ in
            let cx = size / 2
            let headY = unit * 0.8 + bodyOffsetY
            let neckY = unit * 1.6 + bodyOffsetY
            let hipY  = unit * 4.0 + bodyOffsetY
            let kneeY = unit * 6.2 + bodyOffsetY
            let footY = unit * 8.4 + bodyOffsetY
            let shoulderY = unit * 2.0 + bodyOffsetY

            // Head
            let headPath = Path(ellipseIn: CGRect(x: cx - unit * 0.7, y: headY - unit * 0.7,
                                                   width: unit * 1.4, height: unit * 1.4))
            ctx.stroke(headPath, with: .color(color), lineWidth: max(1.2, unit * 0.22))

            // Body
            var bodyPath = Path()
            bodyPath.move(to: CGPoint(x: cx, y: neckY))
            bodyPath.addLine(to: CGPoint(x: cx, y: hipY))
            ctx.stroke(bodyPath, with: .color(color), lineWidth: max(1.2, unit * 0.22))

            let armRad = armAngle * .pi / 180
            let legRad = legAngle * .pi / 180

            // Left arm
            var leftArm = Path()
            let lShoulder = CGPoint(x: cx, y: shoulderY)
            let lElbow = CGPoint(x: cx - unit * 1.5 * cos(CGFloat(armRad) - 0.5),
                                 y: shoulderY + unit * 1.4 * sin(0.5 + CGFloat(armRad)))
            let lWrist = CGPoint(x: lElbow.x - unit * cos(CGFloat(armRad) + 0.3),
                                 y: lElbow.y + unit * 1.2 * sin(0.3 + CGFloat(armRad) * 0.5))
            leftArm.move(to: lShoulder); leftArm.addLine(to: lElbow); leftArm.addLine(to: lWrist)
            ctx.stroke(leftArm, with: .color(color), lineWidth: max(1.2, unit * 0.2))

            // Right arm
            var rightArm = Path()
            let rShoulder = CGPoint(x: cx, y: shoulderY)
            let rElbow = CGPoint(x: cx + unit * 1.5 * cos(CGFloat(armRad) - 0.5),
                                 y: shoulderY + unit * 1.4 * sin(0.5 + CGFloat(armRad)))
            let rWrist = CGPoint(x: rElbow.x + unit * cos(CGFloat(armRad) + 0.3),
                                 y: rElbow.y + unit * 1.2 * sin(0.3 + CGFloat(armRad) * 0.5))
            rightArm.move(to: rShoulder); rightArm.addLine(to: rElbow); rightArm.addLine(to: rWrist)
            ctx.stroke(rightArm, with: .color(color), lineWidth: max(1.2, unit * 0.2))

            // Left leg
            var leftLeg = Path()
            let lHip = CGPoint(x: cx, y: hipY)
            let lKnee = CGPoint(x: cx - unit * 1.1 * sin(CGFloat(legRad) + 0.3),
                                y: kneeY)
            let lFoot = CGPoint(x: lKnee.x - unit * 0.5 * sin(CGFloat(legRad) * 0.5),
                                y: footY)
            leftLeg.move(to: lHip); leftLeg.addLine(to: lKnee); leftLeg.addLine(to: lFoot)
            ctx.stroke(leftLeg, with: .color(color), lineWidth: max(1.2, unit * 0.2))

            // Right leg
            var rightLeg = Path()
            let rHip = CGPoint(x: cx, y: hipY)
            let rKnee = CGPoint(x: cx + unit * 1.1 * sin(CGFloat(legRad) + 0.3),
                                y: kneeY)
            let rFoot = CGPoint(x: rKnee.x + unit * 0.5 * sin(CGFloat(legRad) * 0.5),
                                y: footY)
            rightLeg.move(to: rHip); rightLeg.addLine(to: rKnee); rightLeg.addLine(to: rFoot)
            ctx.stroke(rightLeg, with: .color(color), lineWidth: max(1.2, unit * 0.2))
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Cardio Animation (running heartbeat)

private struct CardioAnimation: View {
    let size: CGFloat
    @State private var phase: Double = 0

    var body: some View {
        ZStack {
            // Running stick figure
            StickFigure(
                size: size * 0.82,
                color: .pink,
                armAngle: 35 + 22 * sin(phase * .pi * 2),
                legAngle: 0.4 + 0.3 * sin(phase * .pi * 2),
                bodyOffsetY: size * 0.03 * CGFloat(sin(phase * .pi * 4))
            )
            // Small heart pulse
            Image(systemName: "heart.fill")
                .font(.system(size: size * 0.18))
                .foregroundStyle(.pink)
                .scaleEffect(0.85 + 0.22 * sin(phase * .pi * 2))
                .offset(x: size * 0.28, y: -size * 0.28)
        }
        .onAppear { withAnimation(.linear(duration: 0.55).repeatForever(autoreverses: false)) { phase = 1 } }
    }
}

// MARK: - Chest Animation (bench press)

private struct ChestAnimation: View {
    let size: CGFloat
    @State private var pressing = false

    var body: some View {
        ZStack {
            // Bench
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.blue.opacity(0.3))
                .frame(width: size * 0.7, height: size * 0.1)
                .offset(y: size * 0.25)
            // Figure lying on bench pressing up
            StickFigure(
                size: size * 0.78,
                color: .blue,
                armAngle: pressing ? 80 : 30,
                legAngle: 0.1
            )
            .rotationEffect(.degrees(pressing ? -2 : 0))
            // Barbell
            Capsule()
                .fill(Color.blue.opacity(0.7))
                .frame(width: size * 0.6, height: size * 0.05)
                .offset(y: pressing ? -size * 0.25 : -size * 0.08)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pressing = true }
        }
    }
}

// MARK: - Back Animation (pull-up / row)

private struct BackAnimation: View {
    let size: CGFloat
    @State private var pulling = false

    var body: some View {
        ZStack {
            // Bar at top
            Capsule()
                .fill(Color.indigo.opacity(0.6))
                .frame(width: size * 0.65, height: size * 0.06)
                .offset(y: -size * 0.34)
            StickFigure(
                size: size * 0.82,
                color: .indigo,
                armAngle: pulling ? 85 : 30,
                legAngle: 0.2,
                bodyOffsetY: pulling ? size * 0.05 : size * 0.18
            )
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) { pulling = true }
        }
    }
}

// MARK: - Shoulder Animation (overhead press)

private struct ShoulderAnimation: View {
    let size: CGFloat
    @State private var pressing = false

    var body: some View {
        ZStack {
            StickFigure(
                size: size * 0.82,
                color: .orange,
                armAngle: pressing ? 160 : 60,
                legAngle: 0.15
            )
            // Barbell overhead
            Capsule()
                .fill(Color.orange.opacity(0.7))
                .frame(width: size * 0.6, height: size * 0.05)
                .offset(y: pressing ? -size * 0.36 : -size * 0.14)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.95).repeatForever(autoreverses: true)) { pressing = true }
        }
    }
}

// MARK: - Biceps Animation (curl)

private struct BicepsAnimation: View {
    let size: CGFloat
    @State private var curling = false

    var body: some View {
        ZStack {
            StickFigure(
                size: size * 0.82,
                color: .green,
                armAngle: curling ? 140 : 10,
                legAngle: 0.1
            )
            // Dumbbell indicator
            Capsule()
                .fill(Color.green.opacity(0.8))
                .frame(width: size * 0.22, height: size * 0.06)
                .offset(x: size * 0.28, y: curling ? -size * 0.05 : size * 0.2)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) { curling = true }
        }
    }
}

// MARK: - Triceps Animation (pushdown / extension)

private struct TricepsAnimation: View {
    let size: CGFloat
    @State private var extending = false

    var body: some View {
        ZStack {
            StickFigure(
                size: size * 0.82,
                color: .teal,
                armAngle: extending ? 10 : 80,
                legAngle: 0.12
            )
            // Rope/cable indicator
            Path { p in
                p.move(to: CGPoint(x: size * 0.5, y: 0))
                p.addLine(to: CGPoint(x: size * 0.5, y: size * 0.2))
            }
            .stroke(Color.teal.opacity(0.5), lineWidth: 2)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { extending = true }
        }
    }
}

// MARK: - Quads Animation (squat)

private struct QuadsAnimation: View {
    let size: CGFloat
    @State private var squatting = false

    var body: some View {
        ZStack {
            StickFigure(
                size: size * 0.82,
                color: .purple,
                armAngle: 45,
                legAngle: squatting ? 0.7 : 0.1,
                bodyOffsetY: squatting ? size * 0.12 : 0
            )
            // Barbell on back
            Capsule()
                .fill(Color.purple.opacity(0.6))
                .frame(width: size * 0.6, height: size * 0.05)
                .offset(y: squatting ? -size * 0.08 : -size * 0.18)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { squatting = true }
        }
    }
}

// MARK: - Hamstring Animation (RDL)

private struct HamstringAnimation: View {
    let size: CGFloat
    @State private var hinging = false

    var body: some View {
        ZStack {
            StickFigure(
                size: size * 0.82,
                color: Color.brown,
                armAngle: 10,
                legAngle: hinging ? 0.05 : 0.1,
                bodyOffsetY: hinging ? size * 0.05 : 0
            )
            .rotationEffect(.degrees(hinging ? 40 : 0), anchor: .bottom)
            // Bar
            Capsule()
                .fill(Color.brown.opacity(0.7))
                .frame(width: size * 0.5, height: size * 0.05)
                .offset(y: hinging ? size * 0.06 : size * 0.24)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { hinging = true }
        }
    }
}

// MARK: - Glute Animation (hip thrust)

private struct GluteAnimation: View {
    let size: CGFloat
    @State private var thrusting = false

    var body: some View {
        ZStack {
            // Bench
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.pink.opacity(0.3))
                .frame(width: size * 0.5, height: size * 0.1)
                .offset(x: -size * 0.1, y: size * 0.1)
            StickFigure(
                size: size * 0.82,
                color: .pink,
                armAngle: 20,
                legAngle: 0.35,
                bodyOffsetY: thrusting ? -size * 0.1 : size * 0.08
            )
            .rotationEffect(.degrees(thrusting ? -15 : 5), anchor: .bottom)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) { thrusting = true }
        }
    }
}

// MARK: - Calves Animation (calf raise)

private struct CalvesAnimation: View {
    let size: CGFloat
    @State private var raised = false

    var body: some View {
        ZStack {
            // Step platform
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.mint.opacity(0.35))
                .frame(width: size * 0.55, height: size * 0.07)
                .offset(y: size * 0.35)
            StickFigure(
                size: size * 0.82,
                color: .mint,
                armAngle: 15,
                legAngle: 0.05,
                bodyOffsetY: raised ? -size * 0.08 : 0
            )
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { raised = true }
        }
    }
}

// MARK: - Core Animation (plank / crunch)

private struct CoreAnimation: View {
    let size: CGFloat
    @State private var crunching = false

    var body: some View {
        ZStack {
            StickFigure(
                size: size * 0.82,
                color: .yellow,
                armAngle: crunching ? 30 : 5,
                legAngle: crunching ? 0.4 : 0.1,
                bodyOffsetY: 0
            )
            // Core highlight arc
            Circle()
                .trim(from: 0.35, to: 0.65)
                .stroke(Color.yellow.opacity(0.5), lineWidth: 2.5)
                .frame(width: size * 0.35, height: size * 0.35)
                .offset(y: size * 0.05)
                .scaleEffect(crunching ? 1.12 : 0.9)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.75).repeatForever(autoreverses: true)) { crunching = true }
        }
    }
}

// MARK: - Trap Animation (shrug)

private struct TrapAnimation: View {
    let size: CGFloat
    @State private var shrugging = false

    var body: some View {
        ZStack {
            StickFigure(
                size: size * 0.82,
                color: .gray,
                armAngle: 8,
                legAngle: 0.1,
                bodyOffsetY: shrugging ? -size * 0.04 : 0
            )
            // Shoulder highlight
            Capsule()
                .fill(Color.gray.opacity(0.35))
                .frame(width: size * 0.5, height: size * 0.07)
                .offset(y: shrugging ? -size * 0.1 : -size * 0.06)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.65).repeatForever(autoreverses: true)) { shrugging = true }
        }
    }
}

// MARK: - Full Body Animation (burpee / kettlebell)

private struct FullBodyAnimation: View {
    let size: CGFloat
    @State private var phase: Double = 0

    var body: some View {
        ZStack {
            StickFigure(
                size: size * 0.82,
                color: .red,
                armAngle: 20 + 100 * abs(sin(phase * .pi)),
                legAngle: 0.1 + 0.5 * abs(sin(phase * .pi)),
                bodyOffsetY: size * 0.08 * CGFloat(-abs(sin(phase * .pi)))
            )
            // Kettlebell or jump arc indicator
            Circle()
                .stroke(Color.orange.opacity(0.45), lineWidth: 2)
                .frame(width: size * 0.18, height: size * 0.18)
                .offset(y: -size * 0.38 * CGFloat(abs(sin(phase * .pi))))
        }
        .onAppear {
            withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) { phase = 1 }
        }
    }
}

// MARK: - Default Animation

private struct DefaultExerciseAnimation: View {
    let size: CGFloat
    @State private var rotating = false

    var body: some View {
        Image(systemName: "figure.strengthtraining.traditional")
            .font(.system(size: size * 0.45))
            .foregroundStyle(.secondary)
            .scaleEffect(rotating ? 1.08 : 0.95)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { rotating = true }
            }
    }
}

// MARK: - Large (Detail) version

struct ExerciseAnimationDetailView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let exercise: Exercise
    var height: CGFloat = 240

    var body: some View {
        let config = AnimationConfig.config(for: exercise)
        ZStack {
            Rectangle().fill(config.background)
            if reduceMotion {
                Image(systemName: exercise.exerciseType.systemImage).font(.largeTitle)
            } else {
                config.animation(height * 0.72)
            }
            // Muscle group label badge
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Text(exercise.primaryMuscle.isEmpty ? exercise.exerciseType.displayName : exercise.primaryMuscle)
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(12)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
    }
}
