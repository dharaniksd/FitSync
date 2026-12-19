import SwiftUI
import SwiftData

// MARK: - Workout Type & Mood

enum WorkoutType: String, CaseIterable, Codable {
    case strength  = "Strength"
    case cardio    = "Cardio"
    case hiit      = "HIIT"
    case yoga      = "Yoga"
    case sports    = "Sports"
    case recovery  = "Recovery"
    case other     = "Other"

    var icon: String {
        switch self {
        case .strength:  return "dumbbell.fill"
        case .cardio:    return "figure.run"
        case .hiit:      return "bolt.fill"
        case .yoga:      return "figure.mind.and.body"
        case .sports:    return "sportscourt.fill"
        case .recovery:  return "heart.fill"
        case .other:     return "star.fill"
        }
    }
    var color: Color {
        switch self {
        case .strength:  return .blue
        case .cardio:    return .green
        case .hiit:      return .orange
        case .yoga:      return .purple
        case .sports:    return .cyan
        case .recovery:  return .pink
        case .other:     return .gray
        }
    }
}

enum WorkoutMood: String, CaseIterable, Codable {
    case excellent = "Excellent"
    case good      = "Good"
    case okay      = "Okay"
    case tough     = "Tough"
    case terrible  = "Terrible"

    var emoji: String {
        switch self {
        case .excellent: return "😁"
        case .good:      return "😊"
        case .okay:      return "😐"
        case .tough:     return "😤"
        case .terrible:  return "😩"
        }
    }
    var color: Color {
        switch self {
        case .excellent: return .green
        case .good:      return .mint
        case .okay:      return .yellow
        case .tough:     return .orange
        case .terrible:  return .red
        }
    }
}

// Derive attendance from its sources so older manual completions, restores
// and undo all work without creating duplicate or orphaned attendance rows.
struct TrainingAttendance: DynamicProperty {
    @Query(sort: \AttendanceRecord.date, order: .reverse) var records: [AttendanceRecord]
    @Query(filter: #Predicate<PlanDay> { $0.manuallyCompletedAt != nil })
    var markedDays: [PlanDay]

    func days(including sessions: [WorkoutSession]) -> Set<Date> {
        Self.dates(sessions: sessions, records: records, planDays: markedDays)
    }

    static func dates(sessions: [WorkoutSession], records: [AttendanceRecord], planDays: [PlanDay],
                      calendar: Calendar = .current) -> Set<Date> {
        var dates = Set<Date>()
        for session in sessions where session.isFinished {
            dates.insert(calendar.startOfDay(for: session.date))
        }
        for record in records where record.isAttended {
            dates.insert(calendar.startOfDay(for: record.date))
        }
        for day in planDays where !day.isRestDay && day.skippedAt == nil {
            if let date = day.manuallyCompletedAt {
                dates.insert(calendar.startOfDay(for: date))
            }
        }
        return dates
    }

    static func streak(_ dates: Set<Date>, now: Date = .now, calendar: Calendar = .current) -> Int {
        var day = calendar.startOfDay(for: now)
        if !dates.contains(day) {
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var count = 0
        while dates.contains(day), let previous = calendar.date(byAdding: .day, value: -1, to: day) {
            count += 1
            day = previous
        }
        return count
    }
}

// MARK: - Gym Tracker View

struct GymTrackerView: View {
    private var attendance = TrainingAttendance()
    @Query(filter: #Predicate<WorkoutSession> { $0.isFinished }) private var sessions: [WorkoutSession]
    private var records: [AttendanceRecord] { attendance.records }
    private var trained: Set<Date> { attendance.days(including: sessions) }
    private var monthDays: Set<Date> {
        trained.filter { calendar.isDate($0, equalTo: selectedDate, toGranularity: .month) }
    }
    private var recordedDays: Set<Date> {
        monthDays.union(currentMonthRecords.map { calendar.startOfDay(for: $0.date) })
    }
    @Environment(\.modelContext) private var context
    @State private var selectedDate = Date()
    @State private var selectedRecord: AttendanceRecord?
    @State private var showingAddSheet = false
    @Namespace private var ns

    // MARK: Stats

    private var calendar: Calendar { Calendar.current }

    private var currentMonthRecords: [AttendanceRecord] {
        let comps = calendar.dateComponents([.month, .year], from: selectedDate)
        return records.filter {
            let c = calendar.dateComponents([.month, .year], from: $0.date)
            return c.month == comps.month && c.year == comps.year
        }
    }

    private var attendedThisMonth: Int { monthDays.count }
    private var currentStreak: Int { TrainingAttendance.streak(trained) }

    private var longestStreak: Int {
        let sorted = trained.sorted()
        guard sorted.count >= 2 else { return sorted.count }
        var longest = 1, current = 1
        for i in 1..<sorted.count {
            let diff = calendar.dateComponents([.day],
                from: sorted[i - 1],
                to:   sorted[i]).day ?? 0
            if diff == 1 { current += 1; longest = max(longest, current) }
            else if diff > 1 { current = 1 }
        }
        return longest
    }


    private var averageDuration: TimeInterval {
        let attended = records.filter { $0.isAttended && $0.duration > 0 }
        guard !attended.isEmpty else { return 0 }
        return attended.reduce(0) { $0 + $1.duration } / Double(attended.count)
    }

    // MARK: Body

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                heroStats
                calendarCard
                monthLogSection
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Gym Tracker")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAddSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
            }
        }
        .sheet(item: $selectedRecord) { record in
            GymSessionDetailView(record: record)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingAddSheet) {
            NewGymSessionView()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: Hero Stats

    private var heroStats: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            TrackerStatCard(value: "\(currentStreak)",   label: "Current Streak",  icon: "flame.fill",           color: .orange,  suffix: "days")
            TrackerStatCard(value: "\(longestStreak)",   label: "Best Streak",     icon: "trophy.fill",          color: .yellow,  suffix: "days")
            TrackerStatCard(value: "\(attendedThisMonth)", label: "This Month",    icon: "calendar.badge.checkmark", color: .blue, suffix: "visits")
            TrackerStatCard(value: WorkoutSession.formattedDuration(averageDuration), label: "Avg Duration", icon: "clock.fill", color: .green, suffix: "")
        }
    }

