# FitSync workout library and ChatGPT guide

Upload this Markdown file to ChatGPT and paste the prompt below. This snapshot covers the bundled library in SeedData.swift and DefaultPlansBuilder.swift. Personal workouts and imported content on a device are outside its scope.

## Prompt to copy

> Use the attached FitSync library to design reusable workout plans for adults. First compare the existing plans and templates with the user profiles below. Identify underserved groups and reuse suitable workouts. Start with one complete four-week plan for each distinct need. If I provide a specific profile, focus on that one.
>
> For each plan, give the intended audience, prerequisites, goal, equipment, session length, and a weekly calendar including rest days. Link each training day to a named template. Describe how to progress, repeat or reduce the workload each week. Include warm-up, exercise order, sets, reps or duration, rest, effort, easier alternatives and cooldown. Check that sessions fit the time budget including rest and equipment changes.
>
> Match exercise names exactly to the catalog. Review unmatched names for aliases and equipment differences before proposing additions. List each proposed mapping with a reason and flag uncertain matches. Only add a movement when the catalog lacks a suitable option. Give short setup and technique instructions for each addition.
>
> Return the plan calendar in readable Markdown, one separate JSON object per new template and one JSON array of genuinely new exercises using the formats below. Verify every calendar reference, exercise name, unit and JSON field. Report any remaining gaps. Avoid assumptions based on gender or age. Ask about relevant limitations before personalizing a workout. Leave rehabilitation and medical restrictions to a qualified professional.

## Profiles to check for coverage

| Audience | Goal | Availability | Equipment |
|---|---|---|---|
| First-time exerciser at home | Build a consistent routine | 2 × 20 min/week | No equipment |
| Returning adult who prefers low impact | Rebuild confidence and mobility | 3 × 20 min | Stable chair and wall |
| Busy beginner | General strength | 2 × 30 min | Dumbbells |
| Beginner at a gym | Learn full-body movements | 3 × 40 min | Machines |
| Intermediate home exerciser | Muscle growth | 4 × 35 min | Adjustable dumbbells and bands |
| Intermediate endurance trainee | Combine cardio and strength | 4 × 45 min | Bike and weights |
| Experienced lifter | Strength with fewer gym visits | 3 × 60 min | Full gym |
| Advanced athlete | Off-season conditioning | 4 × 60 min | Gym and field |

For a personal version, add your goal, experience, available days, time per session, equipment, preferred activities, movements to avoid and any accessibility needs. These profiles are starting points. No single routine fits everyone.

## How FitSync imports workouts

A plan schedules workouts across weeks. A template stores one ordered workout. An exercise is a reusable library entry.

**Template example** — The URL importer in ImportManager.swift reads one JSON object from a direct JSON URL and creates one template. Keep the multiweek calendar separately. Use integer sets and reps. Put rest, time, distance, and progression in notes. For timed work, explain that one rep represents one timed interval.

```json
{"title":"Example upper-body pair","notes":"Rest 90 seconds between sets.","exercises":[
  {"name":"Bench Press","primaryMuscle":"Chest","equipment":"Barbell","defaultSets":2,"defaultReps":8},
  {"name":"Dumbbell Row","primaryMuscle":"Back","equipment":"Dumbbell","defaultSets":2,"defaultReps":10}
]}
```

**Exercise example** — Paste an array into the exercise importer. This example illustrates the format using an existing exercise. Omit existing exercises from new imports. Import additions first, then use identical names in templates. The template importer uses exact names and can create missing entries.

```json
[{"name":"Bench Press","muscle":"Chest","equipment":"Barbell","instructions":"Set up on a flat bench. Lower the bar under control and press it back up."}]
```

## 9 built-in plans

Each entry summarizes the program and lists distinct exercise names used in its builder. The lists combine weeks and variations. They do not represent single sessions.

### Phase 3 – Upper, Lower, Push, Pull, Legs

Weeks 8–13 • Strength, muscle retention and fat loss. Five lifting days, Wednesday cardio and core, and Sunday recovery. Allow 60–75 minutes per workout.

