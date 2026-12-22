#!/usr/bin/env python3
"""Add only GIFImageView.swift to the Xcode project."""

pbxproj = 'GYM.xcodeproj/project.pbxproj'

with open(pbxproj, 'r') as f:
    content = f.read()

# Check if already added
if 'GIFImageView' in content:
    print('GIFImageView already in project!')
else:
    # 1. PBXBuildFile
    content = content.replace(
        '/* End PBXBuildFile section */',
        '\t\tCC0014014014014014014014 /* GIFImageView.swift in Sources */ = {isa = PBXBuildFile; fileRef = DD0014014014014014014014 /* GIFImageView.swift */; };\n/* End PBXBuildFile section */'
    )

    # 2. PBXFileReference
    content = content.replace(
        '/* End PBXFileReference section */',
        '\t\tDD0014014014014014014014 /* GIFImageView.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = GIFImageView.swift; sourceTree = "<group>"; };\n/* End PBXFileReference section */'
    )

    # 3. Add to Helpers group
    content = content.replace(
        '\t\t\t\tAA0006006006006006006006 /* AIWorkoutAnalysisService.swift */,\n\t\t\t);\n\t\t\tpath = Helpers;',
        '\t\t\t\tAA0006006006006006006006 /* AIWorkoutAnalysisService.swift */,\n\t\t\t\tDD0014014014014014014014 /* GIFImageView.swift */,\n\t\t\t);\n\t\t\tpath = Helpers;'
    )

    # 4. Add to Sources build phase
    content = content.replace(
        '\t\t\t\tBB0008008008008008008008 /* HeaderStylesPreview.swift in Sources */,\n\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;',
        '\t\t\t\tBB0008008008008008008008 /* HeaderStylesPreview.swift in Sources */,\n\t\t\t\tCC0014014014014014014014 /* GIFImageView.swift in Sources */,\n\t\t\t);\n\t\t\trunOnlyForDeploymentPostprocessing = 0;'
    )

    with open(pbxproj, 'w') as f:
        f.write(content)
    print('GIFImageView.swift added to project successfully.')
