import Foundation
import SwiftData

@MainActor
enum SeedData {
    private static let legacyIDs = [
        "Push Day": "e8bf8d45-31fe-5b43-9628-c66b65befe30",
        "Pull Day": "cbe2c613-dcb0-5541-97b8-c5bad759ab24",
        "Leg Day": "842d7dac-999d-5c01-bc3b-16697c8fa04f",
        "Day 1: Chest + Triceps": "a257d130-6cba-5887-aa30-f33ff099782e",
        "Day 2: Back + Biceps": "d3dd5acc-57ab-5408-9886-dbd80a7395e7",
        "Day 3: Cardio + Core": "6ca2b056-f573-5026-8e44-f1a49afa6f80",
        "Day 4: Legs": "3028be69-ce7f-5946-afd8-a289dd461a36",
        "Day 5: Shoulders + Core": "9eda77aa-bca2-5670-9dbe-20ced2486f92",
        "Phase 3 – Upper, Lower, Push, Pull, Legs": "a94a7a36-5d2b-5e0d-bd1e-ebd2ad35c98d",
        "Beginner Full Body – 12 Weeks": "4848dedf-e18d-5880-acf6-f33bdade1fff",
        "Beginner Weight Loss – 8 Weeks": "a25ea8ed-1d20-561d-97a8-6915bdd6ee3a",
        "Beginner Endurance – 6 Weeks": "809ee646-35a7-590a-be2d-519d2d6daa79",
        "Intermediate Strength – 12 Weeks": "1f8f8399-49d7-507a-ad84-cabdd02f3b80",
        "Intermediate Hypertrophy – 6 Months": "2b844209-6d83-56d6-8e47-85985e441ba0",
        "Mobility & Flexibility – 8 Weeks": "d1ced9db-d451-5949-a549-4d2b473bd98b",
        "Advanced Body Recomposition – 6 Months": "f6c26493-f58d-5bd2-b8fa-1c8138f811d8",
        "Advanced Athletic Performance – 9 Months": "a38d6cae-28be-520a-809f-e69a49e78bcb",
    ]

    // Animated GIF filename mapping for each exercise (hosted on GitHub)
    private static let exerciseGIFs: [String: String] = [
        "Barbell Back Squat": "Barbell_Back_Squat.gif",
        "Bench Press": "Bench_Press.gif",
        "Deadlift": "Deadlift.gif",
        "Pull-Up": "Pull_Up.gif",
        "Overhead Press": "Overhead_Press.gif",
        "Dumbbell Row": "Dumbbell_Row.gif",
        "Romanian Deadlift": "Romanian_Deadlift.gif",
        "Incline Dumbbell Press": "Incline_Dumbbell_Press.gif",
        "Tricep Pushdown": "Tricep_Pushdown.gif",
        "Barbell Curl": "Barbell_Curl.gif",
        "Incline Bench Press": "Incline_Bench_Press.gif",
        "Decline Bench Press": "Decline_Bench_Press.gif",
        "Cable Fly": "Cable_Fly.gif",
        "Push-ups": "Push_ups.gif",
        "Pec Deck Machine": "Pec_Deck_Machine.gif",
        "Pull-ups": "Pull_ups.gif",
        "Bent Over Row": "Bent_Over_Row.gif",
        "Seated Cable Row": "Seated_Cable_Row.gif",
        "T-Bar Row": "T_Bar_Row.gif",
        "One-arm Dumbbell Row": "One_arm_Dumbbell_Row.gif",
        "Hyperextensions": "Hyperextensions.gif",
        "Arnold Press": "Arnold_Press.gif",
        "Rear Delt Fly": "Rear_Delt_Fly.gif",
        "Face Pull": "Face_Pull.gif",
        "Upright Row": "Upright_Row.gif",
        "Dumbbell Curl": "Dumbbell_Curl.gif",
        "Concentration Curl": "Concentration_Curl.gif",
        "Preacher Curl": "Preacher_Curl.gif",
        "Cable Curl": "Cable_Curl.gif",
        "Incline Dumbbell Curl": "Incline_Dumbbell_Curl.gif",
        "Skull Crushers": "Skull_Crushers.gif",
        "Overhead Triceps Extension": "Overhead_Triceps_Extension.gif",
        "Close-Grip Bench Press": "Close_Grip_Bench_Press.gif",
        "Kickbacks": "Kickbacks.gif",
        "Squats": "Squats.gif",
        "Leg Extension": "Leg_Extension.gif",
        "Bulgarian Split Squat": "Bulgarian_Split_Squat.gif",
        "Good Mornings": "Good_Mornings.gif",
        "Hip Thrust": "Hip_Thrust.gif",
        "Glute Bridge": "Glute_Bridge.gif",
        "Cable Kickbacks": "Cable_Kickbacks.gif",
        "Standing Calf Raise": "Standing_Calf_Raise.gif",
        "Seated Calf Raise": "Seated_Calf_Raise.gif",
        "Crunches": "Crunches.gif",
        "Hanging Leg Raise": "Hanging_Leg_Raise.gif",
        "Mountain Climbers": "Mountain_Climbers.gif",
        "Ab Wheel Rollout": "Ab_Wheel_Rollout.gif",
        "Elliptical": "Elliptical.gif",
        "Rowing Machine": "Rowing_Machine.gif",
        "Stair Climber": "Stair_Climber.gif",
        "Skipping Rope": "Skipping_Rope.gif",
        "Burpees": "Burpees.gif",
        "Kettlebell Swings": "Kettlebell_Swings.gif",
        "Battle Ropes": "Battle_Ropes.gif",
        "Farmer's Walk": "Farmers_Walk.gif",
        "Box Jumps": "Box_Jumps.gif",
        "Sled Push": "Sled_Push.gif",
        "Chest Fly": "Chest_Fly.gif",
        "Dips": "Dips.gif",
        "Lat Pulldown": "Lat_Pulldown.gif",
        "Seated Row": "Seated_Row.gif",
        "Hammer Curl": "Hammer_Curl.gif",
        "Treadmill (Cardio)": "Treadmill_Cardio.gif",
        "Cycling (Cardio)": "Cycling_Cardio.gif",
        "Plank": "Plank.gif",
        "Leg Raises": "Leg_Raises.gif",
        "Russian Twist": "Russian_Twist.gif",
        "Leg Press": "Leg_Press.gif",
        "Lunges": "Lunges.gif",
        "Leg Curl": "Leg_Curl.gif",
        "Calf Raises": "Calf_Raises.gif",
        "Lateral Raise": "Lateral_Raise.gif",
        "Front Raise": "Front_Raise.gif",
        "Shrugs": "Shrugs.gif",
        "Bicycle Crunch": "Bicycle_Crunch.gif",
        "Walking": "Walking.gif",
        "Jogging": "Jogging.gif",
        "Running": "Running.gif",
        "Stationary Bike": "Stationary_Bike.gif",
        "Jump Squats": "Jump_Squats.gif",
        "High Knees": "High_Knees.gif",
        "Jump Lunges": "Jump_Lunges.gif",
        "Sprint Intervals": "Sprint_Intervals.gif",
        "Swimming": "Swimming.gif",
        "Sled Pull": "Sled_Pull.gif",
        "Football (Soccer)": "Football_Soccer.gif",
        "Basketball": "Basketball.gif",
        "Badminton": "Badminton.gif",
        "Tennis": "Tennis.gif",
        "Brisk Walking": "Brisk_Walking.gif",
        "Sprinting": "Sprinting.gif",
        "Spin Cycling": "Spin_Cycling.gif",
        "Ski Erg": "Ski_Erg.gif",
        "Jumping Jacks": "Jumping_Jacks.gif",
        "Butt Kicks": "Butt_Kicks.gif",
        "Jump Rope": "Jump_Rope.gif",
        "Skater Jumps": "Skater_Jumps.gif",
        "Plank Jacks": "Plank_Jacks.gif",
        "Cycling (Outdoor)": "Cycling_Outdoor.gif",
        "Hiking": "Hiking.gif",
        "Trail Running": "Trail_Running.gif",
        "Rowing (Water)": "Rowing_Water.gif",
        "Kayaking": "Kayaking.gif",
        "Dancing (Zumba / Freestyle)": "Dancing_Zumba___Freestyle.gif",
        "Aerobics": "Aerobics.gif",
        "Stair Climbing": "Stair_Climbing.gif",
        "Marching in Place": "Marching_in_Place.gif",
        "Agility Ladder Drills": "Agility_Ladder_Drills.gif",
    ]

