#!/usr/bin/env python3
import os
import re

pbxproj_path = "GYM.xcodeproj/project.pbxproj"

# Read the project file
with open(pbxproj_path, 'r') as f:
    content = f.read()

# Files to add
new_files = [
    "HealthKitManager.swift",
    "WatchConnectivityManager.swift",
    "RenphoHealthManager.swift",
    "AttendanceRecord.swift",
    "AttendanceCalendarView.swift",
    "AdvancedAnalyticsView.swift"
]

# Check if files are already in the project
for file in new_files:
    if file in content:
        print(f"✅ {file} is already in the project")
    else:
        print(f"❌ {file} is NOT in the project")

