#!/usr/bin/env python3
"""
Download exercise images from free-exercise-db and create animated GIFs
by combining the two position images (start/end) into a looping animation.
Then output a mapping of exercise name -> GIF filename.
"""

import json
import os
import ssl
import subprocess
import sys
import urllib.request
from difflib import SequenceMatcher
from PIL import Image

# Workaround for macOS SSL certificate issues
ssl._create_default_https_context = ssl._create_unverified_context

# ─── Configuration ───────────────────────────────────────────────────────────
BASE_URL = "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/"
DB_URL = "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json"
OUTPUT_DIR = os.path.join(os.path.dirname(__file__), "exercise_gifs")

# Exercises from SeedData.swift (unique names only)
APP_EXERCISES = [
    "Barbell Back Squat",
    "Bench Press",
    "Deadlift",
    "Pull-Up",
    "Overhead Press",
    "Dumbbell Row",
    "Romanian Deadlift",
    "Incline Dumbbell Press",
    "Tricep Pushdown",
    "Barbell Curl",
    "Incline Bench Press",
    "Decline Bench Press",
    "Cable Fly",
    "Push-ups",
    "Pec Deck Machine",
    "Pull-ups",
    "Bent Over Row",
    "Seated Cable Row",
    "T-Bar Row",
    "One-arm Dumbbell Row",
    "Hyperextensions",
    "Arnold Press",
    "Rear Delt Fly",
    "Face Pull",
    "Upright Row",
    "Dumbbell Curl",
    "Concentration Curl",
    "Preacher Curl",
    "Cable Curl",
    "Incline Dumbbell Curl",
    "Skull Crushers",
    "Overhead Triceps Extension",
    "Close-Grip Bench Press",
    "Kickbacks",
    "Squats",
    "Leg Extension",
    "Bulgarian Split Squat",
    "Good Mornings",
    "Hip Thrust",
    "Glute Bridge",
    "Cable Kickbacks",
    "Standing Calf Raise",
    "Seated Calf Raise",
    "Crunches",
    "Hanging Leg Raise",
    "Mountain Climbers",
    "Ab Wheel Rollout",
    "Elliptical",
    "Rowing Machine",
    "Stair Climber",
    "Skipping Rope",
    "Burpees",
    "Kettlebell Swings",
    "Battle Ropes",
    "Farmer's Walk",
    "Box Jumps",
    "Sled Push",
    "Chest Fly",
    "Dips",
    "Lat Pulldown",
    "Seated Row",
    "Hammer Curl",
    "Treadmill (Cardio)",
    "Cycling (Cardio)",
    "Plank",
    "Leg Raises",
    "Russian Twist",
    "Leg Press",
    "Lunges",
    "Leg Curl",
    "Calf Raises",
    "Lateral Raise",
    "Front Raise",
    "Shrugs",
    "Bicycle Crunch",
    "Walking",
    "Jogging",
    "Running",
    "Stationary Bike",
    "Jump Squats",
    "High Knees",
    "Jump Lunges",
    "Sprint Intervals",
    "Swimming",
    "Sled Pull",
    "Football (Soccer)",
    "Basketball",
    "Badminton",
    "Tennis",
    "Brisk Walking",
    "Sprinting",
    "Spin Cycling",
    "Ski Erg",
    "Jumping Jacks",
    "Butt Kicks",
    "Jump Rope",
    "Skater Jumps",
    "Plank Jacks",
    "Cycling (Outdoor)",
    "Hiking",
    "Trail Running",
    "Rowing (Water)",
    "Kayaking",
    "Dancing (Zumba / Freestyle)",
    "Aerobics",
    "Stair Climbing",
    "Marching in Place",
    "Agility Ladder Drills",
]

