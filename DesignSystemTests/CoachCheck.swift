// RunCodeSnippet in WorkoutAIAnalysisView.swift. Settings are read only.
import Foundation
import SwiftData

enum CoachCheckError: Error { case failed(String) }
func check(_ condition: Bool, _ label: String) throws {
    guard condition else { throw CoachCheckError.failed(label) }
    print("PASS", label)
}
let store = try ModelContainer(for: WorkoutSession.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
let now = Date.now
let session = WorkoutSession(date: now, duration: 1200, isFinished: true)
let context = store.mainContext
context.insert(session)
let entry = SessionExercise()
let press = Exercise(name: "Press", primaryMuscle: "Chest", equipment: "Barbell")
entry.exercise = press
entry.sets = [SetEntry(reps: 8, weight: 50), SetEntry(reps: 4, weight: 100, setType: .warmup)]
session.sessionExercises = [entry]
try context.save()
let vm = WorkoutAnalysisViewModel()
let settings = UserSettings.shared
await vm.runAnalysis(sessions: [], settings: settings, library: [], goal: 4)
guard let initial = vm.report else { throw CoachCheckError.failed("empty report") }
try check(!vm.isLoading && initial.suggestions.first?.tag == "Today", "New user focus")
try check(CoachContext(report: initial).options.isEmpty, "No options without library")
let future = WorkoutSession(date: now.addingTimeInterval(86400), isFinished: true)
let pending = WorkoutSession(date: now)
await vm.runAnalysis(sessions: [future, pending], settings: settings, library: [], goal: 4)
try check(vm.report?.summaryText == initial.summaryText, "Future and unfinished excluded")
await vm.runAnalysis(sessions: [session], settings: settings, library: [press], goal: 4)
guard let report = vm.report else { throw CoachCheckError.failed("history report") }
try check(report.recoveryScore != nil && !report.insights.isEmpty, "History report and factors")
try check(CoachContext(report: report).options.isEmpty, "No additional exercise options after training today")
try check(vm.filteredSuggestions.count == report.suggestions.count - 1, "Focus displayed once")
vm.selectedSuggestionTag = "Weekly review"
try check(vm.filteredSuggestions.count == 1, "Weekly filter")
vm.selectedInsightCategory = report.insights.first?.category
try check(!vm.filteredInsights.isEmpty && vm.filteredInsights.allSatisfy { $0.category == vm.selectedInsightCategory }, "Insight filter")
vm.applyWritingToolsResult("Edited")
await vm.runAnalysis(sessions: [session], settings: settings, library: [press], goal: 4)
try check(vm.writingToolsText == "Edited" && vm.selectedSuggestionTag == nil, "Refresh keeps edited report and resets filters")
var fixture = report
let option = WorkoutSuggestion(title: "Press", body: "Fixture", icon: "dumbbell", tag: "Exercise options")
fixture.suggestions.append(option)
let chat = CoachContext(report: fixture)
try check(chat.plan([0,1,1,99,-1]) == [option], "Only valid unique engine options")
try check(CoachContext(report: report).plan([1]).isEmpty, "Withheld recommendations cannot become a plan")
try check(WorkoutAIAnalysisView.match(option, in: [press])?.id == press.id, "Exact exercise link")
let other = Exercise(name: "Press", primaryMuscle: "Shoulders")
try check(WorkoutAIAnalysisView.match(option, in: [other, press]) == nil, "Ambiguous exercise stays unlinked")
let recent = chat.recentSets([session], unit: .kg, question: "Press")
try check(recent.contains("50 kg") && !recent.contains("100 kg"), "Working sets only in chat context")