    // MARK: Calendar Card

    private var calendarCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "calendar")
                    .font(.footnote.bold())
                    .foregroundStyle(.white)
                    .padding(6)
                    .background(.blue, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text("Monthly Overview")
                    .font(.headline)
                Spacer()
                attendanceRateBadge
            }
            TrackerCalendarGrid(selectedDate: $selectedDate, attendedDays: monthDays, recordedDays: recordedDays)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var attendanceRateBadge: some View {
        let total = recordedDays.count
        let rate = total > 0 ? Int((Double(attendedThisMonth) / Double(total)) * 100) : 0
        return Text("\(rate)%")
            .font(.caption.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(rateColor(rate), in: Capsule())
    }

    private func rateColor(_ rate: Int) -> Color {
        if rate >= 80 { return .green }
        if rate >= 50 { return .orange }
        return .red
    }

    // MARK: Month Log

    @ViewBuilder
    private var monthLogSection: some View {
        let sorted = currentMonthRecords.sorted { $0.date > $1.date }
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "list.bullet.clipboard.fill")
                    .font(.footnote.bold())
                    .foregroundStyle(.white)
                    .padding(6)
                    .background(.purple, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text("Session Log")
                    .font(.headline)
                Spacer()
                Text(selectedDate.formatted(.dateTime.month(.wide).year()))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            let manual = attendance.markedDays.filter { day in
                guard !day.isRestDay, day.skippedAt == nil, let date = day.manuallyCompletedAt else { return false }
                return calendar.isDate(date, equalTo: selectedDate, toGranularity: .month)
            }
            ForEach(manual) { day in
                if let date = day.manuallyCompletedAt {
                    Label {
                        VStack(alignment: .leading) {
                            Text(day.label)
                            Text("Marked complete · \(date.formatted(date: .abbreviated, time: .omitted))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    }
                }
            }
            if sorted.isEmpty && manual.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "calendar.badge.exclamationmark")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text("No sessions logged this month")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(sorted.enumerated()), id: \.element.id) { idx, record in
                        SessionLogRow(record: record) {
                            selectedRecord = record
                        }
                        if idx < sorted.count - 1 {
                            Divider().padding(.leading, 56)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Tracker Stat Card

private struct TrackerStatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color
    let suffix: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(color, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .lastTextBaseline, spacing: 3) {
                    Text(value)
                        .font(.title2.bold())
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(suffix)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Tracker Calendar Grid

private struct TrackerCalendarGrid: View {
    @Binding var selectedDate: Date
    let attendedDays: Set<Date>
    let recordedDays: Set<Date>

    private let cal = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    private let dayLetters = ["S", "M", "T", "W", "T", "F", "S"]

    private var daysInMonth: [Date?] {
        let first = cal.date(from: cal.dateComponents([.year, .month], from: selectedDate))!
        let range = cal.range(of: .day, in: .month, for: selectedDate)!
        let offset = cal.component(.weekday, from: first) - 1
        return Array(repeating: nil, count: offset) + (0..<range.count).compactMap {
            cal.date(byAdding: .day, value: $0, to: first)
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            // Month navigation
            HStack {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        selectedDate = cal.date(byAdding: .month, value: -1, to: selectedDate) ?? selectedDate
                    }
                } label: {
                    Image(systemName: "chevron.left.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(selectedDate.formatted(.dateTime.month(.wide).year()))
                    .font(.subheadline.bold())
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        selectedDate = cal.date(byAdding: .month, value: 1, to: selectedDate) ?? selectedDate
                    }
                } label: {
                    Image(systemName: "chevron.right.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }

            // Day-of-week headers
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(dayLetters.indices, id: \.self) { i in
                    Text(dayLetters[i])
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 24)
                }

                ForEach(daysInMonth.indices, id: \.self) { i in
                    if let day = daysInMonth[i] {
                        let date = cal.startOfDay(for: day)
                        let isToday = cal.isDateInToday(day)
                        CalendarDayCell(day: day, attended: attendedDays.contains(date),
                                        hasRecord: recordedDays.contains(date), isToday: isToday)
                    } else {
                        Color.clear.frame(height: 36)
                    }
                }
            }

            // Legend
            HStack(spacing: 16) {
                LegendDot(color: .green, label: "Attended")
                LegendDot(color: .red.opacity(0.7), label: "Missed")
                LegendDot(color: Color(.systemFill), label: "No record")
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.top, 4)
        }
    }
}

private struct CalendarDayCell: View {
    let day: Date
    let attended: Bool
    let hasRecord: Bool
    let isToday: Bool

    private var bg: Color {
        if hasRecord { return attended ? Color.green.opacity(0.25) : Color.red.opacity(0.18) }
        return Color(.systemFill)
    }
    private var fg: Color {
        if hasRecord { return attended ? .green : .red }
        return isToday ? .accentColor : .primary
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isToday && !hasRecord ? Color.accentColor.opacity(0.12) : bg)
                .overlay(
                    isToday ?
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.accentColor, lineWidth: 1.5)
                    : nil
                )
            VStack(spacing: 1) {
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(.system(size: 13, weight: isToday ? .bold : .medium))
                    .foregroundStyle(fg)
                if hasRecord {
                    Circle()
                        .fill(attended ? Color.green : Color.red.opacity(0.7))
                        .frame(width: 4, height: 4)
                }
            }
        }
        .frame(height: 36)
    }
}

private struct LegendDot: View {
    let color: Color
    let label: String
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
    }
}

// MARK: - Session Log Row

private struct SessionLogRow: View {
    let record: AttendanceRecord
    let onEdit: () -> Void

    private var durationText: String {
        record.duration > 0 ? WorkoutSession.formattedDuration(record.duration) : ""
    }

    private var workoutType: WorkoutType? {
        WorkoutType(rawValue: record.notes.components(separatedBy: "|").first?.trimmingCharacters(in: .whitespaces) ?? "")
    }
    private var mood: WorkoutMood? {
        let parts = record.notes.components(separatedBy: "|")
        return parts.count > 1 ? WorkoutMood(rawValue: parts[1].trimmingCharacters(in: .whitespaces)) : nil
    }
    private var userNote: String {
        let parts = record.notes.components(separatedBy: "|")
        return parts.count > 2 ? parts[2].trimmingCharacters(in: .whitespaces) : (parts.count == 1 && workoutType == nil ? record.notes : "")
    }

    var body: some View {
        Button(action: onEdit) {
            HStack(spacing: 14) {
                // Status icon
                ZStack {
                    Circle()
                        .fill(record.isAttended ? Color.green.opacity(0.15) : Color.red.opacity(0.12))
                        .frame(width: 40, height: 40)
                    Image(systemName: record.isAttended ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(record.isAttended ? .green : .red)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(record.date.formatted(date: .abbreviated, time: .omitted))
                            .font(.subheadline.bold())
                        Spacer()
                        if let t = workoutType {
                            HStack(spacing: 3) {
                                Image(systemName: t.icon)
                                    .font(.caption2)
                                Text(t.rawValue)
                                    .font(.caption.bold())
                            }
                            .foregroundStyle(t.color)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(t.color.opacity(0.12), in: Capsule())
                        }
                    }
                    HStack(spacing: 10) {
                        if !durationText.isEmpty {
                            Label(durationText, systemImage: "clock")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let m = mood {
                            Text(m.emoji + " " + m.rawValue)
                                .font(.caption)
                                .foregroundStyle(m.color)
                        }
                    }
                    if !userNote.isEmpty {
                        Text(userNote)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Gym Session Detail View

private struct GymSessionDetailView: View {
    @Bindable var record: AttendanceRecord
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var selectedType: WorkoutType = .strength
    @State private var selectedMood: WorkoutMood = .good
    @State private var noteText: String = ""

    private var durationBinding: Binding<Int> {
        Binding(get: { Int(record.duration) / 60 },
                set: { record.duration = TimeInterval($0 * 60) })
    }

    var body: some View {
        NavigationStack {
            Form {
                // Date
                Section {
                    DatePicker("Date", selection: $record.date, displayedComponents: .date)
                        .datePickerStyle(.compact)
                } header: { Text("Date") }

                // Attendance status
                Section {
                    HStack(spacing: 0) {
                        ForEach([true, false], id: \.self) { val in
                            Button {
                                record.isAttended = val
                            } label: {
                                HStack {
                                    Image(systemName: val ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    Text(val ? "Attended" : "Missed")
                                        .font(.subheadline.bold())
                                }
                                .foregroundStyle(record.isAttended == val ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    record.isAttended == val
                                    ? (val ? Color.green : Color.red)
                                    : Color(.systemFill),
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                            if val { Spacer().frame(width: 8) }
                        }
                    }
                    .padding(.vertical, 4)
                } header: { Text("Status") }

                if record.isAttended {
                    // Workout type
                    Section {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(WorkoutType.allCases, id: \.self) { type in
                                    Button {
                                        selectedType = type
                                        saveNotes()
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: type.icon)
                                                .font(.caption)
                                            Text(type.rawValue)
                                                .font(.caption.bold())
                                        }
                                        .foregroundStyle(selectedType == type ? .white : type.color)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(
                                            selectedType == type ? type.color : type.color.opacity(0.12),
                                            in: Capsule()
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    } header: { Text("Workout Type") }

                    // Duration
                    Section {
                        Stepper("Duration: \(WorkoutSession.formattedDuration(record.duration))",
                                value: durationBinding, in: 0...300, step: 5)
                    } header: { Text("Duration") }

                    // Mood
                    Section {
                        HStack(spacing: 6) {
                            ForEach(WorkoutMood.allCases, id: \.self) { m in
                                Button {
                                    selectedMood = m
                                    saveNotes()
                                } label: {
                                    VStack(spacing: 4) {
                                        Text(m.emoji)
                                            .font(.title2)
                                        Text(m.rawValue)
                                            .font(.system(size: 9, weight: .medium))
                                            .foregroundStyle(selectedMood == m ? m.color : .secondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(
                                        selectedMood == m
                                        ? m.color.opacity(0.15)
                                        : Color(.systemFill),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                                    .overlay(
                                        selectedMood == m
                                        ? RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(m.color, lineWidth: 1.5)
                                        : nil
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    } header: { Text("How did it feel?") }
                }

                // Notes
                Section {
                    TextField("Add notes…", text: $noteText, axis: .vertical)
                        .lineLimit(3...)
                        .onChange(of: noteText) { _, _ in saveNotes() }
                } header: { Text("Notes") }

                // Delete
                Section {
                    Button("Delete Session", role: .destructive) {
                        context.delete(record)
                        try? context.save()
                        dismiss()
                    }
                }
            }
            .navigationTitle("Session Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        saveNotes()
                        try? context.save()
                        dismiss()
                    }
                }
            }
            .onAppear { loadNotes() }
        }
    }

    private func loadNotes() {
        let parts = record.notes.components(separatedBy: "|")
        if let t = WorkoutType(rawValue: parts[0].trimmingCharacters(in: .whitespaces)) {
            selectedType = t
        }
        if parts.count > 1, let m = WorkoutMood(rawValue: parts[1].trimmingCharacters(in: .whitespaces)) {
            selectedMood = m
        }
        noteText = parts.count > 2 ? parts[2].trimmingCharacters(in: .whitespaces) : ""
    }

    private func saveNotes() {
        record.notes = record.isAttended
            ? "\(selectedType.rawValue) | \(selectedMood.rawValue) | \(noteText)"
            : noteText
    }
}

// MARK: - New Gym Session View

private struct NewGymSessionView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var date = Date()
    @State private var isAttended = true
    @State private var selectedType: WorkoutType = .strength
    @State private var selectedMood: WorkoutMood = .good
    @State private var durationMinutes = 60
    @State private var noteText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                        .datePickerStyle(.compact)
                } header: { Text("Date") }

                Section {
                    HStack(spacing: 0) {
                        ForEach([true, false], id: \.self) { val in
                            Button {
                                isAttended = val
                            } label: {
                                HStack {
                                    Image(systemName: val ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    Text(val ? "Attended" : "Missed")
                                        .font(.subheadline.bold())
                                }
                                .foregroundStyle(isAttended == val ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    isAttended == val
                                    ? (val ? Color.green : Color.red)
                                    : Color(.systemFill),
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                            if val { Spacer().frame(width: 8) }
                        }
                    }
                    .padding(.vertical, 4)
                } header: { Text("Status") }

                if isAttended {
                    Section {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(WorkoutType.allCases, id: \.self) { type in
                                    Button {
                                        selectedType = type
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: type.icon)
                                                .font(.caption)
                                            Text(type.rawValue)
                                                .font(.caption.bold())
                                        }
                                        .foregroundStyle(selectedType == type ? .white : type.color)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(
                                            selectedType == type ? type.color : type.color.opacity(0.12),
                                            in: Capsule()
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    } header: { Text("Workout Type") }

                    Section {
                        Stepper("Duration: \(durationMinutes) min",
                                value: $durationMinutes, in: 0...300, step: 5)
                    } header: { Text("Duration") }

                    Section {
                        HStack(spacing: 6) {
                            ForEach(WorkoutMood.allCases, id: \.self) { m in
                                Button {
                                    selectedMood = m
                                } label: {
                                    VStack(spacing: 4) {
                                        Text(m.emoji)
                                            .font(.title2)
                                        Text(m.rawValue)
                                            .font(.system(size: 9, weight: .medium))
                                            .foregroundStyle(selectedMood == m ? m.color : .secondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(
                                        selectedMood == m
                                        ? m.color.opacity(0.15)
                                        : Color(.systemFill),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                                    .overlay(
                                        selectedMood == m
                                        ? RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .strokeBorder(m.color, lineWidth: 1.5)
                                        : nil
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    } header: { Text("How did it feel?") }
                }

                Section {
                    TextField("Add notes…", text: $noteText, axis: .vertical)
                        .lineLimit(3...)
                } header: { Text("Notes") }
            }
            .navigationTitle("Log Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let composedNotes = isAttended
                            ? "\(selectedType.rawValue) | \(selectedMood.rawValue) | \(noteText)"
                            : noteText
                        let record = AttendanceRecord(
                            date: date,
                            isAttended: isAttended,
                            notes: composedNotes,
                            duration: TimeInterval(durationMinutes * 60)
                        )
                        context.insert(record)
                        try? context.save()
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        GymTrackerView()
    }
    .modelContainer(for: [AttendanceRecord.self, PlanDay.self, WorkoutSession.self], inMemory: true)
}
