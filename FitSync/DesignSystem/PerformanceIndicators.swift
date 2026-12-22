import SwiftUI

struct PerformanceStatistic: View {
    let title: LocalizedStringKey
    let value: Text
    let symbol: String
    var tint = Performance.Ink.analytics

    var body: some View {
        VStack(alignment: .leading, spacing: Performance.Space.xs) {
            Label(title, systemImage: symbol)
                .font(Performance.TypeStyle.detail.weight(.semibold))
                .foregroundStyle(tint)
            value
                .font(Performance.TypeStyle.statistic)
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
        .performanceCard()
        .accessibilityElement(children: .combine)
    }
}

struct PerformanceProgressIndicator: View {
    enum Kind { case bar, ring }
    let title: LocalizedStringKey
    let value: Double
    let kind: Kind
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let fraction = PerformanceProgress.fraction(value)
        VStack(alignment: .leading, spacing: Performance.Space.xs) {
            Text(title).font(Performance.TypeStyle.card).fixedSize(horizontal: false, vertical: true)
            if kind == .ring {
                Circle()
                    .stroke(Performance.Ink.elevated, lineWidth: Performance.Size.stroke)
                    .overlay {
                        Circle().trim(from: 0, to: fraction)
                            .stroke(Performance.Ink.accentText, style: StrokeStyle(lineWidth: Performance.Size.stroke, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: Performance.Size.ring, height: Performance.Size.ring)
                    .padding(Performance.Space.xxs)
            } else {
                ProgressView(value: fraction)
                    .progressViewStyle(.linear)
                    .tint(Performance.Ink.accentText)
            }
            Text(fraction, format: .percent.precision(.fractionLength(0)))
                .font(Performance.TypeStyle.detail).monospacedDigit()
        }
        .animation(Performance.feedback(reduceMotion: reduceMotion), value: fraction)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(fraction, format: .percent.precision(.fractionLength(0))))
    }
}

struct PerformanceState: View {
    enum Kind {
        case empty(symbol: String)
        case loading
        case failure
    }

    let kind: Kind
    let title: LocalizedStringKey
    var detail: Text?
    var actionTitle: LocalizedStringKey?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: Performance.Space.sm) {
            switch kind {
            case .loading:
                ProgressView().tint(Performance.Ink.accentText).accessibilityHidden(true)
            case .empty(let symbol):
                Image(systemName: symbol).foregroundStyle(Performance.Ink.secondary).accessibilityHidden(true)
            case .failure:
                Image(systemName: "exclamationmark.triangle").foregroundStyle(Performance.Ink.destructive).accessibilityHidden(true)
            }
            Text(title).font(Performance.TypeStyle.card).fixedSize(horizontal: false, vertical: true)
            detail?.font(Performance.TypeStyle.body).foregroundStyle(Performance.Ink.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if let actionTitle, let action {
                Button(actionTitle, action: action).buttonStyle(PerformanceButtonStyle(kind: .secondary))
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .performanceCard()
    }
}
