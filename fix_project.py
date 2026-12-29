#!/usr/bin/env python3
"""
Adds missing Swift files to GYM.xcodeproj/project.pbxproj
"""
import re
import uuid

pbxproj_path = "GYM.xcodeproj/project.pbxproj"

with open(pbxproj_path, 'r') as f:
    content = f.read()

# Files to add: (filename, group_identifier, relative_path_in_group)
# group_identifier matches the 'path = X' in PBXGroup
missing_files = [
    # filename, group path name, xcode_group_id_hint
    ("AppError.swift",               "Helpers",       "A5EE3A5A89754AD89D563B8A"),
    ("AppLogger.swift",              "Helpers",       "A5EE3A5A89754AD89D563B8A"),
    ("CachedAsyncImage.swift",       "Helpers",       "A5EE3A5A89754AD89D563B8A"),
    ("HealthKitManager.swift",       "Helpers",       "A5EE3A5A89754AD89D563B8A"),
    ("RenphoHealthManager.swift",    "Helpers",       "A5EE3A5A89754AD89D563B8A"),
    ("UserSettings.swift",           "Helpers",       "A5EE3A5A89754AD89D563B8A"),
    ("WatchConnectivityManager.swift","Helpers",      "A5EE3A5A89754AD89D563B8A"),
    ("WorkoutDataExporter.swift",    "Helpers",       "A5EE3A5A89754AD89D563B8A"),
    ("AttendanceRecord.swift",       "Models",        "20564F6E1A184D47AAB4E6CA"),
    ("PersonalRecord.swift",         "Models",        "20564F6E1A184D47AAB4E6CA"),
    ("ExercisesViewModel.swift",     "ViewModels",    None),
    ("AdvancedAnalyticsView.swift",  "Views",         None),
    ("AttendanceCalendarView.swift", "Views",         None),
    ("ExerciseStatsView.swift",      "Exercises",     None),
    ("EditCompletedSessionView.swift","History",      None),
    ("RestTimerView.swift",          "Session",       None),
]

# Generate new UUIDs for file refs and build files
def gen_uuid():
    return uuid.uuid4().hex[:24].upper()

additions_fileref = []
additions_buildfile = []
group_children = {}  # group_id -> list of (fileref_id, filename)
sources_additions = []

for filename, group_name, group_id in missing_files:
    if filename in content:
        print(f"✅ Already present: {filename}")
        continue

    fref_id = gen_uuid()
    bfile_id = gen_uuid()

    additions_fileref.append(
        f'        {fref_id} /* {filename} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {filename}; sourceTree = "<group>"; }};'
    )
    additions_buildfile.append(
        f'        {bfile_id} /* {filename} in Sources */ = {{isa = PBXBuildFile; fileRef = {fref_id} /* {filename} */; }};'
    )
    sources_additions.append(
        f'                {bfile_id} /* {filename} in Sources */,'
    )

    if group_id:
        if group_id not in group_children:
            group_children[group_id] = []
        group_children[group_id].append((fref_id, filename))
    else:
        # Find the group by path name
        # We'll do pattern matching later
        group_children.setdefault(f"__name__{group_name}", []).append((fref_id, filename))

    print(f"➕ Adding: {filename} (fileref={fref_id}, buildfile={bfile_id})")

# --- Insert PBXBuildFile entries ---
build_file_anchor = "/* End PBXBuildFile section */"
new_build_entries = "\n".join(additions_buildfile)
content = content.replace(build_file_anchor, new_build_entries + "\n" + build_file_anchor)

# --- Insert PBXFileReference entries ---
fileref_anchor = "/* End PBXFileReference section */"
new_fileref_entries = "\n".join(additions_fileref)
content = content.replace(fileref_anchor, new_fileref_entries + "\n" + fileref_anchor)

# --- Insert into PBXSourcesBuildPhase ---
sources_anchor = "                A56A15443835485099E4D942 /* SeedData.swift in Sources */,"
new_sources = "\n".join(sources_additions)
content = content.replace(sources_anchor, sources_anchor + "\n" + new_sources)

# --- Insert into known PBXGroups by ID ---
for group_id, file_entries in group_children.items():
    if group_id.startswith("__name__"):
        group_name = group_id.replace("__name__", "")
        # Find group by path = GroupName
        pattern = rf'(path = {re.escape(group_name)};[\s\S]*?children = \()([\s\S]*?)(\);)'
        new_children_entries = "\n".join([f'                {fref_id} /* {fname} */,' for fref_id, fname in file_entries])
        def add_to_group(m):
            return m.group(0).replace(
                m.group(2),
                m.group(2) + new_children_entries + "\n"
            )
        content = re.sub(pattern, add_to_group, content, count=1)
    else:
        # Find group by UUID
        pattern = rf'({re.escape(group_id)} /\*.*?\*/.*?children = \()([\s\S]*?)(\);[\s\S]*?path = )'
        new_children_entries = "\n".join([f'                {fref_id} /* {fname} */,' for fref_id, fname in file_entries])
        def add_to_group2(m):
            return m.group(1) + m.group(2) + new_children_entries + "\n            " + m.group(3)
        content = re.sub(pattern, add_to_group2, content, count=1)

# --- Handle ViewModels group (may not exist) ---
# Check if ViewModels group already exists
if "ViewModels" not in content and "__name__ViewModels" in str(group_children):
    # Need to create the group or add to the main GYM group
    pass  # Will handle via Sources phase addition only

with open(pbxproj_path, 'w') as f:
    f.write(content)

print("\n✅ Done! project.pbxproj updated.")
