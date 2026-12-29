#!/usr/bin/env python3
"""Add all missing Swift files to GYM.xcodeproj/project.pbxproj"""

with open('GYM.xcodeproj/project.pbxproj', 'r') as f:
    content = f.read()

# 1. PBXBuildFile entries
anchor1 = '        F77DB6CCEDA348319F7E5A6B /* AttendanceRecord.swift in Sources */ = {isa = PBXBuildFile; fileRef = C4D9A91A06E944A3A8D7F8B2 /* AttendanceRecord.swift */; };\n/* End PBXBuildFile section */'
repl1 = (
    '        F77DB6CCEDA348319F7E5A6B /* AttendanceRecord.swift in Sources */ = {isa = PBXBuildFile; fileRef = C4D9A91A06E944A3A8D7F8B2 /* AttendanceRecord.swift */; };\n'
    '        EE0002000000000000000001 /* ExerciseAnimationView.swift in Sources */ = {isa = PBXBuildFile; fileRef = EE0001000000000000000001 /* ExerciseAnimationView.swift */; };\n'
    '        EE0002000000000000000002 /* WorkoutPlan.swift in Sources */ = {isa = PBXBuildFile; fileRef = EE0001000000000000000002 /* WorkoutPlan.swift */; };\n'
    '        EE0002000000000000000003 /* DefaultPlansBuilder.swift in Sources */ = {isa = PBXBuildFile; fileRef = EE0001000000000000000003 /* DefaultPlansBuilder.swift */; };\n'
    '        EE0002000000000000000004 /* CalorieBurnCalculator.swift in Sources */ = {isa = PBXBuildFile; fileRef = EE0001000000000000000004 /* CalorieBurnCalculator.swift */; };\n'
    '        EE0002000000000000000005 /* WorkoutPlansView.swift in Sources */ = {isa = PBXBuildFile; fileRef = EE0001000000000000000005 /* WorkoutPlansView.swift */; };\n'
    '        EE0002000000000000000006 /* PlanDetailView.swift in Sources */ = {isa = PBXBuildFile; fileRef = EE0001000000000000000006 /* PlanDetailView.swift */; };\n'
    '        EE0002000000000000000007 /* PlanWeekDetailView.swift in Sources */ = {isa = PBXBuildFile; fileRef = EE0001000000000000000007 /* PlanWeekDetailView.swift */; };\n'
    '        EE0002000000000000000008 /* ActivePlanHomeCard.swift in Sources */ = {isa = PBXBuildFile; fileRef = EE0001000000000000000008 /* ActivePlanHomeCard.swift */; };\n'
    '        EE0002000000000000000009 /* NewPlanView.swift in Sources */ = {isa = PBXBuildFile; fileRef = EE0001000000000000000009 /* NewPlanView.swift */; };\n'
    '/* End PBXBuildFile section */'
)
assert anchor1 in content, "FAIL anchor1"
content = content.replace(anchor1, repl1, 1)
print("1 done")

# 2. PBXFileReference entries
anchor2 = '        F569FC257D2641CC80558A87 /* ExerciseDetailView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ExerciseDetailView.swift; sourceTree = "<group>"; };\n/* End PBXFileReference section */'
repl2 = (
    '        F569FC257D2641CC80558A87 /* ExerciseDetailView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ExerciseDetailView.swift; sourceTree = "<group>"; };\n'
    '        EE0001000000000000000001 /* ExerciseAnimationView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ExerciseAnimationView.swift; sourceTree = "<group>"; };\n'
    '        EE0001000000000000000002 /* WorkoutPlan.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = WorkoutPlan.swift; sourceTree = "<group>"; };\n'
    '        EE0001000000000000000003 /* DefaultPlansBuilder.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = DefaultPlansBuilder.swift; sourceTree = "<group>"; };\n'
    '        EE0001000000000000000004 /* CalorieBurnCalculator.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = CalorieBurnCalculator.swift; sourceTree = "<group>"; };\n'
    '        EE0001000000000000000005 /* WorkoutPlansView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = WorkoutPlansView.swift; sourceTree = "<group>"; };\n'
    '        EE0001000000000000000006 /* PlanDetailView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PlanDetailView.swift; sourceTree = "<group>"; };\n'
    '        EE0001000000000000000007 /* PlanWeekDetailView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PlanWeekDetailView.swift; sourceTree = "<group>"; };\n'
    '        EE0001000000000000000008 /* ActivePlanHomeCard.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ActivePlanHomeCard.swift; sourceTree = "<group>"; };\n'
    '        EE0001000000000000000009 /* NewPlanView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = NewPlanView.swift; sourceTree = "<group>"; };\n'
    '/* End PBXFileReference section */'
)
assert anchor2 in content, "FAIL anchor2"
content = content.replace(anchor2, repl2, 1)
print("2 done")

