#!/usr/bin/env python3
"""Add WorkoutPlan-related files to GYM.xcodeproj."""
import uuid
import re

def make_id():
    return uuid.uuid4().hex[:24].upper()

pbxproj_path = 'GYM.xcodeproj/project.pbxproj'

with open(pbxproj_path, 'r') as f:
    content = f.read()

# -----------------------------------------------------------------------
# Find UUIDs we need for insertion anchors
# -----------------------------------------------------------------------

# Find the group UUIDs for Models and Views subfolders
# We'll locate existing known files to find their parent groups

def find_group_for_file(content, filename):
    """Find the group UUID that contains a given filename."""
    # Find the fileRef UUID for the known file
    m = re.search(r'([A-F0-9]{24}) /\* ' + re.escape(filename) + r' \*/ = \{isa = PBXFileReference', content)
    if not m:
        return None
    frid = m.group(1)
    # Find which group has this frid in its children
    pattern = r'([A-F0-9]{24})\s*/\*.*?\*/\s*=\s*\{[^}]*?isa = PBXGroup[^}]*?children\s*=\s*\([^)]*?' + re.escape(frid)
    gm = re.search(pattern, content, re.DOTALL)
    if gm:
        return gm.group(1)
    return None

models_group = find_group_for_file(content, 'WorkoutSession.swift')
helpers_group = find_group_for_file(content, 'UserSettings.swift')

# Find Views group - look for a group that contains TodayView.swift's parent
# Actually let's find the "Views" group that contains subfolders
# We look for the group containing "Plans" subfolder by finding Views group

# Find Views group by looking for the group that has History/ or Templates/ as children
def find_views_group(content):
    """Find the Views group UUID."""
    # Find a known file in a Views subfolder and walk up
    m = re.search(r'([A-F0-9]{24}) /\* TodayView\.swift \*/ = \{isa = PBXFileReference', content)
    if not m:
        return None
    frid = m.group(1)
    # Find group containing frid - this is the Today subgroup
    today_group_match = re.search(
        r'([A-F0-9]{24})\s*/\*[^*]*Today[^*]*\*/\s*=\s*\{[^}]*isa = PBXGroup[^}]*children\s*=\s*\([^)]*?' + re.escape(frid),
        content, re.DOTALL
    )
    if not today_group_match:
        return None
    today_group_id = today_group_match.group(1)
    # Now find the group that contains today_group_id
    views_group_match = re.search(
        r'([A-F0-9]{24})\s*/\*[^*]*\*/\s*=\s*\{[^}]*isa = PBXGroup[^}]*children\s*=\s*\([^)]*?' + re.escape(today_group_id),
        content, re.DOTALL
    )
    if views_group_match:
        return views_group_match.group(1)
    return None

views_group = find_views_group(content)

print(f"Models group: {models_group}")
print(f"Helpers group: {helpers_group}")
print(f"Views group:  {views_group}")

if not models_group or not views_group:
    print("ERROR: Could not locate required groups. Trying fallback...")
    # Fallback: print all group UUIDs with their names
    for m in re.finditer(r'([A-F0-9]{24}) /\* (\w+) \*/ = \{[^}]*isa = PBXGroup', content):
        print(f"  Group: {m.group(1)} = {m.group(2)}")
    exit(1)

# -----------------------------------------------------------------------
# Define new files
# format: (build_file_id, file_ref_id, filename, group_uuid, is_new_group, group_name, parent_group)
# -----------------------------------------------------------------------

# Generate fresh IDs
WP_REF  = make_id(); WP_BF  = make_id()   # WorkoutPlan.swift
DP_REF  = make_id(); DP_BF  = make_id()   # DefaultPlansBuilder.swift
PG_REF  = make_id()                       # Plans group (folder)

WPV_REF = make_id(); WPV_BF = make_id()   # WorkoutPlansView.swift
PDV_REF = make_id(); PDV_BF = make_id()   # PlanDetailView.swift
PWDV_REF= make_id(); PWDV_BF= make_id()   # PlanWeekDetailView.swift
APHC_REF= make_id(); APHC_BF= make_id()   # ActivePlanHomeCard.swift
NPV_REF = make_id(); NPV_BF = make_id()   # NewPlanView.swift

model_files = [
    (WP_BF,   WP_REF,   'WorkoutPlan.swift'),
    (DP_BF,   DP_REF,   'DefaultPlansBuilder.swift'),
]

