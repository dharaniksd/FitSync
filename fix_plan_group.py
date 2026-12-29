#!/usr/bin/env python3
"""
Fix the project.pbxproj:
1. Move the Plans group (1ADDB28FEF3D405E8CED2C15) from ViewModels to Views
2. Add view file refs to the Plans group children
3. Remove any duplicate Plans group that may have been added
"""

pbxproj_path = 'GYM.xcodeproj/project.pbxproj'

with open(pbxproj_path, 'r') as f:
    content = f.read()

PLANS_GROUP_ID = '1ADDB28FEF3D405E8CED2C15'
VIEWMODELS_GROUP_ID = '9A1B2C3D4E5F6A7B8C9D0E1A'
VIEWS_GROUP_ID = '9C60D1C5565E4981BBFEAC2C'

# View file ref IDs (from what the previous script added)
view_file_refs = [
    ('E904CA9D6A374324B2EDD0B5', 'WorkoutPlansView.swift'),
    ('0D79B5635A5E4829BFF86E1E', 'PlanDetailView.swift'),
    ('4ED67159011C499C92EA5821', 'PlanWeekDetailView.swift'),
    ('8EFB6A1027744FD99BBA5C5B', 'ActivePlanHomeCard.swift'),
    ('A464C967B1494B0B83AF5F98', 'NewPlanView.swift'),
]

print("Step 1: Move Plans group from ViewModels to Views")

# Remove from ViewModels children
old_viewmodels_line = f'                {PLANS_GROUP_ID} /* Plans */,'
if old_viewmodels_line in content:
    content = content.replace(old_viewmodels_line + '\n', '')
    content = content.replace(old_viewmodels_line, '')
    print(f"  Removed Plans from ViewModels group")
else:
    print(f"  WARNING: Plans not found in ViewModels group")

# Add to Views group children
views_children_anchor = f'                EE07F30913E54690A62DAA5B /* Today */,'
new_plans_line = f'                {PLANS_GROUP_ID} /* Plans */,'
if views_children_anchor in content and new_plans_line not in content:
    content = content.replace(
        views_children_anchor,
        new_plans_line + '\n' + views_children_anchor
    )
    print(f"  Added Plans to Views group")
elif new_plans_line in content:
    print(f"  Plans already in Views group")
else:
    print(f"  WARNING: Could not find Today anchor in Views group")

print("\nStep 2: Add view file refs to Plans group children")
# Find the Plans group definition and add children
plans_group_children = '\n'.join(
    f'                {frid} /* {fname} */,'
    for frid, fname in view_file_refs
)

# Replace the empty children list in the Plans group
empty_children = f'        {PLANS_GROUP_ID} /* Plans */ = {{\n            isa = PBXGroup;\n            children = (\n\n            );'
new_children = f'        {PLANS_GROUP_ID} /* Plans */ = {{\n            isa = PBXGroup;\n            children = (\n{plans_group_children}\n            );'

if empty_children in content:
    content = content.replace(empty_children, new_children)
    print(f"  Added {len(view_file_refs)} files to Plans group")
else:
    # Try a more flexible approach
    import re
    pattern = r'(' + re.escape(PLANS_GROUP_ID) + r' /\* Plans \*/ = \{\s*isa = PBXGroup;\s*children = \()(\s*\))'
    replacement = r'\g<1>\n' + plans_group_children + r'\n            \)'
    new_content = re.sub(pattern, replacement, content, flags=re.DOTALL)
    if new_content != content:
        content = new_content
        print(f"  Added {len(view_file_refs)} files to Plans group (flexible match)")
    else:
        print(f"  WARNING: Could not add files to Plans group - trying manual insert")
        idx = content.find(PLANS_GROUP_ID + ' /* Plans */')
        # find the last occurrence which should be the group definition (not the reference)
        idx = content.rfind(PLANS_GROUP_ID + ' /* Plans */')
        if idx != -1:
            # find 'children = (' after idx
            ch_idx = content.find('children = (', idx)
            if ch_idx != -1:
                close_idx = content.find('\n            );', ch_idx)
                if close_idx != -1:
                    content = content[:close_idx] + '\n' + plans_group_children + content[close_idx:]
                    print(f"  Added {len(view_file_refs)} files to Plans group (manual insert)")

print("\nStep 3: Remove any duplicate Plans group added by previous script")
# Look for a second PBXGroup definition that has view file refs in children
# The new script may have added another group at end of PBXGroup section
import re

# Find all PBXGroup definitions
group_pattern = r'        ([A-F0-9]{24}) /\* Plans \*/ = \{\n            isa = PBXGroup;.*?sourceTree = "<group>";\n        \};'
groups = list(re.finditer(group_pattern, content, re.DOTALL))
print(f"  Found {len(groups)} Plans group(s)")
if len(groups) > 1:
    # Keep the first one (1ADDB28FEF3D405E8CED2C15), remove duplicates
    for g in groups:
        if g.group(1) != PLANS_GROUP_ID:
            # Remove this duplicate group definition
            dup_id = g.group(1)
            content = content.replace(g.group(0) + '\n', '')
            # Also remove its reference from Views if present
            dup_ref = f'                {dup_id} /* Plans */,\n'
            content = content.replace(dup_ref, '')
            print(f"  Removed duplicate Plans group: {dup_id}")

with open(pbxproj_path, 'w') as f:
    f.write(content)

print('\nDone! Plans group fixed.')
