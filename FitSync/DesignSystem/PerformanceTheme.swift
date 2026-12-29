import SwiftUI
import UIKit

enum Performance {
    enum Space {
        static let xxs: CGFloat = 4, xs: CGFloat = 8, sm: CGFloat = 12
        static let md: CGFloat = 16, lg: CGFloat = 20, xl: CGFloat = 24, xxl: CGFloat = 32
    }

    enum Size {
        static let target: CGFloat = 44, input: CGFloat = 52, button: CGFloat = 56
        static let ring: CGFloat = 56, stroke: CGFloat = 6
    }

    enum Radius {
        static let input: CGFloat = 14, button: CGFloat = 16, card: CGFloat = 20
    }

    enum TypeStyle {
        static let title = Font.largeTitle.bold()
        static let section = Font.title2.bold()
        static let card = Font.headline
        static let body = Font.body
        static let detail = Font.footnote
        static let statistic = Font.system(.title, design: .rounded, weight: .bold)
    }

    enum Ink {
        private static func color(_ rgb: UInt32) -> UIColor {
            UIColor(red: CGFloat(rgb >> 16) / 255,
                    green: CGFloat((rgb >> 8) & 255) / 255,
                    blue: CGFloat(rgb & 255) / 255, alpha: 1)
        }

        private static func adaptive(_ key: KeyPath<PerformancePalette, UInt32>) -> Color {
            Color(uiColor: UIColor { traits in
                let palette = PerformancePalette.resolve(
                    dark: traits.userInterfaceStyle == .dark,
                    increased: traits.accessibilityContrast == .high
                )
                return color(palette[keyPath: key])
            })
        }

        static let completed = Color(uiColor: UIColor { traits in
            color(traits.userInterfaceStyle == .dark ? 0x81D99B : 0x166337)
        })

        static let background = adaptive(\.background)
        static let surface = adaptive(\.surface)
        static let elevated = adaptive(\.elevated)
        static let text = adaptive(\.text)
        static let secondary = adaptive(\.secondary)
        static let accent = adaptive(\.accent)
        static let onAccent = adaptive(\.onAccent)
        static let accentText = adaptive(\.accentText)
        static let outline = adaptive(\.outline)
        static let analytics = adaptive(\.analytics)
        static let coach = adaptive(\.coach)
        static let achievement = adaptive(\.achievement)
        static let destructive = adaptive(\.destructive)
        static let muscle = Color(uiColor: color(PerformancePalette.muscle))
    }

    static func feedback(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeOut(duration: 0.16)
    }
}

extension View {
    func performanceList() -> some View {
        listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Performance.Ink.background.ignoresSafeArea())
            .tint(Performance.Ink.accentText)
    }

    func performanceCard() -> some View {
        padding(Performance.Space.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(Performance.Ink.text)
            .background(Performance.Ink.surface, in: .rect(cornerRadius: Performance.Radius.card))
    }

    func performanceScreen() -> some View {
        padding(.horizontal, Performance.Space.lg)
            .foregroundStyle(Performance.Ink.text)
            .tint(Performance.Ink.accentText)
            .background(Performance.Ink.background.ignoresSafeArea())
    }

    func performanceFloatingSurface() -> some View {
        modifier(PerformanceFloatingSurface())
    }
}

private struct PerformanceFloatingSurface: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let solid = opaque || contrast == .increased
        content
            .background(solid ? AnyShapeStyle(Performance.Ink.surface) : AnyShapeStyle(.regularMaterial),
                        in: .rect(cornerRadius: Performance.Radius.card))
            .shadow(color: .black.opacity(solid ? 0 : 0.08), radius: Performance.Space.xs, y: Performance.Space.xxs)
    }
}