Bench Press • Lat Pulldown • Seated Cable Row • Dumbbell Shoulder Press • Dumbbell Curl • Tricep Pushdown • Treadmill (Cardio) • Barbell Back Squat • Romanian Deadlift • Leg Press • Seated Leg Curl • Standing Calf Raise • Plank • Stationary Bike • Elliptical • Hanging Knee Raise • Cable Crunch • Russian Twist • Stretching • Incline Dumbbell Press • Machine Chest Press • Cable Fly • Lateral Raise • Overhead Triceps Extension • Assisted Dip • Assisted Pull-Up • One-arm Dumbbell Row • Close-Grip Lat Pulldown • Face Pull • Reverse Pec Deck Fly • EZ Bar Curl • Hammer Curl • Hack Squat • Bulgarian Split Squat • Hip Thrust • Leg Extension • Lying Leg Curl • Seated Calf Raise

### Beginner Full Body – 12 Weeks

3 days/week full-body workouts. Build foundational strength, improve cardiovascular health, and establish a gym habit. Perfect starting point for anyone new to the gym.

Back Squat • Bench Press • Bent Over Row • Overhead Press • Plank • Treadmill Walk • Romanian Deadlift • Dumbbell Press • Lat Pulldown • Lunges • Dumbbell Curl • Tricep Pushdown • Stationary Bike

### Beginner Weight Loss – 8 Weeks

5 days/week combining HIIT cardio and resistance training. Maximize calorie burn, build lean muscle, and create a sustainable fat-loss routine.

Treadmill Run • Elliptical • Jumping Jacks • Jump Squat • Push-Up • Kettlebell Swing • Mountain Climbers • Dumbbell Row • Burpees • Plank

### Beginner Endurance – 6 Weeks

Build aerobic base and muscular endurance with circuit training and cardio 4 days/week. Low weight, high reps, minimal rest.

Treadmill Run/Walk • Rowing Machine • Bodyweight Squat • Push-Up • Jumping Lunges • Dumbbell Row • Bicycle Crunch • Plank

### Intermediate Strength – 12 Weeks

Push/Pull/Legs 6 days/week. Progressive overload focused on squat, bench, and deadlift. Built around RPE targets and weekly intensity increases. Includes a deload week.

Bench Press • Overhead Press • Incline Dumbbell Press • Lateral Raise • Tricep Dip • Cable Fly • Deadlift • Barbell Row • Pull-Up • Face Pull • Barbell Curl • Hammer Curl • Back Squat • Romanian Deadlift • Leg Press • Leg Curl • Calf Raise • Ab Wheel Rollout

### Intermediate Hypertrophy – 6 Months

Upper/Lower split 4 days/week. Progressive volume overload for maximum muscle growth. Deload weeks every 4th week to recover and grow.

Incline Barbell Press • Weighted Pull-Up • Dumbbell Shoulder Press • Cable Row • Lateral Raise • Tricep Overhead Extension • Incline Dumbbell Curl • Flat Bench Press • Barbell Row • Cable Lateral Raise • Chest Fly Machine • Face Pull • EZ Bar Curl • Skull Crusher • Back Squat • Romanian Deadlift • Leg Extension • Seated Leg Curl • Standing Calf Raise • Hanging Leg Raise • Deadlift • Hack Squat • Bulgarian Split Squat • Hip Thrust • Seated Calf Raise • Cable Crunch

### Mobility & Flexibility – 8 Weeks

Daily mobility routines, yoga flows, dynamic warm-ups, and targeted stretching. Improve range of motion, reduce injury risk, and recover faster.

Cat-Cow Stretch • Hip Circles • Thoracic Spine Rotation • World's Greatest Stretch • Deep Squat Hold • Sun Salutation A • Warrior I Pose • Pigeon Pose • Child's Pose • Foam Roll – Full Body • Hip Flexor Stretch • Hamstring Stretch • Chest Opener Stretch • Shoulder Cross-Body Stretch