plans_view_files = [
    (WPV_BF,  WPV_REF,  'WorkoutPlansView.swift'),
    (PDV_BF,  PDV_REF,  'PlanDetailView.swift'),
    (PWDV_BF, PWDV_REF, 'PlanWeekDetailView.swift'),
    (APHC_BF, APHC_REF, 'ActivePlanHomeCard.swift'),
    (NPV_BF,  NPV_REF,  'NewPlanView.swift'),
]

all_build_file_entries = []
all_ref_entries = []
all_source_entries = []

# -----------------------------------------------------------------------
# Build PBXBuildFile entries
# -----------------------------------------------------------------------
for bfid, frid, fname in model_files + plans_view_files:
    if fname in content:
        print(f'SKIP {fname} (already in project)')
        continue
    all_build_file_entries.append(
        f'        {bfid} /* {fname} in Sources */ = {{isa = PBXBuildFile; fileRef = {frid} /* {fname} */; }};'
    )
    all_ref_entries.append(
        f'        {frid} /* {fname} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {fname}; sourceTree = "<group>"; }};'
    )
    all_source_entries.append(f'                {bfid} /* {fname} in Sources */,')

# -----------------------------------------------------------------------
# Insert PBXBuildFile section entries
# -----------------------------------------------------------------------
if all_build_file_entries:
    content = content.replace(
        '/* End PBXBuildFile section */',
        '\n'.join(all_build_file_entries) + '\n/* End PBXBuildFile section */'
    )

# -----------------------------------------------------------------------
# Insert PBXFileReference section entries
# -----------------------------------------------------------------------
if all_ref_entries:
    content = content.replace(
        '/* End PBXFileReference section */',
        '\n'.join(all_ref_entries) + '\n/* End PBXFileReference section */'
    )

# -----------------------------------------------------------------------
# Create Plans group (PBXGroup) containing the view files
# -----------------------------------------------------------------------
plans_children = '\n'.join(
    f'                {frid} /* {fname} */,'
    for _, frid, fname in plans_view_files
    if fname not in content.split('/* End PBXFileReference section */')[0]  # rough check
)

plans_group_entry = f"""        {PG_REF} /* Plans */ = {{
            isa = PBXGroup;
            children = (
{plans_children}
            );
            path = Plans;
            sourceTree = "<group>";
        }};"""

# Insert the Plans group before End PBXGroup section
content = content.replace(
    '/* End PBXGroup section */',
    plans_group_entry + '\n/* End PBXGroup section */'
)

# -----------------------------------------------------------------------
# Add Plans group ref to Views group children
# -----------------------------------------------------------------------
def insert_into_group_children(content, group_id, new_child_line):
    """Insert new_child_line into the children list of the group with group_id."""
    # Find the group definition
    idx = content.find(group_id + ' /*')
    if idx == -1:
        idx = content.find(group_id + ' =')
    if idx == -1:
        print(f'  ERROR: group {group_id} not found')
        return content
    ch_idx = content.find('children = (', idx)
    if ch_idx == -1:
        print(f'  ERROR: no children for {group_id}')
        return content
    close_idx = content.find('\n            );', ch_idx)
    if close_idx == -1:
        close_idx = content.find('\n                );', ch_idx)
    if close_idx == -1:
        print(f'  ERROR: no closing ); for group {group_id}')
        return content
    content = content[:close_idx] + '\n' + new_child_line + content[close_idx:]
    return content

# Add Plans group to Views group
content = insert_into_group_children(
    content, views_group,
    f'                {PG_REF} /* Plans */,'
)

# Add model files to Models group
for _, frid, fname in model_files:
    content = insert_into_group_children(
        content, models_group,
        f'                {frid} /* {fname} */,'
    )

# -----------------------------------------------------------------------
# Insert into PBXSourcesBuildPhase
# -----------------------------------------------------------------------
if all_source_entries:
    anchor = '                A56A15443835485099E4D942 /* SeedData.swift in Sources */,'
    if anchor in content:
        content = content.replace(
            anchor,
            anchor + '\n' + '\n'.join(all_source_entries)
        )
    else:
        # Fallback: find any known source entry and insert after it
        fallback = re.search(r'( +[A-F0-9]{24} /\* GYMApp\.swift in Sources \*/,)', content)
        if fallback:
            content = content.replace(
                fallback.group(1),
                fallback.group(1) + '\n' + '\n'.join(all_source_entries)
            )
        else:
            print("WARNING: Could not find anchor for PBXSourcesBuildPhase insertion")

# -----------------------------------------------------------------------
# Write back
# -----------------------------------------------------------------------
with open(pbxproj_path, 'w') as f:
    f.write(content)

print('Done! All WorkoutPlan files added to project.')
