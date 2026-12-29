import Foundation

struct ExchangeError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

struct FitExchange: Codable {
    enum Kind: String, Codable { case plans, exercises, templates, progress }
    struct Reference: Codable, Hashable {
        var id: UUID?
        var name: String
        var muscle: String?
        var equipment: String?
        var type: ExerciseType?
        var instructions: String?
        var tracking: ExerciseTracking?
        var measurementUnits: [String: String]?
    }
    struct Item: Codable {
        var exercise: Reference
        var sets: Int
        var reps: String
        var restSeconds: Int?
        var weight: Double?
        var notes: String?
    }
    struct Day: Codable {
        var weekday: Int
        var label: String
        var items: [Item]
    }
    struct Week: Codable {
        var focus: String
        var notes: String?
        var days: [Day]
    }
    struct Plan: Codable {
        var title: String
        var description: String
        var goal: FitnessGoal
        var level: ExpertiseLevel
        var duration: PlanDuration
        var weeks: [Week]
    }
    struct Template: Codable {
        var title: String
        var items: [Item]
    }
    struct Payload: Codable {
        var plans: [Plan]?
        var exercises: [Reference]?
        var templates: [Template]?
        var progress: TrainingReport?
    }
    var format = "FitSync"
    var version = 1
    var type: Kind
    var createdAt: Date?
    var source: String?
    var units: WeightUnit
    var payload: Payload

    enum Limits {
        static let bytes = 4_194_304
        static let references = 1000
        static let entries = 10000
        static let sets = 100
        static let rest = 7200
    }

    var items: [Item] {
        (payload.plans ?? []).flatMap(\.weeks).flatMap(\.days).flatMap(\.items)
            + (payload.templates ?? []).flatMap(\.items)
    }

    var references: [Reference] {
        var seen = Set<Reference>()
        return (payload.exercises ?? items.map(\.exercise)).filter { seen.insert($0).inserted }
    }

