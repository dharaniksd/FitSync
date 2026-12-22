import Foundation
import Testing
@testable import Registry

@Test(arguments: ["Pull Up", "Pull Ups", "Pull-Up", "pullup", "pullups", " PULL   UP ", "PULL_UP", "Pull—Up"])
func pullUpNormalization(input: String) {
    #expect(ExerciseRegistry.key(input) == ExerciseRegistry.key("Pull-Up"))
}

@Test func separateVariations() {
    let names = ["Pull-Up", "Assisted Pull-Up", "Weighted Pull-Up", "Bench Press", "DB Bench Press", "Deadlift", "RDL"]
    #expect(Set(names.map(ExerciseRegistry.key)).count == names.count)
    #expect(ExerciseRegistry.key("Dumbbell Press") != ExerciseRegistry.key("Dumbbell Bench Press"))
    #expect(ExerciseRegistry.key("Cable Row") != ExerciseRegistry.key("Seated Cable Row"))
    #expect(ExerciseRegistry.families["weightedpullup"] == ExerciseRegistry.families["pullup"])
}

@Test func verifiedAbbreviations() {
    for (short, long) in ["RDL":"Romanian Deadlift", "OHP":"Overhead Press", "KB Swing":"Kettlebell Swings",
                          "BB Bench Press":"Bench Press", "DB RDL":"Dumbbell Romanian Deadlift"] {
        #expect(ExerciseRegistry.key(short) == ExerciseRegistry.key(long))
    }
    #expect(ExerciseRegistry.equipmentKey("DB") == ExerciseRegistry.equipmentKey("Dumbbells"))
    #expect(ExerciseRegistry.equipmentKey("BB") != ExerciseRegistry.equipmentKey("DB"))
}

@Test func stableRegistry() {
    let ids = ExerciseRegistry.identifiers.values.compactMap(UUID.init(uuidString:))
    #expect(Set(ids).count == ExerciseRegistry.identifiers.count)
    for (from, to) in ExerciseRegistry.aliases {
        #expect(ExerciseRegistry.key(from) == ExerciseRegistry.key(to))
    }
    for (from, to) in ExerciseRegistry.redirects {
        #expect(ExerciseRegistry.identifiers[from] == nil)
        #expect(ExerciseRegistry.identifiers[to] != nil)
    }
}
