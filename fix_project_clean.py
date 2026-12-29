!/usr/bin/env python3
"""Add missing Swift files to GYM.xcodeproj/project.pbxproj cleanly.
Run from the GYM project root directory.
"""

pbxproj = 'GYM.xcodeproj/project.pbxproj'
with open(pbxproj, 'r') as f:
    txt = f.read()

if 'UserSettings' in txt:
    print("ERROR: Already modified. Restore: git checkout -- GYM.xcodeproj/project.pbxproj")
    exit(1)

print("Clean state verified. Adding files...")

# Format: (build_uuid, ref_uuid, filename, anchor_child_uuid)
# anchor_child_uuid = UUID of existing child we insert the new file AFTER in the group
FILES = [
    # Helpers group (last child: MediaHelper = 3E15E5477CC84F84AAEC107F)
    ('F5C06F912D6A43A695707116','BB8D566D49664FCCA897B752','UserSettings.swift',            '3E15E5477CC84F84AAEC107F'),
    ('9B2AC4FC0D5E4A0EB80879BC','74B23154570F468AB3E0A12E','AppError.swift',                'BB8D566D49664FCCA897B752'),
    ('12404BEB469148B5A1B4B5CD','65D9F6562E8B46CD84A180E3','AppLogger.swift',               '74B23154570F468AB3E0A12E'),
    ('23D94653ED5C4D91872628F8','553EF9CAFF3149F09DD79EAE','CachedAsyncImage.swift',        '65D9F6562E8B46CD84A180E3'),
    ('73D5F71FB6924A1084F676CC','32BC410301AA42818B31836F','HealthKitManager.swift',         '553EF9CAFF3149F09DD79EAE'),
    ('09F590474C034E61B9C8972A','12EB851E432A49E3915E9BB8','RenphoHealthManager.swift',      '32BC410301AA42818B31836F'),
    ('D5A6E5312283405A8775E765','5CBEC2836F124A2B8439B6D0','WatchConnectivityManager.swift', '12EB851E432A49E3915E9BB8'),
    ('BF37A6D2C3E449B5A38832E7','D1AA5B74C3494DD1A9CF5A15','WorkoutDataExporter.swift',     '5CBEC2836F124A2B8439B6D0'),
    ('AA1B2C3D4E5F0A1B0E1F0E1F','AA1B2C3D4E5F6A7B8C9D0E1E','NotificationManager.swift',    'D1AA5B74C3494DD1A9CF5A15'),
    # Models group (last child: SetEntry = 7EBEB5ED1B67485EBE695255)
    ('F77DB6CCEDA348319F7E5A6B','C4D9A91A06E944A3A8D7F8B2','AttendanceRecord.swift',        '7EBEB5ED1B67485EBE695255'),
    ('D55CE07A09014C829F18DC67','EA2F3B8C1D9E4F708756A392','PersonalRecord.swift',          'C4D9A91A06E944A3A8D7F8B2'),
    # WorkoutStats class lives inside PersonalRecord.swift - not a separate file, skip
    # Views group (after RootView = AC3433739FEE4C82B48D0135)
    ('B1C2D3E4F506070809A0B0C0','B2C3D4E5F6070809100A0B0C','AdvancedAnalyticsView.swift',   'AC3433739FEE4C82B48D0135'),
    ('C1D2E3F4050607080910A0B0','C2D3E4F505060708091A0B0C','AttendanceCalendarView.swift',  'B2C3D4E5F6070809100A0B0C'),
    # Exercises group (last child: AddEditExercise = 9B19FC65D6BC4C1381AF6A03)
    ('D1E2F304050607080910A0B0','D2E3F405060708091011A0B0','ExerciseStatsView.swift',       '9B19FC65D6BC4C1381AF6A03'),
    # History group (last child: SessionDetailView = 6B09B6804D0B4882BF49F817)
    ('E1F203040506070809A0B0C0','E2F3040506070809100B0C0D','EditCompletedSessionView.swift','6B09B6804D0B4882BF49F817'),
    # Session group (last child: ActiveSessionView = 40A1E06256134F91B460AE07)
    ('F10203040506070809A0B0C0','F20304050607080910B0C0D0','RestTimerView.swift',           '40A1E06256134F91B460AE07'),
    # ExercisesViewModel - goes in new ViewModels group (None = handled separately)
    ('110203040506070809A0B0C0','120304050607080910B0C0D0','ExercisesViewModel.swift',      None),
    # ImportManager -> Helpers (after NotificationManager)
    ('5A1B2C3D4E5F6A7B8C9D0E1F','5A1B2C3D4E5F6A7B8C9D0E1E','ImportManager.swift',         'AA1B2C3D4E5F6A7B8C9D0E1E'),
    # ImportExercisesView -> Exercises (after ExerciseStatsView)
    ('8D2E3F4051627384A5B6C7D8','8D2E3F4051627384A5B6C7D7','ImportExercisesView.swift',    'D2E3F405060708091011A0B0'),
    # ImportPlanView -> Templates (after TemplatesView)
    ('7C1D2E3F405162738495A6B7','7C1D2E3F405162738495A6B6','ImportPlanView.swift',         '92324504AA1D475B90A0851F'),
    # WorkoutStats - NOT a file (class lives in PersonalRecord.swift) - skip
]

