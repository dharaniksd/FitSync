#!/usr/bin/env python3
"""
Correctly adds all missing files to GYM.xcodeproj/project.pbxproj.
Uses exact string replacements for each group to ensure proper path resolution.
"""

pbxproj = 'GYM.xcodeproj/project.pbxproj'

with open(pbxproj, 'r') as f:
    txt = f.read()

# ─── 1. PBXBuildFile entries ────────────────────────────────────────────────
build_files = """        F5C06F912D6A43A695707116 /* UserSettings.swift in Sources */ = {isa = PBXBuildFile; fileRef = BB8D566D49664FCCA897B752 /* UserSettings.swift */; };
        9B2AC4FC0D5E4A0EB80879BC /* AppError.swift in Sources */ = {isa = PBXBuildFile; fileRef = 74B23154570F468AB3E0A12E /* AppError.swift */; };
        12404BEB469148B5A1B4B5CD /* AppLogger.swift in Sources */ = {isa = PBXBuildFile; fileRef = 65D9F6562E8B46CD84A180E3 /* AppLogger.swift */; };
        23D94653ED5C4D91872628F8 /* CachedAsyncImage.swift in Sources */ = {isa = PBXBuildFile; fileRef = 553EF9CAFF3149F09DD79EAE /* CachedAsyncImage.swift */; };
        73D5F71FB6924A1084F676CC /* HealthKitManager.swift in Sources */ = {isa = PBXBuildFile; fileRef = 32BC410301AA42818B31836F /* HealthKitManager.swift */; };
        09F590474C034E61B9C8972A /* RenphoHealthManager.swift in Sources */ = {isa = PBXBuildFile; fileRef = 12EB851E432A49E3915E9BB8 /* RenphoHealthManager.swift */; };
        D5A6E5312283405A8775E765 /* WatchConnectivityManager.swift in Sources */ = {isa = PBXBuildFile; fileRef = 5CBEC2836F124A2B8439B6D0 /* WatchConnectivityManager.swift */; };
        BF37A6D2C3E449B5A38832E7 /* WorkoutDataExporter.swift in Sources */ = {isa = PBXBuildFile; fileRef = D1AA5B74C3494DD1A9CF5A15 /* WorkoutDataExporter.swift */; };
        AA1B2C3D4E5F0A1B0E1F0E1F /* NotificationManager.swift in Sources */ = {isa = PBXBuildFile; fileRef = AA1B2C3D4E5F6A7B8C9D0E1E /* NotificationManager.swift */; };
        F77DB6CCEDA348319F7E5A6B /* AttendanceRecord.swift in Sources */ = {isa = PBXBuildFile; fileRef = C4D9A91A06E944A3A8D7F8B2 /* AttendanceRecord.swift */; };
        D55CE07A09014C829F18DC67 /* PersonalRecord.swift in Sources */ = {isa = PBXBuildFile; fileRef = EA2F3B8C1D9E4F708756A392 /* PersonalRecord.swift */; };
        A1B2C3D4E5F607080A0B0C0D /* WorkoutStats.swift in Sources */ = {isa = PBXBuildFile; fileRef = A2B3C4D5E6F7080910A0B0C0 /* WorkoutStats.swift */; };
        B1C2D3E4F506070809A0B0C0 /* AdvancedAnalyticsView.swift in Sources */ = {isa = PBXBuildFile; fileRef = B2C3D4E5F6070809100A0B0C /* AdvancedAnalyticsView.swift */; };
        C1D2E3F4050607080910A0B0 /* AttendanceCalendarView.swift in Sources */ = {isa = PBXBuildFile; fileRef = C2D3E4F505060708091A0B0C /* AttendanceCalendarView.swift */; };
        D1E2F304050607080910A0B0 /* ExerciseStatsView.swift in Sources */ = {isa = PBXBuildFile; fileRef = D2E3F405060708091011A0B0 /* ExerciseStatsView.swift */; };
        E1F203040506070809A0B0C0 /* EditCompletedSessionView.swift in Sources */ = {isa = PBXBuildFile; fileRef = E2F3040506070809100B0C0D /* EditCompletedSessionView.swift */; };
        F10203040506070809A0B0C0 /* RestTimerView.swift in Sources */ = {isa = PBXBuildFile; fileRef = F20304050607080910B0C0D0 /* RestTimerView.swift */; };
        110203040506070809A0B0C0 /* ExercisesViewModel.swift in Sources */ = {isa = PBXBuildFile; fileRef = 120304050607080910B0C0D0 /* ExercisesViewModel.swift */; };
"""
txt = txt.replace('/* End PBXBuildFile section */', build_files + '/* End PBXBuildFile section */')

