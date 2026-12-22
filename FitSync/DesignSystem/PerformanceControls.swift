import SwiftUI

struct PerformanceButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, icon }
    let kind: Kind
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let filled = kind == .primary && enabled && configuration.role != .destructive
        let foreground = configuration.role == .destructive ? Performance.Ink.destructive : Performance.Ink.accentText
        let icon = kind == .icon
        configuration.label
            .font(Performance.TypeStyle.card)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(icon ? Performance.Space.xs : Performance.Space.sm)
            .frame(minWidth: Performance.Size.target, maxWidth: icon ? nil : .infinity,
                   minHeight: icon ? Performance.Size.target : Performance.Size.button)
            .foregroundStyle(enabled ? (filled ? Performance.Ink.onAccent : foreground) : Performance.Ink.secondary)
            .background(filled ? Performance.Ink.accent : Performance.Ink.elevated,
                        in: .rect(cornerRadius: Performance.Radius.button))
            .overlay {
                if configuration.isPressed || !enabled {
                    RoundedRectangle(cornerRadius: Performance.Radius.button)
                        .strokeBorder(Performance.Ink.outline, style: StrokeStyle(lineWidth: 2, dash: enabled ? [] : [4]))
                }
            }
            .contentShape(Rectangle())
            .animation(Performance.feedback(reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

/// Works with native text and format-based numeric fields, preserving caller-owned bindings.
private struct PerformanceInput: ViewModifier {
    let label: LocalizedStringKey
    let symbol: String?
    let error: Text?
    var externalFocus: Bool? = nil
    @FocusState private var internalFocus: Bool
    private var focused: Bool { externalFocus ?? internalFocus }

    func body(content: Content) -> some View {
        VStack(alignment: .leading, spacing: Performance.Space.xs) {
            Text(label).font(Performance.TypeStyle.card).accessibilityHidden(true)
            HStack(spacing: Performance.Space.xs) {
                if let symbol {
                    Image(systemName: symbol).foregroundStyle(Performance.Ink.secondary).accessibilityHidden(true)
                }
                // Multi-field editors own their focus so keyboard actions can move between rows.
                Group {
                    if externalFocus == nil {
                        content.focused($internalFocus)
                    } else {
                        content
                    }
                }
                .textFieldStyle(.plain)
                .font(Performance.TypeStyle.body)
            }
            .padding(.horizontal, Performance.Space.sm)
            .padding(.vertical, Performance.Space.xs)
            .frame(minHeight: Performance.Size.input)
            .background(Performance.Ink.surface, in: .rect(cornerRadius: Performance.Radius.input))
            .overlay {
                RoundedRectangle(cornerRadius: Performance.Radius.input)
                    .strokeBorder(error != nil ? Performance.Ink.destructive :
                                    (focused ? Performance.Ink.accentText : Performance.Ink.outline),
                                  lineWidth: focused || error != nil ? 2 : 1)
                    .allowsHitTesting(false)
            }
            if let error {
                Label { error } icon: { Image(systemName: "exclamationmark.circle") }
                    .font(Performance.TypeStyle.detail)
                    .foregroundStyle(Performance.Ink.destructive)
            }
        }
        .foregroundStyle(Performance.Ink.text)
        .tint(Performance.Ink.accentText)
    }
}

extension View {
    func performanceInput(_ label: LocalizedStringKey, symbol: String? = nil, error: Text? = nil,
                          isFocused: Bool? = nil, spokenLabel: LocalizedStringKey? = nil) -> some View {
        accessibilityLabel(Text(spokenLabel ?? label))
            .accessibilityHint(error ?? Text(verbatim: ""))
            .modifier(PerformanceInput(label: label, symbol: symbol, error: error, externalFocus: isFocused))
    }
}

struct PerformanceSearchField: View {
    let label: LocalizedStringKey
    @Binding var query: String

    var body: some View {
        HStack(spacing: Performance.Space.xxs) {
            TextField(label, text: $query)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Label("Clear search", systemImage: "xmark.circle.fill")
                        .labelStyle(.iconOnly)
                        .frame(minWidth: Performance.Size.target, minHeight: Performance.Size.target)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
            }
        }
        .modifier(PerformanceInput(label: label, symbol: "magnifyingglass", error: nil))
    }
}

struct PerformanceSelectionStyle: ToggleStyle {
    enum Kind { case chip, card }
    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        let selected = configuration.isOn
        let card = kind == .card
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: Performance.Space.xs) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .accessibilityHidden(true)
                configuration.label.fixedSize(horizontal: false, vertical: true)
            }
            .font(card ? Performance.TypeStyle.card : .subheadline.weight(.medium))
            .padding(.horizontal, Performance.Space.sm)
            .padding(.vertical, card ? Performance.Space.md : Performance.Space.xs)
            .frame(minWidth: Performance.Size.target, maxWidth: card ? .infinity : nil,
                   minHeight: Performance.Size.target, alignment: .leading)
            .foregroundStyle(selected ? Performance.Ink.onAccent : Performance.Ink.text)
            .background(selected ? Performance.Ink.accent : Performance.Ink.elevated,
                        in: .rect(cornerRadius: card ? Performance.Radius.card : Performance.Size.target / 2))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct PerformanceSegments: ViewModifier {
    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View {
        if typeSize.isAccessibilitySize {
            content.pickerStyle(.menu)
                .frame(minHeight: Performance.Size.target)
                .tint(Performance.Ink.accentText)
        } else {
            content.pickerStyle(.segmented)
        }
    }
}

extension View {
    func performanceSegments() -> some View {
        modifier(PerformanceSegments())
    }
}
