import SwiftUI
import SwiftData
import PhotosUI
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
                    .font(.subheadline)
                }
                Button("Remove", role: .destructive) { data = nil }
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

struct FitnessProfileEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @AppStorage("dashboardTrainingDays") private var weeklyGoal = 4
    @State private var draft: FitnessProfile
    @State private var trainingDays = 4
    @State private var unit = WeightUnit.kg
    @State private var height = ""
    @State private var inches = ""
    @State private var displayedHeight = ""
    @State private var displayedInches = ""
    @State private var originalCm: Double?
    @State private var currentWeight = ""
    @State private var targetWeight = ""
    @State private var didLoad = false
    @State private var saveFailed = false
    @State private var confirmClear = false
    @State private var loadingPhotos: Set<UUID> = []

    private let settings = UserSettings.shared

    init(profile: FitnessProfile) {
        _draft = State(initialValue: profile)
    }

    var body: some View {
        Form {
            Section {
                ProfilePhotoPicker(title: "Profile photo", data: $draft.avatar, loading: $loadingPhotos, isAvatar: true)
            }

            Section("Progress photos") {
                HStack(alignment: .top, spacing: 12) {
                    ProfilePhotoPicker(title: "Before", data: $draft.beforePhoto, loading: $loadingPhotos)
                    ProfilePhotoPicker(title: "After", data: $draft.afterPhoto, loading: $loadingPhotos)
                }
            }

            Section("About you") {
                TextField("Full name (required)", text: optionalText(\.fullName))
                    .textContentType(.name)
                TextField("Display name", text: $draft.name)
                    .textContentType(.nickname)
                TextField("Email (optional)", text: optionalText(\.email))
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if !emailValid {
                    Text("Enter a valid email address.").foregroundStyle(.red)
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
                ProfileChoice(title: "Country", selection: $draft.countryCode, isCountry: true)
                ProfileChoice(title: "Preferred language", selection: $draft.languageCode, isCountry: false)
            }

            Section("Training") {
                Picker("Fitness goal", selection: $draft.goal) {
                    ForEach(FitnessGoal.allCases, id: \.self) { goal in
                        Label(LocalizedStringKey(goal.rawValue), systemImage: goal.icon).tag(goal)
                    }
                }
                Picker("Experience", selection: $draft.experience) {
                    ForEach(ExpertiseLevel.allCases, id: \.self) { level in
                        Text(LocalizedStringKey(level.rawValue)).tag(level)
                    }
                }
            }

            Section {
                Picker("Measurement units", selection: unitSelection) {
                    Text("Metric").tag(WeightUnit.kg)
                    Text("Imperial").tag(WeightUnit.lb)
                }
                measurementRow("Height", text: $height, symbol: unit == .kg ? "cm" : "ft")
                if unit == .lb {
                    measurementRow("Additional inches", text: $inches, symbol: "in")
                }
                if !heightValid {
                    Text("Enter a positive height. Use whole feet and fewer than 12 inches.")
                        .foregroundStyle(.red)
                }
                weightRow("Current weight", text: $currentWeight)
                weightRow("Target weight", text: $targetWeight)
                if !weightsValid {
                    Text("Enter a positive weight or leave the field empty.")
                        .foregroundStyle(.red)
                }
            } header: {
                Text("Measurements")
            } footer: {
                Text("Height and current weight are recommended. Changing units also updates weight and distance in Settings.")
            }

            Section {
                Stepper("Days per week: \(trainingDays)", value: $trainingDays, in: 1...7)
                Stepper("Session length: \(draft.sessionMinutes) min", value: $draft.sessionMinutes, in: 5...240, step: 5)
                NavigationLink {
                    List(FitnessProfile.Equipment.allCases, id: \.self) { item in
                        Toggle(LocalizedStringKey(item.rawValue), isOn: Binding(
                            get: { draft.equipment.contains(item) },
                            set: { selected in
                                if selected { draft.equipment.insert(item) }
                                else { draft.equipment.remove(item) }
                            }
                        ))
                    }
                    .navigationTitle("Equipment")
                } label: {
                    LabeledContent("Equipment", value: draft.equipment.count.formatted())
                }
            } header: {
                Text("Training preferences")
            } footer: {
                Text("Training days update your Today goal. New plans start with your chosen goal and experience.")
            }

            Section("Injuries and limitations") {
                TextField("Movements to avoid or modify", text: $draft.limitations, axis: .vertical)
                    .lineLimit(2...6)
            }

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

            Section {
                Button("Clear fitness profile", role: .destructive) { confirmClear = true }
            } footer: {
                Text("Your profile is stored locally on this device.")
            }
        }
        .navigationTitle("Fitness profile")
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }.disabled(!profileValid || !loadingPhotos.isEmpty)
            }
        }
        .onAppear {
            guard !didLoad else { return }
            didLoad = true
            unit = settings.weightUnit
            showHeight(draft.heightCm)
            trainingDays = weeklyGoal
            currentWeight = formattedWeight(settings.userBodyweight)
            if let kg = draft.targetKg {
                targetWeight = formattedWeight(WeightUnit.kg.convert(kg, to: settings.weightUnit))
            }
            if draft.checkInDate.map({ Calendar.current.isDateInToday($0) }) != true {
                draft.sleepHours = nil
                draft.energy = nil
            }
        }
        .confirmationDialog("Clear your profile, photos and check-in?", isPresented: $confirmClear) {
            Button("Clear profile", role: .destructive) {
                do {
                    try settings.saveProfile(FitnessProfile())
                    dismiss()
                } catch { saveFailed = true }
            }
        } message: {
            Text("Current bodyweight, your weekly goal and workout history will be kept.")
        }
        .alert("Couldn’t save profile", isPresented: $saveFailed) {
            Button("OK") {}
        } message: {
            Text("Check available storage and try again. Your edits are still here.")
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
        trimmedEmail.isEmpty || trimmedEmail.wholeMatch(of: /[^@\s]+@[^@\s.]+(?:\.[^@\s.]+)+/) != nil
    }

    private var profileValid: Bool {
        !trimmedName.isEmpty && emailValid && weightsValid && heightValid
    }

    @ViewBuilder private var birthdayRow: some View {
        let calendar = Calendar(identifier: .gregorian)
        let date = Binding<Date>(get: {
            draft.birthDate.flatMap { calendar.date(from: $0) } ?? .now
        }, set: {
            draft.birthDate = calendar.dateComponents([.year, .month, .day], from: $0)
        })
        if draft.birthDate != nil {
            DatePicker("Date of birth", selection: date, in: ...Date.now, displayedComponents: .date)
            let age = calendar.dateComponents([.year], from: date.wrappedValue, to: .now).year ?? 0
            LabeledContent("Age", value: age, format: .number)
            Button("Remove date of birth", role: .destructive) { draft.birthDate = nil }
        } else {
            Button("Add date of birth (recommended)") { date.wrappedValue = .now }
        }
    }

    private var heightCm: Double? {
        // Keep the exact measurement when the displayed conversion was rounded.
        if height == displayedHeight && inches == displayedInches { return originalCm }
        if unit == .kg { return parsedWeight(height) }
        guard let feet = height.isEmpty || height == "0" ? 0 : parsedWeight(height),
              feet.rounded() == feet,
              let extra = inches.isEmpty || inches == "0" ? 0 : parsedWeight(inches),
              extra < 12 else { return nil }
        let cm = (feet * 12 + extra) * 2.54
        return cm > 0 && cm <= 10000 ? cm : nil
    }

    private var heightValid: Bool {
        (height.isEmpty && inches.isEmpty) || heightCm != nil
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
            currentWeight = formattedWeight(unit.convert(parsedWeight(currentWeight) ?? 0, to: next))
            targetWeight = formattedWeight(unit.convert(parsedWeight(targetWeight) ?? 0, to: next))
            unit = next
            showHeight(cm)
        })
    }

    private func weightRow(_ title: LocalizedStringKey, text: Binding<String>) -> some View {
        measurementRow(title, text: text, symbol: unit.rawValue)
    }

    private func measurementRow(_ title: LocalizedStringKey, text: Binding<String>, symbol: String) -> some View {
        LabeledContent {
            TextField(title, text: text)
                .labelsHidden()
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(minWidth: 64)
            Text(symbol).foregroundStyle(.secondary)
        } label: {
            Text(title)
        }
    }

    private func formattedWeight(_ value: Double) -> String {
        value > 0 ? value.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...2))) : ""
    }

    private func parsedWeight(_ input: String) -> Double? {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        let parts = input.components(separatedBy: formatter.decimalSeparator ?? ".")
        guard parts.count <= 2, parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isNumber) }),
              let value = formatter.number(from: input)?.doubleValue,
              value.isFinite, value > 0, value <= 10000 else { return nil }
        return value
    }

    private var weightsValid: Bool {
        [currentWeight, targetWeight].allSatisfy { $0.isEmpty || parsedWeight($0) != nil }
    }

    private func save() {
        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.fullName = trimmedName
        draft.email = trimmedEmail.isEmpty ? nil : trimmedEmail
        draft.heightCm = heightCm
        if targetWeight != formattedWeight(WeightUnit.kg.convert(draft.targetKg ?? 0, to: unit)) {
            draft.targetKg = parsedWeight(targetWeight).map { unit.convert($0, to: .kg) }
        }
        draft.checkInDate = draft.sleepHours == nil && draft.energy == nil ? nil : .now
        do {
            try settings.saveProfile(draft)
            if unit != settings.weightUnit {
                settings.weightUnit = unit
                settings.distanceUnit = unit == .kg ? .km : .miles
            }
            if currentWeight != formattedWeight(settings.userBodyweight) {
                settings.userBodyweight = parsedWeight(currentWeight) ?? 0
            }
            weeklyGoal = trainingDays
            dismiss()
        } catch { saveFailed = true }
    }
}

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var settings = UserSettings.shared
    @State private var notifications = NotificationManager.shared
    @State private var showResetAlert = false
    @State private var exportFileURL: URL?
    @State private var showShareSheet = false
    @State private var showExportFormatPicker = false
    @State private var exportError: String?
    @State private var showExportError = false
    @State private var isExporting = false
    // Workout reminder picker state
    @State private var reminderTime: Date = {
        var c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        c.hour = UserDefaults.standard.integer(forKey: NotificationManager.reminderHourKey) > 0
            ? UserDefaults.standard.integer(forKey: NotificationManager.reminderHourKey) : 7
        c.minute = UserDefaults.standard.integer(forKey: NotificationManager.reminderMinuteKey)
        return Calendar.current.date(from: c) ?? Date()
    }()
    // Local mirror of weekdays so the day-picker buttons re-render reliably
    @State private var selectedDays: [Int] = {
        (UserDefaults.standard.array(forKey: NotificationManager.reminderDaysKey) as? [Int]) ?? [2, 4, 6]
    }()

    var body: some View {
        Form {
            HealthConnectionSection()
            Section("Training") {
                AwardProfile()
                NavigationLink("Goals & Achievements") { GoalsAndAchievementsView() }
            }
            Section {
                if let profile = settings.profile {
                    NavigationLink {
                        FitnessProfileEditor(profile: profile)
                    } label: {
                        HStack(spacing: 14) {
                            if let data = profile.avatar, let image = UIImage(data: data) {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 44, height: 44)
                                    .clipShape(Circle())
                                    .accessibilityHidden(true)
                            } else {
                                Image(systemName: "person.crop.circle.fill")
                                    .font(.largeTitle)
                                    .foregroundStyle(.indigo)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Fitness profile").font(.headline)
                                if !profile.displayName.isEmpty {
                                    Text(profile.displayName).foregroundStyle(.secondary)
                                } else {
                                    Text("Goals, equipment and daily check-in")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .padding(.vertical, 6)
                    }
                } else {
                    Button("Retry loading fitness profile") { settings.reloadProfile() }
                }
            }
            watchSection
            unitsSection
            bodySection
            workoutSection
            notificationsSection
            generalSection
            dataSection
            infoSections
        }
        .task { await notifications.checkAuthorizationStatus() }
        .navigationTitle("Profile")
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
            Text("This resets app settings and current bodyweight. Your fitness profile, weekly target and workout history will be kept.")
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

    private var watchSection: some View {
        let watch = WatchConnectivityManager.shared
        return Section {
            if !watch.activated {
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
            Button(watch.installed ? "Sync now" : "Check connection") {
                watch.retrySync()
            }
        } header: {
            Text("Apple Watch")
        }
    }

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

            HStack {
                Text("Weight Increment")
                Spacer()
                TextField("", value: $settings.defaultWeightIncrement, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 60)
                Text(settings.weightUnit.rawValue)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Units")
        } footer: {
            Text("Weight increment is used when adjusting weights during a workout.")
        }
    }

    private var bodySection: some View {
        Section {
            HStack {
                Text("Bodyweight")
                Spacer()
                TextField("", value: $settings.userBodyweight, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 80)
                Text(settings.weightUnit.rawValue)
                    .foregroundStyle(.secondary)
            }

            Toggle("Show Bodyweight in Stats", isOn: $settings.showBodyweightInStats)
        } header: {
            Text("Body")
        }
    }

    private var workoutSection: some View {
        Section {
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

    private var notificationsSection: some View {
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
                        Task { await notifications.requestPermission() }
                    }
                    .font(.subheadline)
                    .buttonStyle(.bordered)
                }
            }

            // Set completion notification toggle
            Toggle("Set Completion Alerts", isOn: $settings.setCompletionNotificationsEnabled)

            // Workout reminder toggle
            Toggle("Daily Workout Reminder", isOn: Binding(                get: { notifications.reminderEnabled },
                set: { enabled in
                    notifications.reminderEnabled = enabled
                    if enabled {
                        if !notifications.isAuthorized {
                            Task { await notifications.requestPermission() }
                        }
                        notifications.scheduleWorkoutReminder(
                            hour: notifications.reminderHour,
                            minute: notifications.reminderMinute,
                            weekdays: notifications.reminderWeekdays
                        )
                    } else {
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
                    let weekdayLabels = ["S", "M", "T", "W", "T", "F", "S"]
                    HStack(spacing: 8) {
                        ForEach(1...7, id: \.self) { day in
                            let isSelected = selectedDays.contains(day)
                            Button {
                                var days = selectedDays
                                if isSelected { days.removeAll { $0 == day } }
                                else { days.append(day) }
                                days = days.sorted()
                                selectedDays = days
                                notifications.reminderWeekdays = days
                                notifications.scheduleWorkoutReminder(
                                    hour: notifications.reminderHour,
                                    minute: notifications.reminderMinute,
                                    weekdays: days
                                )
                            } label: {
                                Text(weekdayLabels[day - 1])
                                    .font(.caption.bold())
                                    .frame(width: 34, height: 34)
                                    .background(isSelected ? Color.accentColor : Color(.systemGray5))
                                    .foregroundStyle(isSelected ? .white : .primary)
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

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

        } header: {
            Text("Notifications")
        } footer: {
            Text("Get a congratulatory alert each time you finish a set, receive a nudge when your rest period ends, set a daily gym reminder, get a weekly recap on Sunday, and an inactivity nudge if you go quiet.")
        }
    }

    private var generalSection: some View {
        Section {
            Picker("Week Starts On", selection: $settings.weekStartDay) {
                Text("Sunday").tag(1)
                Text("Monday").tag(2)
                Text("Saturday").tag(7)
            }

            Picker("Appearance", selection: $settings.appTheme) {
                ForEach(AppTheme.allCases) { theme in
                    Text(theme.displayName).tag(theme)
                }
            }
        } header: {
            Text("General")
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

            WorkoutRestoreButton()
            Text("To keep completed workouts after deleting the app, export a JSON backup and choose Save to Files → iCloud Drive. Repeat after new workouts. Backups contain private workout data.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            Button("Reset All Settings", role: .destructive) {
                showResetAlert = true
            }
        } header: {
            Text("Data")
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
            infoRow(icon: "hand.raised.fill", color: .green, title: "Your data stays with you",
                    detail: "FitSync does not collect, transmit, or share any personal data. No account or internet connection is required.")
        }

        Section("About") {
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
                    exportError = error.localizedDescription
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
                backup = try decoder.decode(ExportedData.self, from: Data(contentsOf: url))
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
            Text("Completed workouts in backup: \(data.workouts.filter(\.isFinished).count). Matching plans also recover manual completions and skips. Existing workouts and unfinished sessions will be skipped.")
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
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Section {
            if health.isAvailable {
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
            Text("Finished workouts and estimated active energy are shared only with permission.")
        }
        .onChange(of: phase, initial: true) { _, value in
            if value == .active { health.refreshAuthorization() }
        }
    }
}
