import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ExchangeHome: View {
    var body: some View {
        List {
            Section("Bring your own AI") {
                NavigationLink("Create AI Prompt") { PromptEditor(improve: false) }
                NavigationLink("Export Progress for AI") { PromptEditor(improve: true) }
                Text("Copy a prompt into your preferred AI tool. Review its suggestions before training. Nothing is sent automatically.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Exchange JSON") {
                NavigationLink("Import from Files or Paste") { ExchangeImport() }
                NavigationLink("Export Plans, Exercises or Templates") { LibraryExport() }
                NavigationLink("Compare Plans & Version History") { PlanHistory() }
            }
            Text("For full workout backups and restore, use the controls in Settings.")
        }
        .performanceList()
        .navigationTitle("Import & Export")
    }
}

private struct ExchangeOutput: Identifiable {
    let id = UUID()
    let json: String
    var prompt: String?
}

private struct JSONFile: FileDocument, Transferable {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data
    init(_ text: String) { data = Data(text.utf8) }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }.suggestedFileName("FitSync.json")
    }
}

private struct OutputPreview: View {
    let output: ExchangeOutput
    @Environment(\.dismiss) private var dismiss
    @State private var saving = false
    @State private var feedback = ""

    var body: some View {
        NavigationStack {
            List {
                Text("Check names, notes and personal details before sharing. Anyone with the file or prompt can read them.")
                if let prompt = output.prompt {
                    Section("AI prompt") {
                        Button("Copy Prompt") { copy(prompt) }
                        ShareLink("Share Prompt", item: prompt)
                        Text(verbatim: prompt).textSelection(.enabled)
                    }
                }
                Section("JSON") {
                    Button("Copy JSON") { copy(output.json) }
                    Button("Save to Files") { saving = true }
                    ShareLink(item: JSONFile(output.json), preview: SharePreview("FitSync.json")) {
                        Label("Share File", systemImage: "square.and.arrow.up")
                    }
                    Text(verbatim: output.json).font(.system(.footnote, design: .monospaced)).textSelection(.enabled)
                }
            }
            .navigationTitle("Preview")
            .toolbar { Button("Done") { dismiss() } }
            .safeAreaInset(edge: .bottom) {
                if !feedback.isEmpty { Text(feedback).padding().background(.regularMaterial) }
            }
            .fileExporter(isPresented: $saving, document: JSONFile(output.json), contentType: .json, defaultFilename: "FitSync") {
                do { _ = try $0.get(); feedback = String(localized: "File saved") }
                catch { feedback = error.localizedDescription }
            }
        }
    }

    private func copy(_ text: String) {
        UIPasteboard.general.string = text
        feedback = String(localized: "Copied to clipboard")
        UIAccessibility.post(notification: .announcement, argument: feedback)
    }
}

private struct PromptEditor: View {
    let improve: Bool
    @Environment(\.modelContext) private var context
    @State private var prefs = ExchangePreferences(settings: .shared)
    @State private var output: ExchangeOutput?
    @State private var errorText = ""

