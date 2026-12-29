import SwiftUI
import SwiftData
import PhotosUI
import WatchConnectivity
import ImageIO
import UniformTypeIdentifiers

private struct ProfilePhotoPicker: View {
    let title: LocalizedStringKey
    @Binding var data: Data?
    @Binding var loading: Set<UUID>
    var isAvatar = false

    @State private var id = UUID()
    @State private var selection: PhotosPickerItem?
    @State private var cropPhoto: CropPhoto?

    private struct CropPhoto: Identifiable {
        let id = UUID()
        let image: UIImage
    }
    @State private var failed = false

    var body: some View {
        VStack(spacing: 8) {
            Text(title).font(.subheadline.bold())
            PhotosPicker(selection: $selection, matching: .images) {
                VStack(spacing: 8) {
                    Color.secondary.opacity(0.1)
                        .aspectRatio(isAvatar ? 1 : 0.75, contentMode: .fit)
                        .frame(maxWidth: isAvatar ? 104 : .infinity)
                        .overlay {
                            if loading.contains(id) {
                                ProgressView()
                            } else if let data, let photo = UIImage(data: data) {
                                if isAvatar {
                                    Image(uiImage: photo).resizable().scaledToFill()
                                } else {
                                    Image(uiImage: photo).resizable().scaledToFit()
                                }
                            } else {
                                Image(systemName: isAvatar ? "person.fill" : "photo.badge.plus")
                                    .font(.largeTitle)
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: isAvatar ? 52 : 12))
                    Text(data == nil ? "Add photo" : "Change photo")
                        .font(.subheadline)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityHint(Text(title))
            .onChange(of: selection) { _, item in
                guard let item else { return }
                loading.insert(id)
                Task {
                    defer {
                        selection = nil
                        loading.remove(id)
                    }
                    do {
                        guard let original = try await item.loadTransferable(type: Data.self),
                              let jpeg = await Self.thumbnail(original, size: isAvatar ? 2560 : 1600) else {
                            failed = true
                            return
                        }
                        if isAvatar {
                            if let image = UIImage(data: jpeg) {
                                cropPhoto = CropPhoto(image: image)
                            } else {
                                failed = true
                            }
                        } else {
                            data = jpeg
                        }
                    } catch {
                        failed = true
                    }
                }
            }
            if data != nil {
                if isAvatar {
                    Button("Edit crop") {
                        if let data, let image = UIImage(data: data) {
                            cropPhoto = CropPhoto(image: image)
                        } else {
                            failed = true
                        }
                    }
                    .buttonStyle(.borderless)
                    .frame(minHeight: Performance.Size.target)
                    .font(.subheadline)
                }
                Button("Remove", role: .destructive) { data = nil }
                    .frame(minHeight: Performance.Size.target)
                    .buttonStyle(.borderless)
                    .font(.subheadline)
                    .accessibilityHint(Text(title))
            }
        }
        .frame(maxWidth: .infinity)
        .disabled(loading.contains(id))
        .sheet(item: $cropPhoto) { photo in
            AvatarCropEditor(image: photo.image) { jpeg in
                if let jpeg {
                    data = jpeg
                } else {
                    failed = true
                }
            }
        }
        .alert("Couldn’t load photo", isPresented: $failed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Try again or choose a different photo.")
        }
    }

    // Downsample before decoding the full image and preserve camera orientation.
    nonisolated private static func thumbnail(_ data: Data, size: Int) async -> Data? {
        await Task.detached(priority: .userInitiated) {
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: size
            ]
            guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
                return nil
            }
            return UIImage(cgImage: image).jpegData(compressionQuality: 0.85)
        }.value
    }
}

private struct AvatarCropEditor: View {
    @Environment(\.dismiss) private var dismiss
    let image: UIImage
    let onApply: (Data?) -> Void

    @State private var zoom: CGFloat = 1
    @State private var center = CGPoint(x: 0.5, y: 0.5)
    @GestureState private var gestureZoom: CGFloat = 1
    @GestureState private var translation: CGSize = .zero

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                GeometryReader { proxy in
                    let side = max(1, min(proxy.size.width, proxy.size.height))
                    let scale = boundedZoom(zoom * gestureZoom)
                    let rect = imageRect(side: side, scale: scale, drag: translation)
                    Color.black
                        .frame(width: side, height: side)
                        .overlay {
                            Image(uiImage: image)
                                .resizable()
                                .frame(width: rect.width, height: rect.height)
                                .position(x: rect.midX, y: rect.midY)
                        }
                        .clipShape(Circle())
                        .overlay { Circle().strokeBorder(.white.opacity(0.8), lineWidth: 2) }
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture()
                                .updating($translation) { value, state, _ in
                                    state = value.translation
                                }
                                .onEnded { value in
                                    updateCenter(side: side, scale: scale, drag: value.translation)
                                }
                        )
                        .simultaneousGesture(
                            MagnifyGesture()
                                .updating($gestureZoom) { value, state, _ in
                                    state = value.magnification
                                }
                                .onEnded { value in
                                    setZoom(zoom * value.magnification)
                                }
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                Text("Drag to reposition. Pinch or use the slider to zoom.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Slider(value: Binding(get: { zoom }, set: setZoom), in: 1...5) {
                    Text("Zoom")
                } minimumValueLabel: {
                    Image(systemName: "minus.magnifyingglass")
                } maximumValueLabel: {
                    Image(systemName: "plus.magnifyingglass")
                }
                Button("Reset") {
                    zoom = 1
                    center = CGPoint(x: 0.5, y: 0.5)
                }
            }
            .padding()
            .navigationTitle("Adjust profile photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        onApply(croppedJPEG())
                        dismiss()
                    }
                }
            }
        }
    }

    private func boundedZoom(_ value: CGFloat) -> CGFloat {
        min(5, max(1, value))
    }

    private func setZoom(_ value: CGFloat) {
        zoom = boundedZoom(value)
        updateCenter(side: 1, scale: zoom, drag: .zero)
    }

    // Store the focal point as fractions of the photo so resizing preserves the crop.
    private func updateCenter(side: CGFloat, scale: CGFloat, drag: CGSize) {
        let rect = imageRect(side: side, scale: scale, drag: drag)
        center = CGPoint(x: (side / 2 - rect.minX) / rect.width,
                         y: (side / 2 - rect.minY) / rect.height)
    }

    private func imageRect(side: CGFloat, scale: CGFloat, drag: CGSize) -> CGRect {
        let factor = side * scale / min(image.size.width, image.size.height)
        let width = image.size.width * factor
        let height = image.size.height * factor
        let x = side / 2 - center.x * width + drag.width
        let y = side / 2 - center.y * height + drag.height
        return CGRect(x: min(0, max(side - width, x)),
                      y: min(0, max(side - height, y)),
                      width: width, height: height)
    }

    private func croppedJPEG() -> Data? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 512, height: 512), format: format)
        return renderer.jpegData(withCompressionQuality: 0.9) { _ in
            image.draw(in: imageRect(side: 512, scale: zoom, drag: .zero))
        }
    }
}

private struct ProfileChoice: View {
    let title: LocalizedStringKey
    @Binding var selection: String?
    let isCountry: Bool
    @Environment(\.locale) private var locale
    @State private var search = ""

    private func label(_ code: String) -> String {
        (isCountry ? locale.localizedString(forRegionCode: code)
                   : locale.localizedString(forLanguageCode: code)) ?? code
    }

    private var choices: [String] {
        let codes = isCountry ? Locale.Region.isoRegions.map(\.identifier)
                              : Locale.LanguageCode.isoLanguageCodes.map(\.identifier)
        return codes.filter {
            $0.count == 2 && $0.allSatisfy(\.isLetter) &&
            (search.isEmpty || label($0).localizedStandardContains(search))
        }.sorted { label($0).localizedStandardCompare(label($1)) == .orderedAscending }
    }

    var body: some View {
        NavigationLink {
            List {
                Button("Not set") { selection = nil }
                ForEach(choices, id: \.self) { code in
                    Button {
                        selection = code
                    } label: {
                        HStack {
                            Text(label(code))
                            Spacer()
                            if selection == code { Image(systemName: "checkmark") }
                        }
                    }
                }
            }
            .navigationTitle(title)
            .searchable(text: $search)
        } label: {
            LabeledContent(title, value: selection.map(label) ?? String(localized: "Not set"))
        }
    }
}

