// Run with Xcode RunCodeSnippet in the context of TodayView.swift.
import SwiftData
import Foundation
let now = Date.now
let container = try ModelContainer(for: WorkoutSession.self, WorkoutPlan.self, AttendanceRecord.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
let context = container.mainContext
let finished = WorkoutSession(date: now, isFinished: true)
let active = WorkoutSession(date: now)
context.insert(finished)
context.insert(active)
let entry = SessionExercise()
entry.exercise = Exercise(name: "Bench press", primaryMuscle: "Chest")
let working = SetEntry(reps: 8)
working.isLogged = true
let warmup = SetEntry(reps: 8, setType: .warmup)
warmup.isLogged = true
entry.sets = [working, warmup, SetEntry(reps: 8)]
finished.sessionExercises = [entry]
let attended = AttendanceRecord(date: now, isAttended: true)
let plan = WorkoutPlan(title: "Example", description: "", goal: .overallFitness, expertise: .beginner, duration: .threeWeeks)
context.insert(plan)
let week = PlanWeek(weekNumber: 1, focus: "")
let day = PlanDay(weekday: 2, label: "A")
day.exercises = [PlanExerciseEntry(exerciseName: "Bench press", sets: 1, reps: "8")]
week.days = [day]
plan.weeks = [week]
try context.save()
let rows = MuscleTraining.history([finished, active], now: now, loggedOnly: true)
print("Logged working sets only", rows.count == 1 && rows.first?.sets == 1)
print("Active excluded", MuscleTraining.history([active], now: now, loggedOnly: true).isEmpty)
print("Attendance deduplicated", TrainingAttendance.dates(sessions: [finished], records: [attended], planDays: []).count == 1)
print("Week dates", Set(trainingWeek(containing: now)).count == 7)
print("Next plan day", PlanProgress(plan: plan, sessions: []).next?.id == day.id)
active.sourcePlanId = plan.id
active.sourcePlanDayId = day.id
print("Active day excluded", PlanProgress(plan: plan, sessions: [active]).next == nil)
print("Resume existing", try WorkoutSession.unfinished(in: context)?.id == active.id)
finished.date = now.addingTimeInterval(-8 * 86400)
print("Old sets excluded", MuscleTraining.history([finished], now: now, loggedOnly: true).isEmpty)