# ─── 2. PBXFileReference entries ────────────────────────────────────────────
file_refs = """        BB8D566D49664FCCA897B752 /* UserSettings.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = UserSettings.swift; sourceTree = "<group>"; };
        74B23154570F468AB3E0A12E /* AppError.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = AppError.swift; sourceTree = "<group>"; };
        65D9F6562E8B46CD84A180E3 /* AppLogger.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = AppLogger.swift; sourceTree = "<group>"; };
        553EF9CAFF3149F09DD79EAE /* CachedAsyncImage.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = CachedAsyncImage.swift; sourceTree = "<group>"; };
        32BC410301AA42818B31836F /* HealthKitManager.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = HealthKitManager.swift; sourceTree = "<group>"; };
        12EB851E432A49E3915E9BB8 /* RenphoHealthManager.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = RenphoHealthManager.swift; sourceTree = "<group>"; };
        5CBEC2836F124A2B8439B6D0 /* WatchConnectivityManager.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = WatchConnectivityManager.swift; sourceTree = "<group>"; };
        D1AA5B74C3494DD1A9CF5A15 /* WorkoutDataExporter.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = WorkoutDataExporter.swift; sourceTree = "<group>"; };
        AA1B2C3D4E5F6A7B8C9D0E1E /* NotificationManager.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = NotificationManager.swift; sourceTree = "<group>"; };
        C4D9A91A06E944A3A8D7F8B2 /* AttendanceRecord.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = AttendanceRecord.swift; sourceTree = "<group>"; };
        EA2F3B8C1D9E4F708756A392 /* PersonalRecord.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PersonalRecord.swift; sourceTree = "<group>"; };
        A2B3C4D5E6F7080910A0B0C0 /* WorkoutStats.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = WorkoutStats.swift; sourceTree = "<group>"; };
        B2C3D4E5F6070809100A0B0C /* AdvancedAnalyticsView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = AdvancedAnalyticsView.swift; sourceTree = "<group>"; };
        C2D3E4F505060708091A0B0C /* AttendanceCalendarView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = AttendanceCalendarView.swift; sourceTree = "<group>"; };
        D2E3F405060708091011A0B0 /* ExerciseStatsView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ExerciseStatsView.swift; sourceTree = "<group>"; };
        E2F3040506070809100B0C0D /* EditCompletedSessionView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = EditCompletedSessionView.swift; sourceTree = "<group>"; };
        F20304050607080910B0C0D0 /* RestTimerView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = RestTimerView.swift; sourceTree = "<group>"; };
        120304050607080910B0C0D0 /* ExercisesViewModel.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ExercisesViewModel.swift; sourceTree = "<group>"; };
"""
txt = txt.replace('/* End PBXFileReference section */', file_refs + '/* End PBXFileReference section */')

# ─── 3. Sources Build Phase ──────────────────────────────────────────────────
src = """                F5C06F912D6A43A695707116 /* UserSettings.swift in Sources */,
                9B2AC4FC0D5E4A0EB80879BC /* AppError.swift in Sources */,
                12404BEB469148B5A1B4B5CD /* AppLogger.swift in Sources */,
                23D94653ED5C4D91872628F8 /* CachedAsyncImage.swift in Sources */,
                73D5F71FB6924A1084F676CC /* HealthKitManager.swift in Sources */,
                09F590474C034E61B9C8972A /* RenphoHealthManager.swift in Sources */,
                D5A6E5312283405A8775E765 /* WatchConnectivityManager.swift in Sources */,
                BF37A6D2C3E449B5A38832E7 /* WorkoutDataExporter.swift in Sources */,
                AA1B2C3D4E5F0A1B0E1F0E1F /* NotificationManager.swift in Sources */,
                F77DB6CCEDA348319F7E5A6B /* AttendanceRecord.swift in Sources */,
                D55CE07A09014C829F18DC67 /* PersonalRecord.swift in Sources */,
                A1B2C3D4E5F607080A0B0C0D /* WorkoutStats.swift in Sources */,
                B1C2D3E4F506070809A0B0C0 /* AdvancedAnalyticsView.swift in Sources */,
                C1D2E3F4050607080910A0B0 /* AttendanceCalendarView.swift in Sources */,
                D1E2F304050607080910A0B0 /* ExerciseStatsView.swift in Sources */,
                E1F203040506070809A0B0C0 /* EditCompletedSessionView.swift in Sources */,
                F10203040506070809A0B0C0 /* RestTimerView.swift in Sources */,
                110203040506070809A0B0C0 /* ExercisesViewModel.swift in Sources */,"""

anchor = '                A56A15443835485099E4D942 /* SeedData.swift in Sources */,'
txt = txt.replace(anchor, anchor + '\n' + src)