# 3. Models group
anchor3 = '                EA2F3B8C1D9E4F708756A392 /* PersonalRecord.swift */,\n            );\n            path = Models;'
repl3 = (
    '                EA2F3B8C1D9E4F708756A392 /* PersonalRecord.swift */,\n'
    '                EE0001000000000000000002 /* WorkoutPlan.swift */,\n'
    '                EE0001000000000000000003 /* DefaultPlansBuilder.swift */,\n'
    '            );\n'
    '            path = Models;'
)
assert anchor3 in content, "FAIL anchor3"
content = content.replace(anchor3, repl3, 1)
print("3 done")

# 4. Exercises group
anchor4 = '                8D2E3F4051627384A5B6C7D7 /* ImportExercisesView.swift */,\n            );\n            path = Exercises;'
repl4 = (
    '                8D2E3F4051627384A5B6C7D7 /* ImportExercisesView.swift */,\n'
    '                EE0001000000000000000001 /* ExerciseAnimationView.swift */,\n'
    '            );\n'
    '            path = Exercises;'
)
assert anchor4 in content, "FAIL anchor4"
content = content.replace(anchor4, repl4, 1)
print("4 done")

# 5. Helpers group
anchor5 = '                5A1B2C3D4E5F6A7B8C9D0E1E /* ImportManager.swift */,\n            );\n            path = Helpers;'
repl5 = (
    '                5A1B2C3D4E5F6A7B8C9D0E1E /* ImportManager.swift */,\n'
    '                EE0001000000000000000004 /* CalorieBurnCalculator.swift */,\n'
    '            );\n'
    '            path = Helpers;'
)
assert anchor5 in content, "FAIL anchor5"
content = content.replace(anchor5, repl5, 1)
print("5 done")

# 6. Plans group definition (insert before Products group)
anchor6 = '        CC1D0C7FAED24D819B0A7283 /* Products */ = {\n            isa = PBXGroup;'
repl6 = (
    '        EE0003000000000000000001 /* Plans */ = {\n'
    '            isa = PBXGroup;\n'
    '            children = (\n'
    '                EE0001000000000000000005 /* WorkoutPlansView.swift */,\n'
    '                EE0001000000000000000006 /* PlanDetailView.swift */,\n'
    '                EE0001000000000000000007 /* PlanWeekDetailView.swift */,\n'
    '                EE0001000000000000000008 /* ActivePlanHomeCard.swift */,\n'
    '                EE0001000000000000000009 /* NewPlanView.swift */,\n'
    '            );\n'
    '            path = Plans;\n'
    '            sourceTree = "<group>";\n'
    '        };\n'
    '        CC1D0C7FAED24D819B0A7283 /* Products */ = {\n'
    '            isa = PBXGroup;'
)
assert anchor6 in content, "FAIL anchor6"
content = content.replace(anchor6, repl6, 1)
print("6 done")

# 7. Views group - add Plans ref
anchor7 = '                A2663D1BA74F460791617F90 /* Settings */,\n            );\n            path = Views;'
repl7 = (
    '                A2663D1BA74F460791617F90 /* Settings */,\n'
    '                EE0003000000000000000001 /* Plans */,\n'
    '            );\n'
    '            path = Views;'
)
assert anchor7 in content, "FAIL anchor7"
content = content.replace(anchor7, repl7, 1)
print("7 done")

# 8. Sources build phase
anchor8 = '                110203040506070809A0B0C0 /* ExercisesViewModel.swift in Sources */,\n            );\n            runOnlyForDeploymentPostprocessing = 0;\n        };\n/* End PBXSourcesBuildPhase section */'
repl8 = (
    '                110203040506070809A0B0C0 /* ExercisesViewModel.swift in Sources */,\n'
    '                EE0002000000000000000001 /* ExerciseAnimationView.swift in Sources */,\n'
    '                EE0002000000000000000002 /* WorkoutPlan.swift in Sources */,\n'
    '                EE0002000000000000000003 /* DefaultPlansBuilder.swift in Sources */,\n'
    '                EE0002000000000000000004 /* CalorieBurnCalculator.swift in Sources */,\n'
    '                EE0002000000000000000005 /* WorkoutPlansView.swift in Sources */,\n'
    '                EE0002000000000000000006 /* PlanDetailView.swift in Sources */,\n'
    '                EE0002000000000000000007 /* PlanWeekDetailView.swift in Sources */,\n'
    '                EE0002000000000000000008 /* ActivePlanHomeCard.swift in Sources */,\n'
    '                EE0002000000000000000009 /* NewPlanView.swift in Sources */,\n'
    '            );\n'
    '            runOnlyForDeploymentPostprocessing = 0;\n'
    '        };\n'
    '/* End PBXSourcesBuildPhase section */'
)
assert anchor8 in content, "FAIL anchor8"
content = content.replace(anchor8, repl8, 1)
print("8 done")

with open('GYM.xcodeproj/project.pbxproj', 'w') as f:
    f.write(content)

print("All changes written successfully!")