    // Set of cardio exercise names for quick lookup
    private static let cardioNames: Set<String> = [
        "elliptical", "rowing machine", "stair climber", "skipping rope",
        "treadmill (cardio)", "cycling (cardio)", "stationary bike", "stretching",
        "walking", "brisk walking", "jogging", "running", "sprinting", "sprint intervals",
        "swimming", "high knees", "butt kicks", "football (soccer)", "basketball",
        "badminton", "tennis", "mountain climbers", "spin cycling", "ski erg",
        "jumping jacks", "jump rope", "skater jumps", "plank jacks",
        "cycling (outdoor)", "hiking", "trail running", "rowing (water)", "kayaking",
        "dancing (zumba / freestyle)", "aerobics", "soccer", "stair climbing",
        "marching in place", "agility ladder drills"
    ]

    static func insertIfNeeded(into context: ModelContext) throws {
        try migrateRegistry(in: context)
        // Bump this key when bundled exercises or media need another backfill.
        let exerciseSeed = "exercises.v1"
        let needsExercises = try !LibrarySeed.contains(exerciseSeed, in: context)
        if !needsExercises, try LibrarySeed.contains("templates.v1", in: context) {
            return
        }

        let exercises: [(name: String, muscle: String, equipment: String, instructions: String, videoId: String, imageURL: String)] = [
            (
                "Barbell Back Squat",
                "Quadriceps",
                "Barbell",
                "Stand with the barbell across your upper back. Feet shoulder-width apart. Bend your knees and hips to lower until your thighs are parallel to the floor, then drive back up.",
                "ultWKEGEagU",
                "https://images.unsplash.com/photo-1574680096145-d05b474e2155?w=800"
            ),
            (
                "Bench Press",
                "Chest",
                "Barbell",
                "Lie flat on a bench. Grip the bar just wider than shoulder-width. Lower the bar to your chest with control, then press it back to the start.",
                "SCVCLChPQFY",
                "https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=800"
            ),
            (
                "Deadlift",
                "Hamstrings",
                "Barbell",
                "Stand with the bar over your mid-foot. Hinge at the hips, grip the bar, brace your core, and drive through your heels to lift the bar to hip level.",
                "op9kVnSso6Q",
                "https://images.unsplash.com/photo-1517836357463-d25dfeac3438?w=800"
            ),
            (
                "Pull-Up",
                "Back",
                "Bodyweight",
                "Hang from a bar with an overhand grip. Pull your chin above the bar by driving your elbows down and back, then lower with control.",
                "eGo4IYlbE5g",
                "https://images.unsplash.com/photo-1598971639058-fab3c3109a00?w=800"
            ),
            (
                "Overhead Press",
                "Shoulders",
                "Barbell",
                "Stand holding the bar at shoulder height. Press the bar overhead until your arms are fully extended, keeping your core tight.",
                "2yjwXTZQDDI",
                "https://images.unsplash.com/photo-1532029837206-abbe2b7620e3?w=800"
            ),
            (
                "Dumbbell Row",
                "Back",
                "Dumbbell",
                "Brace one hand and knee on a bench. Hold a dumbbell in the other hand, elbow close to the body, and row the weight to your hip.",
                "roCP2WCbZl4",
                "https://images.unsplash.com/photo-1581009137042-c552e485697a?w=800"
            ),
            (
                "Romanian Deadlift",
                "Hamstrings",
                "Barbell",
                "Hold the bar at hip level. Push your hips back while lowering the bar down your legs, keeping your back flat, then drive your hips forward to return.",
                "JCXUYuzwNrM",
                "https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"
            ),
            (
                "Incline Dumbbell Press",
                "Chest",
                "Dumbbell",
                "Set a bench to 30–45°. Press dumbbells from shoulder height until your arms are extended, then lower slowly.",
                "8iPEnn-ltC8",
                "https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?w=800"
            ),
            (
                "Tricep Pushdown",
                "Triceps",
                "Cable",
                "Stand at a cable machine with a rope or bar. Keep your elbows pinned to your sides, press the cable down until your arms are straight, then return slowly.",
                "2-LAMcpzODU",
                "https://images.unsplash.com/photo-1574680178050-55c6a6a96e0a?w=800"
            ),
            (
                "Barbell Curl",
                "Biceps",
                "Barbell",
                "Stand holding a barbell with an underhand grip. Curl the bar to shoulder height by contracting your biceps, then lower with control.",
                "kwG2ipFRgfo",
                "https://images.unsplash.com/photo-1583454110551-21f2fa2afe61?w=800"
            ),
            // --- Additional exercises ---
            ("Incline Bench Press", "Chest", "Barbell/Dumbbell", "Press on an incline bench to target upper chest. Use a barbell or dumbbells for 3 sets of 8-12 reps.", "8iPEnn-ltC8", "https://images.unsplash.com/photo-1597452485669-2c7bb5fef90d?w=800"),
            ("Decline Bench Press", "Chest", "Barbell/Dumbbell", "Press on a decline bench to target lower chest. Use controlled reps.", "LfyQBUKR8SE", "https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?w=800"),
            ("Cable Fly", "Chest", "Cable", "Stand between two cable stacks and bring handles together in front of your chest, keeping a slight bend in the elbows.", "JUDTGZh4rhg", "https://images.unsplash.com/photo-1598575468023-85b93d837b41?w=800"),
            ("Push-ups", "Chest", "Bodyweight", "Hands slightly wider than shoulder-width; lower chest to the floor and press back up.", "UIcct-7b6oE", "https://images.unsplash.com/photo-1598971639058-fab3c3109a00?w=800"),
            ("Pec Deck Machine", "Chest", "Machine", "Sit upright and bring machine arms together, focusing on chest contraction.", "3jYo5cMU3d4", "https://images.unsplash.com/photo-1596357395104-ba989e72b5ec?w=800"),
            ("Pull-ups", "Back", "Bodyweight", "Use an overhand grip and pull your chin over the bar; lower slowly.", "eGo4IYlbE5g", "https://images.unsplash.com/photo-1598971639058-fab3c3109a00?w=800"),
            ("Bent Over Row", "Back", "Barbell", "Hinge at hips, keep back flat, row the barbell to your lower chest/upper abs.", "FWJR5Ve8bnQ", "https://images.unsplash.com/photo-1603287681836-b174ce5074c2?w=800"),
            ("Seated Cable Row", "Back", "Cable", "Sit and pull the handle to your abdomen while squeezing shoulder blades together.", "UCXxvVItLoM", "https://images.unsplash.com/photo-1534368786749-b63e05c92717?w=800"),
            ("T-Bar Row", "Back", "Barbell/Machine", "Row with a neutral grip using a T-bar station, focusing on mid-back contraction.", "TyLoy3n_a10", "https://images.unsplash.com/photo-1526506118085-60ce8714f8c5?w=800"),
            ("One-arm Dumbbell Row", "Back", "Dumbbell", "Support one knee and hand on a bench; row a dumbbell to your hip with the other hand.", "roCP6wCXPqo", "https://images.unsplash.com/photo-1581009137042-c552e485697a?w=800"),
            ("Hyperextensions", "Back", "Bodyweight/Machine", "Use a hyperextension bench to extend and flex the lower back with control.", "k6LyPhGRV-o", "https://images.unsplash.com/photo-1544033527-b192f19eb40b?w=800"),
            ("Arnold Press", "Shoulders", "Dumbbell", "Rotate dumbbells from palm-facing-you at chin to palms-forward overhead for full shoulder activation.", "Tux8PGVa9wQ", "https://images.unsplash.com/photo-1532029837206-abbe2b7620e3?w=800"),
            ("Rear Delt Fly", "Shoulders", "Dumbbell/Machine", "Bend over and raise arms out to the side focusing on rear delts.", "KoRDmXocJII", "https://images.unsplash.com/photo-1541534741688-6078c6bfb5c5?w=800"),
            ("Face Pull", "Shoulders", "Cable", "Pull rope toward upper chest with elbows high to work rear delts and external rotators.", "0Po47vvj9g4", "https://images.unsplash.com/photo-1598575468023-85b93d837b41?w=800"),
            ("Upright Row", "Shoulders", "Barbell/Dumbbell", "Lift barbell or dumbbells to chest height with hands close together to target traps and shoulders.", "amCU-ziHITM", "https://images.unsplash.com/photo-1583454110551-21f2fa2afe61?w=800"),
            ("Dumbbell Curl", "Biceps", "Dumbbell", "Curl dumbbells with controlled motion; can be alternating or both at once.", "XE_pHwbst04", "https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?w=800"),
            ("Concentration Curl", "Biceps", "Dumbbell", "Seated single-arm curl focused on peak contraction with elbow braced on inner thigh.", "0AUGkch3tzc", "https://images.unsplash.com/photo-1583454110551-21f2fa2afe61?w=800"),
            ("Preacher Curl", "Biceps", "Barbell/Dumbbell", "Use a preacher bench to isolate the biceps and prevent swinging.", "vngli9UR6Hw", "https://images.unsplash.com/photo-1581009137042-c552e485697a?w=800"),
            ("Cable Curl", "Biceps", "Cable", "Use a cable machine for constant tension throughout the curl.", "NFzTWp2qpiE", "https://images.unsplash.com/photo-1598575468023-85b93d837b41?w=800"),
            ("Incline Dumbbell Curl", "Biceps", "Dumbbell", "Curl on an incline bench to increase stretch on the long head of the biceps.", "DCe8f6vMe9A", "https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?w=800"),
            ("Skull Crushers", "Triceps", "Barbell/Dumbbell", "Lie on a bench and lower the weight toward your forehead by bending at the elbows, then extend back up.", "S0fmDR60X-o", "https://images.unsplash.com/photo-1574680178050-55c6a6a96e0a?w=800"),
            ("Overhead Triceps Extension", "Triceps", "Dumbbell/Cable", "Extend weight overhead with elbows pointed forward to target long head of triceps.", "Fwl0T1_giQ0", "https://images.unsplash.com/photo-1574680096145-d05b474e2155?w=800"),
            ("Close-Grip Bench Press", "Triceps", "Barbell", "Use a narrower grip on bench press to emphasize triceps.", "vEUyEOVn3yM", "https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=800"),
            ("Kickbacks", "Triceps", "Dumbbell/Cable", "Hinge at hips and extend elbow to drive weight back, isolating triceps.", "6SS6K3lAwZ8", "https://images.unsplash.com/photo-1581009137042-c552e485697a?w=800"),
            ("Squats", "Quads", "Barbell/Bodyweight", "Squat with a full range of motion to load the quads and glutes. Keep chest up and knees tracking toes.", "ultWKEGEagU", "https://images.unsplash.com/photo-1574680096145-d05b474e2155?w=800"),
            ("Leg Extension", "Quads", "Machine", "Use leg extension machine to isolate quad muscles.", "swZQC689o9U", "https://images.unsplash.com/photo-1596357395104-ba989e72b5ec?w=800"),
            ("Bulgarian Split Squat", "Quads/Glutes", "Dumbbell/Bodyweight", "Rear foot elevated on a bench; squat down on front leg for unilateral strength.", "SkNsa3eBwLA", "https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800"),
            ("Good Mornings", "Hamstrings", "Barbell", "Hinge at the hips with a barbell on your back to stretch and strengthen hamstrings and lower back.", "f23vXjoG2e8", "https://images.unsplash.com/photo-1517836357463-d25dfeac3438?w=800"),
            ("Hip Thrust", "Glutes", "Barbell/Bodyweight", "Drive hips up from a seated position with shoulders on a bench to target glutes.", "xDmFkJxPzeM", "https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"),
            ("Glute Bridge", "Glutes", "Bodyweight/Barbell", "Lie on back and drive hips up, squeezing the glutes at the top.", "OUgsJ8-Vi0E", "https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"),
            ("Cable Kickbacks", "Glutes", "Cable", "Attach an ankle strap and kick leg back to target glutes.", "aN5L1aSmFzc", "https://images.unsplash.com/photo-1598575468023-85b93d837b41?w=800"),
            ("Standing Calf Raise", "Calves", "Machine/Bodyweight", "Raise heels up while standing to target the gastrocnemius.", "YMBKLiP_gSg", "https://images.unsplash.com/photo-1574680096145-d05b474e2155?w=800"),
            ("Seated Calf Raise", "Calves", "Machine", "Seated calf raises target the soleus muscle under seated resistance.", "BxfKOyI8sUg", "https://images.unsplash.com/photo-1596357395104-ba989e72b5ec?w=800"),
            ("Crunches", "Core", "Bodyweight", "Lie on your back and curl your chest toward your knees focusing on core contraction.", "MKmrqcoCZ-M", "https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"),
            ("Hanging Leg Raise", "Core", "Bodyweight", "Hang from a bar and raise legs toward chest to target lower abs.", "Pr1ieGZ5atk", "https://images.unsplash.com/photo-1598971639058-fab3c3109a00?w=800"),
            ("Mountain Climbers", "Core/Cardio", "Bodyweight", "Perform alternating knee drives toward chest in a plank position for core and cardio.", "cnyTQDSE884", "https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800"),
            ("Ab Wheel Rollout", "Core", "Bodyweight/Equipment", "Use an ab wheel to roll forward and back while keeping a braced core.", "rqiTPdK1c_I", "https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"),
            // --- Cardio machines ---
            ("Elliptical", "Cardio", "Cardio Machine", "Use an elliptical trainer for low-impact full-body cardio. Log duration and resistance level.", "MnIpbFsiIcw", "https://images.unsplash.com/photo-1540497077202-7c8a3999166f?w=800"),
            ("Rowing Machine", "Cardio", "Cardio Machine", "Use a rowing machine for a full-body cardio workout. Log duration and resistance level.", "4zWu1yuJ0_g", "https://images.unsplash.com/photo-1519505907962-0a6cb0167c73?w=800"),
            ("Stair Climber", "Cardio", "Cardio Machine", "Use a stair-climber for high-intensity lower body cardio. Log duration and resistance level.", "VCPp1DRoQ50", "https://images.unsplash.com/photo-1538805060514-97d9cc17730c?w=800"),
            ("Skipping Rope", "Cardio", "Bodyweight", "Jump rope for short high-intensity intervals.", "u3zgKRFc0qs", "https://images.unsplash.com/photo-1517836357463-d25dfeac3438?w=800"),
            ("Burpees", "Full Body", "Bodyweight", "A full-body conditioning move combining squat, plank, and jump for conditioning.", "dZgVxmf6jkA", "https://images.unsplash.com/photo-1599058917765-a780eda07a3e?w=800"),
            ("Kettlebell Swings", "Full Body", "Kettlebell", "Swing a kettlebell with hip hinge for power and posterior chain conditioning.", "YSxHifyI6s8", "https://images.unsplash.com/photo-1517344884509-a0c97ec11bcc?w=800"),
            ("Battle Ropes", "Full Body", "Ropes", "Use heavy ropes for conditioning waves and slams.", "a4vjV1LEHiE", "https://images.unsplash.com/photo-1520948013839-62020f374478?w=800"),
            ("Farmer's Walk", "Full Body", "Weights", "Carry heavy weights at your sides and walk for time or distance to train grip and conditioning.", "Fkzk_RqlYig", "https://images.unsplash.com/photo-1526506118085-60ce8714f8c5?w=800"),
            ("Box Jumps", "Plyometric", "Bodyweight", "Jump onto a sturdy box with soft landing to train power.", "hxldG9FX4j8", "https://images.unsplash.com/photo-1601422407692-ec4eeec1d9b3?w=800"),
            ("Sled Push", "Full Body", "Sled", "Push a loaded sled for short distance repeats to build strength and conditioning.", "aA5EGQjG1k4", "https://images.unsplash.com/photo-1526506118085-60ce8714f8c5?w=800"),
            // --- Day 1–5 template exercises ---
            ("Chest Fly", "Chest", "Dumbbell/Cable", "Lie on a flat bench with dumbbells or use cables. Open arms wide with a slight bend in elbows, then squeeze arms together over your chest.", "QENKPHhQVi4", "https://images.unsplash.com/photo-1571019614242-c5c5dee9f50b?w=800"),
            ("Dips", "Triceps", "Bodyweight", "Support yourself on parallel bars. Lower your body by bending elbows until your upper arms are parallel to the floor, then push back up.", "GcUDt7nxKTM", "https://images.unsplash.com/photo-1598971639058-fab3c3109a00?w=800"),
            ("Lat Pulldown", "Back", "Cable", "Sit at a lat pulldown machine and pull the bar down to your upper chest, squeezing your lats, then return slowly.", "SALxEARiMkw", "https://images.unsplash.com/photo-1534368786749-b63e05c92717?w=800"),
            ("Seated Row", "Back", "Cable", "Sit at a cable row station, pull the handle to your abdomen while squeezing shoulder blades together, then return with control.", "UCXxvVItLoM", "https://images.unsplash.com/photo-1534368786749-b63e05c92717?w=800"),
            ("Hammer Curl", "Biceps", "Dumbbell", "Hold dumbbells with a neutral (palms facing each other) grip and curl them to shoulder height, then lower with control.", "BRVDS6HVR9Q", "https://images.unsplash.com/photo-1581009146145-b5ef050c2e1e?w=800"),
            ("Treadmill (Cardio)", "Cardio", "Cardio Machine", "Walk, jog, or run on a treadmill for 20–30 minutes at a moderate-to-vigorous pace.", "9k2FYM93xWc", "https://images.unsplash.com/photo-1538805060514-97d9cc17730c?w=800"),
            ("Cycling (Cardio)", "Cardio", "Cardio Machine", "Cycle on a stationary bike for 10 minutes at moderate intensity.", "Ry7t3LDKC0M", "https://images.unsplash.com/photo-1540497077202-7c8a3999166f?w=800"),
            ("Plank", "Core", "Bodyweight", "Hold a forearm or straight-arm plank position, keeping your body in a straight line from head to heels.", "6LqqeBtFn9M", "https://images.unsplash.com/photo-1566241142559-40e1dab266c6?w=800"),
            ("Leg Raises", "Core", "Bodyweight", "Lie on your back and raise your legs to 90° without bending your knees, then lower slowly without touching the floor.", "Pr1ieGZ5atk", "https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"),
            ("Russian Twist", "Core", "Bodyweight", "Sit with knees bent and lean back slightly. Rotate your torso side to side, optionally holding a weight.", "wkD8rjdDKBY", "https://images.unsplash.com/photo-1544033527-b192f19eb40b?w=800"),
            ("Leg Press", "Quads", "Machine", "Sit in a leg press machine and push the platform away by extending your legs, then return with control.", "IZxyjW7MPJQ", "https://images.unsplash.com/photo-1596357395104-ba989e72b5ec?w=800"),
            ("Lunges", "Quads/Glutes", "Dumbbell/Bodyweight", "Step forward and lower your back knee toward the floor, keeping your front knee over your ankle, then push back up.", "QOVaHwm-Q6U", "https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800"),
            ("Leg Curl", "Hamstrings", "Machine", "Lie face down on a leg curl machine and curl your heels toward your glutes, then lower with control.", "1Tq3QdYUuHs", "https://images.unsplash.com/photo-1596357395104-ba989e72b5ec?w=800"),
            ("Calf Raises", "Calves", "Machine/Bodyweight", "Stand on a raised surface and raise your heels as high as possible, then lower below the platform level.", "BxfKOyI8sUg", "https://images.unsplash.com/photo-1574680096145-d05b474e2155?w=800"),
            ("Lateral Raise", "Shoulders", "Dumbbell", "Stand with dumbbells at your sides. Raise arms out to the sides until parallel with the floor, then lower slowly.", "3VcKaXpzqRo", "https://images.unsplash.com/photo-1532029837206-abbe2b7620e3?w=800"),
            ("Front Raise", "Shoulders", "Dumbbell", "Stand with dumbbells in front of your thighs. Raise one or both arms straight in front to shoulder height, then lower.", "gzDFmJCFrvY", "https://images.unsplash.com/photo-1541534741688-6078c6bfb5c5?w=800"),
            ("Shrugs", "Traps", "Barbell/Dumbbell", "Hold a barbell or dumbbells at your sides and shrug your shoulders straight up toward your ears, then lower.", "cJRVVxmytaM", "https://images.unsplash.com/photo-1583454110551-21f2fa2afe61?w=800"),
            ("Bicycle Crunch", "Core", "Bodyweight", "Lie on your back, bring opposite elbow to opposite knee in a pedaling motion while extending the other leg.", "9FGilxCbdz8", "https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800"),
            // --- Cardio / Plyometric / Sports ---
            ("Walking", "Cardio", "Bodyweight", "Walk at a normal or brisk pace for 20–45 minutes. Great for active recovery and steady-state fat burn.", "3Hobt4Pb4iA", "https://images.unsplash.com/photo-1476480862126-209bfaa8edc8?w=800"),
            ("Jogging", "Cardio", "Bodyweight", "Jog at a moderate pace for 15–30 minutes. Keep a conversational pace for aerobic conditioning.", "brFHyOtTwH4", "https://images.unsplash.com/photo-1552674605-db6ffd4facb5?w=800"),
            ("Running", "Cardio", "Bodyweight", "Run at a vigorous pace for 10–30 minutes to improve cardiovascular endurance and burn calories.", "_kGESn8ArrU", "https://images.unsplash.com/photo-1571008887538-b36bb32f4571?w=800"),
            ("Stationary Bike", "Cardio", "Cardio Machine", "Pedal on an upright or recumbent stationary bike at moderate-to-high intensity for 15–30 minutes.", "Ry7t3LDKC0M", "https://images.unsplash.com/photo-1540497077202-7c8a3999166f?w=800"),
            ("Jump Squats", "Plyometric", "Bodyweight", "Squat down and explode upward into a jump. Land softly and immediately go into the next rep for power and conditioning.", "XOTO2qWRy9U", "https://images.unsplash.com/photo-1599058917765-a780eda07a3e?w=800"),
            ("High Knees", "Cardio", "Bodyweight", "Run in place driving your knees up to hip level as fast as possible. Great for warm-ups and HIIT circuits.", "d9kQK5Ds0wo", "https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800"),
            ("Jump Lunges", "Plyometric", "Bodyweight", "Lunge forward, then jump and switch legs mid-air, landing in a lunge on the opposite side. Builds explosive leg power.", "QOVaHwm-Q6U", "https://images.unsplash.com/photo-1601422407692-ec4eeec1d9b3?w=800"),
            ("Sprint Intervals", "Cardio", "Bodyweight", "Alternate between all-out sprints (20–30 sec) and walking recovery (60 sec). Very effective for fat loss in less time.", "_kGESn8ArrU", "https://images.unsplash.com/photo-1571008887538-b36bb32f4571?w=800"),
            ("Swimming", "Cardio", "Bodyweight", "Swim laps using freestyle, backstroke, or breaststroke for a full-body, low-impact cardio workout.", "gh5-CbMSBLk", "https://images.unsplash.com/photo-1530549387789-4c1017266635?w=800"),
            ("Sled Pull", "Full Body", "Sled", "Attach a rope to a loaded sled and pull it toward you hand over hand, or walk backward while pulling. Builds total-body strength.", "aA5EGQjG1k4", "https://images.unsplash.com/photo-1526506118085-60ce8714f8c5?w=800"),
            ("Football (Soccer)", "Cardio/Sports", "Bodyweight", "Play football/soccer for an intense cardio session combining sprinting, agility, and endurance.", "ug7GIFXVq4s", "https://images.unsplash.com/photo-1574629810360-7efbbe195018?w=800"),
            ("Basketball", "Cardio/Sports", "Bodyweight", "Play basketball for a high-intensity workout involving jumping, sprinting, and lateral movement.", "wMBq3B5yqNA", "https://images.unsplash.com/photo-1546519638-68e109498ffc?w=800"),
            ("Badminton", "Cardio/Sports", "Bodyweight", "Play badminton for agility, reflexes, and moderate-intensity cardio with quick directional changes.", "0LKFsOLR7yU", "https://images.unsplash.com/photo-1626224583764-f87db24ac4ea?w=800"),
            ("Tennis", "Cardio/Sports", "Bodyweight", "Play tennis for a full-body cardio workout combining sprints, lateral movement, and upper-body power.", "B2ariSf-WJ4", "https://images.unsplash.com/photo-1554068865-24cecd4e34b8?w=800"),

            // --- New cardio exercises ---
            ("Brisk Walking", "Cardio", "Bodyweight", "Walk at a fast, purposeful pace (5–7 km/h) for 20–45 minutes. Elevates heart rate without impact stress — great for fat burn and daily activity goals.", "3Hobt4Pb4iA", "https://images.unsplash.com/photo-1476480862126-209bfaa8edc8?w=800"),
            ("Sprinting", "Cardio", "Bodyweight", "Run at maximum effort for 20–40 seconds, then rest. Repeat 6–10 rounds. Builds explosive power and burns calories efficiently through EPOC.", "_kGESn8ArrU", "https://images.unsplash.com/photo-1571008887538-b36bb32f4571?w=800"),
            ("Spin Cycling", "Cardio", "Cardio Machine", "Indoor cycling class or solo session on a spin bike. Adjust resistance to simulate climbs and sprints. High-intensity, joint-friendly cardio.", "Ry7t3LDKC0M", "https://images.unsplash.com/photo-1540497077202-7c8a3999166f?w=800"),
            ("Ski Erg", "Cardio", "Cardio Machine", "Stand facing the SkiErg and pull both handles down in a coordinated double-pole motion. Excellent full-body cardio engaging core, lats and triceps.", "4zWu1yuJ0_g", "https://images.unsplash.com/photo-1519505907962-0a6cb0167c73?w=800"),
            ("Jumping Jacks", "Cardio", "Bodyweight", "Start with feet together and arms at sides. Jump feet out while raising arms overhead, then jump back to start. Great warm-up and cardio finisher.", "d9kQK5Ds0wo", "https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800"),
            ("Butt Kicks", "Cardio", "Bodyweight", "Jog or run in place, kicking your heels up toward your glutes with each step. Warms up the hamstrings and elevates heart rate quickly.", "brFHyOtTwH4", "https://images.unsplash.com/photo-1552674605-db6ffd4facb5?w=800"),
            ("Jump Rope", "Cardio", "Jump Rope", "Skip continuously with a jump rope, keeping a steady rhythm. Progress to double-unders or alternating feet. Excellent for coordination and cardio endurance.", "u3zgKRFc0qs", "https://images.unsplash.com/photo-1517836357463-d25dfeac3438?w=800"),
            ("Skater Jumps", "Cardio", "Bodyweight", "Leap laterally from one foot to the other, mimicking a speed skater's stride. Land softly on the outside foot and swing arms for momentum. Builds lateral power and balance.", "XOTO2qWRy9U", "https://images.unsplash.com/photo-1599058917765-a780eda07a3e?w=800"),
            ("Plank Jacks", "Cardio", "Bodyweight", "Start in a high plank. Jump both feet out wide and back together like a horizontal jumping jack. Challenges core stability while raising heart rate.", "cnyTQDSE884", "https://images.unsplash.com/photo-1434682881908-b43d0467b798?w=800"),
            ("Cycling (Outdoor)", "Cardio", "Bicycle", "Ride a road or mountain bike outdoors. Maintain a steady cadence for endurance or push into harder efforts on hills. Low-impact and highly adjustable in intensity.", "Ry7t3LDKC0M", "https://images.unsplash.com/photo-1476445704028-a36e0c798192?w=800"),
            ("Hiking", "Cardio", "Bodyweight", "Walk on trails with varied elevation and terrain. A longer-duration, moderate-intensity cardio activity that also strengthens legs and improves balance.", "3Hobt4Pb4iA", "https://images.unsplash.com/photo-1551632811-561732d1e306?w=800"),
            ("Trail Running", "Cardio", "Bodyweight", "Run on unpaved trails with hills and uneven ground. More demanding than road running — improves proprioception, leg strength and cardiovascular endurance.", "_kGESn8ArrU", "https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=800"),
            ("Rowing (Water)", "Cardio", "Boat/Oars", "Row a boat or sculling shell on open water. A full-body, low-impact cardio activity working legs, back, and arms through a powerful drive and controlled recovery.", "4zWu1yuJ0_g", "https://images.unsplash.com/photo-1530549387789-4c1017266635?w=800"),
            ("Kayaking", "Cardio", "Kayak/Paddle", "Paddle a kayak through water using a double-bladed paddle. Engages shoulders, core and back. Great aerobic activity with time on the water.", "gh5-CbMSBLk", "https://images.unsplash.com/photo-1530549387789-4c1017266635?w=800"),
            ("Dancing (Zumba / Freestyle)", "Cardio", "Bodyweight", "Dance continuously to music — Zumba, freestyle or any style. Fun, sustained cardio that improves coordination and mood. Duration and intensity vary with the music.", "d9kQK5Ds0wo", "https://images.unsplash.com/photo-1547153760-18fc86324498?w=800"),
            ("Aerobics", "Cardio", "Bodyweight", "Follow a structured aerobics routine combining stepping, jumping and arm movements to music. Classic cardio format targeting endurance and calorie burn.", "cnyTQDSE884", "https://images.unsplash.com/photo-1518611012118-696072aa579a?w=800"),
            ("Stair Climbing", "Cardio", "Bodyweight", "Climb actual stairs or bleachers repeatedly for time. Excellent lower-body cardio that targets glutes, quads and calves while elevating heart rate significantly.", "VCPp1DRoQ50", "https://images.unsplash.com/photo-1538805060514-97d9cc17730c?w=800"),
            ("Marching in Place", "Cardio", "Bodyweight", "Lift knees alternately to hip height while swinging arms, marching on the spot. Low-impact option suitable for warm-ups, recovery cardio or limited spaces.", "d9kQK5Ds0wo", "https://images.unsplash.com/photo-1476480862126-209bfaa8edc8?w=800"),
            ("Seated Leg Curl", "Hamstrings", "Machine", "Keep your hips against the seat and curl the pad down under control.", "", ""),
            ("Lying Leg Curl", "Hamstrings", "Machine", "Lie face down and curl your heels toward your glutes without lifting your hips.", "", ""),
            ("Hanging Knee Raise", "Core", "Pull-Up Bar", "Raise bent knees toward your chest without swinging.", "", ""),
            ("Stretching", "Flexibility", "Bodyweight", "Move gently through comfortable stretches and breathe steadily.", "", ""),
            ("Machine Chest Press", "Chest", "Machine", "Align the handles with your chest, press forward and slowly return.", "", ""),
            ("Assisted Dip", "Triceps", "Assisted Dip Machine", "Use the support pad and lower under control before pressing back up.", "", ""),
            ("Assisted Pull-Up", "Back", "Assisted Pull-Up Machine", "Use the support pad and pull your chest toward the bar, then lower slowly.", "", ""),
            ("Close-Grip Lat Pulldown", "Back", "Cable Machine", "Pull a narrow handle toward your upper chest with elbows close to your sides.", "", ""),
            ("Reverse Pec Deck Fly", "Shoulders", "Pec Deck Machine", "Face the pad and open your arms with a slight bend in your elbows.", "", ""),
            ("Hack Squat", "Quadriceps", "Hack Squat Machine", "Stand on the platform with your back against the pad. Bend your knees to lower the sled, then press through your feet to return.", "", ""),
            ("Cable Crunch", "Abs", "Cable Machine", "Kneel facing a high pulley with the rope beside your head. Curl your ribs toward your hips, then slowly straighten.", "", ""),
            ("Cable Lateral Raise", "Shoulders", "Cable Machine", "Stand sideways to a low pulley. Raise the handle out to the side to shoulder height, then lower slowly.", "", ""),
            ("Dumbbell Shoulder Press", "Shoulders", "Dumbbells", "Start with the dumbbells at shoulder level. Press overhead, then lower to the starting position.", "", ""),
            ("EZ Bar Curl", "Biceps", "EZ Bar", "Hold the angled grips with palms up. Keep your elbows near your sides as you curl the bar, then lower slowly.", "", ""),
            ("Nordic Hamstring Curl", "Hamstrings", "Ankle Anchor", "Kneel with ankles secured. Keep hips extended as you lean forward from the knees. Use your hands to catch yourself and assist the return.", "", ""),
            ("Weighted Pull-Up", "Back", "Pull-Up Bar and Dip Belt", "With a weight secured to your belt, pull until your chin clears the bar. Lower under control.", "", ""),
            ("Push Press", "Shoulders", "Barbell", "Hold the bar at your shoulders. Dip slightly at the knees, drive upward through your legs and press overhead. Lower to your shoulders.", "", ""),
            ("Agility Ladder Drills", "Cardio", "Agility Ladder", "Perform quick-feet patterns through a flat ladder on the ground — two-in, Ickey shuffle, lateral runs. Develops foot speed, coordination and cardiovascular fitness.", "dZgVxmf6jkA", "https://images.unsplash.com/photo-1601422407692-ec4eeec1d9b3?w=800")
        ]

        // Build a lookup so we can upsert instead of inserting duplicates.
        let existingExercises = try context.fetch(FetchDescriptor<Exercise>())
        var byName: [String: Exercise] = Dictionary(
            existingExercises.map { ($0.name.lowercased(), $0) },
            uniquingKeysWith: { first, second in first.isUserCreated ? second : first }
        )

        for ex in exercises where ExerciseRegistry.redirects[ex.name] == nil {
            let key = ex.name.lowercased()
            // Determine exercise type: cardio names set or muscle starts with "Cardio"
            let isCardio = cardioNames.contains(key) || ex.muscle.lowercased().hasPrefix("cardio")
            let exType: ExerciseType = isCardio ? .cardio : .strength

            let exercise: Exercise

            if let found = byName[key] {
                // Update core fields for seeded/default exercises, keep user-created data untouched.
                if !found.isUserCreated {
                    found.primaryMuscle = ex.muscle
                    found.equipment = ex.equipment
                    if !ex.instructions.isEmpty { found.instructions = ex.instructions }
                    // Backfill exercise type
                    found.exerciseType = exType
                }
                exercise = found
            } else {
                guard let raw = ExerciseRegistry.identifiers[ex.name], let stableID = UUID(uuidString: raw) else { throw CocoaError(.fileReadCorruptFile) }
                let created = Exercise(
                    id: stableID,
                    name: ex.name,
                    primaryMuscle: ex.muscle,
                    equipment: ex.equipment,
                    instructions: ex.instructions,
                    isUserCreated: false,
                    exerciseType: exType
                )
                context.insert(created)
                byName[key] = created
                exercise = created
            }

            // Ensure media entries exist without duplicating.
            if !ex.imageURL.isEmpty, ReviewedMedia.allows(ex.imageURL, for: ex.name) {
                let hasImage = exercise.media.contains { $0.type == .remoteImage && $0.value == ex.imageURL }
                if !hasImage {
                    let img = ExerciseMedia(type: .remoteImage, value: ex.imageURL, order: 0)
                    img.exercise = exercise
                    context.insert(img)
                }
            }

            if !ex.videoId.isEmpty, ReviewedMedia.allows(ex.videoId, for: ex.name) {
                let hasVideo = exercise.media.contains { $0.type == .youtubeVideo && $0.value == ex.videoId }
                if !hasVideo {
                    let vid = ExerciseMedia(type: .youtubeVideo, value: ex.videoId, order: 1)
                    vid.exercise = exercise
                    context.insert(vid)
                }
            }

            // Attach animated GIF demonstration
            if let gifFile = Self.exerciseGIFs[ex.name] {
                let gifURL = "https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/\(gifFile)"
                let hasGIF = exercise.media.contains { $0.type == .remoteImage && $0.value == gifURL }
                if !hasGIF, ReviewedMedia.allows(gifURL, for: ex.name) {
                    let gif = ExerciseMedia(type: .remoteImage, value: gifURL, order: 2)
                    gif.exercise = exercise
                    context.insert(gif)
                }
            }
        }

        if needsExercises { context.insert(LibrarySeed(exerciseSeed)) }
        guard try !LibrarySeed.contains("templates.v1", in: context) else {
            try context.save()
            return
        }
        context.insert(LibrarySeed("templates.v1"))
        let existingTemplates = try context.fetch(FetchDescriptor<WorkoutTemplate>())
        var templatesByTitle: [String: WorkoutTemplate] = Dictionary(existingTemplates.map { ($0.title.lowercased(), $0) }, uniquingKeysWith: { first, _ in first })

        func upsertTemplate(title: String, notes: String) -> WorkoutTemplate {
            let key = title.lowercased()
            if let t = templatesByTitle[key] {
                // An existing title can belong to a personal template. Leave it intact.
                return t
            }
            let t = WorkoutTemplate(title: title, notes: notes)
            if let raw = legacyIDs[title], let id = UUID(uuidString: raw) { t.id = id }
            context.insert(t)
            templatesByTitle[key] = t
            return t
        }

        let pushTemplate = upsertTemplate(title: "Push Day", notes: "Chest, shoulders, triceps")
        let pullTemplate = upsertTemplate(title: "Pull Day", notes: "Back, biceps")
        let legTemplate = upsertTemplate(title: "Leg Day", notes: "Quads, hamstrings")

        func ex(named n: String) -> Exercise? { byName[(ExerciseRegistry.redirects[n] ?? n).lowercased()] }

        func ensureItem(template: WorkoutTemplate, exerciseName: String, order: Int, sets: Int, reps: Int) {
            guard !existingTemplates.contains(where: { $0.id == template.id }), let exercise = ex(named: exerciseName) else { return }
            let exists = template.items.contains { $0.exercise?.id == exercise.id }
            if exists { return }
            // These legacy cardio prescriptions are in minutes. Holds are already in seconds.
            let time = exercise.tracking.supports("hold") ? reps : exercise.isCardio ? reps * 60 : nil
            let item = TemplateItem(order: order, defaultSets: sets, defaultReps: time == nil ? reps : 0)
            item.targetSeconds = time
            item.template = template
            item.exercise = exercise
            context.insert(item)
        }

        let pushItems: [(String, Int)] = [
            ("Bench Press", 0),
            ("Incline Dumbbell Press", 1),
            ("Overhead Press", 2),
            ("Tricep Pushdown", 3)
        ]
        for (name, order) in pushItems { ensureItem(template: pushTemplate, exerciseName: name, order: order, sets: 4, reps: 8) }

        let pullItems: [(String, Int)] = [
            ("Pull-Up", 0),
            ("Deadlift", 1),
            ("Dumbbell Row", 2),
            ("Barbell Curl", 3)
        ]
        for (name, order) in pullItems { ensureItem(template: pullTemplate, exerciseName: name, order: order, sets: 4, reps: 8) }

        let legItems: [(String, Int)] = [
            ("Barbell Back Squat", 0),
            ("Romanian Deadlift", 1)
        ]
        for (name, order) in legItems { ensureItem(template: legTemplate, exerciseName: name, order: order, sets: 4, reps: 8) }

        let day1 = upsertTemplate(title: "Day 1: Chest + Triceps", notes: "Chest and triceps focused workout")
        let day2 = upsertTemplate(title: "Day 2: Back + Biceps", notes: "Back and biceps focused workout")
        let day3 = upsertTemplate(title: "Day 3: Cardio + Core", notes: "Cardio and core session")
        let day4 = upsertTemplate(title: "Day 4: Legs", notes: "Leg-focused workout")
        let day5 = upsertTemplate(title: "Day 5: Shoulders + Core", notes: "Shoulders and core")

        ensureItem(template: day1, exerciseName: "Bench Press", order: 0, sets: 3, reps: 10)
        ensureItem(template: day1, exerciseName: "Incline Dumbbell Press", order: 1, sets: 3, reps: 10)
        ensureItem(template: day1, exerciseName: "Chest Fly", order: 2, sets: 3, reps: 12)
        ensureItem(template: day1, exerciseName: "Tricep Pushdown", order: 3, sets: 3, reps: 12)
        ensureItem(template: day1, exerciseName: "Dips", order: 4, sets: 3, reps: 8)

        ensureItem(template: day2, exerciseName: "Lat Pulldown", order: 0, sets: 3, reps: 10)
        ensureItem(template: day2, exerciseName: "Seated Row", order: 1, sets: 3, reps: 10)
        ensureItem(template: day2, exerciseName: "Deadlift", order: 2, sets: 3, reps: 8)
        ensureItem(template: day2, exerciseName: "Barbell Curl", order: 3, sets: 3, reps: 10)
        ensureItem(template: day2, exerciseName: "Hammer Curl", order: 4, sets: 3, reps: 12)

        ensureItem(template: day3, exerciseName: "Treadmill (Cardio)", order: 0, sets: 1, reps: 20)
        ensureItem(template: day3, exerciseName: "Cycling (Cardio)", order: 1, sets: 1, reps: 10)
        ensureItem(template: day3, exerciseName: "Plank", order: 2, sets: 3, reps: 30)
        ensureItem(template: day3, exerciseName: "Leg Raises", order: 3, sets: 3, reps: 12)
        ensureItem(template: day3, exerciseName: "Russian Twist", order: 4, sets: 3, reps: 20)

        ensureItem(template: day4, exerciseName: "Barbell Back Squat", order: 0, sets: 3, reps: 10)
        ensureItem(template: day4, exerciseName: "Leg Press", order: 1, sets: 3, reps: 12)
        ensureItem(template: day4, exerciseName: "Lunges", order: 2, sets: 3, reps: 10)
        ensureItem(template: day4, exerciseName: "Leg Curl", order: 3, sets: 3, reps: 12)
        ensureItem(template: day4, exerciseName: "Calf Raises", order: 4, sets: 3, reps: 15)

        ensureItem(template: day5, exerciseName: "Overhead Press", order: 0, sets: 3, reps: 10)
        ensureItem(template: day5, exerciseName: "Lateral Raise", order: 1, sets: 3, reps: 12)
        ensureItem(template: day5, exerciseName: "Front Raise", order: 2, sets: 3, reps: 12)
        ensureItem(template: day5, exerciseName: "Shrugs", order: 3, sets: 3, reps: 12)
        ensureItem(template: day5, exerciseName: "Bicycle Crunch", order: 4, sets: 3, reps: 20)
        ensureItem(template: day5, exerciseName: "Plank", order: 5, sets: 3, reps: 45)

        try context.save()
    }
}