# ─── 4. Add to Models group ──────────────────────────────────────────────────
txt = txt.replace(
    '                7EBEB5ED1B67485EBE695255 /* SetEntry.swift */,\n            );',
    '''                7EBEB5ED1B67485EBE695255 /* SetEntry.swift */,
                C4D9A91A06E944A3A8D7F8B2 /* AttendanceRecord.swift */,
                EA2F3B8C1D9E4F708756A392 /* PersonalRecord.swift */,
                A2B3C4D5E6F7080910A0B0C0 /* WorkoutStats.swift */,
            );'''
)

# ─── 5. Add to Helpers group ─────────────────────────────────────────────────
txt = txt.replace(
    '                5A1B2C3D4E5F6A7B8C9D0E1E /* ImportManager.swift */,\n            );',
    '''                5A1B2C3D4E5F6A7B8C9D0E1E /* ImportManager.swift */,
                BB8D566D49664FCCA897B752 /* UserSettings.swift */,
                74B23154570F468AB3E0A12E /* AppError.swift */,
                65D9F6562E8B46CD84A180E3 /* AppLogger.swift */,
                553EF9CAFF3149F09DD79EAE /* CachedAsyncImage.swift */,
                32BC410301AA42818B31836F /* HealthKitManager.swift */,
                12EB851E432A49E3915E9BB8 /* RenphoHealthManager.swift */,
                5CBEC2836F124A2B8439B6D0 /* WatchConnectivityManager.swift */,
                D1AA5B74C3494DD1A9CF5A15 /* WorkoutDataExporter.swift */,
                AA1B2C3D4E5F6A7B8C9D0E1E /* NotificationManager.swift */,
            );'''
)

# ─── 6. Add to Views group ───────────────────────────────────────────────────
txt = txt.replace(
    '                AC3433739FEE4C82B48D0135 /* RootView.swift */,\n                EE07F30913E54690A62DAA5B /* Today */,',
    '''                AC3433739FEE4C82B48D0135 /* RootView.swift */,
                B2C3D4E5F6070809100A0B0C /* AdvancedAnalyticsView.swift */,
                C2D3E4F505060708091A0B0C /* AttendanceCalendarView.swift */,
                EE07F30913E54690A62DAA5B /* Today */,'''
)

# ─── 7. Add to Exercises group ───────────────────────────────────────────────
txt = txt.replace(
    '                8D2E3F4051627384A5B6C7D7 /* ImportExercisesView.swift */,\n            );\n            path = Exercises;',
    '''                8D2E3F4051627384A5B6C7D7 /* ImportExercisesView.swift */,
                D2E3F405060708091011A0B0 /* ExerciseStatsView.swift */,
            );
            path = Exercises;'''
)

# ─── 8. Add to History group ─────────────────────────────────────────────────
txt = txt.replace(
    '                6B09B6804D0B4882BF49F817 /* SessionDetailView.swift */,\n            );\n            path = History;',
    '''                6B09B6804D0B4882BF49F817 /* SessionDetailView.swift */,
                E2F3040506070809100B0C0D /* EditCompletedSessionView.swift */,
            );
            path = History;'''
)

# ─── 9. Add to Session group ─────────────────────────────────────────────────
txt = txt.replace(
    '                40A1E06256134F91B460AE07 /* ActiveSessionView.swift */,\n            );\n            path = Session;',
    '''                40A1E06256134F91B460AE07 /* ActiveSessionView.swift */,
                F20304050607080910B0C0D0 /* RestTimerView.swift */,
            );
            path = Session;'''
)

# ─── 10. Add ViewModels group + ExercisesViewModel to GYM group ─────────────
# First add the ViewModels group definition
txt = txt.replace(
    '        BC5A0618CC854AACA1AEF200 /* Preview Content */ = {',
    '''        9A1B2C3D4E5F6A7B8C9D0E1A /* ViewModels */ = {
            isa = PBXGroup;
            children = (
                120304050607080910B0C0D0 /* ExercisesViewModel.swift */,
            );
            path = ViewModels;
            sourceTree = "<group>";
        };
        BC5A0618CC854AACA1AEF200 /* Preview Content */ = {'''
)
# Then add ViewModels to GYM group children
txt = txt.replace(
    '                A5EE3A5A89754AD89D563B8A /* Helpers */,\n                BDD1CCF0FDC0455CAEE7142A /* WebView */,',
    '''                A5EE3A5A89754AD89D563B8A /* Helpers */,
                9A1B2C3D4E5F6A7B8C9D0E1A /* ViewModels */,
                BDD1CCF0FDC0455CAEE7142A /* WebView */,'''
)

with open(pbxproj, 'w') as f:
    f.write(txt)

print('Done! All files added.')