enum ProfileInput {
    static func positive(_ text: String, locale: Locale, precision: Int = 2, allowZero: Bool = false) -> Double? {
        guard text.utf8.count <= 128 else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.components(separatedBy: locale.decimalSeparator ?? ".")
        guard parts.count <= 2, parts.count == 1 || parts[1].count <= precision,
              parts.allSatisfy({ !$0.isEmpty && $0.unicodeScalars.allSatisfy { $0.properties.numericType == .decimal } })
        else { return nil }
        // Normalize decimal digits only after checking the entire paste, including its separator.
        let digits = parts.map { $0.compactMap(\.wholeNumberValue).map(String.init).joined() }
        guard let value = Double(digits.joined(separator: ".")), value.isFinite,
              value <= 999_999_999, allowZero || value > 0 else { return nil }
        return value
    }

    static func centimeters(feet: Double, inches: Double) -> Double? {
        let cm = (feet * 12 + inches) * 2.54
        guard feet >= 0, feet.rounded() == feet, (0..<12).contains(inches),
              ProfileLimits.heightCm.contains(cm) else { return nil }
        return cm
    }

    static func validEmail(_ email: String) -> Bool {
        email.isEmpty || email.wholeMatch(of: /[^@\s]+@[^@\s.]+(?:\.[^@\s.]+)+/) != nil
    }
}

private struct TrainingWeekdays: View {
    @Binding var days: [Int]
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: size.isAccessibilitySize ? 140 : 80))]) {
            ForEach(0..<7, id: \.self) { offset in
                let day = (calendar.firstWeekday - 1 + offset) % 7 + 1
                Toggle(calendar.shortStandaloneWeekdaySymbols[day - 1], isOn: Binding(
                    get: { days.contains(day) },
                    set: { selected in
                        days = selected ? (days + [day]).sorted() : days.filter { $0 != day }
                    }
                ))
                .toggleStyle(PerformanceSelectionStyle(kind: .chip))
                .accessibilityLabel(calendar.standaloneWeekdaySymbols[day - 1])
            }
        }
    }
}

private struct MeasurementRuler: View {
    let hasValue: Bool
    let title: LocalizedStringKey
    let symbol: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double

    var body: some View {
        VStack(spacing: 0) {
            // Snap the binding without asking SwiftUI to render thousands of ticks.
            Slider(value: Binding(
                get: { value },
                set: { value = ($0 / step).rounded() * step }
            ), in: range) { Text(title) }
                .accessibilityValue(hasValue ? Text("\(value, format: .number) \(symbol)") : Text("Not set"))
                .frame(minHeight: Performance.Size.target)
            HStack {
                ForEach(0...20, id: \.self) { tick in
                    if tick > 0 { Spacer(minLength: 0) }
                    Rectangle().frame(width: 1, height: tick.isMultiple(of: 5) ? 12 : 6)
                }
            }
            .padding(.horizontal, 14)
            .foregroundStyle(Performance.Ink.secondary)
            .accessibilityHidden(true)
            HStack {
                Text(range.lowerBound, format: .number)
                Spacer()
                Text(symbol)
                Spacer()
                Text(range.upperBound, format: .number)
            }
            .font(.caption)
            .accessibilityHidden(true)
        }
    }
}

private struct PreferenceNumber: View {
    let title: LocalizedStringKey
    let unit: WeightUnit
    @Binding var value: Double
    var optional = false
    @Environment(\.locale) private var locale
    @State private var draft: String?

    var body: some View {
        let formatted = value.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...(optional ? 2 : 3))))
        let initial = optional && value == 0 ? "" : formatted
        let text = draft ?? initial
        let parsed = ProfileInput.positive(text, locale: locale, precision: optional ? 2 : 3)
        let number: Double? = optional && text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0 : parsed.flatMap {
            if optional { return ProfileLimits.kilograms($0, unit: unit) == nil ? nil : $0 }
            return (0.001...1000).contains($0) ? $0 : nil
        }
        VStack(alignment: .leading) {
            TextField(title, text: Binding(get: { text }, set: { draft = $0 }))
                .keyboardType(.decimalPad)
                .performanceInput(title, error: number == nil ? (optional ? Text("Enter a weight equivalent to 20–300 kg or leave it blank.") : Text("Enter 0.001–1,000 with up to three decimal places.")) : nil)
            HStack {
                Text(unit.rawValue).foregroundStyle(.secondary)
                Spacer()
                if draft != nil {
                    Button("Cancel") { draft = nil }
                    Button("Apply") {
                        if let number, text != initial { value = number }
                        draft = nil
                    }.disabled(number == nil)
                }
            }
            .buttonStyle(.borderless)
        }
        .onChange(of: unit) { draft = nil }
        .onChange(of: value) { draft = nil }
    }
}