    var body: some View {
        Form {
            Section("Training preferences") {
                Picker("Goal", selection: $prefs.goal) {
                    ForEach(FitnessGoal.allCases, id: \.self) { Text($0.rawValue) }
                }
                Picker("Experience", selection: $prefs.level) {
                    ForEach(ExpertiseLevel.allCases, id: \.self) { Text($0.rawValue) }
                }
                Stepper("\(prefs.days) days per week", value: $prefs.days, in: 1...7)
                Stepper("\(prefs.minutes) minutes per session", value: $prefs.minutes, in: 5...480, step: 5)
                Picker("Plan duration", selection: $prefs.duration) {
                    ForEach(PlanDuration.allCases, id: \.self) { Text($0.rawValue) }
                }
                Picker("Weight unit", selection: $prefs.units) {
                    ForEach(WeightUnit.allCases) { Text($0.rawValue).tag($0) }
                }
                TextField("Location", text: $prefs.location)
                TextField("Equipment", text: $prefs.equipment, axis: .vertical)
                TextField("Workout split", text: $prefs.split)
                TextField("Target muscles", text: $prefs.muscles)
                TextField("Excluded exercises", text: $prefs.excluded)
                TextField("Preferred exercises", text: $prefs.preferred)
                TextField("Progression preferences", text: $prefs.progression, axis: .vertical)
            }
            Section("Optional data to share") {
                DatePicker("From", selection: $prefs.start, displayedComponents: .date)
                DatePicker("Through", selection: $prefs.end, displayedComponents: .date)
                Toggle("Exercise names and IDs", isOn: $prefs.library)
                Toggle("Current plan including notes", isOn: $prefs.current)
                Toggle("Completed workouts", isOn: $prefs.history)
                if prefs.history { Toggle("Sets, loads and possible substitutions", isOn: $prefs.details) }
                Toggle("Training days, volume and sets by muscle", isOn: $prefs.summary)
                Toggle("Best recorded loads in period", isOn: $prefs.records)
                Toggle("Body measurements", isOn: $prefs.body)
                Toggle("Limitations", isOn: $prefs.includeLimitations)
                if prefs.includeLimitations { TextField("Limitations", text: $prefs.limitations, axis: .vertical) }
            }
            if !errorText.isEmpty { Text(errorText).foregroundStyle(.red) }
            Button("Preview Prompt & JSON") {
                do {
                    guard !improve || prefs.current || prefs.history || prefs.records || prefs.summary || prefs.body else {
                        throw ExchangeError("Select at least one progress category.")
                    }
                    let json = try prefs.report(context: context, settings: .shared).json()
                    output = ExchangeOutput(json: json, prompt: prefs.prompt(report: json, improve: improve))
                    errorText = ""
                } catch { errorText = error.localizedDescription }
            }
        }
        .navigationTitle(improve ? "Progress for AI" : "Create AI Prompt")
        .sheet(item: $output) { OutputPreview(output: $0) }
    }
}

private struct LibraryExport: View {
    @Query(sort: \WorkoutPlan.title) private var plans: [WorkoutPlan]
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query(sort: \WorkoutTemplate.title) private var templates: [WorkoutTemplate]
    @State private var kind = FitExchange.Kind.plans
    @State private var selected = Set<UUID>()
    @State private var output: ExchangeOutput?
    @State private var errorText = ""

    var body: some View {
        List {
            Picker("Export", selection: $kind) {
                Text("Plans").tag(FitExchange.Kind.plans)
                Text("Exercises").tag(FitExchange.Kind.exercises)
                Text("Templates").tag(FitExchange.Kind.templates)
            }
            .onChange(of: kind) { selected.removeAll(); errorText = "" }
            Text("Plan descriptions, training notes and exercise instructions can contain personal text. Review before sharing.")
            Button("Preview \(selected.count) Selected", action: export).disabled(selected.isEmpty)
                .accessibilityIdentifier("exchange.preview")
            if !errorText.isEmpty { Text(errorText).foregroundStyle(.red) }
            switch kind {
            case .plans: ForEach(plans) { row($0.id, $0.title) }
            case .exercises: ForEach(exercises.filter { $0.redirectID == nil }) { row($0.id, $0.name) }
            case .templates: ForEach(templates) { row($0.id, $0.title) }
            case .progress: EmptyView()
            }
            if (kind == .plans && plans.isEmpty) || (kind == .templates && templates.isEmpty) || (kind == .exercises && exercises.isEmpty) {
                ContentUnavailableView("Nothing to export", systemImage: "tray")
            }
        }
        .navigationTitle("Export Library")
        .sheet(item: $output) { OutputPreview(output: $0) }
    }