extension SeedData {
    private static func migrateRegistry(in main: ModelContext) throws {
        let marker = "canonical.v2"
        let context = ModelContext(main.container)
        context.autosaveEnabled = false
        guard try !LibrarySeed.contains(marker, in: context) else { return }
        let library = try context.fetch(FetchDescriptor<Exercise>())
        let groups = Dictionary(grouping: library, by: \.name)
        var changes: [UUID: Exercise] = [:]
        for (alias, canonical) in ExerciseRegistry.redirects {
            guard let sources = groups[alias], sources.count == 1, let source = sources.first,
                  let targets = groups[canonical], targets.count == 1, let target = targets.first,
                  !source.isUserCreated, !target.isUserCreated, source.id != target.id,
                  source.exerciseType == target.exerciseType,
                  source.equipment == ExerciseRegistry.originalEquipment[alias],
                  target.equipment == ExerciseRegistry.originalEquipment[canonical] else { continue }
            source.redirectID = target.id
            changes[source.id] = target
        }
        try redirectReferences(changes, groups: groups, in: context)
        context.insert(LibrarySeed(marker))
        try context.save()
    }

    static func mergePersonal(_ source: Exercise, into target: Exercise, context: ModelContext) throws {
        guard source.isUserCreated, source.redirectID == nil, !target.isUserCreated, target.redirectID == nil,
              source.id != target.id, source.exerciseType == target.exerciseType,
              ExerciseRegistry.key(source.name) == ExerciseRegistry.key(target.name),
              ExerciseRegistry.equipmentKey(source.equipment) == ExerciseRegistry.equipmentKey(target.equipment) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        try LibraryWrite.save(in: context) {
            let groups = Dictionary(grouping: try context.fetch(FetchDescriptor<Exercise>()), by: \.name)
            source.redirectID = target.id
            try redirectReferences([source.id: target], groups: groups, in: context)
        }
    }