### Advanced Body Recomposition – 6 Months

5-day training split combining heavy compound lifts, hypertrophy work, and metabolic conditioning. Designed to build muscle and lose fat simultaneously.

Bench Press • Incline Dumbbell Press • Cable Fly • Close Grip Bench Press • Tricep Pushdown • Overhead Tricep Extension • Deadlift • Weighted Pull-Up • Seated Cable Row • Single Arm Dumbbell Row • Barbell Curl • Incline Dumbbell Curl • Seated Overhead Press • Arnold Press • Lateral Raise • Rear Delt Fly • Hanging Leg Raise • Cable Crunch • Plank • Back Squat • Romanian Deadlift • Leg Press • Bulgarian Split Squat • Leg Curl • Standing Calf Raise • Kettlebell Swing • Box Jump • Battle Rope Waves • Burpee • Rowing Machine Sprint

### Advanced Athletic Performance – 9 Months

Periodized training across 3 phases: GPP, Sport-Specific Strength, and Peak Performance. Covers power, speed, agility, plyometrics, and sport strength.

Power Clean • Back Squat • Hang Snatch • Box Jump • Broad Jump • Sprint 40m • Agility Ladder Drills • Cone Drills (5-10-5) • Reactive Jump • Bench Press • Weighted Pull-Up • Push Press • Dumbbell Row • Med Ball Chest Pass • Deadlift • Single Leg Box Jump • Bulgarian Split Squat • Hip Thrust • Nordic Hamstring Curl • Rowing Machine • Sled Push • Battle Rope • Farmer Carry

## 8 built-in templates

Numbers show stored sets × reps. Cardio and hold entries use the same numeric fields. Confirm time units before adapting them.

### Push Day

1. Bench Press 4×8
2. Incline Dumbbell Press 4×8
3. Overhead Press 4×8
4. Tricep Pushdown 4×8

### Pull Day

1. Pull-Up 4×8
2. Deadlift 4×8
3. Dumbbell Row 4×8
4. Barbell Curl 4×8

### Leg Day

1. Barbell Back Squat 4×8
2. Romanian Deadlift 4×8

### Day 1: Chest + Triceps

1. Bench Press 3×10
2. Incline Dumbbell Press 3×10
3. Chest Fly 3×12
4. Tricep Pushdown 3×12
5. Dips 3×8

### Day 2: Back + Biceps

1. Lat Pulldown 3×10
2. Seated Row 3×10
3. Deadlift 3×8
4. Barbell Curl 3×10
5. Hammer Curl 3×12

### Day 3: Cardio + Core

1. Treadmill (Cardio) 1×20
2. Cycling (Cardio) 1×10
3. Plank 3×30
4. Leg Raises 3×12
5. Russian Twist 3×20

### Day 4: Legs

1. Barbell Back Squat 3×10
2. Leg Press 3×12
3. Lunges 3×10
4. Leg Curl 3×12
5. Calf Raises 3×15

### Day 5: Shoulders + Core

1. Overhead Press 3×10
2. Lateral Raise 3×12
3. Front Raise 3×12
4. Shrugs 3×12
5. Bicycle Crunch 3×20
6. Plank 3×45

## 51 plan names to review

These names have no exact catalog match. For example, compare Push-Up with Push-ups and Calf Raise with Calf Raises. Confirm the equipment and movement before merging names such as Dumbbell Press. Review stretches and sport drills individually.

