import SwiftUI

// MARK: - Plate Calculator View

enum PlateCalculator {
    static func distribute(targetWeight: Double, barWeight: Double, availablePlates: [Double]) -> [(plate: Double, count: Int)] {
        var remaining = max((targetWeight - barWeight) / 2, 0)
        guard remaining.isFinite, remaining < Double(Int.max) else { return [] }
        var result: [(plate: Double, count: Int)] = []
        for plate in availablePlates.sorted(by: >) {
            if plate > 0 && plate <= remaining && remaining / plate < Double(Int.max) {
                let count = Int(remaining / plate)
                if count > 0 {
                    result.append((plate, count))
                    remaining -= plate * Double(count)
                    remaining = max(remaining, 0)
                }
            }
        }
        return result
    }
}

struct PlateCalculatorView: View {
    @State private var settings = UserSettings.shared
    @State private var targetWeight: Double = 100
    @State private var barWeight: Double = 20
    @State private var useKg: Bool = true

    private let kgBarWeights: [Double]  = [10, 15, 20, 25]
    private let lbBarWeights: [Double]  = [25, 35, 45, 55]
    private let kgPlates: [Double]      = [1.25, 2.5, 5, 10, 15, 20, 25]
    private let lbPlates: [Double]      = [2.5, 5, 10, 25, 35, 45]

    private var barWeightOptions: [Double] { useKg ? kgBarWeights : lbBarWeights }
    private var availablePlates: [Double] { useKg ? kgPlates : lbPlates }
    private var unit: String { useKg ? "kg" : "lb" }

    private var platesPerSide: [(plate: Double, count: Int)] {
        PlateCalculator.distribute(targetWeight: targetWeight, barWeight: barWeight, availablePlates: availablePlates)
    }

    private var totalPlateWeight: Double {
        platesPerSide.reduce(0) { $0 + $1.plate * Double($1.count) } * 2
    }

    private var achievableWeight: Double { barWeight + totalPlateWeight }

