#!/usr/bin/env python3
"""Add GIFImageView.swift and missing files to Xcode project."""

pbxproj = 'GYM.xcodeproj/project.pbxproj'

with open(pbxproj, 'r') as f:
    content = f.read()

# --- PBXBuildFile entries ---
build_file_entries = """		CC0014014014014014014014 /* GIFImageView.swift in Sources */ = {isa = PBXBuildFile; fileRef = DD0014014014014014014014 /* GIFImageView.swift */; };
		CC0015015015015015015015 /* WorkoutPlan.swift in Sources */ = {isa = PBXBuildFile; fileRef = DD0015015015015015015015 /* WorkoutPlan.swift */; };
		CC0016016016016016016016 /* DefaultPlansBuilder.swift in Sources */ = {isa = PBXBuildFile; fileRef = DD0016016016016016016016 /* DefaultPlansBuilder.swift */; };
		CC0017017017017017017017 /* WorkoutPlansView.swift in Sources */ = {isa = PBXBuildFile; fileRef = DD0017017017017017017017 /* WorkoutPlansView.swift */; };
		CC0018018018018018018018 /* PlanDetailView.swift in Sources */ = {isa = PBXBuildFile; fileRef = DD0018018018018018018018 /* PlanDetailView.swift */; };
		CC0019019019019019019019 /* PlanWeekDetailView.swift in Sources */ = {isa = PBXBuildFile; fileRef = DD0019019019019019019019 /* PlanWeekDetailView.swift */; };
		CC0020020020020020020020 /* NewPlanView.swift in Sources */ = {isa = PBXBuildFile; fileRef = DD0020020020020020020020 /* NewPlanView.swift */; };
		CC0021021021021021021021 /* ActivePlanHomeCard.swift in Sources */ = {isa = PBXBuildFile; fileRef = DD0021021021021021021021 /* ActivePlanHomeCard.swift */; };"""

content = content.replace(
    '/* End PBXBuildFile section */',
    build_file_entries + '\n/* End PBXBuildFile section */'
)

# --- PBXFileReference entries ---
file_ref_entries = """		DD0014014014014014014014 /* GIFImageView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = GIFImageView.swift; sourceTree = "<group>"; };
		DD0015015015015015015015 /* WorkoutPlan.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = WorkoutPlan.swift; sourceTree = "<group>"; };
		DD0016016016016016016016 /* DefaultPlansBuilder.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = DefaultPlansBuilder.swift; sourceTree = "<group>"; };
		DD0017017017017017017017 /* WorkoutPlansView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = WorkoutPlansView.swift; sourceTree = "<group>"; };
		DD0018018018018018018018 /* PlanDetailView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PlanDetailView.swift; sourceTree = "<group>"; };
		DD0019019019019019019019 /* PlanWeekDetailView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PlanWeekDetailView.swift; sourceTree = "<group>"; };
		DD0020020020020020020020 /* NewPlanView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = NewPlanView.swift; sourceTree = "<group>"; };
		DD0021021021021021021021 /* ActivePlanHomeCard.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ActivePlanHomeCard.swift; sourceTree = "<group>"; };"""

content = content.replace(
    '/* End PBXFileReference section */',
    file_ref_entries + '\n/* End PBXFileReference section */'
)

# --- Add GIFImageView to Helpers group ---
content = content.replace(
    '\t\t\t\tAA0006006006006006006006 /* AIWorkoutAnalysisService.swift */,\n\t\t\t);\n\t\t\tpath = Helpers;',
    '\t\t\t\tAA0006006006006006006006 /* AIWorkoutAnalysisService.swift */,\n\t\t\t\tDD0014014014014014014014 /* GIFImageView.swift */,\n\t\t\t);\n\t\t\tpath = Helpers;'
)

# --- Add WorkoutPlan and DefaultPlansBuilder to Models group ---
content = content.replace(
    '\t\t\t\tAA0001001001001001001001 /* WorkoutGoal.swift */,\n\t\t\t);\n\t\t\tpath = Models;',
    '\t\t\t\tAA0001001001001001001001 /* WorkoutGoal.swift */,\n\t\t\t\tDD0015015015015015015015 /* WorkoutPlan.swift */,\n\t\t\t\tDD0016016016016016016016 /* DefaultPlansBuilder.swift */,\n\t\t\t);\n\t\t\tpath = Models;'
)

# --- Add Plans group to Views ---
content = content.replace(
    '\t\t\t\tA2663D1BA74F460791617F90 /* Settings */,\n\t\t\t);\n\t\t\tpath = Views;',
    '\t\t\t\tA2663D1BA74F460791617F90 /* Settings */,\n\t\t\t\tEE0015015015015015015015 /* Plans */,\n\t\t\t);\n\t\t\tpath = Views;'
)

# --- Add Plans group definition ---
plans_group = """		EE0015015015015015015015 /* Plans */ = {
			isa = PBXGroup;
			children = (
				DD0017017017017017017017 /* WorkoutPlansView.swift */,
				DD0018018018018018018018 /* PlanDetailView.swift */,
				DD0019019019019019019019 /* PlanWeekDetailView.swift */,
				DD0020020020020020020020 /* NewPlanView.swift */,
				DD0021021021021021021021 /* ActivePlanHomeCard.swift */,
			);
			path = Plans;
			sourceTree = "<group>";
		};
"""
content = content.replace('/* End PBXGroup section */', plans_group + '/* End PBXGroup section */')

# --- Add to Sources build phase ---
source_entries = """				CC0014014014014014014014 /* GIFImageView.swift in Sources */,
				CC0015015015015015015015 /* WorkoutPlan.swift in Sources */,
				CC0016016016016016016016 /* DefaultPlansBuilder.swift in Sources */,
				CC0017017017017017017017 /* WorkoutPlansView.swift in Sources */,
				CC0018018018018018018018 /* PlanDetailView.swift in Sources */,
				CC0019019019019019019019 /* PlanWeekDetailView.swift in Sources */,
				CC0020020020020020020020 /* NewPlanView.swift in Sources */,
				CC0021021021021021021021 /* ActivePlanHomeCard.swift in Sources */,"""

content = content.replace(
    '\t\t\t\tBB0008008008008008008008 /* HeaderStylesPreview.swift in Sources */,\n\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;',
    '\t\t\t\tBB0008008008008008008008 /* HeaderStylesPreview.swift in Sources */,\n' + source_entries + '\n\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;'
)

with open(pbxproj, 'w') as f:
    f.write(content)

print('Done! Project file updated successfully.')