struct FitnessProfileEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @AppStorage("dashboardTrainingDays") private var weeklyGoal = 4
    @State private var choosingBirthDate = false
    @State private var proposedBirthDate = ProfileLimits.birthDates().upperBound
    @State private var draft: FitnessProfile
    @State private var trainingDays = 4
    @AppStorage("profilePreferredWeekdays") private var savedDays = 0
    @State private var weekdays: [Int] = []
    @State private var exactWeightKg: Double?
    @State private var exactTargetKg: Double?
    @State private var unit = WeightUnit.kg
    @State private var height = ""
    @State private var inches = ""
    @State private var displayedHeight = ""
    @State private var displayedInches = ""
    @State private var originalCm: Double?
    @State private var currentWeight = ""
    @State private var targetWeight = ""
    @State private var didLoad = false
    @State private var step = 0
    @State private var bodyFat = ""
    @State private var submitting = false
    @State private var closed = false
    @State private var draftFailure = false
    @State private var showArt = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    private let setup: SetupProgress?
    private let finishSetup: (() -> Void)?
    private var guided: Bool { setup != nil }
    @State private var saveFailed = false
    @State private var confirmClear = false
    @State private var loadingPhotos: Set<UUID> = []

    private let settings = UserSettings.shared

    private let checkInFirst: Bool

    private var checkInSection: some View {
        Section {
            Toggle("Record sleep", isOn: Binding(
                get: { draft.sleepHours != nil },
                set: { draft.sleepHours = $0 ? 8 : nil }
            ))
            if let hours = draft.sleepHours {
                Stepper(value: Binding(get: { draft.sleepHours ?? 0 }, set: { draft.sleepHours = $0 }),
                        in: 0...24, step: 0.5) {
                    Text("Sleep: \(hours, format: .number) hours")
                }
            }
            Picker("Energy", selection: $draft.energy) {
                Text("Not recorded").tag(FitnessProfile.Energy?.none)
                ForEach(FitnessProfile.Energy.allCases, id: \.self) { energy in
                    Text(LocalizedStringKey(energy.rawValue)).tag(Optional(energy))
                }
            }
        } header: {
            Text("Today’s check-in")
        } footer: {
            Text("AI Coach uses today’s check-in to adjust suggestions. A saved limitation pauses exercise and load suggestions. The recovery score uses workout history only.")
        }
    }

    init(profile: FitnessProfile, checkInFirst: Bool = false, setup: SetupProgress? = nil,
         finishSetup: (() -> Void)? = nil) {
        self.setup = setup
        self.finishSetup = finishSetup
        _step = State(initialValue: setup?.step ?? 0)
        self.checkInFirst = checkInFirst
        _draft = State(initialValue: profile)
    }

    private var fatValid: Bool {
        cleaned(bodyFat) == nil || ProfileInput.positive(bodyFat, locale: locale).map(ProfileLimits.fatPercent.contains) == true
    }

    private func cleaned(_ text: String?) -> String? {
        let value = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return value.isEmpty ? nil : value
    }

    private var checkpoint: SetupProgress {
        SetupProgress(status: .inProgress, step: step, profile: draft, unit: unit, days: trainingDays,
                      weekdays: weekdays, height: height, inches: inches, current: currentWeight,
                      target: targetWeight, fat: bodyFat, originalCm: originalCm,
                      originalKg: exactWeightKg, originalTarget: exactTargetKg)
    }

    private func persist() {
        guard guided, didLoad, !closed, !submitting, finishSetup != nil else { return }
        do {
            try checkpoint.persist()
            draftFailure = false
        } catch { draftFailure = true }
    }

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        if let setup, setup.status == .inProgress {
            unit = setup.unit
            trainingDays = setup.days
            weekdays = setup.weekdays
            showHeight(setup.originalCm)
            height = setup.height
            inches = setup.inches
            currentWeight = setup.current
            targetWeight = setup.target
            bodyFat = setup.fat
            exactWeightKg = setup.originalKg
            exactTargetKg = setup.originalTarget
        } else {
            unit = settings.weightUnit
            showHeight(draft.heightCm)
            weekdays = (1...7).filter { savedDays & (1 << $0) != 0 }
            trainingDays = min(7, max(1, weeklyGoal))
            exactWeightKg = settings.currentKg
            exactTargetKg = draft.targetKg
            currentWeight = formattedWeight(settings.userBodyweight)
            targetWeight = formattedWeight(WeightUnit.kg.convert(draft.targetKg ?? 0, to: unit))
            bodyFat = formattedWeight(draft.bodyFatPercent ?? 0)
        }
        if draft.checkInDate.map({ Calendar.current.isDateInToday($0) }) != true {
            draft.sleepHours = nil
            draft.energy = nil
        }
    }

    private func skip() {
        guard !submitting, !closed, finishSetup != nil else { return }
        do {
            try SetupProgress(status: .skipped).persist()
            closed = true
            finishSetup?()
        } catch { saveFailed = true }
    }

    private func move(_ next: Int) {
        guard (0...6).contains(next), !submitting else { return }
        withAnimation(Performance.feedback(reduceMotion: reduceMotion)) { step = next }
    }

    private var heading: LocalizedStringKey {
        switch step {
        case 0: "Stronger every day."
        case 1: "Let's get to know you."
        case 2: "Know your starting point."
        case 3: "What do you want to achieve?"
        case 4: "Build your routine."
        case 5: "Connect your fitness ecosystem."
        default: "Your fitness journey starts here."
        }
    }

    private var progress: some View {
        VStack(spacing: Performance.Space.xs) {
            HStack {
                if step > 0 {
                    Button { move(step - 1) } label: {
                        Label("Back", systemImage: "chevron.left")
                            .frame(minHeight: Performance.Size.target)
                            .contentShape(Rectangle())
                    }
                }
                Spacer()
                Button { skip() } label: {
                    Text("Skip Setup")
                        .frame(minHeight: Performance.Size.target)
                        .contentShape(Rectangle())
                }
            }
            HStack(spacing: Performance.Space.xxs) {
                ForEach(0..<7, id: \.self) { index in
                    Capsule().fill(index <= step ? Performance.Ink.accent : Performance.Ink.elevated)
                        .frame(height: 5)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Setup progress")
            .accessibilityValue("Step \(step + 1) of 7")
        }.padding(.horizontal, Performance.Space.lg)
    }

    private var nextTitle: LocalizedStringKey {
        if step == 0 { return "Get Started" }
        if step == 6 { return "Start My Fitness Journey" }
        return "Continue"
    }

    private var actions: some View {
        VStack(spacing: Performance.Space.xs) {
            if draftFailure {
                Button("Draft couldn’t be saved. Retry") { persist() }
                    .foregroundStyle(Performance.Ink.destructive)
            }
            if submitting { ProgressView("Saving your profile…") }
            else {
                Button(nextTitle) {
                    if step == 6 {
                        guard !submitting, !closed, profileValid else { return }
                        submitting = true
                        Task { @MainActor in
                            await Task.yield()
                            save()
                            submitting = false
                        }
                    } else { move(step + 1) }
                }
                .buttonStyle(PerformanceButtonStyle(kind: .primary))
                .disabled(!loadingPhotos.isEmpty || ((step == 2 || step == 6) && !profileValid))
                if step == 2 || step == 5 {
                    Button {
                        if step == 2 {
                            showHeight(nil)
                            currentWeight = ""
                            targetWeight = ""
                            bodyFat = ""
                            exactWeightKg = nil
                            exactTargetKg = nil
                        }
                        move(step + 1)
                    } label: {
                        Text("Skip for Now")
                            .frame(minHeight: Performance.Size.target)
                            .contentShape(Rectangle())
                    }
                }
            }
        }.padding(.horizontal, Performance.Space.lg).padding(.vertical, Performance.Space.xs)
    }

    @ViewBuilder private var guidedSections: some View {
        Section {
            VStack(alignment: .leading, spacing: Performance.Space.sm) {
                if step == 0 {
                    HStack {
                        Image(uiImage: UIImage(named: "AppIcon60x60") ?? UIImage(systemName: "dumbbell.fill") ?? UIImage()).resizable().scaledToFit().frame(width: 52, height: 52)
                            .clipShape(.rect(cornerRadius: Performance.Radius.input)).accessibilityHidden(true)
                        Text("FitSync").font(Performance.TypeStyle.section)
                    }
                }
                if step == 6 {
                    Image(systemName: "checkmark.seal.fill").font(.largeTitle)
                        .foregroundStyle(Performance.Ink.accentText).accessibilityHidden(true)
                        .scaleEffect(showArt || reduceMotion ? 1 : 0.9)
                }
                Text(heading).font(Performance.TypeStyle.title).accessibilityAddTraits(.isHeader)
                    .fixedSize(horizontal: false, vertical: true)
                if step == 0 {
                    Text("Your workouts. Your goals. Your progress. All in one place.")
                        .foregroundStyle(Performance.Ink.secondary)
                    HStack(spacing: 0) {
                        AvatarFigure(choice: .female)
                        AvatarFigure(choice: .male)
                    }.frame(maxWidth: .infinity).frame(height: 230)
                        .opacity(showArt || reduceMotion ? 1 : 0.6)
                        .performanceCard()
                        .environment(\.colorScheme, .light)
                    Label("No account required. Your profile stays on this device.", systemImage: "lock")
                        .font(.footnote).foregroundStyle(Performance.Ink.secondary)
                }
            }
            .onAppear {
                showArt = false
                withAnimation(Performance.feedback(reduceMotion: reduceMotion)) { showArt = true }
            }
        }.listRowBackground(Color.clear).listRowInsets(EdgeInsets())
        switch step {
        case 1: personal
        case 2: measurementFields
        case 3: goals
        case 4:
            experience
            routine
        case 5:
            HealthConnectionSection()
            WatchConnectionSection()
            Text("Your iPhone saves workouts. A paired Watch can log sets while connected and show saved timers offline.")
                .font(.subheadline)
            ReminderSection(setup: true)
        case 6:
            Section {
                if let first = cleaned(draft.firstName) { Text("Welcome, \(first)!").font(.headline) }
                else { Text("Welcome to FitSync!").font(.headline) }
                ProfileIdentity(profile: draft)
                if draft.avatar != nil {
                    LabeledContent("Fitness avatar", value: (draft.appearance ?? .neutral).rawValue)
                }
                ProfileMetrics(height: heightCm, kg: kilograms(currentWeight, original: exactWeightKg),
                               target: kilograms(targetWeight, original: exactTargetKg), fat: ProfileInput.positive(bodyFat, locale: locale),
                               unit: unit, days: trainingDays)
            }
        default: EmptyView()
        }
    }

    @ViewBuilder private var editor: some View {
        if guided {
            VStack(spacing: 0) {
                progress
                List { guidedSections }
                    .id(step)
                    .performanceList()
                    .scrollDismissesKeyboard(.interactively)
                    .transition(.opacity)
                actions
            }
            .disabled(submitting)
            .background(Performance.Ink.background.ignoresSafeArea())
            .tint(Performance.Ink.accentText)
            .toolbar(.hidden, for: .navigationBar)
            .sensoryFeedback(.selection, trigger: step) { _, _ in settings.enableHapticFeedback }
        } else {
            List {
                if checkInFirst { checkInSection }
                personal
                measurementFields
                if let entries = draft.measurements, !entries.isEmpty {
                    Section("Measurement history") {
                        DisclosureGroup("View entries") {
                            ForEach(entries.indices.reversed(), id: \.self) { index in
                                let entry = entries[index]
                                VStack(alignment: .leading) {
                                    if let date = entry.date { Text(date, style: .date).font(.headline) }
                                    else { Text("Earlier measurement").font(.headline) }
                                    ProfileMetrics(height: entry.heightCm, kg: entry.weightKg, target: nil,
                                                   fat: entry.fat, unit: unit, days: nil)
                                }
                            }
                        }
                    }
                }
                goals
                experience
                routine
                extras
            }
            .performanceList()
            .navigationTitle("Edit profile")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(!profileValid || !loadingPhotos.isEmpty)
                }
            }
        }
    }

    var body: some View {
        editor
        .onAppear { load() }
        .onChange(of: guided ? checkpoint : nil) { persist() }
        .onChange(of: phase) { _, newPhase in
            if newPhase != .active { persist() }
        }
        .confirmationDialog("Clear your profile, photos and check-in?", isPresented: $confirmClear) {
            Button("Clear profile", role: .destructive) {
                do {
                    var cleared = FitnessProfile()
                    cleared.measurements = settings.profile?.measurements
                    try settings.saveProfile(cleared)
                    savedDays = 0
                    dismiss()
                } catch { saveFailed = true }
            }
        } message: {
            Text("Current bodyweight, measurement history, weekly goal and workout history will be kept.")
        }
        .alert("Couldn’t save profile", isPresented: $saveFailed) {
            Button("OK") {}
        } message: {
            Text("Check available storage and try again. Your edits are still here.")
        }
    }

    private var avatarSection: some View {
        Section("Fitness avatar") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 180 : 82))]) {
                ForEach(FitnessProfile.Avatar.allCases, id: \.self) { choice in
                    let selected = (draft.appearance ?? .neutral) == choice
                    Button { draft.appearance = choice } label: {
                        VStack {
                            AvatarFigure(choice: choice).frame(height: 100)
                            Text(LocalizedStringKey(choice.rawValue)).font(.subheadline.bold())
                            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(Performance.Ink.accentText).accessibilityHidden(true)
                        }.frame(maxWidth: .infinity).padding(.vertical, Performance.Space.xs)
                            .background(Performance.Ink.elevated, in: .rect(cornerRadius: Performance.Radius.input))
                    }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            Text("Your avatar is independent of gender.").font(.footnote)
        }
    }

    private var goals: some View {
        Section("Fitness goals") {
            ForEach(FitnessGoal.profileChoices, id: \.self) { goal in
                Toggle(isOn: Binding(get: { draft.goal == goal }, set: { _ in
                    draft.goal = goal
                    draft.secondaryGoals?.remove(goal)
                })) {
                    Label(goal.profileTitle, systemImage: goal.icon)
                }.toggleStyle(PerformanceSelectionStyle(kind: .card))
            }
            DisclosureGroup("Secondary goals (optional)") {
                ForEach(FitnessGoal.profileChoices.filter { $0 != draft.goal }, id: \.self) { goal in
                    Toggle(goal.profileTitle, isOn: Binding(get: { draft.secondaryGoals?.contains(goal) == true },
                        set: { enabled in
                            var selected = draft.secondaryGoals ?? []
                            if enabled { selected.insert(goal) } else { selected.remove(goal) }
                            draft.secondaryGoals = selected
                        })).toggleStyle(PerformanceSelectionStyle(kind: .card))
                }
            }
        }
    }

    @ViewBuilder private var routine: some View {
        Section("Workout preferences") {
            Stepper("Days per week · \(trainingDays)", value: $trainingDays, in: 1...7)
            Text("Preferred days (optional)").font(.headline)
            TrainingWeekdays(days: $weekdays)
            if !weekdays.isEmpty && weekdays.count != trainingDays {
                Label("The selected days differ from your weekly target. You can keep both or change the target.", systemImage: "info.circle")
                    .font(.footnote)
                Button("Use \(weekdays.count) days per week") { trainingDays = weekdays.count }
            }
            Text("Session length · \(draft.sessionMinutes) min").font(.headline)
            Picker("Minutes", selection: $draft.sessionMinutes) {
                ForEach([15, 30, 45, 60, 90], id: \.self) { Text($0, format: .number).tag($0) }
                if ![15, 30, 45, 60, 90].contains(draft.sessionMinutes) {
                    Text(draft.sessionMinutes, format: .number).tag(draft.sessionMinutes)
                }
            }.performanceSegments()
            if !guided {
                Stepper("Adjust duration", value: $draft.sessionMinutes, in: 5...240, step: 5)
            }
        }
        Section("Workout location") {
            ForEach(FitnessProfile.Location.allCases, id: \.self) { place in
                Toggle(LocalizedStringKey(place.rawValue), isOn: Binding(
                    get: { draft.location == place }, set: { draft.location = $0 ? place : nil }
                )).toggleStyle(PerformanceSelectionStyle(kind: .card))
            }
        }
        Section("Available equipment") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 240 : 136), alignment: .leading)]) {
                ForEach(FitnessProfile.Equipment.allCases, id: \.self) { item in
                    Toggle(LocalizedStringKey(item.rawValue), isOn: Binding(
                        get: { draft.equipment.contains(item) },
                        set: { enabled in
                            if enabled { draft.equipment.insert(item) } else { draft.equipment.remove(item) }
                        }
                    )).toggleStyle(PerformanceSelectionStyle(kind: .chip))
                }
            }
        }
    }

    @ViewBuilder private var personal: some View {
        Section {
            ProfilePhotoPicker(title: "Profile photo", data: $draft.avatar, loading: $loadingPhotos, isAvatar: true)
        }

        if !guided {
            Section("Progress photos") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))]) {
                    ProfilePhotoPicker(title: "Before", data: $draft.beforePhoto, loading: $loadingPhotos)
                    ProfilePhotoPicker(title: "After", data: $draft.afterPhoto, loading: $loadingPhotos)
                }
            }

        }
        Section("Personal information") {
            TextField("First name", text: optionalText(\.firstName))
                .textContentType(.givenName).performanceInput("First name")
            TextField("Last name", text: optionalText(\.lastName))
                .textContentType(.familyName).performanceInput("Last name (optional)")
            if !guided {
                if draft.fullName != nil {
                    TextField("Full name (optional)", text: optionalText(\.fullName))
                        .textContentType(.name).performanceInput("Previous full name", symbol: "person")
                }
                TextField("Display name", text: $draft.name)
                    .textContentType(.nickname).performanceInput("Display name")
                if draft.email != nil {
                    TextField("Saved email (optional)", text: optionalText(\.email))
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled().performanceInput("Email", symbol: "envelope")
                    Text("Saved with your local profile. You can clear it. No account is required.")
                        .font(.footnote)
                    if !emailValid {
                        Text("Enter a valid email address.").foregroundStyle(.red)
                    }
                }
            }
            birthdayRow
            Picker("Gender", selection: $draft.gender) {
                Text("Not set").tag(String?.none)
                Text("Female").tag("female")
                Text("Male").tag("male")
                Text("Nonbinary").tag("nonbinary")
                Text("Other").tag("other")
                Text("Prefer not to say").tag("private")
            }
            if !guided {
                ProfileChoice(title: "Country", selection: $draft.countryCode, isCountry: true)
                ProfileChoice(title: "Preferred language", selection: $draft.languageCode, isCountry: false)
            }
        }
        avatarSection
    }

    @ViewBuilder private var experience: some View {
        Section("Experience") {
            ForEach(ExpertiseLevel.allCases, id: \.self) { level in
                Toggle(isOn: Binding(get: { draft.experience == level }, set: { _ in draft.experience = level })) {
                    VStack(alignment: .leading) {
                        Text(LocalizedStringKey(level.rawValue))
                        Text(LocalizedStringKey(level.levelDescription)).font(.footnote)
                    }
                }.toggleStyle(PerformanceSelectionStyle(kind: .card))
            }
        }
    }

    @ViewBuilder private var measurementFields: some View {
        Section {
            Picker("Measurement units", selection: unitSelection) {
                Text("Metric").tag(WeightUnit.kg)
                Text("Imperial").tag(WeightUnit.lb)
            }
            .performanceSegments()
            .disabled(!heightValid || !weightsValid)
            measurementRow("Height", text: $height, symbol: unit == .kg ? "cm" : "ft")
            if unit == .lb {
                measurementRow("Additional inches", text: $inches, symbol: "in")
            }
            if !heightValid {
                Text("Enter 50–250 cm or the equivalent in whole feet and fewer than 12 inches.")
                    .foregroundStyle(.red)
            }
            weightRow("Current weight", text: $currentWeight)
            weightRow("Target weight", text: $targetWeight)
            TextField("Optional", text: $bodyFat)
                .keyboardType(.decimalPad)
                .performanceInput("Body fat (%)", error: fatValid ? nil : Text("Enter 1–75% with up to two decimal places."))
            if !weightsValid {
                Text("Enter the equivalent of 20–300 kg with up to two decimal places, or leave it blank.")
                    .foregroundStyle(.red)
            }
        } header: {
            Text("Body measurements")
        } footer: {
            Text("Height and current weight are recommended. Changing units also updates weight and distance in Settings.")
        }
    }

    @ViewBuilder private var extras: some View {
        Section("Injuries and limitations") {
            TextField("Movements to avoid or modify", text: $draft.limitations, axis: .vertical)
                .lineLimit(2...6)
        }

        if !checkInFirst { checkInSection }

        Section {
            Button("Clear fitness profile", role: .destructive) { confirmClear = true }
        } footer: {
            Text("Your profile is stored locally on this device.")
        }
    }

    private func optionalText(_ key: WritableKeyPath<FitnessProfile, String?>) -> Binding<String> {
        Binding(get: { draft[keyPath: key] ?? "" }, set: {
            draft[keyPath: key] = $0.isEmpty ? nil : $0
        })
    }

    private var trimmedName: String {
        (draft.fullName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedEmail: String {
        (draft.email ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var emailValid: Bool {
        ProfileInput.validEmail(trimmedEmail)
    }

    private var profileValid: Bool {
        emailValid && weightsValid && heightValid && fatValid && ProfileLimits.validBirthday(draft.birthDate)
    }

    @ViewBuilder private var birthdayRow: some View {
        let calendar = ProfileLimits.calendar
        let bounds = ProfileLimits.birthDates()
        let date = Binding<Date>(get: {
            draft.birthDate.flatMap { calendar.date(from: $0) }.map { min(bounds.upperBound, max(bounds.lowerBound, $0)) } ?? bounds.upperBound
        }, set: {
            draft.birthDate = calendar.dateComponents([.year, .month, .day], from: $0)
        })
        if draft.birthDate != nil {
            DatePicker("Date of birth", selection: date, in: bounds, displayedComponents: .date)
            let age = calendar.dateComponents([.year], from: date.wrappedValue, to: .now).year ?? 0
            if ProfileLimits.validBirthday(draft.birthDate) {
                LabeledContent("Age", value: age, format: .number)
            } else {
                Text("Choose or remove the date of birth. Age must be 1–120 years.").foregroundStyle(.red)
            }
            Button("Remove date of birth", role: .destructive) { draft.birthDate = nil }
        } else {
            Button("Add date of birth (optional)") { choosingBirthDate = true }
                .sheet(isPresented: $choosingBirthDate) {
                    NavigationStack {
                        DatePicker("Date of birth", selection: $proposedBirthDate,
                                   in: bounds, displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .padding()
                            .navigationTitle("Date of birth")
                            .toolbar {
                                ToolbarItem(placement: .cancellationAction) {
                                    Button("Cancel") { choosingBirthDate = false }
                                }
                                ToolbarItem(placement: .confirmationAction) {
                                    Button("Confirm") {
                                        date.wrappedValue = proposedBirthDate
                                        choosingBirthDate = false
                                    }
                                }
                            }
                    }
                }
        }
    }

    private var heightCm: Double? {
        // Keep the exact measurement when the displayed conversion was rounded.
        if height == displayedHeight && inches == displayedInches, let originalCm,
           ProfileLimits.heightCm.contains(originalCm) { return originalCm }
        guard let value = ProfileInput.positive(height, locale: locale, precision: unit == .kg ? 2 : 0) else { return nil }
        if unit == .kg { return ProfileLimits.heightCm.contains(value) ? value : nil }
        guard let extra = cleaned(inches) == nil ? 0 : ProfileInput.positive(inches, locale: locale, allowZero: true)
        else { return nil }
        return ProfileInput.centimeters(feet: value, inches: extra)
    }

    private var heightValid: Bool {
        (cleaned(height) == nil && cleaned(inches) == nil) || heightCm != nil
    }

    private func showHeight(_ cm: Double?) {
        let total = ((cm ?? 0) / 2.54 * 100).rounded() / 100
        height = formattedWeight(unit == .kg ? cm ?? 0 : floor(total / 12))
        inches = unit == .kg ? "" : formattedWeight(total.truncatingRemainder(dividingBy: 12))
        originalCm = cm
        displayedHeight = height
        displayedInches = inches
    }

    private var unitSelection: Binding<WeightUnit> {
        Binding(get: { unit }, set: { next in
            guard next != unit, weightsValid, heightValid else { return }
            let cm = heightCm
            exactWeightKg = kilograms(currentWeight, original: exactWeightKg)
            exactTargetKg = kilograms(targetWeight, original: exactTargetKg)
            currentWeight = formattedWeight(WeightUnit.kg.convert(exactWeightKg ?? 0, to: next))
            targetWeight = formattedWeight(WeightUnit.kg.convert(exactTargetKg ?? 0, to: next))
            unit = next
            showHeight(cm)
        })
    }

    private func weightRow(_ title: LocalizedStringKey, text: Binding<String>) -> some View {
        measurementRow(title, text: text, symbol: unit.rawValue)
    }

    private func measurementRow(_ title: LocalizedStringKey, text: Binding<String>, symbol: String) -> some View {
        VStack(alignment: .leading) {
            TextField(title, text: text)
                .keyboardType(.decimalPad)
                .performanceInput(title, symbol: "ruler")
                .accessibilityValue(Text("\(text.wrappedValue) \(symbol)"))
            let range: ClosedRange<Double> = switch symbol {
            case "cm": ProfileLimits.heightCm
            case "ft": 1...8
            case "in": 0...11.9
            case "lb": 44.1...661.3
            default: ProfileLimits.weightKg
            }
            let number = ProfileInput.positive(text.wrappedValue, locale: locale) ?? range.lowerBound
            MeasurementRuler(hasValue: !text.wrappedValue.isEmpty, title: title, symbol: symbol, value: Binding(
                get: { min(range.upperBound, max(number, range.lowerBound)) },
                set: { text.wrappedValue = $0 == 0 ? "0" : formattedWeight($0) }
            ), range: range, step: symbol == "ft" ? 1 : 0.1)
        }
    }

    private func kilograms(_ text: String, original: Double?) -> Double? {
        guard !text.isEmpty else { return nil }
        if let original, ProfileLimits.weightKg.contains(original), formattedWeight(WeightUnit.kg.convert(original, to: unit)) == text { return original }
        return ProfileInput.positive(text, locale: locale).flatMap { ProfileLimits.kilograms($0, unit: unit) }
    }

    private func formattedWeight(_ value: Double) -> String {
        value > 0 ? value.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...2))) : ""
    }

    private var weightsValid: Bool {
        (cleaned(currentWeight) == nil || kilograms(currentWeight, original: exactWeightKg) != nil) &&
        (cleaned(targetWeight) == nil || kilograms(targetWeight, original: exactTargetKg) != nil)
    }

    private func save() {
        guard didLoad, profileValid, !guided || finishSetup != nil else { return }
        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.fullName = trimmedName.isEmpty ? nil : trimmedName
        draft.email = trimmedEmail.isEmpty ? nil : trimmedEmail
        draft.heightCm = heightCm
        draft.targetKg = kilograms(targetWeight, original: exactTargetKg)
        let weight = kilograms(currentWeight, original: exactWeightKg)
        draft.checkInDate = draft.sleepHours == nil && draft.energy == nil ? nil : .now
        do {
            if bodyFat != formattedWeight(draft.bodyFatPercent ?? 0) || cleaned(bodyFat) == nil {
                draft.bodyFatPercent = ProfileInput.positive(bodyFat, locale: locale)
            }
            draft.firstName = cleaned(draft.firstName)
            draft.lastName = cleaned(draft.lastName)
            try settings.saveMeasurements(draft, weightKg: weight, unit: unit)
            savedDays = weekdays.reduce(0) { $0 | (1 << $1) }
            weeklyGoal = trainingDays
            if guided {
                try SetupProgress(status: .completed).persist()
                closed = true
                finishSetup?()
            } else { dismiss() }
        } catch { saveFailed = true }
    }
}

private extension FitnessGoal {
    static var profileChoices: [Self] {
        [.muscleGain, .weightLoss, .strength, .endurance, .maintainFitness, .flexibility,
         .overallFitness, .athleticPerformance, .bodyRecomposition]
    }

    var profileTitle: LocalizedStringKey {
        switch self {
        case .muscleGain: "Build Muscle"
        case .weightLoss: "Lose Weight"
        case .strength: "Gain Strength"
        case .endurance: "Improve Endurance"
        case .flexibility: "Improve Flexibility"
        case .overallFitness: "General Health & Wellness"
        default: LocalizedStringKey(rawValue)
        }
    }
}

private struct AvatarFigure: View {
    let choice: FitnessProfile.Avatar

    var body: some View {
        Group {
            if choice == .neutral {
                Image(systemName: "person.crop.circle.fill").resizable().scaledToFit()
                    .foregroundStyle(Performance.Ink.accentText).padding(8)
            } else {
                MuscleFigure(gender: choice == .male ? .male : .female, side: .front, primary: [], secondary: [])
            }
        }.accessibilityHidden(true)
    }
}

private struct ProfileIdentity: View {
    let profile: FitnessProfile
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: Performance.Space.md))
        layout {
            if let data = profile.avatar, let photo = UIImage(data: data) {
                Image(uiImage: photo).resizable().scaledToFill().frame(width: 72, height: 72)
                    .clipShape(Circle()).accessibilityHidden(true)
            } else {
                AvatarFigure(choice: profile.appearance ?? .neutral).frame(width: 64, height: 100)
            }
            VStack(alignment: .leading, spacing: Performance.Space.xs) {
                Text(profile.displayName.isEmpty ? String(localized: "Your profile") : profile.displayName)
                    .font(Performance.TypeStyle.section)
                Label(profile.goal.profileTitle, systemImage: profile.goal.icon)
                Text(LocalizedStringKey(profile.experience.rawValue)).foregroundStyle(Performance.Ink.secondary)
            }
        }
    }
}