    @Environment(\.dismiss) private var dismiss
    @FocusState private var editingWeight: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    loadCard
                    targetCard
                    plateList
                }
                .padding(16)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Plate Calculator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { editingWeight = false }
                }
            }
            .onAppear { useKg = settings.weightUnit == .kg }
            .onChange(of: useKg) { _, metric in
                editingWeight = false
                targetWeight = metric ? WeightUnit.lb.convert(targetWeight, to: .kg) : WeightUnit.kg.convert(targetWeight, to: .lb)
                barWeight = metric ? 20 : 45
            }
        }
    }

    private var loadCard: some View {
        VStack(spacing: 8) {
            Text("Loaded weight")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.8))
            Text("\(achievableWeight, format: .number) \(unit)")
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .monospacedDigit()
                .contentTransition(.numericText())
            BarVisualizationView(plates: platesPerSide, metric: useKg, color: plateColor)
                .accessibilityHidden(true)
            Divider().overlay(.white.opacity(0.2))
            HStack {
                loadMetric("Bar", weight: barWeight)
                Divider().overlay(.white.opacity(0.2))
                loadMetric("Each side", weight: totalPlateWeight / 2)
            }
            .padding(.top, 4)
            if abs(achievableWeight - targetWeight) > 0.01 {
                let difference = abs(achievableWeight - targetWeight)
                Label("Target unavailable · difference \(difference, format: .number.precision(.fractionLength(0...2))) \(unit)", systemImage: "exclamationmark.triangle")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.yellow)
            }
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(
            LinearGradient(colors: [Color(red: 0.15, green: 0.23, blue: 0.36),
                                    Color(red: 0.055, green: 0.08, blue: 0.15)],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 24)
        )
        .animation(.snappy, value: achievableWeight)
    }

    private func loadMetric(_ title: LocalizedStringKey, weight: Double) -> some View {
        VStack(spacing: 3) {
            Text(title).font(.caption).foregroundStyle(.white.opacity(0.8))
            Text("\(weight, format: .number) \(unit)").font(.headline.monospacedDigit())
        }
        .frame(maxWidth: .infinity)
    }

    private var targetCard: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Target weight").font(.headline)
                Spacer()
                Picker("Unit", selection: $useKg) {
                    Text("kg").tag(true)
                    Text("lb").tag(false)
                }
                .pickerStyle(.segmented)
                .frame(width: 122)
            }
            HStack {
                TextField("0", value: $targetWeight, format: .number.precision(.fractionLength(0...2)))
                    .keyboardType(.decimalPad)
                    .focused($editingWeight)
                    .multilineTextAlignment(.trailing)
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .accessibilityLabel("Target weight")
                Text(unit).font(.headline).foregroundStyle(.secondary)
            }
            .padding(12)
            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 14))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6),
                                     count: typeSize.isAccessibilitySize ? 2 : 3), spacing: 6) {
                ForEach([2.5, 5, 10, -2.5, -5, -10], id: \.self) { delta in
                    Button {
                        editingWeight = false
                        targetWeight = max(barWeight, targetWeight + delta)
                    } label: {
                        Text(delta, format: .number.sign(strategy: .always()))
                            .font(.body.weight(.semibold).monospacedDigit())
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(delta > 0 ? Color.accentColor.opacity(0.12) : Color(.tertiarySystemFill),
                                        in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(delta > 0 ? Color.accentColor : Color.primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            Divider()
            Text("Bar weight").font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            Picker("Bar weight", selection: $barWeight) {
                ForEach(barWeightOptions, id: \.self) { weight in
                    Text("\(weight, format: .number) \(unit)").tag(weight)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 22))
    }

    private var plateList: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Plates per side").font(.headline)
            if platesPerSide.isEmpty {
                Text("Bar only").foregroundStyle(.secondary)
            }
            ForEach(platesPerSide, id: \.plate) { item in
                HStack(spacing: 12) {
                    Circle()
                        .fill(plateColor(item.plate).gradient)
                        .overlay(Circle().stroke(.gray.opacity(0.4)))
                        .overlay(Circle().fill(.background).padding(12))
                        .frame(width: 34, height: 34)
                    Text("\(item.plate, format: .number) \(unit)").font(.body.weight(.medium))
                    Spacer()
                    Text("× \(item.count)")
                        .font(.headline.monospacedDigit())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.quaternary, in: Capsule())
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.background, in: RoundedRectangle(cornerRadius: 22))
    }

    private func plateColor(_ weight: Double) -> Color {
        // Standard IWF/IPF plate colors
        if useKg {
            switch weight {
            case 25:    return .red
            case 20:    return .blue
            case 15:    return .yellow
            case 10:    return .green
            case 5:     return .white
            case 2.5:   return .red.opacity(0.5)
            case 1.25:  return .gray
            default:    return .gray
            }
        } else {
            switch weight {
            case 45:    return .blue
            case 35:    return .yellow
            case 25:    return .green
            case 10:    return .white
            case 5:     return .red.opacity(0.5)
            case 2.5:   return .gray
            default:    return .gray
            }
        }
    }
}

private struct BarVisualizationView: View {
    let plates: [(plate: Double, count: Int)]
    let metric: Bool
    let color: (Double) -> Color

    private var steel: LinearGradient {
        LinearGradient(colors: [.gray, .white, .gray, .white.opacity(0.7)],
                       startPoint: .top, endPoint: .bottom)
    }

    var body: some View {
        let stack = plates.flatMap { Array(repeating: $0.plate, count: min($0.count, 12)) }
        GeometryReader { geometry in
            let width = geometry.size.width
            let pitch = min(16, width * 0.29 / CGFloat(max(stack.count, 1)))
            ZStack {
                Capsule().fill(steel).frame(height: 9)
                ForEach([-1, 1], id: \.self) { direction in
                    let sign = CGFloat(direction)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(steel)
                        .frame(width: width * 0.35, height: 15)
                        .offset(x: sign * width * 0.325)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(steel)
                        .frame(width: 8, height: 29)
                        .offset(x: sign * width * 0.15)
                    ForEach(stack.indices, id: \.self) { index in
                        let weight = stack[index]
                        let height = 32 + 54 * sqrt(weight / (metric ? 25 : 45))
                        RoundedRectangle(cornerRadius: min(4, pitch / 3))
                            .fill(color(weight).gradient)
                            .overlay(RoundedRectangle(cornerRadius: min(4, pitch / 3))
                                .strokeBorder(.white.opacity(0.35), lineWidth: 1))
                            .frame(width: max(1, pitch - 1), height: height)
                            .offset(x: sign * (width * 0.15 + 5 + pitch * (CGFloat(index) + 0.5)))
                    }
                }
            }
            .frame(width: width, height: geometry.size.height)
        }
        .frame(height: 94)
    }
}
