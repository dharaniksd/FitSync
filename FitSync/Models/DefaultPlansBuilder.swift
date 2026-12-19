import Foundation

// MARK: - DefaultPlansBuilder
// Builds all pre-made workout plans with complete week/day/exercise structure.

struct DefaultPlansBuilder {

    static func allDefaultPlans() -> [WorkoutPlan] {
        [
            phaseThree(),
            beginnerOverallFitness12Weeks(),
            beginnerWeightLoss8Weeks(),
            beginnerEndurance6Weeks(),
            intermediateStrength12Weeks(),
            intermediateHypertrophy6Months(),
            intermediateFlexibility8Weeks(),
            advancedBodyRecomp6Months(),
            advancedAthletic9Months()
        ]
    }

    static let phaseThreeTitle = "Phase 3 – Upper, Lower, Push, Pull, Legs"

    static func phaseThree() -> WorkoutPlan {
        let plan = WorkoutPlan(
            title: phaseThreeTitle,
            description: "Weeks 8–13 • Strength, muscle retention and fat loss. Five lifting days, Wednesday cardio and core, and Sunday recovery. Allow 60–75 minutes per workout.",
            goal: .bodyRecomposition,
            expertise: .intermediate,
            duration: .sixWeeks,
            isDefaultPlan: true
        )
        let targets = [
            "Week 8 – Recover with lighter training",
            "Week 9 – Establish working weights",
            "Week 10 – Increase repetitions",
            "Week 11 – Increase weights by 2.5–5% where ready",
            "Week 12 – Improve strength and technique",
            "Week 13 – Assess progress and recovery"
        ]

        for (index, target) in targets.enumerated() {
            let week = PlanWeek(
                weekNumber: index + 1,
                focus: target,
                notes: "Warm up for 5–10 minutes. Keep 1–3 reps in reserve. Rest 2–3 minutes between heavy sets and 60–90 seconds for isolation work. Sunday is for rest, with an optional 20–30 minute walk, gentle stretching and mobility."
            )

            func addDay(_ weekday: Int, _ label: String, _ entries: [PlanExerciseEntry]) {
                let day = PlanDay(weekday: weekday, label: label)
                for (offset, entry) in entries.enumerated() {
                    entry.order = offset + 1
                }
                day.exercises = entries
                week.days.append(day)
            }

            addDay(2, "Upper Body Strength", [
                PlanExerciseEntry(exerciseName: "Bench Press", sets: 4, reps: "6-8", restSeconds: 150, notes: "Barbell press with controlled reps."),
                PlanExerciseEntry(exerciseName: "Lat Pulldown", sets: 3, reps: "8-10", restSeconds: 120),
                PlanExerciseEntry(exerciseName: "Seated Cable Row", sets: 3, reps: "8-10", restSeconds: 120),
                PlanExerciseEntry(exerciseName: "Dumbbell Shoulder Press", sets: 3, reps: "8-10", restSeconds: 120),
                PlanExerciseEntry(exerciseName: "Dumbbell Curl", sets: 2, reps: "12", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Tricep Pushdown", sets: 2, reps: "12", restSeconds: 75, notes: "Use the rope attachment."),
                PlanExerciseEntry(exerciseName: "Treadmill (Cardio)", sets: 1, reps: "15 min", restSeconds: 0, notes: "Walk at an incline.")
            ])

            addDay(3, "Lower Body Strength", [
                PlanExerciseEntry(exerciseName: "Barbell Back Squat", sets: 4, reps: "6-8", restSeconds: 150),
                PlanExerciseEntry(exerciseName: "Romanian Deadlift", sets: 3, reps: "8-10", restSeconds: 150),
                PlanExerciseEntry(exerciseName: "Leg Press", sets: 3, reps: "10", restSeconds: 120),
                PlanExerciseEntry(exerciseName: "Seated Leg Curl", sets: 3, reps: "12", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Standing Calf Raise", sets: 3, reps: "15", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Plank", sets: 3, reps: "60 sec", restSeconds: 60, notes: "Hold for 60 seconds per set."),
                PlanExerciseEntry(exerciseName: "Stationary Bike", sets: 1, reps: "10 min", restSeconds: 0)
            ])

            addDay(4, "Cardio + Abs", [
                PlanExerciseEntry(exerciseName: "Treadmill (Cardio)", sets: 1, reps: "20 min", restSeconds: 0, notes: "Walk at an incline. Keep most cardio moderate today."),
                PlanExerciseEntry(exerciseName: "Elliptical", sets: 1, reps: "15 min", restSeconds: 0),
                PlanExerciseEntry(exerciseName: "Stationary Bike", sets: 1, reps: "15 min", restSeconds: 0),
                PlanExerciseEntry(exerciseName: "Hanging Knee Raise", sets: 3, reps: "12", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Cable Crunch", sets: 3, reps: "15", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Russian Twist", sets: 3, reps: "20", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Stretching", sets: 1, reps: "5 min", restSeconds: 0)
            ])

            addDay(5, "Push – Chest, Shoulders + Triceps", [
                PlanExerciseEntry(exerciseName: "Incline Dumbbell Press", sets: 3, reps: "10-12", restSeconds: 120),
                PlanExerciseEntry(exerciseName: "Machine Chest Press", sets: 3, reps: "10-12", restSeconds: 120),
                PlanExerciseEntry(exerciseName: "Cable Fly", sets: 3, reps: "12-15", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Lateral Raise", sets: 3, reps: "15", restSeconds: 75, notes: "Use dumbbells."),
                PlanExerciseEntry(exerciseName: "Overhead Triceps Extension", sets: 3, reps: "12", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Assisted Dip", sets: 2, reps: "10", restSeconds: 120),
                PlanExerciseEntry(exerciseName: "Treadmill (Cardio)", sets: 1, reps: "15 min", restSeconds: 0, notes: "Walk at an incline.")
            ])

            addDay(6, "Pull – Back + Biceps", [
                PlanExerciseEntry(exerciseName: "Assisted Pull-Up", sets: 3, reps: "8-10", restSeconds: 120),
                PlanExerciseEntry(exerciseName: "One-arm Dumbbell Row", sets: 3, reps: "10", restSeconds: 120, notes: "10 per arm."),
                PlanExerciseEntry(exerciseName: "Close-Grip Lat Pulldown", sets: 3, reps: "12", restSeconds: 120),
                PlanExerciseEntry(exerciseName: "Face Pull", sets: 3, reps: "15", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Reverse Pec Deck Fly", sets: 3, reps: "12", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "EZ Bar Curl", sets: 3, reps: "10-12", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Hammer Curl", sets: 2, reps: "12", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Elliptical", sets: 1, reps: "10 min", restSeconds: 0)
            ])

            addDay(7, "Legs + Conditioning", [
                PlanExerciseEntry(exerciseName: "Hack Squat", sets: 3, reps: "12", restSeconds: 120, notes: "Alternatively, do goblet squats."),
                PlanExerciseEntry(exerciseName: "Bulgarian Split Squat", sets: 3, reps: "10/leg", restSeconds: 120, notes: "10 per leg."),
                PlanExerciseEntry(exerciseName: "Hip Thrust", sets: 3, reps: "12", restSeconds: 120),
                PlanExerciseEntry(exerciseName: "Leg Extension", sets: 3, reps: "15", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Lying Leg Curl", sets: 3, reps: "12", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Seated Calf Raise", sets: 3, reps: "15", restSeconds: 75),
                PlanExerciseEntry(exerciseName: "Stationary Bike", sets: 1, reps: "12 min", restSeconds: 0, notes: "After warming up, repeat 30 seconds hard and 90 seconds easy six times. Avoid all-out sprints.")
            ])

            week.days.append(PlanDay(weekday: 1, label: "Rest and Recovery", isRestDay: true))
            plan.weeks.append(week)
        }
        return plan
    }

    // MARK: - 1. Beginner: Overall Fitness 12 Weeks

    static func beginnerOverallFitness12Weeks() -> WorkoutPlan {
        let plan = WorkoutPlan(
            title: "Beginner Full Body – 12 Weeks",
            description: "3 days/week full-body workouts. Build foundational strength, improve cardiovascular health, and establish a gym habit. Perfect starting point for anyone new to the gym.",
            goal: .overallFitness,
            expertise: .beginner,
            duration: .twelveWeeks,
            isDefaultPlan: true
        )

        let phaseMap: [Int: String] = [
            1: "Foundation – Learn the Movements",
            2: "Foundation – Learn the Movements",
            3: "Foundation – Learn the Movements",
            4: "Foundation – Learn the Movements",
            5: "Build – Increase Volume",
            6: "Build – Increase Volume",
            7: "Build – Increase Volume",
            8: "Build – Increase Volume",
            9: "Progress – Push Intensity",
            10: "Progress – Push Intensity",
            11: "Progress – Push Intensity",
            12: "Peak Week"
        ]

        for weekNum in 1...12 {
            let week = PlanWeek(weekNumber: weekNum, focus: phaseMap[weekNum] ?? "Training")

            // Mon=2, Wed=4, Fri=6
            let trainingSchedule: [(Int, String)] = [(2, "Full Body A"), (4, "Full Body B"), (6, "Full Body A")]
            let restWeekdays = [1, 3, 5, 7]

            for (wd, label) in trainingSchedule {
                let day = PlanDay(weekday: wd, label: label)
                day.exercises = label.contains("A")
                    ? fullBodyA(week: weekNum)
                    : fullBodyB(week: weekNum)
                week.days.append(day)
            }
            for wd in restWeekdays {
                week.days.append(PlanDay(weekday: wd, label: "Rest / Walk", isRestDay: true))
            }
            plan.weeks.append(week)
        }
        return plan
    }

    private static func fullBodyA(week: Int) -> [PlanExerciseEntry] {
        let sets = week <= 4 ? 3 : (week <= 8 ? 3 : 4)
        let reps = week <= 4 ? "8-10" : (week <= 8 ? "8-10" : "6-8")
        return [
            PlanExerciseEntry(exerciseName: "Back Squat", sets: sets, reps: reps, restSeconds: 120, order: 1),
            PlanExerciseEntry(exerciseName: "Bench Press", sets: sets, reps: reps, restSeconds: 120, order: 2),
            PlanExerciseEntry(exerciseName: "Bent Over Row", sets: sets, reps: reps, restSeconds: 90, order: 3),
            PlanExerciseEntry(exerciseName: "Overhead Press", sets: 3, reps: "10-12", restSeconds: 75, order: 4),
            PlanExerciseEntry(exerciseName: "Plank", sets: 3, reps: "30-45 sec", restSeconds: 45, order: 5),
            PlanExerciseEntry(exerciseName: "Treadmill Walk", sets: 1, reps: "15 min", restSeconds: 0, notes: "Moderate pace, cool down", order: 6)
        ]
    }

    private static func fullBodyB(week: Int) -> [PlanExerciseEntry] {
        let sets = week <= 4 ? 3 : (week <= 8 ? 3 : 4)
        let reps = week <= 4 ? "10-12" : (week <= 8 ? "8-10" : "8-10")
        return [
            PlanExerciseEntry(exerciseName: "Romanian Deadlift", sets: sets, reps: reps, restSeconds: 120, order: 1),
            PlanExerciseEntry(exerciseName: "Dumbbell Press", sets: sets, reps: reps, restSeconds: 90, order: 2),
            PlanExerciseEntry(exerciseName: "Lat Pulldown", sets: sets, reps: reps, restSeconds: 90, order: 3),
            PlanExerciseEntry(exerciseName: "Lunges", sets: 3, reps: "10 each leg", restSeconds: 75, order: 4),
            PlanExerciseEntry(exerciseName: "Dumbbell Curl", sets: 3, reps: "12", restSeconds: 60, order: 5),
            PlanExerciseEntry(exerciseName: "Tricep Pushdown", sets: 3, reps: "12", restSeconds: 60, order: 6),
            PlanExerciseEntry(exerciseName: "Stationary Bike", sets: 1, reps: "15 min", restSeconds: 0, notes: "Low–moderate intensity", order: 7)
        ]
    }

    // MARK: - 2. Beginner: Weight Loss 8 Weeks

    static func beginnerWeightLoss8Weeks() -> WorkoutPlan {
        let plan = WorkoutPlan(
            title: "Beginner Weight Loss – 8 Weeks",
            description: "5 days/week combining HIIT cardio and resistance training. Maximize calorie burn, build lean muscle, and create a sustainable fat-loss routine.",
            goal: .weightLoss,
            expertise: .beginner,
            duration: .eightWeeks,
            isDefaultPlan: true
        )

        for weekNum in 1...8 {
            let week = PlanWeek(
                weekNumber: weekNum,
                focus: weekNum <= 4 ? "Adaptation Phase" : "Fat Burn Intensification"
            )

            // Mon=2, Tue=3, Wed=4, Thu=5, Fri=6, Sat=7, Sun=1
            let schedule: [(Int, String, Bool)] = [
                (2, "Resistance + HIIT", false),
                (3, "Cardio Burn", false),
                (4, "Resistance + HIIT", false),
                (5, "Active Recovery", true),
                (6, "Resistance + HIIT", false),
                (7, "Cardio Burn", false),
                (1, "Full Rest", true)
            ]

            for (wd, label, isRest) in schedule {
                let day = PlanDay(weekday: wd, label: label, isRestDay: isRest)
                if label.contains("Resistance") {
                    day.exercises = weightLossResistance(week: weekNum)
                } else if label == "Cardio Burn" {
                    day.exercises = [
                        PlanExerciseEntry(exerciseName: "Treadmill Run", sets: 1, reps: weekNum <= 4 ? "20 min" : "30 min", restSeconds: 0, notes: "Zone 2 – conversational pace", order: 1),
                        PlanExerciseEntry(exerciseName: "Elliptical", sets: 1, reps: "10 min", restSeconds: 0, notes: "Moderate resistance", order: 2),
                        PlanExerciseEntry(exerciseName: "Jumping Jacks", sets: 3, reps: "45 sec", restSeconds: 15, notes: "Cool-down cardio", order: 3)
                    ]
                }
                week.days.append(day)
            }
            plan.weeks.append(week)
        }
        return plan
    }

    private static func weightLossResistance(week: Int) -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Jump Squat", sets: 3, reps: "15", restSeconds: 45, notes: "HIIT style – explosive", order: 1),
            PlanExerciseEntry(exerciseName: "Push-Up", sets: 3, reps: "12-15", restSeconds: 45, order: 2),
            PlanExerciseEntry(exerciseName: "Kettlebell Swing", sets: 3, reps: "15", restSeconds: 45, order: 3),
            PlanExerciseEntry(exerciseName: "Mountain Climbers", sets: 3, reps: "30 sec", restSeconds: 30, order: 4),
            PlanExerciseEntry(exerciseName: "Dumbbell Row", sets: 3, reps: "12", restSeconds: 45, order: 5),
            PlanExerciseEntry(exerciseName: "Burpees", sets: week <= 4 ? 2 : 3, reps: "10", restSeconds: 60, order: 6),
            PlanExerciseEntry(exerciseName: "Plank", sets: 3, reps: "30-45 sec", restSeconds: 30, order: 7)
        ]
    }

    // MARK: - 3. Beginner: Endurance 6 Weeks

    static func beginnerEndurance6Weeks() -> WorkoutPlan {
        let plan = WorkoutPlan(
            title: "Beginner Endurance – 6 Weeks",
            description: "Build aerobic base and muscular endurance with circuit training and cardio 4 days/week. Low weight, high reps, minimal rest.",
            goal: .endurance,
            expertise: .beginner,
            duration: .sixWeeks,
            isDefaultPlan: true
        )

        for weekNum in 1...6 {
            let week = PlanWeek(weekNumber: weekNum, focus: weekNum <= 3 ? "Aerobic Foundation" : "Endurance Circuit Build")

            let schedule: [(Int, String, Bool)] = [
                (2, "Circuit Training", false),
                (3, "Cardio", false),
                (4, "Circuit Training", false),
                (5, "Rest", true),
                (6, "Circuit Training", false),
                (7, "Light Cardio", false),
                (1, "Rest", true)
            ]

            for (wd, label, isRest) in schedule {
                let day = PlanDay(weekday: wd, label: label, isRestDay: isRest)
                if label == "Circuit Training" {
                    day.exercises = enduranceCircuit(week: weekNum)
                } else if label == "Cardio" {
                    day.exercises = [
                        PlanExerciseEntry(exerciseName: "Treadmill Run/Walk", sets: 1, reps: "\(20 + weekNum * 2) min", restSeconds: 0, notes: "Zone 2 heart rate", order: 1)
                    ]
                } else if label == "Light Cardio" {
                    day.exercises = [
                        PlanExerciseEntry(exerciseName: "Rowing Machine", sets: 1, reps: "15 min", restSeconds: 0, notes: "Easy pace", order: 1)
                    ]
                }
                week.days.append(day)
            }
            plan.weeks.append(week)
        }
        return plan
    }

    private static func enduranceCircuit(week: Int) -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Bodyweight Squat", sets: 3, reps: "\(15 + week * 2)", restSeconds: 30, order: 1),
            PlanExerciseEntry(exerciseName: "Push-Up", sets: 3, reps: "15-20", restSeconds: 30, order: 2),
            PlanExerciseEntry(exerciseName: "Jumping Lunges", sets: 3, reps: "12 each", restSeconds: 30, order: 3),
            PlanExerciseEntry(exerciseName: "Dumbbell Row", sets: 3, reps: "15", restSeconds: 30, order: 4),
            PlanExerciseEntry(exerciseName: "Bicycle Crunch", sets: 3, reps: "20", restSeconds: 30, order: 5),
            PlanExerciseEntry(exerciseName: "Plank", sets: 3, reps: "45 sec", restSeconds: 30, order: 6)
        ]
    }

    // MARK: - 4. Intermediate: Strength 12 Weeks (PPL)

    static func intermediateStrength12Weeks() -> WorkoutPlan {
        let plan = WorkoutPlan(
            title: "Intermediate Strength – 12 Weeks",
            description: "Push/Pull/Legs 6 days/week. Progressive overload focused on squat, bench, and deadlift. Built around RPE targets and weekly intensity increases. Includes a deload week.",
            goal: .strength,
            expertise: .intermediate,
            duration: .twelveWeeks,
            isDefaultPlan: true
        )

        let phaseMap: [Int: String] = [
            1: "Technique & Volume",  2: "Technique & Volume",
            3: "Strength Volume",     4: "Strength Volume",
            5: "Intensity Build",     6: "Intensity Build",
            7: "Peak Strength",       8: "Peak Strength",
            9: "Deload",
            10: "Max Strength",       11: "Max Strength",
            12: "Test Week – Max Lifts"
        ]

        for weekNum in 1...12 {
            let isDeload = weekNum == 9
            let week = PlanWeek(
                weekNumber: weekNum,
                focus: phaseMap[weekNum] ?? "Training",
                notes: isDeload ? "Reduce all working weights by 40–50%. Focus on technique." : ""
            )

            let schedule: [(Int, String, Bool)] = [
                (2, "Push",       false),
                (3, "Pull",       false),
                (4, "Legs",       false),
                (5, "Rest",       true),
                (6, "Push Heavy", false),
                (7, "Pull Heavy", false),
                (1, "Rest",       true)
            ]

            for (wd, label, isRest) in schedule {
                let day = PlanDay(weekday: wd, label: isDeload && !isRest ? "Deload \(label)" : label, isRestDay: isRest)
                if !isRest {
                    if label.contains("Push") {
                        day.exercises = strengthPush(week: weekNum, isHeavy: label.contains("Heavy"))
                    } else if label.contains("Pull") {
                        day.exercises = strengthPull(week: weekNum, isHeavy: label.contains("Heavy"))
                    } else if label.contains("Legs") {
                        day.exercises = strengthLegs(week: weekNum)
                    }
                }
                week.days.append(day)
            }
            plan.weeks.append(week)
        }
        return plan
    }

    private static func strengthPush(week: Int, isHeavy: Bool) -> [PlanExerciseEntry] {
        let sets = week >= 7 ? 5 : 4
        let reps = isHeavy ? (week >= 7 ? "1-3" : "4-5") : (week >= 7 ? "3-5" : (week >= 5 ? "5-6" : "6-8"))
        return [
            PlanExerciseEntry(exerciseName: "Bench Press", sets: sets, reps: reps, restSeconds: 180, notes: "Main movement – log weight each week", order: 1),
            PlanExerciseEntry(exerciseName: "Overhead Press", sets: 4, reps: "6-8", restSeconds: 120, order: 2),
            PlanExerciseEntry(exerciseName: "Incline Dumbbell Press", sets: 3, reps: "10-12", restSeconds: 90, order: 3),
            PlanExerciseEntry(exerciseName: "Lateral Raise", sets: 3, reps: "15", restSeconds: 60, order: 4),
            PlanExerciseEntry(exerciseName: "Tricep Dip", sets: 3, reps: "10-12", restSeconds: 75, order: 5),
            PlanExerciseEntry(exerciseName: "Cable Fly", sets: 3, reps: "12-15", restSeconds: 60, order: 6)
        ]
    }

    private static func strengthPull(week: Int, isHeavy: Bool) -> [PlanExerciseEntry] {
        let sets = week >= 7 ? 5 : 4
        let reps = isHeavy ? (week >= 7 ? "1-3" : "3-5") : (week >= 7 ? "3-5" : (week >= 5 ? "5-6" : "6-8"))
        return [
            PlanExerciseEntry(exerciseName: "Deadlift", sets: sets, reps: reps, restSeconds: 210, notes: "Main movement – log weight each week", order: 1),
            PlanExerciseEntry(exerciseName: "Barbell Row", sets: 4, reps: "6-8", restSeconds: 120, order: 2),
            PlanExerciseEntry(exerciseName: "Pull-Up", sets: 4, reps: "6-10", restSeconds: 90, notes: "Add weight if needed", order: 3),
            PlanExerciseEntry(exerciseName: "Face Pull", sets: 3, reps: "15-20", restSeconds: 60, notes: "Rear delts & rotator cuff health", order: 4),
            PlanExerciseEntry(exerciseName: "Barbell Curl", sets: 3, reps: "10-12", restSeconds: 60, order: 5),
            PlanExerciseEntry(exerciseName: "Hammer Curl", sets: 3, reps: "12", restSeconds: 60, order: 6)
        ]
    }

    private static func strengthLegs(week: Int) -> [PlanExerciseEntry] {
        let sets = week >= 7 ? 5 : 4
        let reps = week >= 7 ? "3-5" : (week >= 5 ? "5-6" : "6-8")
        return [
            PlanExerciseEntry(exerciseName: "Back Squat", sets: sets, reps: reps, restSeconds: 210, notes: "Main movement – log weight each week", order: 1),
            PlanExerciseEntry(exerciseName: "Romanian Deadlift", sets: 4, reps: "8-10", restSeconds: 120, order: 2),
            PlanExerciseEntry(exerciseName: "Leg Press", sets: 3, reps: "10-12", restSeconds: 90, order: 3),
            PlanExerciseEntry(exerciseName: "Leg Curl", sets: 3, reps: "12-15", restSeconds: 60, order: 4),
            PlanExerciseEntry(exerciseName: "Calf Raise", sets: 4, reps: "15-20", restSeconds: 45, order: 5),
            PlanExerciseEntry(exerciseName: "Ab Wheel Rollout", sets: 3, reps: "10", restSeconds: 60, order: 6)
        ]
    }

    // MARK: - 5. Intermediate: Hypertrophy 6 Months (Upper/Lower)

    static func intermediateHypertrophy6Months() -> WorkoutPlan {
        let plan = WorkoutPlan(
            title: "Intermediate Hypertrophy – 6 Months",
            description: "Upper/Lower split 4 days/week. Progressive volume overload for maximum muscle growth. Deload weeks every 4th week to recover and grow.",
            goal: .muscleGain,
            expertise: .intermediate,
            duration: .sixMonths,
            isDefaultPlan: true
        )

        for weekNum in 1...26 {
            let isDeload = weekNum % 4 == 0
            let phase: String
            switch weekNum {
            case 1...8:   phase = "Accumulation Phase 1"
            case 9...16:  phase = "Accumulation Phase 2 (Higher Volume)"
            case 17...22: phase = "Intensification Phase"
            default:      phase = isDeload ? "Deload" : "Peak Block"
            }

            let week = PlanWeek(
                weekNumber: weekNum,
                focus: isDeload ? "Deload – 50% volume" : phase,
                notes: isDeload ? "Use 50% of normal weight. Focus on movement quality." : ""
            )

            let schedule: [(Int, String, Bool)] = [
                (2, "Upper A", false),
                (3, "Lower A", false),
                (4, "Rest",    true),
                (5, "Upper B", false),
                (6, "Lower B", false),
                (7, "Active Recovery / Cardio", true),
                (1, "Rest",    true)
            ]

            for (wd, label, isRest) in schedule {
                let day = PlanDay(weekday: wd, label: isDeload && !isRest ? "Deload \(label)" : label, isRestDay: isRest)
                if !isRest && !isDeload {
                    switch label {
                    case "Upper A": day.exercises = hypertrophyUpperA(week: weekNum)
                    case "Upper B": day.exercises = hypertrophyUpperB(week: weekNum)
                    case "Lower A": day.exercises = hypertrophyLowerA(week: weekNum)
                    case "Lower B": day.exercises = hypertrophyLowerB(week: weekNum)
                    default: break
                    }
                }
                week.days.append(day)
            }
            plan.weeks.append(week)
        }
        return plan
    }

    private static func hypertrophyUpperA(week: Int) -> [PlanExerciseEntry] {
        let sets = week <= 8 ? 3 : 4
        return [
            PlanExerciseEntry(exerciseName: "Incline Barbell Press", sets: sets, reps: "8-10", restSeconds: 120, order: 1),
            PlanExerciseEntry(exerciseName: "Weighted Pull-Up", sets: sets, reps: "8-10", restSeconds: 120, order: 2),
            PlanExerciseEntry(exerciseName: "Dumbbell Shoulder Press", sets: 3, reps: "10-12", restSeconds: 90, order: 3),
            PlanExerciseEntry(exerciseName: "Cable Row", sets: 3, reps: "10-12", restSeconds: 90, order: 4),
            PlanExerciseEntry(exerciseName: "Lateral Raise", sets: 4, reps: "15-20", restSeconds: 45, notes: "Superset with face pulls", order: 5),
            PlanExerciseEntry(exerciseName: "Tricep Overhead Extension", sets: 3, reps: "12-15", restSeconds: 60, order: 6),
            PlanExerciseEntry(exerciseName: "Incline Dumbbell Curl", sets: 3, reps: "12-15", restSeconds: 60, order: 7)
        ]
    }

    private static func hypertrophyUpperB(week: Int) -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Flat Bench Press", sets: 4, reps: "6-8", restSeconds: 150, notes: "Heavier than Upper A", order: 1),
            PlanExerciseEntry(exerciseName: "Barbell Row", sets: 4, reps: "6-8", restSeconds: 150, order: 2),
            PlanExerciseEntry(exerciseName: "Cable Lateral Raise", sets: 4, reps: "12-15", restSeconds: 60, order: 3),
            PlanExerciseEntry(exerciseName: "Chest Fly Machine", sets: 3, reps: "15", restSeconds: 60, order: 4),
            PlanExerciseEntry(exerciseName: "Face Pull", sets: 3, reps: "20", restSeconds: 45, notes: "Rear delt & shoulder health", order: 5),
            PlanExerciseEntry(exerciseName: "EZ Bar Curl", sets: 3, reps: "12", restSeconds: 60, order: 6),
            PlanExerciseEntry(exerciseName: "Skull Crusher", sets: 3, reps: "12", restSeconds: 60, order: 7)
        ]
    }

    private static func hypertrophyLowerA(week: Int) -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Back Squat", sets: 4, reps: "8-10", restSeconds: 150, order: 1),
            PlanExerciseEntry(exerciseName: "Romanian Deadlift", sets: 3, reps: "10-12", restSeconds: 120, order: 2),
            PlanExerciseEntry(exerciseName: "Leg Extension", sets: 3, reps: "15", restSeconds: 60, order: 3),
            PlanExerciseEntry(exerciseName: "Seated Leg Curl", sets: 3, reps: "12-15", restSeconds: 60, order: 4),
            PlanExerciseEntry(exerciseName: "Standing Calf Raise", sets: 4, reps: "15-20", restSeconds: 45, order: 5),
            PlanExerciseEntry(exerciseName: "Hanging Leg Raise", sets: 3, reps: "15", restSeconds: 60, order: 6)
        ]
    }

    private static func hypertrophyLowerB(week: Int) -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Deadlift", sets: 4, reps: "5-6", restSeconds: 180, order: 1),
            PlanExerciseEntry(exerciseName: "Hack Squat", sets: 3, reps: "10-12", restSeconds: 120, order: 2),
            PlanExerciseEntry(exerciseName: "Bulgarian Split Squat", sets: 3, reps: "10 each leg", restSeconds: 90, order: 3),
            PlanExerciseEntry(exerciseName: "Hip Thrust", sets: 4, reps: "12-15", restSeconds: 90, order: 4),
            PlanExerciseEntry(exerciseName: "Seated Calf Raise", sets: 4, reps: "15-20", restSeconds: 45, order: 5),
            PlanExerciseEntry(exerciseName: "Cable Crunch", sets: 3, reps: "15", restSeconds: 60, order: 6)
        ]
    }

    // MARK: - 6. Intermediate: Flexibility & Mobility 8 Weeks

    static func intermediateFlexibility8Weeks() -> WorkoutPlan {
        let plan = WorkoutPlan(
            title: "Mobility & Flexibility – 8 Weeks",
            description: "Daily mobility routines, yoga flows, dynamic warm-ups, and targeted stretching. Improve range of motion, reduce injury risk, and recover faster.",
            goal: .flexibility,
            expertise: .intermediate,
            duration: .eightWeeks,
            isDefaultPlan: true
        )

        let focusMap: [Int: String] = [
            1: "Foundation – Hip & Shoulder Mobility",
            2: "Spine & Thoracic Rotation",
            3: "Lower Body Flexibility",
            4: "Upper Body Flexibility",
            5: "Full Body Mobility Flow",
            6: "Yoga Integration",
            7: "Dynamic Flexibility",
            8: "Integration & Maintenance"
        ]

        for weekNum in 1...8 {
            let week = PlanWeek(weekNumber: weekNum, focus: focusMap[weekNum] ?? "Mobility")

            let schedule: [(Int, String, Bool)] = [
                (2, "Morning Mobility", false),
                (3, "Yoga Flow", false),
                (4, "Targeted Stretching", false),
                (5, "Dynamic Warm-Up + Stretch", false),
                (6, "Full Body Mobility", false),
                (7, "Restorative Yoga", false),
                (1, "Rest / Walk", true)
            ]

            for (wd, label, isRest) in schedule {
                let day = PlanDay(weekday: wd, label: label, isRestDay: isRest)
                if !isRest {
                    day.exercises = flexibilityRoutine(week: weekNum, label: label)
                }
                week.days.append(day)
            }
            plan.weeks.append(week)
        }
        return plan
    }

    private static func flexibilityRoutine(week: Int, label: String) -> [PlanExerciseEntry] {
        switch label {
        case "Morning Mobility":
            return [
                PlanExerciseEntry(exerciseName: "Cat-Cow Stretch", sets: 2, reps: "10 breaths", restSeconds: 15, order: 1),
                PlanExerciseEntry(exerciseName: "Hip Circles", sets: 2, reps: "10 each side", restSeconds: 15, order: 2),
                PlanExerciseEntry(exerciseName: "Thoracic Spine Rotation", sets: 2, reps: "10 each side", restSeconds: 15, order: 3),
                PlanExerciseEntry(exerciseName: "World's Greatest Stretch", sets: 2, reps: "5 each side", restSeconds: 20, order: 4),
                PlanExerciseEntry(exerciseName: "Deep Squat Hold", sets: 3, reps: "45 sec", restSeconds: 30, order: 5)
            ]
        case "Yoga Flow":
            return [
                PlanExerciseEntry(exerciseName: "Sun Salutation A", sets: 3, reps: "Flow", restSeconds: 30, order: 1),
                PlanExerciseEntry(exerciseName: "Warrior I Pose", sets: 2, reps: "60 sec each side", restSeconds: 15, order: 2),
                PlanExerciseEntry(exerciseName: "Pigeon Pose", sets: 1, reps: "90 sec each side", restSeconds: 30, order: 3),
                PlanExerciseEntry(exerciseName: "Child's Pose", sets: 1, reps: "2 min", restSeconds: 0, notes: "Breathe deeply", order: 4)
            ]
        default:
            return [
                PlanExerciseEntry(exerciseName: "Foam Roll – Full Body", sets: 1, reps: "10 min", restSeconds: 0, order: 1),
                PlanExerciseEntry(exerciseName: "Hip Flexor Stretch", sets: 2, reps: "60 sec each", restSeconds: 15, order: 2),
                PlanExerciseEntry(exerciseName: "Hamstring Stretch", sets: 2, reps: "60 sec each", restSeconds: 15, order: 3),
                PlanExerciseEntry(exerciseName: "Chest Opener Stretch", sets: 2, reps: "45 sec", restSeconds: 15, order: 4),
                PlanExerciseEntry(exerciseName: "Shoulder Cross-Body Stretch", sets: 2, reps: "45 sec each", restSeconds: 15, order: 5)
            ]
        }
    }

    // MARK: - 7. Advanced: Body Recomposition 6 Months

    static func advancedBodyRecomp6Months() -> WorkoutPlan {
        let plan = WorkoutPlan(
            title: "Advanced Body Recomposition – 6 Months",
            description: "5-day training split combining heavy compound lifts, hypertrophy work, and metabolic conditioning. Designed to build muscle and lose fat simultaneously.",
            goal: .bodyRecomposition,
            expertise: .advanced,
            duration: .sixMonths,
            isDefaultPlan: true
        )

        for weekNum in 1...26 {
            let isDeload = weekNum % 4 == 0
            let phase: String
            switch weekNum {
            case 1...6:   phase = "Foundation – Recomp Base"
            case 7...13:  phase = "Phase 1 – Strength + Deficit"
            case 14...20: phase = "Phase 2 – Volume + Cardio"
            default:      phase = isDeload ? "Deload" : "Peak – Final Push"
            }

            let week = PlanWeek(weekNumber: weekNum, focus: isDeload ? "Deload" : phase)

            let schedule: [(Int, String, Bool)] = [
                (2, "Chest & Triceps",   false),
                (3, "Back & Biceps",     false),
                (4, "Shoulders & Abs",   false),
                (5, "Legs",              false),
                (6, "Full Body HIIT",    false),
                (7, "Active Recovery",   true),
                (1, "Full Rest",         true)
            ]

            for (wd, label, isRest) in schedule {
                let day = PlanDay(weekday: wd, label: isDeload && !isRest ? "Deload – \(label)" : label, isRestDay: isRest)
                if !isRest && !isDeload {
                    switch label {
                    case "Chest & Triceps": day.exercises = recompChestTriceps()
                    case "Back & Biceps":   day.exercises = recompBackBiceps()
                    case "Shoulders & Abs": day.exercises = recompShouldersAbs()
                    case "Legs":            day.exercises = recompLegs(week: weekNum)
                    case "Full Body HIIT":  day.exercises = recompHIIT(week: weekNum)
                    default: break
                    }
                }
                week.days.append(day)
            }
            plan.weeks.append(week)
        }
        return plan
    }

    private static func recompChestTriceps() -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Bench Press", sets: 4, reps: "6-8", restSeconds: 150, notes: "Heavy – log weight", order: 1),
            PlanExerciseEntry(exerciseName: "Incline Dumbbell Press", sets: 3, reps: "10-12", restSeconds: 90, order: 2),
            PlanExerciseEntry(exerciseName: "Cable Fly", sets: 3, reps: "12-15", restSeconds: 60, order: 3),
            PlanExerciseEntry(exerciseName: "Close Grip Bench Press", sets: 3, reps: "8-10", restSeconds: 90, order: 4),
            PlanExerciseEntry(exerciseName: "Tricep Pushdown", sets: 3, reps: "12-15", restSeconds: 60, order: 5),
            PlanExerciseEntry(exerciseName: "Overhead Tricep Extension", sets: 3, reps: "12", restSeconds: 60, order: 6)
        ]
    }

    private static func recompBackBiceps() -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Deadlift", sets: 4, reps: "4-6", restSeconds: 180, notes: "Heavy – log weight", order: 1),
            PlanExerciseEntry(exerciseName: "Weighted Pull-Up", sets: 4, reps: "6-8", restSeconds: 120, order: 2),
            PlanExerciseEntry(exerciseName: "Seated Cable Row", sets: 3, reps: "10-12", restSeconds: 90, order: 3),
            PlanExerciseEntry(exerciseName: "Single Arm Dumbbell Row", sets: 3, reps: "10 each", restSeconds: 75, order: 4),
            PlanExerciseEntry(exerciseName: "Barbell Curl", sets: 3, reps: "10-12", restSeconds: 60, order: 5),
            PlanExerciseEntry(exerciseName: "Incline Dumbbell Curl", sets: 3, reps: "12", restSeconds: 60, order: 6)
        ]
    }

    private static func recompShouldersAbs() -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Seated Overhead Press", sets: 4, reps: "8-10", restSeconds: 120, order: 1),
            PlanExerciseEntry(exerciseName: "Arnold Press", sets: 3, reps: "10-12", restSeconds: 90, order: 2),
            PlanExerciseEntry(exerciseName: "Lateral Raise", sets: 4, reps: "15-20", restSeconds: 45, order: 3),
            PlanExerciseEntry(exerciseName: "Rear Delt Fly", sets: 3, reps: "15", restSeconds: 60, order: 4),
            PlanExerciseEntry(exerciseName: "Hanging Leg Raise", sets: 3, reps: "15", restSeconds: 60, order: 5),
            PlanExerciseEntry(exerciseName: "Cable Crunch", sets: 3, reps: "15", restSeconds: 60, order: 6),
            PlanExerciseEntry(exerciseName: "Plank", sets: 3, reps: "60 sec", restSeconds: 30, order: 7)
        ]
    }

    private static func recompLegs(week: Int) -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Back Squat", sets: 4, reps: week <= 13 ? "5-6" : "8-10", restSeconds: 180, notes: "Main movement", order: 1),
            PlanExerciseEntry(exerciseName: "Romanian Deadlift", sets: 3, reps: "8-10", restSeconds: 120, order: 2),
            PlanExerciseEntry(exerciseName: "Leg Press", sets: 3, reps: "12-15", restSeconds: 90, order: 3),
            PlanExerciseEntry(exerciseName: "Bulgarian Split Squat", sets: 3, reps: "10 each leg", restSeconds: 90, order: 4),
            PlanExerciseEntry(exerciseName: "Leg Curl", sets: 3, reps: "12-15", restSeconds: 60, order: 5),
            PlanExerciseEntry(exerciseName: "Standing Calf Raise", sets: 4, reps: "15-20", restSeconds: 45, order: 6)
        ]
    }

    private static func recompHIIT(week: Int) -> [PlanExerciseEntry] {
        let rounds = week <= 8 ? 3 : (week <= 16 ? 4 : 5)
        return [
            PlanExerciseEntry(exerciseName: "Kettlebell Swing", sets: rounds, reps: "20", restSeconds: 30, notes: "Explosive hip drive", order: 1),
            PlanExerciseEntry(exerciseName: "Box Jump", sets: rounds, reps: "10", restSeconds: 30, order: 2),
            PlanExerciseEntry(exerciseName: "Battle Rope Waves", sets: rounds, reps: "30 sec", restSeconds: 30, order: 3),
            PlanExerciseEntry(exerciseName: "Burpee", sets: rounds, reps: "10", restSeconds: 30, order: 4),
            PlanExerciseEntry(exerciseName: "Rowing Machine Sprint", sets: rounds, reps: "250m", restSeconds: 60, notes: "All-out effort", order: 5)
        ]
    }

    // MARK: - 8. Advanced: Athletic Performance 9 Months

    static func advancedAthletic9Months() -> WorkoutPlan {
        let plan = WorkoutPlan(
            title: "Advanced Athletic Performance – 9 Months",
            description: "Periodized training across 3 phases: GPP, Sport-Specific Strength, and Peak Performance. Covers power, speed, agility, plyometrics, and sport strength.",
            goal: .athleticPerformance,
            expertise: .advanced,
            duration: .nineMonths,
            isDefaultPlan: true
        )

        for weekNum in 1...39 {
            let isDeload = weekNum % 4 == 0
            let phase: String
            switch weekNum {
            case 1...13:  phase = isDeload ? "Deload" : "Phase 1: General Physical Preparedness (GPP)"
            case 14...26: phase = isDeload ? "Deload" : "Phase 2: Sport-Specific Strength & Power"
            default:      phase = isDeload ? "Deload" : "Phase 3: Peak Performance & Agility"
            }

            let week = PlanWeek(weekNumber: weekNum, focus: phase)

            let schedule: [(Int, String, Bool)] = [
                (2, "Power & Strength",    false),
                (3, "Speed & Agility",     false),
                (4, "Upper Strength",      false),
                (5, "Rest",                true),
                (6, "Lower Power",         false),
                (7, "Conditioning",        false),
                (1, "Rest",                true)
            ]

            for (wd, label, isRest) in schedule {
                let day = PlanDay(weekday: wd, label: isDeload && !isRest ? "Deload – \(label)" : label, isRestDay: isRest)
                if !isRest && !isDeload {
                    switch label {
                    case "Power & Strength": day.exercises = athleticPowerStrength(phase: weekNum <= 13 ? 1 : (weekNum <= 26 ? 2 : 3))
                    case "Speed & Agility":  day.exercises = athleticSpeedAgility()
                    case "Upper Strength":   day.exercises = athleticUpperStrength()
                    case "Lower Power":      day.exercises = athleticLowerPower()
                    case "Conditioning":     day.exercises = athleticConditioning(week: weekNum)
                    default: break
                    }
                }
                week.days.append(day)
            }
            plan.weeks.append(week)
        }
        return plan
    }

    private static func athleticPowerStrength(phase: Int) -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Power Clean", sets: 5, reps: "3", restSeconds: 180, notes: "Phase \(phase) – explosive", order: 1),
            PlanExerciseEntry(exerciseName: "Back Squat", sets: 4, reps: phase == 1 ? "5" : (phase == 2 ? "4" : "3"), restSeconds: 180, order: 2),
            PlanExerciseEntry(exerciseName: "Hang Snatch", sets: 4, reps: "3", restSeconds: 150, order: 3),
            PlanExerciseEntry(exerciseName: "Box Jump", sets: 4, reps: "5", restSeconds: 90, notes: "Max height", order: 4),
            PlanExerciseEntry(exerciseName: "Broad Jump", sets: 3, reps: "5", restSeconds: 90, order: 5)
        ]
    }

    private static func athleticSpeedAgility() -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Sprint 40m", sets: 6, reps: "Full speed", restSeconds: 120, notes: "Time each sprint", order: 1),
            PlanExerciseEntry(exerciseName: "Agility Ladder Drills", sets: 3, reps: "3 patterns x 3", restSeconds: 60, order: 2),
            PlanExerciseEntry(exerciseName: "Cone Drills (5-10-5)", sets: 4, reps: "Full effort", restSeconds: 90, order: 3),
            PlanExerciseEntry(exerciseName: "Reactive Jump", sets: 3, reps: "8", restSeconds: 60, notes: "Coach call direction", order: 4)
        ]
    }

    private static func athleticUpperStrength() -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Bench Press", sets: 4, reps: "4-5", restSeconds: 150, order: 1),
            PlanExerciseEntry(exerciseName: "Weighted Pull-Up", sets: 4, reps: "5-6", restSeconds: 120, order: 2),
            PlanExerciseEntry(exerciseName: "Push Press", sets: 4, reps: "4", restSeconds: 120, notes: "Leg drive", order: 3),
            PlanExerciseEntry(exerciseName: "Dumbbell Row", sets: 3, reps: "8-10", restSeconds: 90, order: 4),
            PlanExerciseEntry(exerciseName: "Med Ball Chest Pass", sets: 3, reps: "8", restSeconds: 60, order: 5)
        ]
    }

    private static func athleticLowerPower() -> [PlanExerciseEntry] {
        [
            PlanExerciseEntry(exerciseName: "Deadlift", sets: 4, reps: "3-4", restSeconds: 180, order: 1),
            PlanExerciseEntry(exerciseName: "Single Leg Box Jump", sets: 4, reps: "5 each", restSeconds: 90, order: 2),
            PlanExerciseEntry(exerciseName: "Bulgarian Split Squat", sets: 3, reps: "6-8 each", restSeconds: 90, order: 3),
            PlanExerciseEntry(exerciseName: "Hip Thrust", sets: 3, reps: "8", restSeconds: 90, order: 4),
            PlanExerciseEntry(exerciseName: "Nordic Hamstring Curl", sets: 3, reps: "5", restSeconds: 90, notes: "Injury prevention", order: 5)
        ]
    }

    private static func athleticConditioning(week: Int) -> [PlanExerciseEntry] {
        let rounds = week <= 13 ? 3 : (week <= 26 ? 4 : 5)
        return [
            PlanExerciseEntry(exerciseName: "Rowing Machine", sets: rounds, reps: "500m", restSeconds: 90, notes: "All-out", order: 1),
            PlanExerciseEntry(exerciseName: "Sled Push", sets: rounds, reps: "20m", restSeconds: 90, order: 2),
            PlanExerciseEntry(exerciseName: "Battle Rope", sets: rounds, reps: "30 sec", restSeconds: 60, order: 3),
            PlanExerciseEntry(exerciseName: "Farmer Carry", sets: rounds, reps: "30m", restSeconds: 60, order: 4)
        ]
    }
}