    func json() throws -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(self), as: UTF8.self)
    }

    static func parse(_ input: String) throws -> Self {
        guard input.utf8.count <= Limits.bytes else { throw ExchangeError("File exceeds 4 MiB.") }
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let fence = String(repeating: "\u{60}", count: 3)
        if text.hasSuffix(fence), let line = text.firstIndex(of: "\n"),
           [fence, fence + "json"].contains(text[..<line].lowercased().trimmingCharacters(in: .whitespaces)) {
            text = String(text[line...].dropLast(3))
        }
        guard !text.isEmpty else { throw ExchangeError("Choose a file or paste JSON first.") }
        let data = Data(text.utf8)
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              object["format"] as? String == "FitSync" else {
            throw ExchangeError("Expected a FitSync JSON object. Use Restore for workout backups.")
        }
        guard object["version"] as? Int == 1 else { throw ExchangeError("Expected FitSync schema version 1.") }
        guard let kind = Kind(rawValue: object["type"] as? String ?? ""), kind != .progress else {
            throw ExchangeError("Import plans, templates or exercises. Progress reports are read-only.")
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let result: Self
        do {
            result = try decoder.decode(Self.self, from: data)
        } catch DecodingError.keyNotFound(let key, let context) {
            throw ExchangeError("Missing \(key.stringValue) in \(context.codingPath.map(\.stringValue).joined(separator: "."))")
        } catch let error as DecodingError {
            let path: [CodingKey]
            switch error {
            case .typeMismatch(_, let c), .valueNotFound(_, let c), .dataCorrupted(let c): path = c.codingPath
            default: path = []
            }
            throw ExchangeError("Invalid value at \(path.map(\.stringValue).joined(separator: ".")). Check types, units and allowed choices.")
        }
        // Codable normally ignores unknown keys. Compare the decoded shape before accepting input.
        try checkKeys(object, JSONSerialization.jsonObject(with: Data(result.json().utf8)))
        try result.validate()
        return result
    }

    private static func checkKeys(_ raw: Any, _ encoded: Any) throws {
        if let fields = raw as? [String: Any], let expected = encoded as? [String: Any] {
            for (key, value) in fields {
                guard let other = expected[key] else { throw ExchangeError("Unknown or null field: \(key.prefix(80))") }
                try checkKeys(value, other)
            }
        } else if let list = raw as? [Any], let other = encoded as? [Any] {
            for (a, b) in zip(list, other) { try checkKeys(a, b) }
        } else if let string = raw as? String, string.count > 4096 {
            throw ExchangeError("Text exceeds 4,096 characters.")
        }
    }

    static func key(_ name: String) -> String {
        name.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                     locale: Locale(identifier: "en_US_POSIX")).filter { $0.isLetter || $0.isNumber }
    }

    func validate() throws {
        guard version == 1, format == "FitSync" else { throw ExchangeError("Unsupported FitSync version.") }
        let plans = payload.plans ?? []
        let templates = payload.templates ?? []
        let exercises = payload.exercises ?? []
        guard (payload.plans != nil) == (type == .plans),
              (payload.templates != nil) == (type == .templates),
              (payload.exercises != nil) == (type == .exercises), payload.progress == nil,
              (1...50).contains(plans.count + templates.count) || (1...Limits.references).contains(exercises.count),
              items.count <= Limits.entries, references.count <= Limits.references else {
            throw ExchangeError("Check payload type and size. Supply 1–50 plans or templates, or 1–1,000 exercises.")
        }
        let names = plans.map(\.title) + templates.map(\.title) + exercises.map(\.name)
        guard Set(names.map(Self.key)).count == names.count,
              Set(exercises.map { ExerciseRegistry.key($0.name) }).count == exercises.count,
              names.allSatisfy(Self.validName), references.allSatisfy({ Self.validName($0.name) }),
              exercises.allSatisfy({ $0.type != nil }) else {
            throw ExchangeError("Use distinct, nonempty names up to 160 characters and specify each library exercise type.")
        }
        var ids = [UUID: String]()
        var configs = [UUID: ExerciseTracking]()
        for ref in references {
            if let tracking = ref.tracking, let units = ref.measurementUnits, units != tracking.units {
                throw ExchangeError("Measurement units conflict with tracking for \(ref.name).")
            }
            if let id = ref.id, let rules = ref.tracking, let prior = configs.updateValue(rules, forKey: id), prior != rules {
                throw ExchangeError("Conflicting tracking for \(ref.name).")
            }
            if let tracking = ref.tracking, !tracking.isValid {
                throw ExchangeError("Invalid measurement fields for \(ref.name). Review required and optional values.")
            }
            if let id = ref.id, let prior = ids.updateValue(Self.key(ref.name), forKey: id),
               prior != Self.key(ref.name) || type == .exercises {
                throw ExchangeError("Conflicting exercise ID for \(ref.name).")
            }
        }
        var count = 0
        for plan in plans {
            let days = plan.weeks.flatMap(\.days)
            count += days.flatMap(\.items).count * (plan.weeks.count == 1 ? plan.duration.totalWeeks : 1)
            guard plan.weeks.count == 1 || plan.weeks.count == plan.duration.totalWeeks,
                  days.contains(where: { !$0.items.isEmpty }), count <= Limits.entries else {
                throw ExchangeError("\(plan.title) needs one repeating week or exactly \(plan.duration.totalWeeks) weeks with training. Limit 10,000 entries.")
            }
            for week in plan.weeks {
                guard !week.days.isEmpty, Set(week.days.map(\.weekday)).count == week.days.count,
                      week.days.allSatisfy({ (1...7).contains($0.weekday) && Self.validName($0.label) && $0.items.count <= 100 }) else {
                    throw ExchangeError("Use unique weekdays 1–7, named days and at most 100 exercises per day.")
                }
            }
        }
        guard templates.allSatisfy({ (1...100).contains($0.items.count) }) else {
            throw ExchangeError("Use 1–100 exercises per template.")
        }
        for item in items {
            guard (1...Limits.sets).contains(item.sets), Self.validReps(item.reps) else {
                throw ExchangeError("Invalid sets or reps for \(item.exercise.name). Use a positive count or range such as 8-12.")
            }
            if type == .templates {
                guard item.reps.range(of: #"^[1-9][0-9]*( sec)?( each side)?$"#, options: .regularExpression) != nil,
                      (0...Limits.rest).contains(item.restSeconds ?? 0), item.weight == nil, item.notes == nil else {
                    throw ExchangeError("Use positive reps, reps each side or explicit seconds and a valid rest period.")
                }
            } else if !(0...Limits.rest).contains(item.restSeconds ?? -1) {
                throw ExchangeError("Supply restSeconds from 0 to 7200 for \(item.exercise.name).")
            }
            if let value = item.weight {
                guard value.isFinite, value >= 0, units.convert(value, to: .kg) <= 3000,
                      abs(value * 1000 - (value * 1000).rounded()) < 0.0000001,
                      value == 0 || value >= 0.001 else { throw ExchangeError("Invalid load. Use up to three decimal places and at most 3,000 kg.") }
            }
        }
    }

    private static func validName(_ name: String) -> Bool {
        name.count <= 160 && !key(name).isEmpty && name == name.trimmingCharacters(in: .whitespacesAndNewlines)
            && name.rangeOfCharacter(from: .controlCharacters) == nil
    }

    static func validReps(_ value: String) -> Bool {
        if ["AMRAP", "Flow", "Full speed", "Full effort", "3 patterns x 3"].contains(value) { return true }
        guard value.range(of: #"^[1-9][0-9]{0,4}([-–][1-9][0-9]{0,4})?( sec| min|m| breaths|/leg)?( each( leg| side)?)?$"#, options: .regularExpression) != nil else { return false }
        let numbers = value.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        let maxValue = value.contains(" min") ? 720 : value.hasSuffix("m") ? 99999 : value.contains(" sec") ? 43200 : 1000
        return numbers == numbers.sorted() && (numbers.last ?? 0) <= maxValue
    }
}