T = '\t'  # pbxproj uses real tab characters for indentation

# 1. PBXBuildFile entries (indented with 2 tabs in original)
bf = '\n'.join(
    f'{T*2}{bfid} /* {fn} in Sources */ = {{isa = PBXBuildFile; fileRef = {frid} /* {fn} */; }};'
    for bfid,frid,fn,_ in FILES
) + '\n'
txt = txt.replace('/* End PBXBuildFile section */', bf + '/* End PBXBuildFile section */')

# 2. PBXFileReference entries (indented with 2 tabs)
fr = '\n'.join(
    f'{T*2}{frid} /* {fn} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {fn}; sourceTree = "<group>"; }};'
    for _,frid,fn,_ in FILES
) + '\n'
txt = txt.replace('/* End PBXFileReference section */', fr + '/* End PBXFileReference section */')

# 3. Sources build phase entries (indented with 4 tabs in original)
src = '\n'.join(
    f'{T*4}{bfid} /* {fn} in Sources */,'
    for bfid,_,fn,_ in FILES
)
seed = f'{T*4}A56A15443835485099E4D942 /* SeedData.swift in Sources */,'
txt = txt.replace(seed, seed + '\n' + src)

# 4. Add each file as a child of its group (children indented with 4 tabs)
for bfid, frid, fn, anchor_uuid in FILES:
    if anchor_uuid is None:
        continue
    # Find the exact anchor line in the group children section (4 tabs + uuid + ' /* ')
    needle = f'{T*4}{anchor_uuid} /* '
    idx = txt.find(needle)
    if idx == -1:
        print(f'  WARNING: anchor not found for {fn} (uuid={anchor_uuid})')
        continue
    end_of_line = txt.index('\n', idx)
    new_child = f'\n{T*4}{frid} /* {fn} */,'
    txt = txt[:end_of_line] + new_child + txt[end_of_line:]
    print(f'  + {fn}')

# 5. ViewModels group - create definition and link from GYM group
vm_uuid    = '9A1B2C3D4E5F6A7B8C9D0E1A'
vm_file_id = '120304050607080910B0C0D0'
vm_def = (
    f'{T*2}{vm_uuid} /* ViewModels */ = {{\n'
    f'{T*3}isa = PBXGroup;\n'
    f'{T*3}children = (\n'
    f'{T*4}{vm_file_id} /* ExercisesViewModel.swift */,\n'
    f'{T*3});\n'
    f'{T*3}path = ViewModels;\n'
    f'{T*3}sourceTree = "<group>";\n'
    f'{T*2}}};\n'
)
preview = f'{T*2}BC5A0618CC854AACA1AEF200 /* Preview Content */ = {{'
txt = txt.replace(preview, vm_def + preview)

# Add ViewModels to GYM group children (after Helpers, using 4-tab indent)
helpers_child = f'{T*4}A5EE3A5A89754AD89D563B8A /* Helpers */,'
idx = txt.find(helpers_child)
if idx != -1:
    end = txt.index('\n', idx)
    txt = txt[:end] + f'\n{T*4}{vm_uuid} /* ViewModels */,' + txt[end:]
    print('  + ViewModels group')

# 6. Validate - no UUID appears more than intended times
ok = True
for _, frid, fn, _ in FILES:
    c = txt.count(frid)
    expected = 3 if fn != 'ExercisesViewModel.swift' else 3
    if c != expected:
        print(f'  WARN: {fn} UUID count={c} (expected ~3: fileRef+PBXFileRef+group child)')

print('Validation complete.')

# 7. Inject HealthKit Info.plist keys into both Debug and Release target configs
health_lines = (
    '\n                INFOPLIST_KEY_NSHealthShareUsageDescription = "GYM reads your workouts, heart rate, and body weight from Apple Health to show stats and track progress.";'
    '\n                INFOPLIST_KEY_NSHealthUpdateUsageDescription = "GYM saves your workouts, calories burned, and body weight to Apple Health to keep your fitness data in sync.";'
)
camera_key = '                INFOPLIST_KEY_NSCameraUsageDescription = "GYM uses your camera to capture exercise photos.";'
if 'NSHealthUpdateUsageDescription' not in txt:
    new_txt = ''
    search_from = 0
    while True:
        pos = txt.find(camera_key, search_from)
        if pos == -1:
            new_txt += txt[search_from:]
            break
        eol = txt.index('\n', pos)
        new_txt += txt[search_from:eol] + health_lines
        search_from = eol
    txt = new_txt
    print('  + HealthKit Info.plist keys (NSHealthUpdateUsageDescription + NSHealthShareUsageDescription)')

with open(pbxproj, 'w') as f:
    f.write(txt)

print('project.pbxproj updated successfully!')