- Back Squat
- Barbell Row
- Battle Rope
- Battle Rope Waves
- Bodyweight Squat
- Box Jump
- Broad Jump
- Burpee
- Cable Row
- Calf Raise
- Cat-Cow Stretch
- Chest Fly Machine
- Chest Opener Stretch
- Child's Pose
- Close Grip Bench Press
- Cone Drills (5-10-5)
- Deep Squat Hold
- Dumbbell Press
- Farmer Carry
- Flat Bench Press
- Foam Roll – Full Body
- Hamstring Stretch
- Hang Snatch
- Hip Circles
- Hip Flexor Stretch
- Incline Barbell Press
- Jump Squat
- Jumping Lunges
- Kettlebell Swing
- Med Ball Chest Pass
- Overhead Tricep Extension
- Pigeon Pose
- Power Clean
- Push-Up
- Reactive Jump
- Rowing Machine Sprint
- Seated Overhead Press
- Shoulder Cross-Body Stretch
- Single Arm Dumbbell Row
- Single Leg Box Jump
- Skull Crusher
- Sprint 40m
- Sun Salutation A
- Thoracic Spine Rotation
- Treadmill Run
- Treadmill Run/Walk
- Treadmill Walk
- Tricep Dip
- Tricep Overhead Extension
- Warrior I Pose
- World's Greatest Stretch

## Exercise catalog • 125 unique names

