/// RGB values are kept independent of UI frameworks for contrast tests.
struct PerformancePalette {
    let background, surface, elevated: UInt32
    let text, secondary, accent, onAccent, accentText, outline: UInt32
    let analytics, coach, achievement, destructive: UInt32

    static let muscle: UInt32 = 0xE52B24
    static let sky: UInt32 = 0x38BDF8
    static let purple: UInt32 = 0xA78BFA
    static let gold: UInt32 = 0xF5C451

    static func resolve(dark: Bool, increased: Bool) -> Self {
        if dark {
            return Self(
                background: 0x0B0D10, surface: 0x171B22, elevated: 0x222832,
                text: increased ? 0xFFFFFF : 0xF8FAFC,
                secondary: increased ? 0xE2E8F0 : 0x94A3B8,
                accent: 0xC5F82A, onAccent: 0x0B0D10, accentText: 0xC5F82A,
                outline: increased ? 0xE2E8F0 : 0x94A3B8,
                analytics: increased ? 0xBAE6FD : sky,
                coach: increased ? 0xDDD6FE : purple,
                achievement: increased ? 0xFDE68A : gold,
                destructive: increased ? 0xFECACA : 0xFF9898
            )
        }
        return Self(
            background: 0xF4F6F8, surface: 0xFFFFFF, elevated: 0xE9EDF2,
            text: increased ? 0x000000 : 0x111827,
            secondary: increased ? 0x273449 : 0x526278,
            accent: increased ? 0x305006 : 0x4D7C0F,
            onAccent: 0xFFFFFF, accentText: increased ? 0x254007 : 0x40680D,
            outline: increased ? 0x273449 : 0x64748B,
            analytics: increased ? 0x073B59 : 0x075985,
            coach: increased ? 0x422078 : 0x6334A7,
            achievement: increased ? 0x482B00 : 0x805000,
            destructive: increased ? 0x770D11 : 0xAB1D21
        )
    }
}

enum PerformanceProgress {
    static func fraction(_ value: Double) -> Double {
        value.isFinite ? min(max(value, 0), 1) : 0
    }
}