private struct ProfileMetrics: View {
    let height: Double?
    let kg: Double?
    let target: Double?
    let fat: Double?
    let unit: WeightUnit
    let days: Int?

    var body: some View {
        VStack(spacing: Performance.Space.sm) {
            if let days { LabeledContent("Weekly target", value: String(localized: "\(days) days")) }
            if let height, ProfileLimits.heightCm.contains(height) {
                LabeledContent("Height") {
                    if unit == .kg { Text("\(height, format: .number) cm") }
                    else {
                        let inches = (height / 2.54 * 100).rounded() / 100
                        Text("\(Int(inches / 12)) ft \(inches.truncatingRemainder(dividingBy: 12), format: .number) in")
                    }
                }
            }
            if let kg { weight("Current weight", kg) }
            if let target { weight("Target weight", target) }
            if let fat { LabeledContent("Body fat") { Text("\(fat, format: .number)%") } }
        }.monospacedDigit()
    }

    private func weight(_ label: LocalizedStringKey, _ value: Double) -> some View {
        LabeledContent(label) {
            Text("\(WeightUnit.kg.convert(value, to: unit), format: .number.precision(.fractionLength(0...2))) \(unit.rawValue)")
        }
    }
}

struct SettingsView: View {
    @AppStorage("dashboardTrainingDays") private var weeklyGoal = 4
    @Environment(AwardCenter.self) private var awards
    @State private var weightFailed = false
    @Environment(\.modelContext) private var modelContext
    @State private var settings = UserSettings.shared
    @State private var notifications = NotificationManager.shared
    @State private var showResetAlert = false
    @State private var confirmExportRemoval = false
    @State private var exportRemovalMessage: String?
    @State private var exportFileURL: URL?
    @State private var showShareSheet = false
    @State private var showExportFormatPicker = false
    @State private var exportError: String?
    @State private var showExportError = false
    @State private var isExporting = false
    var body: some View {
        List {
            Section {
                if let profile = settings.profile {
                    NavigationLink {
                        FitnessProfileEditor(profile: profile)
                    } label: {
                        VStack(alignment: .leading, spacing: Performance.Space.sm) {
                            ProfileIdentity(profile: profile)
                            if let snapshot = awards.snapshot, let rank = snapshot.rewards.rank(snapshot.ledger.xp) {
                                Label("Level \(rank.level) · \(rank.name)", systemImage: "trophy.fill")
                                    .foregroundStyle(Performance.Ink.achievement)
                            }
                            Label("Edit Profile", systemImage: "pencil").foregroundStyle(Performance.Ink.accentText)
                        }
                    }
                    ProfileMetrics(height: profile.heightCm, kg: settings.currentKg, target: profile.targetKg,
                                   fat: profile.bodyFatPercent, unit: settings.weightUnit, days: weeklyGoal)
                        .performanceCard().listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                } else {
                    Button("Retry loading fitness profile") { settings.reloadProfile() }
                }
            }
            Section("Achievements & awards") {
                NavigationLink { GoalsAndAchievementsView() } label: {
                    Label("Goals & Achievements", systemImage: "target")
                }
                AwardProfile()
            }
            HealthConnectionSection()
            WatchConnectionSection()
            ReminderSection()
            generalSection
            unitsSection
            bodySection
            workoutSection
            dataSection
            infoSections
        }
        .task { await notifications.checkAuthorizationStatus() }
        .performanceList()
        .scrollDismissesKeyboard(.interactively)
        .contentMargins(.top, Performance.Space.md, for: .scrollContent)
        .toolbar(.hidden, for: .navigationBar)
        .alert("Couldn’t update weight", isPresented: $weightFailed) {
            Button("OK") {}
        } message: { Text("Check available storage and try again.") }
        .confirmationDialog("Export Format", isPresented: $showExportFormatPicker, titleVisibility: .visible) {
            Button("JSON Backup") { performExport(format: .json) }
            Button("CSV (Spreadsheet)") { performExport(format: .csv) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Choose the export format for your workout data.")
        }
        .alert("Reset Settings", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                settings.resetAll()
            }
        } message: {
            Text("This resets app settings and current bodyweight. Your fitness profile, weekly target, workout history, earned awards and XP will be kept.")
        }
        .alert("Export Failed", isPresented: $showExportError) {
            Button("OK") {}
        } message: {
            Text(exportError ?? "An unknown error occurred.")
        }
        .sheet(isPresented: $showShareSheet) {
            if let url = exportFileURL {
                ShareSheet(items: [url])
            }
        }
    }