# Manual overrides: app exercise name -> free-exercise-db ID
MANUAL_MAP = {
    "Barbell Back Squat": "Barbell_Full_Squat",
    "Bench Press": "Barbell_Bench_Press_-_Medium_Grip",
    "Deadlift": "Barbell_Deadlift",
    "Pull-Up": "Pullups",
    "Pull-ups": "Pullups",
    "Overhead Press": "Standing_Military_Press",
    "Dumbbell Row": "Dumbbell_One-Arm_Row_(Supported)",
    "Romanian Deadlift": "Romanian_Deadlift_With_Dumbbells",
    "Incline Dumbbell Press": "Incline_Dumbbell_Press",
    "Tricep Pushdown": "Triceps_Pushdown",
    "Barbell Curl": "Barbell_Curl",
    "Incline Bench Press": "Barbell_Incline_Bench_Press_-_Medium_Grip",
    "Decline Bench Press": "Decline_Barbell_Bench_Press",
    "Cable Fly": "Cable_Crossover",
    "Push-ups": "Pushups",
    "Pec Deck Machine": "Butterfly",
    "Bent Over Row": "Bent_Over_Barbell_Row",
    "Seated Cable Row": "Seated_Cable_Rows",
    "T-Bar Row": "T-Bar_Row_with_Handle",
    "One-arm Dumbbell Row": "One-Arm_Dumbbell_Row",
    "Hyperextensions": "Hyperextensions_(Back_Extensions)",
    "Arnold Press": "Arnold_Dumbbell_Press",
    "Rear Delt Fly": "Seated_Bent-Over_Rear_Delt_Raise",
    "Face Pull": "Face_Pull",
    "Upright Row": "Upright_Barbell_Row",
    "Dumbbell Curl": "Dumbbell_Bicep_Curl",
    "Concentration Curl": "Concentration_Curls",
    "Preacher Curl": "Preacher_Curl",
    "Cable Curl": "Cable_Hammer_Curls_-_Rope_Attachment",
    "Incline Dumbbell Curl": "Incline_Dumbbell_Curl",
    "Skull Crushers": "Lying_Triceps_Press",
    "Overhead Triceps Extension": "Standing_Dumbbell_Triceps_Extension",
    "Close-Grip Bench Press": "Close-Grip_Barbell_Bench_Press",
    "Kickbacks": "Tricep_Dumbbell_Kickback",
    "Squats": "Barbell_Squat",
    "Leg Extension": "Leg_Extensions",
    "Bulgarian Split Squat": "Single_Leg_Push-off",
    "Good Mornings": "Good_Morning",
    "Hip Thrust": "Barbell_Hip_Thrust",
    "Glute Bridge": "Barbell_Glute_Bridge",
    "Cable Kickbacks": "Glute_Kickback",
    "Standing Calf Raise": "Standing_Calf_Raises",
    "Seated Calf Raise": "Seated_Calf_Raise",
    "Crunches": "Crunches",
    "Hanging Leg Raise": "Hanging_Leg_Raise",
    "Mountain Climbers": "Mountain_Climbers",
    "Ab Wheel Rollout": "Ab_Roller",
    "Burpees": "Burpee",
    "Kettlebell Swings": "One-Arm_Kettlebell_Swings",
    "Farmer's Walk": "Farmer's_Walk",
    "Box Jumps": "Front_Box_Jump",
    "Chest Fly": "Dumbbell_Flyes",
    "Dips": "Dips_-_Chest_Version",
    "Lat Pulldown": "Wide-Grip_Lat_Pulldown",
    "Seated Row": "Seated_Cable_Rows",
    "Hammer Curl": "Hammer_Curls",
    "Plank": "Plank",
    "Leg Raises": "Flat_Bench_Lying_Leg_Raise",
    "Russian Twist": "Russian_Twist",
    "Leg Press": "Leg_Press",
    "Lunges": "Dumbbell_Lunges",
    "Leg Curl": "Seated_Leg_Curl",
    "Calf Raises": "Standing_Calf_Raises",
    "Lateral Raise": "Side_Lateral_Raise",
    "Front Raise": "Front_Dumbbell_Raise",
    "Shrugs": "Barbell_Shrug",
    "Bicycle Crunch": "Air_Bike",
    "Jump Squats": "Freehand_Jump_Squat",
    "Jumping Jacks": "Jumping_Jacks",
    "Jump Rope": "Rope_Jumping",
    "Skipping Rope": "Rope_Jumping",
}


def download_file(url, dest):
    """Download a file from url to dest path using curl."""
    try:
        result = subprocess.run(
            ["curl", "-ksSL", "-o", dest, url],
            capture_output=True, text=True, timeout=30
        )
        if result.returncode == 0 and os.path.exists(dest) and os.path.getsize(dest) > 0:
            return True
        print(f"  ⚠ Download failed: {url} -> {result.stderr}")
        return False
    except Exception as e:
        print(f"  ⚠ Download failed: {url} -> {e}")
        return False