| Exercise | Primary muscle or category | Equipment |
|---|---|---|
| Ab Wheel Rollout | Core | Bodyweight/Equipment |
| Aerobics | Cardio | Bodyweight |
| Agility Ladder Drills | Cardio | Agility Ladder |
| Arnold Press | Shoulders | Dumbbell |
| Assisted Dip | Triceps | Assisted Dip Machine |
| Assisted Pull-Up | Back | Assisted Pull-Up Machine |
| Badminton | Cardio/Sports | Bodyweight |
| Barbell Back Squat | Quadriceps | Barbell |
| Barbell Curl | Biceps | Barbell |
| Basketball | Cardio/Sports | Bodyweight |
| Battle Ropes | Full Body | Ropes |
| Bench Press | Chest | Barbell |
| Bent Over Row | Back | Barbell |
| Bicycle Crunch | Core | Bodyweight |
| Box Jumps | Plyometric | Bodyweight |
| Brisk Walking | Cardio | Bodyweight |
| Bulgarian Split Squat | Quads/Glutes | Dumbbell/Bodyweight |
| Burpees | Full Body | Bodyweight |
| Butt Kicks | Cardio | Bodyweight |
| Cable Crunch | Abs | Cable Machine |
| Cable Curl | Biceps | Cable |
| Cable Fly | Chest | Cable |
| Cable Kickbacks | Glutes | Cable |
| Cable Lateral Raise | Shoulders | Cable Machine |
| Calf Raises | Calves | Machine/Bodyweight |
| Chest Fly | Chest | Dumbbell/Cable |
| Close-Grip Bench Press | Triceps | Barbell |
| Close-Grip Lat Pulldown | Back | Cable Machine |
| Concentration Curl | Biceps | Dumbbell |
| Crunches | Core | Bodyweight |
| Cycling (Cardio) | Cardio | Cardio Machine |
| Cycling (Outdoor) | Cardio | Bicycle |
| Dancing (Zumba / Freestyle) | Cardio | Bodyweight |
| Deadlift | Hamstrings | Barbell |
| Decline Bench Press | Chest | Barbell/Dumbbell |
| Dips | Triceps | Bodyweight |
| Dumbbell Curl | Biceps | Dumbbell |
| Dumbbell Row | Back | Dumbbell |
| Dumbbell Shoulder Press | Shoulders | Dumbbells |
| Elliptical | Cardio | Cardio Machine |
| EZ Bar Curl | Biceps | EZ Bar |
| Face Pull | Shoulders | Cable |
| Farmer's Walk | Full Body | Weights |
| Football (Soccer) | Cardio/Sports | Bodyweight |
| Front Raise | Shoulders | Dumbbell |
| Glute Bridge | Glutes | Bodyweight/Barbell |
| Good Mornings | Hamstrings | Barbell |
| Hack Squat | Quadriceps | Hack Squat Machine |
| Hammer Curl | Biceps | Dumbbell |
| Hanging Knee Raise | Core | Pull-Up Bar |
| Hanging Leg Raise | Core | Bodyweight |
| High Knees | Cardio | Bodyweight |
| Hiking | Cardio | Bodyweight |
| Hip Thrust | Glutes | Barbell/Bodyweight |
| Hyperextensions | Back | Bodyweight/Machine |
| Incline Bench Press | Chest | Barbell/Dumbbell |
| Incline Dumbbell Curl | Biceps | Dumbbell |
| Incline Dumbbell Press | Chest | Dumbbell |
| Jogging | Cardio | Bodyweight |
| Jump Lunges | Plyometric | Bodyweight |
| Jump Rope | Cardio | Jump Rope |
| Jump Squats | Plyometric | Bodyweight |
| Jumping Jacks | Cardio | Bodyweight |
| Kayaking | Cardio | Kayak/Paddle |
| Kettlebell Swings | Full Body | Kettlebell |
| Kickbacks | Triceps | Dumbbell/Cable |
| Lat Pulldown | Back | Cable |
| Lateral Raise | Shoulders | Dumbbell |
| Leg Curl | Hamstrings | Machine |
| Leg Extension | Quads | Machine |
| Leg Press | Quads | Machine |
| Leg Raises | Core | Bodyweight |
| Lunges | Quads/Glutes | Dumbbell/Bodyweight |
| Lying Leg Curl | Hamstrings | Machine |
| Machine Chest Press | Chest | Machine |
| Marching in Place | Cardio | Bodyweight |
| Mountain Climbers | Core/Cardio | Bodyweight |
| Nordic Hamstring Curl | Hamstrings | Ankle Anchor |
| One-arm Dumbbell Row | Back | Dumbbell |
| Overhead Press | Shoulders | Barbell |
| Overhead Triceps Extension | Triceps | Dumbbell/Cable |
| Pec Deck Machine | Chest | Machine |
| Plank | Core | Bodyweight |
| Plank Jacks | Cardio | Bodyweight |
| Preacher Curl | Biceps | Barbell/Dumbbell |
| Pull-Up | Back | Bodyweight |
| Pull-ups | Back | Bodyweight |
| Push Press | Shoulders | Barbell |
| Push-ups | Chest | Bodyweight |
| Rear Delt Fly | Shoulders | Dumbbell/Machine |
| Reverse Pec Deck Fly | Shoulders | Pec Deck Machine |
| Romanian Deadlift | Hamstrings | Barbell |
| Rowing (Water) | Cardio | Boat/Oars |
| Rowing Machine | Cardio | Cardio Machine |
| Running | Cardio | Bodyweight |
| Russian Twist | Core | Bodyweight |
| Seated Cable Row | Back | Cable |
| Seated Calf Raise | Calves | Machine |
| Seated Leg Curl | Hamstrings | Machine |
| Seated Row | Back | Cable |
| Shrugs | Traps | Barbell/Dumbbell |
| Skater Jumps | Cardio | Bodyweight |
| Ski Erg | Cardio | Cardio Machine |
| Skipping Rope | Cardio | Bodyweight |
| Skull Crushers | Triceps | Barbell/Dumbbell |
| Sled Pull | Full Body | Sled |
| Sled Push | Full Body | Sled |
| Spin Cycling | Cardio | Cardio Machine |
| Sprint Intervals | Cardio | Bodyweight |
| Sprinting | Cardio | Bodyweight |
| Squats | Quads | Barbell/Bodyweight |
| Stair Climber | Cardio | Cardio Machine |
| Stair Climbing | Cardio | Bodyweight |
| Standing Calf Raise | Calves | Machine/Bodyweight |
| Stationary Bike | Cardio | Cardio Machine |
| Stretching | Flexibility | Bodyweight |
| Swimming | Cardio | Bodyweight |
| T-Bar Row | Back | Barbell/Machine |
| Tennis | Cardio/Sports | Bodyweight |
| Trail Running | Cardio | Bodyweight |
| Treadmill (Cardio) | Cardio | Cardio Machine |
| Tricep Pushdown | Triceps | Cable |
| Upright Row | Shoulders | Barbell/Dumbbell |
| Walking | Cardio | Bodyweight |
| Weighted Pull-Up | Back | Pull-Up Bar and Dip Belt |