    // MARK: - Sections

    private var unitsSection: some View {
        Section {
            Picker("Weight Unit", selection: $settings.weightUnit) {
                ForEach(WeightUnit.allCases) { unit in
                    Text(unit.displayName).tag(unit)
                }
            }

            Picker("Distance Unit", selection: $settings.distanceUnit) {
                ForEach(DistanceUnit.allCases) { unit in
                    Text(unit.displayName).tag(unit)
                }
            }

            PreferenceNumber(title: "Weight increment", unit: settings.weightUnit, value: $settings.defaultWeightIncrement)
        } header: {
            Text("Units")
        } footer: {
            Text("Weight increment is used when adjusting weights during a workout.")
        }
    }

    private var bodySection: some View {
        Section {
            PreferenceNumber(title: "Bodyweight", unit: settings.weightUnit, value: Binding(
                get: { settings.userBodyweight },
                set: { value in
                    guard let profile = settings.profile else { weightFailed = true; return }
                    do {
                        let kg = ProfileLimits.kilograms(value, unit: settings.weightUnit)
                        try settings.saveMeasurements(profile, weightKg: kg, unit: settings.weightUnit)
                    } catch { weightFailed = true }
                }), optional: true)
            Toggle("Show Bodyweight in Stats", isOn: $settings.showBodyweightInStats)
        } header: {
            Text("Body")
        }
    }