    private func row(_ id: UUID, _ name: String) -> some View {
        Button {
            if selected.contains(id) { selected.remove(id) } else { selected.insert(id) }
        } label: {
            Label(name, systemImage: selected.contains(id) ? "checkmark.circle.fill" : "circle")
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .accessibilityAddTraits(selected.contains(id) ? .isSelected : [])
    }

    private func export() {
        do {
            let catalog = FitExchange.Catalog(exercises)
            var payload = FitExchange.Payload()
            switch kind {
            case .plans: payload.plans = plans.filter { selected.contains($0.id) }.map { catalog.plan($0, units: UserSettings.shared.weightUnit) }
            case .exercises: payload.exercises = exercises.filter { selected.contains($0.id) }.map { catalog.reference($0, details: true) }
            case .templates: payload.templates = try templates.filter { selected.contains($0.id) }.map(catalog.template)
            case .progress: return
            }
            let json = try FitExchange(type: kind, createdAt: .now, units: UserSettings.shared.weightUnit, payload: payload).json()
            _ = try FitExchange.parse(json)
            output = ExchangeOutput(json: json)
            errorText = ""
        } catch { errorText = error.localizedDescription }
    }
}

private struct ExchangeImport: View {
    @State private var text = ""
    @State private var picking = false
    @State private var busy = false
    @State private var errorText = ""
    @State private var preview: FitExchange?
    @State private var showing = false
    @State private var success = ""

    var body: some View {
        Form {
            Button("Choose JSON File") { picking = true }
            Section("Paste AI response") {
                TextEditor(text: $text)
                    .accessibilityLabel("Workout JSON")
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .frame(minHeight: 180)
            }
            if busy { ProgressView("Validating…") }
            if !errorText.isEmpty { Text(errorText).foregroundStyle(.red) }
            if !success.isEmpty { Label(success, systemImage: "checkmark.circle") }
            Button("Review Import") { review(text, file: nil) }
        }
        .disabled(busy)
        .navigationTitle("Import JSON")
        #if DEBUG
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("-exchangeUITests"), success.isEmpty {
                text = ProcessInfo.processInfo.environment["EXCHANGE_FIXTURE"] ?? ""
            }
        }
        #endif
        .fileImporter(isPresented: $picking, allowedContentTypes: [.json]) { result in
            do { review("", file: try result.get()) }
            catch { errorText = error.localizedDescription }
        }
        .navigationDestination(isPresented: $showing) {
            if let preview {
                ImportReview(exchange: preview) { names in
                    success = String(localized: "Saved \(names.count) new records. Existing plans and history are unchanged.")
                    showing = false
                    text = ""
                }
            }
        }
    }

    private func review(_ input: String, file: URL?) {
        busy = true
        errorText = ""
        success = ""
        Task {
            defer { busy = false }
            do {
                preview = try await Task.detached {
                    guard let file else { return try FitExchange.parse(input) }
                    let scoped = file.startAccessingSecurityScopedResource()
                    defer { if scoped { file.stopAccessingSecurityScopedResource() } }
                    let handle = try FileHandle(forReadingFrom: file)
                    defer { try? handle.close() }
                    let bytes = try handle.read(upToCount: FitExchange.Limits.bytes + 1) ?? Data()
                    guard bytes.count <= FitExchange.Limits.bytes, let string = String(data: bytes, encoding: .utf8) else {
                        throw ExchangeError("Choose UTF-8 JSON up to 4 MiB.")
                    }
                    return try FitExchange.parse(string)
                }.value
                showing = true
            } catch { errorText = error.localizedDescription }
        }
    }
}

private struct ImportReview: View {
    let exchange: FitExchange
    let completion: ([String]) -> Void
    @Environment(\.modelContext) private var context
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query private var plans: [WorkoutPlan]
    @Query private var templates: [WorkoutTemplate]
    @State private var choices = [FitExchange.Reference: FitExchange.Choice]()
    @State private var errorText = ""
    @State private var confirm = false
    @State private var allowNewVersion = false

