#!/usr/bin/env python3
"""Add missing files to GYM.xcodeproj using the correct UUIDs from the original project."""
import re

with open('GYM.xcodeproj/project.pbxproj', 'r') as f:
    content = f.read()

files = [
    # (build_file_id, file_ref_id, filename, group_uuid)
    ('F5C06F912D6A43A695707116', 'BB8D566D49664FCCA897B752', 'UserSettings.swift',            'A5EE3A5A89754AD89D563B8A'),
    ('9B2AC4FC0D5E4A0EB80879BC', '74B23154570F468AB3E0A12E', 'AppError.swift',                'A5EE3A5A89754AD89D563B8A'),
    ('12404BEB469148B5A1B4B5CD', '65D9F6562E8B46CD84A180E3', 'AppLogger.swift',               'A5EE3A5A89754AD89D563B8A'),
    ('23D94653ED5C4D91872628F8', '553EF9CAFF3149F09DD79EAE', 'CachedAsyncImage.swift',        'A5EE3A5A89754AD89D563B8A'),
    ('73D5F71FB6924A1084F676CC', '32BC410301AA42818B31836F', 'HealthKitManager.swift',         'A5EE3A5A89754AD89D563B8A'),
    ('09F590474C034E61B9C8972A', '12EB851E432A49E3915E9BB8', 'RenphoHealthManager.swift',      'A5EE3A5A89754AD89D563B8A'),
    ('D5A6E5312283405A8775E765', '5CBEC2836F124A2B8439B6D0', 'WatchConnectivityManager.swift', 'A5EE3A5A89754AD89D563B8A'),
    ('BF37A6D2C3E449B5A38832E7', 'D1AA5B74C3494DD1A9CF5A15', 'WorkoutDataExporter.swift',     'A5EE3A5A89754AD89D563B8A'),
    ('AA1B2C3D4E5F0A1B0E1F0E1F', 'AA1B2C3D4E5F6A7B8C9D0E1E', 'NotificationManager.swift',    'A5EE3A5A89754AD89D563B8A'),
    ('F77DB6CCEDA348319F7E5A6B', 'C4D9A91A06E944A3A8D7F8B2', 'AttendanceRecord.swift',        '20564F6E1A184D47AAB4E6CA'),
    ('D55CE07A09014C829F18DC67', 'EA2F3B8C1D9E4F708756A392', 'PersonalRecord.swift',          '20564F6E1A184D47AAB4E6CA'),
    ('A1B2C3D4E5F607080A0B0C0D', 'A2B3C4D5E6F7080910A0B0C0', 'WorkoutStats.swift',            '20564F6E1A184D47AAB4E6CA'),
    ('B1C2D3E4F506070809A0B0C0', 'B2C3D4E5F6070809100A0B0C', 'AdvancedAnalyticsView.swift',   '9C60D1C5565E4981BBFEAC2C'),
    ('C1D2E3F4050607080910A0B0', 'C2D3E4F505060708091A0B0C', 'AttendanceCalendarView.swift',  '9C60D1C5565E4981BBFEAC2C'),
    ('D1E2F304050607080910A0B0', 'D2E3F405060708091011A0B0', 'ExerciseStatsView.swift',       'C9E7A93C84AA4FB78FC84FD8'),
    ('E1F203040506070809A0B0C0', 'E2F3040506070809100B0C0D', 'EditCompletedSessionView.swift','3F8A56A8D53041D7A918D0DD'),
    ('F10203040506070809A0B0C0', 'F20304050607080910B0C0D0', 'RestTimerView.swift',           '662EB1DE2C704A3D82E6F1C6'),
    ('110203040506070809A0B0C0', '120304050607080910B0C0D0', 'ExercisesViewModel.swift',      '86DB1BB460254C699FEFB6F1'),
]

build_entries = []
ref_entries = []
source_entries = []
groups_to_update = {}

for bfid, frid, fname, gid in files:
    if fname in content:
        print(f'SKIP {fname}')
        continue
    print(f'ADD {fname}')
    build_entries.append(
        f'        {bfid} /* {fname} in Sources */ = {{isa = PBXBuildFile; fileRef = {frid} /* {fname} */; }};'
    )
    ref_entries.append(
        f'        {frid} /* {fname} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {fname}; sourceTree = "<group>"; }};'
    )
    source_entries.append(f'                {bfid} /* {fname} in Sources */,')
    if gid not in groups_to_update:
        groups_to_update[gid] = []
    groups_to_update[gid].append((frid, fname))

# Insert PBXBuildFile entries
content = content.replace(
    '/* End PBXBuildFile section */',
    '\n'.join(build_entries) + '\n/* End PBXBuildFile section */'
)

# Insert PBXFileReference entries
content = content.replace(
    '/* End PBXFileReference section */',
    '\n'.join(ref_entries) + '\n/* End PBXFileReference section */'
)

# Insert into PBXSourcesBuildPhase
anchor = '                A56A15443835485099E4D942 /* SeedData.swift in Sources */,'
content = content.replace(
    anchor,
    anchor + '\n' + '\n'.join(source_entries)
)

# Add to each group's children
for gid, file_list in groups_to_update.items():
    new_lines = '\n'.join(f'                {frid} /* {fname} */,' for frid, fname in file_list)
    # Pattern: find group UUID start ... find 'children = (' ... insert before matching ')'
    idx = content.find(gid + ' /*')
    if idx == -1:
        idx = content.find(gid + ' =')
    if idx == -1:
        print(f'ERROR: Could not find group {gid}')
        continue
    # Find 'children = (' after idx
    ch_idx = content.find('children = (', idx)
    if ch_idx == -1:
        print(f'ERROR: No children for group {gid}')
        continue
    # Find the closing ');' for children list
    close_idx = content.find('\n            );', ch_idx)
    if close_idx == -1:
        print(f'ERROR: No closing for group {gid}')
        continue
    content = content[:close_idx] + '\n' + new_lines + content[close_idx:]
    print(f'  -> added {len(file_list)} files to group {gid}')

with open('GYM.xcodeproj/project.pbxproj', 'w') as f:
    f.write(content)

print('Done!')