def create_animated_gif(img0_path, img1_path, output_path, duration=700):
    """Create an animated GIF from two images, looping between them."""
    try:
        img0 = Image.open(img0_path).convert("RGBA")
        img1 = Image.open(img1_path).convert("RGBA")

        # Resize to same dimensions
        size = (400, 400)
        img0 = img0.resize(size, Image.LANCZOS)
        img1 = img1.resize(size, Image.LANCZOS)

        # Convert to palette mode for GIF
        img0_p = img0.convert("P", palette=Image.ADAPTIVE, colors=256)
        img1_p = img1.convert("P", palette=Image.ADAPTIVE, colors=256)

        img0_p.save(
            output_path,
            save_all=True,
            append_images=[img1_p],
            duration=duration,
            loop=0,
            optimize=True,
        )
        return True
    except Exception as e:
        print(f"  ⚠ GIF creation failed: {e}")
        return False


def find_best_match(name, db_exercises):
    """Find the best matching exercise in the database."""
    name_lower = name.lower().strip()
    best_score = 0
    best_match = None

    for ex in db_exercises:
        db_name = ex["name"].lower().strip()
        score = SequenceMatcher(None, name_lower, db_name).ratio()
        if score > best_score:
            best_score = score
            best_match = ex
    return best_match, best_score


def main():
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    tmp_dir = os.path.join(OUTPUT_DIR, "_tmp")
    os.makedirs(tmp_dir, exist_ok=True)

    # Download exercise database
    print("📥 Downloading exercise database...")
    db_path = os.path.join(tmp_dir, "exercises.json")
    if not os.path.exists(db_path):
        download_file(DB_URL, db_path)

    with open(db_path) as f:
        db_exercises = json.load(f)

    print(f"📚 Loaded {len(db_exercises)} exercises from database")

    # Build lookup by ID
    db_by_id = {ex["id"]: ex for ex in db_exercises}

    results = {}  # app_name -> gif_filename
    success_count = 0
    skip_count = 0

    for app_name in APP_EXERCISES:
        safe_name = (
            app_name.replace(" ", "_")
            .replace("/", "_")
            .replace("(", "")
            .replace(")", "")
            .replace("'", "")
            .replace("-", "_")
        )
        gif_path = os.path.join(OUTPUT_DIR, f"{safe_name}.gif")

        # Skip if already generated
        if os.path.exists(gif_path):
            print(f"✅ Already exists: {safe_name}.gif")
            results[app_name] = f"{safe_name}.gif"
            success_count += 1
            continue

        # Try manual mapping first
        db_ex = None
        if app_name in MANUAL_MAP:
            db_ex = db_by_id.get(MANUAL_MAP[app_name])

        # Fuzzy match fallback
        if db_ex is None:
            match, score = find_best_match(app_name, db_exercises)
            if score >= 0.5:
                db_ex = match
                print(f"🔍 Fuzzy matched '{app_name}' -> '{match['name']}' (score: {score:.2f})")
            else:
                print(f"❌ No match for '{app_name}' (best score: {score:.2f})")
                skip_count += 1
                continue

        # Download the two images
        images = db_ex.get("images", [])
        if len(images) < 2:
            print(f"❌ Not enough images for '{app_name}' (has {len(images)})")
            skip_count += 1
            continue

        img0_url = BASE_URL + images[0]
        img1_url = BASE_URL + images[1]
        img0_path = os.path.join(tmp_dir, f"{safe_name}_0.jpg")
        img1_path = os.path.join(tmp_dir, f"{safe_name}_1.jpg")

        print(f"📥 Downloading images for: {app_name}")
        if not download_file(img0_url, img0_path) or not download_file(img1_url, img1_path):
            skip_count += 1
            continue

        # Create animated GIF
        print(f"🎬 Creating GIF: {safe_name}.gif")
        if create_animated_gif(img0_path, img1_path, gif_path):
            results[app_name] = f"{safe_name}.gif"
            success_count += 1
            print(f"✅ Created: {safe_name}.gif")
        else:
            skip_count += 1

    # Save mapping
    mapping_path = os.path.join(OUTPUT_DIR, "mapping.json")
    with open(mapping_path, "w") as f:
        json.dump(results, f, indent=2)

    print(f"\n{'='*60}")
    print(f"✅ Successfully created: {success_count} GIFs")
    print(f"❌ Skipped: {skip_count} exercises")
    print(f"📁 Output directory: {OUTPUT_DIR}")
    print(f"📄 Mapping saved to: {mapping_path}")


if __name__ == "__main__":
    main()