    var body: some View {
        let catalog = FitExchange.Catalog(exercises)
        let refs = exchange.references
        List {
            Section {
                Text("Review AI suggestions. Plans are saved inactive. Existing titles get a new version. Targets are stored in exercise notes.")
                Text("Weight unit: \(exchange.units.rawValue)")
                if exchange.items.contains(where: { $0.sets > 10 || (Int($0.reps) ?? 0) > 50 }) {
                    Label("High training volume. Check sets and reps carefully.", systemImage: "exclamationmark.triangle")
                }
            }
            ForEach(exchange.payload.plans ?? [], id: \.title) { plan in
                Section(plan.title) {
                    if let prior = plans.first(where: { FitExchange.key($0.title) == FitExchange.key(plan.title) }) {
                        Text("Duplicate title. Saving creates a new version.")
                        PlanDifference(old: catalog.plan(prior), new: plan)
                    }
                    PlanSummary(plan: plan, units: exchange.units)
                }
            }
            ForEach(exchange.payload.templates ?? [], id: \.title) { template in
                Section(template.title) {
                    if templates.contains(where: { FitExchange.key($0.title) == FitExchange.key(template.title) }) {
                        Text("Duplicate template. A new version will be saved.")
                    }
                    PrescriptionRows(items: template.items, units: exchange.units)
                }
            }
            Section("Exercise matches") {
                ForEach(refs, id: \.self) { ref in
                    let choice = choices[ref] ?? .unresolved
                    NavigationLink {
                        MatchEditor(ref: ref, catalog: catalog, choice: Binding(
                            get: { choices[ref] ?? .unresolved }, set: { choices[ref] = $0 }))
                    } label: {
                        VStack(alignment: .leading) {
                            Text(verbatim: ref.name)
                            switch choice {
                            case .existing(let id):
                                let matched = exercises.first { $0.id == id }
                                let name = matched?.name ?? "?"
                                if let matched, let incoming = ref.tracking, matched.tracking != incoming {
                                    Label("Tracking conflicts with the library. Correct the source or skip this exercise.", systemImage: "exclamationmark.triangle")
                                }
                                Text("Reuse existing: \(name)").foregroundStyle(.secondary)
                            case .unresolved: Text("Needs review").foregroundStyle(.orange)
                            case .create: Text("Create custom exercise")
                            case .skip: Text("Skip")
                            }
                        }
                    }
                    .accessibilityIdentifier("exchange.match." + ref.name)
                }
            }
            if !errorText.isEmpty { Text(errorText).foregroundStyle(.red) }
            if (exchange.payload.plans ?? []).contains(where: { source in plans.contains { FitExchange.key($0.title) == FitExchange.key(source.title) } }) ||
                (exchange.payload.templates ?? []).contains(where: { source in templates.contains { FitExchange.key($0.title) == FitExchange.key(source.title) } }) {
                Toggle("Save duplicate titles as new versions", isOn: $allowNewVersion)
            }
            Button("Save as New") { confirm = true }
                .disabled(refs.contains { (choices[$0] ?? .unresolved) == .unresolved })
        }
        .navigationTitle("Review Import")
        .onAppear {
            for ref in refs where choices[ref] == nil { choices[ref] = catalog.match(ref) }
        }
        .confirmationDialog("Save reviewed items without replacing existing records?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Save Import") {
                do { completion(try exchange.save(choices, in: context.container, allowNewVersion: allowNewVersion)) }
                catch { errorText = error.localizedDescription }
            }
        }
    }
}

private struct MatchEditor: View {
    let ref: FitExchange.Reference
    let catalog: FitExchange.Catalog
    @Binding var choice: FitExchange.Choice
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""

    var body: some View {
        List {
            Section(ref.name) {
                Text([ref.type?.rawValue, ref.muscle, ref.equipment, ref.instructions].compactMap { $0 }.joined(separator: " · "))
                if catalog.candidates(ref).isEmpty {
                    Button("Create Custom (\(ref.type?.rawValue ?? "strength"))") { select(.create) }
                    if let suggestion = catalog.suggestion(ref) {
                        Button("Possible match: \(suggestion.name)") { select(.existing(suggestion.id)) }
                    }
                } else {
                    Text("Possible duplicate or ID conflict. Reuse an exercise or skip.")
                }
                Button("Skip Exercise") { select(.skip) }
            }
            Section("Select or replace") {
                ForEach(catalog.library.filter { search.isEmpty || $0.name.localizedStandardContains(search) || ExerciseRegistry.key($0.name) == ExerciseRegistry.key(search) }) { exercise in
                    Button { select(.existing(exercise.id)) } label: {
                        VStack(alignment: .leading) {
                            Text(exercise.name)
                            Text("\(exercise.primaryMuscle) · \(exercise.equipment)").font(.caption)
                        }
                    }
                }
            }
        }
        .navigationTitle("Match Exercise")
        .searchable(text: $search)
    }