    private var workoutSection: some View {
        Section {
            NavigationLink("Smart logging and Watch feedback") { SmartLoggingSettings() }
            Stepper(value: $settings.restTimerDuration, in: 10...600, step: 5) {
                HStack {
                    Text("Rest Timer")
                    Spacer()
                    Text(formatDuration(settings.restTimerDuration))
                        .foregroundStyle(.secondary)
                }
            }

            Toggle("Rest Timer Sound", isOn: $settings.enableRestTimerSound)
            Toggle("Haptic Feedback", isOn: $settings.enableHapticFeedback)
        } header: {
            Text("Workout")
        }
    }

    // MARK: - Notifications Section

    private var generalSection: some View {
        Section {
            Picker("Week Starts On", selection: $settings.weekStartDay) {
                Text("Sunday").tag(1)
                Text("Monday").tag(2)
                Text("Saturday").tag(7)
            }

            Text("Appearance").font(.headline)
            Picker("Appearance", selection: $settings.appTheme) {
                ForEach(AppTheme.allCases) { theme in
                    Text(LocalizedStringKey(theme.displayName)).tag(theme)
                }
            }.performanceSegments()
        } header: {
            Text("Appearance & measurement units")
        }
    }

    private var dataSection: some View {
        Section {
            NavigationLink {
                WorkoutAIAnalysisView()
            } label: {
                HStack {
                    Label("AI Coach", systemImage: "brain.head.profile")
                        .foregroundStyle(.purple)
                    Spacer()
                    Text("Insights & Tips")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            NavigationLink {
                ProgressChartsView()
            } label: {
                HStack {
                    Label("Progress Charts", systemImage: "chart.line.uptrend.xyaxis")
                        .foregroundStyle(.blue)
                    Spacer()
                    Text("1RM, Volume, Streaks")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            NavigationLink {
                GoalsAndAchievementsView()
            } label: {
                HStack {
                    Label("Goals & Achievements", systemImage: "target")
                        .foregroundStyle(.orange)
                    Spacer()
                    Text("Track & Unlock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            NavigationLink {
                PlateCalculatorView()
            } label: {
                HStack {
                    Label("Plate Calculator", systemImage: "scalemass.fill")
                        .foregroundStyle(.green)
                    Spacer()
                    Text("Bar Loading Guide")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Button {
                showExportFormatPicker = true
            } label: {
                HStack {
                    Label("Export Workout Data", systemImage: "square.and.arrow.up")
                    Spacer()
                    if isExporting {
                        ProgressView()
                    }
                }
            }
            .disabled(isExporting)

            NavigationLink { ExchangeHome() } label: {
                Label("Import & Export", systemImage: "arrow.up.arrow.down.square")
            }

            WorkoutRestoreButton()
            Text("To keep completed workouts after deleting the app, export a JSON backup and choose Save to Files → iCloud Drive. Repeat after new workouts. Backups contain private workout data, including imported Health metrics and source identifiers.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Button("Clear Temporary Workout Exports", role: .destructive) {
                confirmExportRemoval = true
            }
            .disabled(isExporting || showShareSheet)
            .confirmationDialog("Clear temporary JSON and CSV files?", isPresented: $confirmExportRemoval, titleVisibility: .visible) {
                Button("Clear Temporary Files", role: .destructive) {
                    do {
                        try WorkoutDataExporter.clearTemporaryExports()
                        exportFileURL = nil
                        exportRemovalMessage = String(localized: "Temporary workout exports cleared.")
                    } catch {
                        exportRemovalMessage = String(localized: "Some files could not be cleared. Unlock your device and try again.")
                    }
                }
            } message: {
                Text("This keeps workout history, recovery backups, and copies saved or shared elsewhere.")
            }
            if let exportRemovalMessage { Text(exportRemovalMessage) }

            Button("Reset All Settings", role: .destructive) {
                showResetAlert = true
            }
        } header: {
            Text("Data, backup & privacy")
        }
    }

    @ViewBuilder
    private var infoSections: some View {
        Section("Your Data") {
            infoRow(icon: "icloud.fill", color: .blue, title: "iCloud Backup",
                    detail: String(localized: "Workouts are stored on this device. An iPhone backup may include app data. Reinstalling the app alone does not restore it. FitSync does not automatically sync workouts."))
        }

        Section("Storage") {
            infoRow(icon: "internaldrive.fill", color: .orange, title: "Local Storage",
                    detail: "Exercise images you upload are saved to the app's Documents folder on your device. This folder is included in iCloud device backups.")
        }

        Section("Privacy") {
            Text("Review progress before sharing. Workout backups may include notes and Health identifiers. Deleting a workout does not erase exported files, recipient copies or earlier recovery backups.")
                .accessibilityIdentifier("privacy.sharing")
            infoRow(icon: "hand.raised.fill", color: .green, title: "Your data stays with you",
                    detail: "Workouts and profile data are stored locally. A paired Watch receives workout details. Widgets use weekly totals and workout timing. Manage Health access in Settings. Online media can contact its provider.")
        }

        Section("About") {
            NavigationLink {
                AIContentDisclosureView()
            } label: {
                Label("AI Content Disclosure", systemImage: "sparkles")
            }

            HStack {
                Label("Author", systemImage: "person.crop.circle")
                Spacer()
                Text("Dharani K S")
                    .foregroundStyle(.secondary)
            }
            
            Link(destination: URL(string: "https://github.com/dharani-ksd")!) {
                Label("GitHub: dharani-ksd", systemImage: "link")
            }
            
            Link(destination: URL(string: "https://github.com/dharaniksd")!) {
                Label("GitHub: dharaniksd", systemImage: "link")
            }

            HStack {
                Label("App Version", systemImage: "info.circle")
                Spacer()
                Text(appVersion)
                    .foregroundStyle(.secondary)
            }

            Link(destination: URL(string: "https://support.apple.com/en-us/108978")!) {
                Label("About iCloud Backup", systemImage: "arrow.up.right.square")
            }
        }
    }

    // MARK: - Helpers

    private func infoRow(icon: String, color: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private func performExport(format: ExportFormat) {
        isExporting = true
        Task {
            do {
                let url: URL
                switch format {
                case .json:
                    url = try WorkoutDataExporter.exportJSON(context: modelContext)
                case .csv:
                    url = try WorkoutDataExporter.exportCSV(context: modelContext)
                }
                await MainActor.run {
                    exportFileURL = url
                    isExporting = false
                    showShareSheet = true
                }
            } catch {
                await MainActor.run {
                    exportError = String(localized: "Unlock your device, check available space and try exporting again.")
                    isExporting = false
                    showExportError = true
                }
            }
        }
    }

    private func formatDuration(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        if mins > 0 && secs > 0 {
            return "\(mins)m \(secs)s"
        } else if mins > 0 {
            return "\(mins)m"
        }
        return "\(secs)s"
    }
}


private struct WorkoutRestoreButton: View {
    @Environment(\.modelContext) private var context
    @State private var picking = false
    @State private var backup: ExportedData?
    @State private var message: String?

    var body: some View {
        Button("Restore Workout Backup", systemImage: "square.and.arrow.down") {
            picking = true
        }
        .fileImporter(isPresented: $picking, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                let handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                let limit = 64 * 1024 * 1024
                guard let data = try handle.read(upToCount: limit + 1), data.count <= limit else {
                    throw CocoaError(.fileReadTooLarge)
                }
                let candidate = try decoder.decode(ExportedData.self, from: data)
                try candidate.validateHeader()
                backup = candidate
            } catch {
                message = String(localized: "Couldn’t read this file. Choose a FitSync JSON backup available in Files.")
            }
        }
        .alert("Restore workouts and plan progress?", isPresented: Binding(
            get: { backup != nil }, set: { if !$0 { backup = nil } }
        ), presenting: backup) { data in
            Button("Restore") {
                do {
                    let count = try WorkoutDataExporter.restore(data, into: context.container)
                    message = String(localized: "Workouts added: \(count). Existing workouts were kept.")
                } catch {
                    message = String(localized: "Restore failed. No workouts were added. Check the backup and available storage.")
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { data in
            Text("Completed workouts in backup: \(data.workouts.filter(\.isFinished).count). Matching plans also recover manual completions and skips. Existing workouts and unfinished sessions will be skipped. This does not restore your profile, full library or awards.")
        }
        .alert("Workout Restore", isPresented: Binding(
            get: { message != nil }, set: { if !$0 { message = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message ?? "")
        }
    }
}

private struct HealthConnectionSection: View {
    @ObservedObject private var health = HealthKitManager.shared

    var body: some View {
        Section {
            if health.isAvailable {
                if let mirror = health.mirror {
                    Label("Watch activity in progress", systemImage: "applewatch")
                    if let metrics = health.metrics {
                        Text("Measured at \(metrics.date.formatted(date: .omitted, time: .standard))")
                        if let pulse = metrics.pulse { Text("\(Int(pulse)) bpm") }
                        if let average = metrics.average { Text("Average \(Int(average)) bpm") }
                        if let kcal = metrics.kcal { Text("\(Int(kcal)) active kcal") }
                        if let meters = metrics.meters {
                            let miles = UserSettings.shared.distanceUnit == .miles
                            Text("\((meters / (miles ? 1609.344 : 1000)).formatted(.number.precision(.fractionLength(2)))) \(miles ? "mi" : "km")")
                        }
                    }
                    Button(health.mirrorPaused ? "Resume Watch activity" : "Pause Watch activity") {
                        health.mirrorPaused ? mirror.resume() : mirror.pause()
                    }
                    Button("Finish Watch activity") { mirror.end() }
                }
                NavigationLink("Health settings and imports") { HealthPreferences() }
                if health.isAuthorized {
                    Label("Workout sharing enabled", systemImage: "heart.fill").foregroundStyle(.pink)
                    Text("Manage workout and active energy permissions in Health.")
                } else {
                    Button("Connect Apple Health") { Task { await health.connect() } }
                        .disabled(health.isRequestingAccess)
                }
                if let error = health.syncError { Text(error).foregroundStyle(.secondary) }
            } else {
                Text("Apple Health is unavailable on this device.")
            }
        } header: { Text("Apple Health") } footer: {
            Text("With permission, FitSync writes finished workouts and active energy and reads weight for strength awards. Apple Health does not disclose read permission status.")
        }
    }
}

#if DEBUG
#Preview("Profile · Light") {
    NavigationStack { FitnessProfileEditor(profile: FitnessProfile()) }.preferredColorScheme(.light)
}
#Preview("Profile · Compact dark") {
    NavigationStack { FitnessProfileEditor(profile: FitnessProfile()) }.frame(width: 320).preferredColorScheme(.dark)
}
#endif

private struct WatchConnectionSection: View {
    var body: some View {
        let watch = WatchConnectivityManager.shared
        return Section {
            if !WCSession.isSupported() {
                Label("Apple Watch unavailable", systemImage: "applewatch")
            } else if !watch.activated {
                Label("Checking connection…", systemImage: "applewatch")
            } else if !watch.paired {
                Label("No paired Apple Watch", systemImage: "applewatch")
            } else if !watch.installed {
                Label("FitSync isn’t installed on your Watch", systemImage: "applewatch")
                Text("Open the Watch app on your iPhone. In My Watch, scroll to Available Apps and tap Install beside FitSync.")
                    .font(.footnote).foregroundStyle(.secondary)
            } else {
                Label(watch.isReachable ? "Watch reachable" : "Waiting for Watch", systemImage: "applewatch")
                if let confirmed = watch.confirmedAt {
                    Text("Watch confirmed receipt at \(confirmed, style: .time)")
                } else {
                    Text("Open FitSync on your Watch, then tap Sync now here to confirm delivery.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            if let error = watch.errorMessage {
                Text(error).font(.footnote).foregroundStyle(.orange)
            }
            if WCSession.isSupported() {
                Button(watch.installed ? "Sync now" : "Check connection") { watch.retrySync() }
            }
        } header: {
            Text("Apple Watch")
        }
    }

}

private struct ReminderSection: View {
    var setup = false
    @State private var notifications = NotificationManager.shared
    @State private var settings = UserSettings.shared
    @State private var denied = false
    @Environment(\.scenePhase) private var phase
    // Workout reminder picker state
    @State private var reminderTime: Date = {
        var c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        c.hour = NotificationManager.shared.reminderHour
        c.minute = UserDefaults.standard.integer(forKey: NotificationManager.reminderMinuteKey)
        return Calendar.current.date(from: c) ?? Date()
    }()
    // Local mirror of weekdays so the day-picker buttons re-render reliably
    @State private var selectedDays: [Int] = {
        (UserDefaults.standard.array(forKey: NotificationManager.reminderDaysKey) as? [Int]) ?? [2, 4, 6]
    }()

    var body: some View {
        Section {
            // Permission status row
            HStack {
                Label(
                    notifications.isAuthorized ? "Notifications Enabled" : "Notifications Disabled",
                    systemImage: notifications.isAuthorized ? "bell.fill" : "bell.slash.fill"
                )
                .foregroundStyle(notifications.isAuthorized ? .green : .red)
                Spacer()
                if !notifications.isAuthorized {
                    Button("Enable") {
                        Task {
                            await notifications.requestPermission()
                            denied = !notifications.isAuthorized
                            if !denied { notifications.reapplyReminderIfNeeded() }
                        }
                    }
                    .font(.subheadline)
                    .buttonStyle(.bordered)
                }
            }

            // Set completion notification toggle
            if !setup {
                Toggle("Set Completion Alerts", isOn: $settings.setCompletionNotificationsEnabled)
            }

            // Workout reminder toggle
            Toggle("Daily Workout Reminder", isOn: Binding(                get: { notifications.reminderEnabled },
                set: { enabled in
                    if enabled {
                        Task {
                            if !notifications.isAuthorized { await notifications.requestPermission() }
                            denied = !notifications.isAuthorized
                            notifications.reminderEnabled = notifications.isAuthorized
                            if notifications.isAuthorized { notifications.reapplyReminderIfNeeded() }
                        }
                    } else {
                        notifications.reminderEnabled = false
                        notifications.cancelWorkoutReminder()
                    }
                }
            ))

            if notifications.reminderEnabled {
                // Time picker
                DatePicker(
                    "Reminder Time",
                    selection: $reminderTime,
                    displayedComponents: .hourAndMinute
                )
                .onChange(of: reminderTime) { _, newTime in
                    let cal = Calendar.current
                    notifications.reminderHour   = cal.component(.hour,   from: newTime)
                    notifications.reminderMinute = cal.component(.minute, from: newTime)
                    notifications.scheduleWorkoutReminder(
                        hour: notifications.reminderHour,
                        minute: notifications.reminderMinute,
                        weekdays: notifications.reminderWeekdays
                    )
                }

                // Day picker
                VStack(alignment: .leading, spacing: 10) {
                    Text("Repeat on")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    TrainingWeekdays(days: $selectedDays)
                        .onChange(of: selectedDays) { _, days in
                            notifications.reminderWeekdays = days
                            notifications.scheduleWorkoutReminder(
                                hour: notifications.reminderHour,
                                minute: notifications.reminderMinute,
                                weekdays: days
                            )
                        }
                }
                .padding(.vertical, 4)
            }

            if !setup {
                // Weekly summary
                Toggle("Weekly Summary (Sunday)", isOn: Binding(
                    get: { notifications.weeklySummaryEnabled },
                    set: { enabled in
                        notifications.weeklySummaryEnabled = enabled
                        if !enabled { notifications.cancelWeeklySummary() }
                    }
                ))

                // Inactivity reminder
                Stepper(value: Binding(
                    get: { notifications.inactivityReminderDays },
                    set: { days in
                        notifications.inactivityReminderDays = days
                        notifications.scheduleInactivityReminder(afterDays: days)
                    }
                ), in: 1...14) {
                    HStack {
                        Text("Inactivity Reminder")
                        Spacer()
                        Text("After \(notifications.inactivityReminderDays) day\(notifications.inactivityReminderDays == 1 ? "" : "s")")
                            .foregroundStyle(.secondary)
                    }
                }

            }
        } header: {
            Text("Notifications & reminders")
        } footer: {
            if denied && !notifications.isAuthorized {
                Text("Reminders are off. Allow notifications in iPhone Settings to enable them.")
            } else {
                Text("Choose the time and days for optional workout reminders.")
            }
        }
        .onChange(of: phase, initial: true) { _, value in
            if value == .active { Task { await notifications.checkAuthorizationStatus() } }
        }
    }

}

#if DEBUG
private struct SetupPreview: View {
    var step = 0

    var body: some View {
        NavigationStack {
            FitnessProfileEditor(profile: FitnessProfile(), setup: SetupProgress(status: .inProgress, step: step))
        }
    }
}

#Preview("Setup · Welcome") { SetupPreview().preferredColorScheme(.dark) }
#Preview("Setup · About") { SetupPreview(step: 1).frame(width: 320).preferredColorScheme(.light) }
#Preview("Setup · Measurements") { SetupPreview(step: 2).preferredColorScheme(.dark) }
#Preview("Setup · Goals") { SetupPreview(step: 3).preferredColorScheme(.light) }
#Preview("Setup · Routine") { SetupPreview(step: 4).preferredColorScheme(.dark) }
#Preview("Setup · Connections") { SetupPreview(step: 5).preferredColorScheme(.light) }
#Preview("Setup · Ready") { SetupPreview(step: 6).preferredColorScheme(.dark) }
#Preview("Setup · Larger text") { SetupPreview().frame(width: 320).dynamicTypeSize(.accessibility2) }
#endif

private struct SmartLoggingSettings: View {
    @AppStorage("smartFill") private var fill = true
    @AppStorage("smartHistory") private var history = true
    @AppStorage("smartRest") private var rest = true
    @AppStorage("smartAdvance") private var advance = false
    @AppStorage("watchFeedback") private var feedback = true
    @AppStorage("watchRecords") private var records = true
    @AppStorage("watchAwards") private var awards = true

    var body: some View {
        Form {
            Section("Workout") {
                Toggle("Auto-fill from completed sets", isOn: $fill)
                Toggle("Use previous workout", isOn: $history).disabled(!fill)
                Toggle("Start rest automatically", isOn: $rest)
                Toggle("Advance to next exercise", isOn: $advance)
                Text("Manual entries and planned targets take priority. Only matching exercises and set types are used.")
            }
            Section("Apple Watch") {
                Toggle("Haptic feedback", isOn: $feedback)
                Toggle("Personal record alerts", isOn: $records)
                Toggle("Achievement alerts", isOn: $awards)
            }
        }.navigationTitle("Smart logging")
    }
}