    private static func redirectReferences(_ changes: [UUID: Exercise], groups: [String: [Exercise]], in context: ModelContext) throws {
        if !changes.isEmpty {
            for entry in try context.fetch(FetchDescriptor<PlanExerciseEntry>()) {
                if let id = entry.exerciseID, let target = changes[id] {
                    entry.exerciseID = target.id
                } else if entry.exerciseID == nil, groups[entry.exerciseName]?.count == 1, let source = groups[entry.exerciseName]?.first, let target = changes[source.id] {
                    entry.exerciseID = target.id
                }
            }
            for item in try context.fetch(FetchDescriptor<TemplateItem>()) {
                if let id = item.exercise?.id, let target = changes[id] { item.exercise = target }
            }
            for item in try context.fetch(FetchDescriptor<SessionExercise>()) {
                if let id = item.exercise?.id, let target = changes[id] { item.exercise = target }
            }
            for record in try context.fetch(FetchDescriptor<PersonalRecord>()) {
                if let target = changes[record.exerciseId] { record.exerciseId = target.id }
            }
            for stat in try context.fetch(FetchDescriptor<WorkoutStats>()) {
                if let id = stat.exerciseId, let target = changes[id] { stat.exerciseId = target.id }
            }
        }
    }

    static func seedPlansIfNeeded(in modelContext: ModelContext) throws {
        try BundledLibrary.install(in: modelContext, plansOnly: true)
        guard try !LibrarySeed.contains("plans.v1", in: modelContext) else { return }
        let context = ModelContext(modelContext.container)
        let allPlans = try context.fetch(FetchDescriptor<WorkoutPlan>())
        let bundledIDs = Set(BundledLibrary.shared?.plans.map(\.id) ?? [])
        if !allPlans.contains(where: { $0.isDefaultPlan && !bundledIDs.contains($0.id) }) {
            let library = try context.fetch(FetchDescriptor<Exercise>())
            let names = Dictionary(grouping: library.filter { !$0.isUserCreated && $0.redirectID == nil }) { ExerciseRegistry.key($0.name) }
            for plan in DefaultPlansBuilder.allDefaultPlans() {
                if let raw = legacyIDs[plan.title], let id = UUID(uuidString: raw) { plan.id = id }
                for entry in plan.weeks.flatMap(\.days).flatMap(\.exercises) {
                    if let hits = names[ExerciseRegistry.key(entry.exerciseName)], hits.count == 1 {
                        entry.exerciseID = hits.first?.id
                    }
                }
                context.insert(plan)
            }
        } else if !allPlans.contains(where: { $0.isDefaultPlan && $0.title == DefaultPlansBuilder.phaseThreeTitle }) {
            let plan = DefaultPlansBuilder.phaseThree()
            if let raw = legacyIDs[plan.title], let id = UUID(uuidString: raw) { plan.id = id }
            context.insert(plan)
        }
        context.insert(LibrarySeed("plans.v1"))
        try context.save()
    }
}
