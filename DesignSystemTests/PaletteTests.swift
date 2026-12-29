import Foundation
import Testing
@testable import Palette

private func luminance(_ rgb: UInt32) -> Double {
    func channel(_ shift: Int) -> Double {
        let value = Double((rgb >> shift) & 255) / 255
        return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
}

private func contrast(_ a: UInt32, _ b: UInt32) -> Double {
    let x = luminance(a), y = luminance(b)
    return (max(x, y) + 0.05) / (min(x, y) + 0.05)
}

@Test(arguments: [false, true], [false, true])
func semanticContrast(dark: Bool, increased: Bool) {
    let p = PerformancePalette.resolve(dark: dark, increased: increased)
    for surface in [p.background, p.surface, p.elevated] {
        for ink in [p.text, p.secondary, p.accentText, p.analytics, p.coach, p.achievement, p.destructive] {
            #expect(contrast(ink, surface) >= 4.5)
        }
        #expect(contrast(p.outline, surface) >= 3)
        #expect(contrast(p.accent, surface) >= 3)
    }
    #expect(contrast(p.onAccent, p.accent) >= 4.5)
}

@Test func progressBounds() {
    #expect(PerformanceProgress.fraction(-1) == 0)
    #expect(PerformanceProgress.fraction(0.65) == 0.65)
    #expect(PerformanceProgress.fraction(1.1) == 1)
    #expect(PerformanceProgress.fraction(.nan) == 0)
    #expect(PerformanceProgress.fraction(.infinity) == 0)
}