    private func select(_ value: FitExchange.Choice) {
        choice = value
        dismiss()
    }
}

private struct PrescriptionRows: View {
    let items: [FitExchange.Item]
    let units: WeightUnit

    var body: some View {
        if Set(items.map { FitExchange.key($0.exercise.name) }).count < items.count {
            Label("Repeated exercise. Check whether this is intentional.", systemImage: "exclamationmark.triangle")
        }
        ForEach(items.indices, id: \.self) { index in
            let item = items[index]
            VStack(alignment: .leading) {
                Text(verbatim: item.exercise.name).bold()
                Text("\(item.sets) × \(item.reps)")
                if let weight = item.weight { Text("\(weight.formatted()) \(units.rawValue)") }
                if let rest = item.restSeconds { Text("Rest \(rest) seconds") }
                if let notes = item.notes { Text(verbatim: notes) }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

private struct PlanSummary: View {
    let plan: FitExchange.Plan
    let units: WeightUnit

    var body: some View {
        Text(verbatim: plan.description)
        Text("\(plan.duration.rawValue) · \(plan.goal.rawValue) · \(plan.level.rawValue)")
        ForEach(plan.weeks.indices, id: \.self) { index in
            let week = plan.weeks[index]
            let count = week.days.filter { !$0.items.isEmpty }.count
            DisclosureGroup("Week \(index + 1) · \(count) training days") {
                Text(verbatim: week.focus)
                if let notes = week.notes { Text(verbatim: notes) }
                ForEach(week.days, id: \.weekday) { day in
                    Text("\(Calendar.current.weekdaySymbols[day.weekday - 1]) · \(day.label)").font(.headline)
                    if day.items.isEmpty { Text("Rest") }
                    PrescriptionRows(items: day.items, units: units)
                }
            }
        }
        if plan.weeks.count == 1 { Text("Week repeats for the full duration.") }
    }
}

private struct PlanDifference: View {
    let old: FitExchange.Plan
    let new: FitExchange.Plan

    private func names(_ plan: FitExchange.Plan) -> Set<String> {
        Set(plan.weeks.flatMap(\.days).flatMap(\.items).map(\.exercise.name))
    }

    private func sets(_ plan: FitExchange.Plan) -> Int {
        plan.weeks.flatMap(\.days).flatMap(\.items).reduce(0) { $0 + $1.sets }
            * (plan.weeks.count == 1 ? plan.duration.totalWeeks : 1)
    }

    var body: some View {
        Text("\(old.duration.rawValue) → \(new.duration.rawValue)")
        Text("Total sets: \(sets(old)) → \(sets(new))")
        Text("Added: \(names(new).subtracting(names(old)).sorted().joined(separator: ", "))")
        Text("Removed: \(names(old).subtracting(names(new)).sorted().joined(separator: ", "))")
    }
}

private struct PlanHistory: View {
    @Query(sort: \WorkoutPlan.createdAt, order: .reverse) private var plans: [WorkoutPlan]
    @State private var base: UUID?
    @State private var comparison: UUID?

    var body: some View {
        List {
            if plans.isEmpty { ContentUnavailableView("No plans yet", systemImage: "calendar") }
            if let previous = plans.first(where: { $0.id == base }), let next = plans.first(where: { $0.id == comparison }) {
                let catalog = FitExchange.Catalog([])
                Section("\(previous.title) → \(next.title)") {
                    PlanDifference(old: catalog.plan(previous), new: catalog.plan(next))
                }
            }
            Section("Choose two plans to compare") {
                ForEach(plans) { plan in
                    Button {
                        if base == nil || comparison != nil { base = plan.id; comparison = nil }
                        else if base != plan.id { comparison = plan.id }
                    } label: {
                        VStack(alignment: .leading) {
                            Text(plan.title)
                            Text(plan.createdAt, style: .date)
                            if base == plan.id { Text("Original") }
                            if comparison == plan.id { Text("Comparison") }
                        }
                    }
                }
            }
        }
        .navigationTitle("Version History")
    }
}
