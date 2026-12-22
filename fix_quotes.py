import re

with open('GYM.xcodeproj/project.pbxproj', 'r') as f:
    content = f.read()

# Fix escaped quotes - replace \" with "
content = content.replace('\\"', '"')

with open('GYM.xcodeproj/project.pbxproj', 'w') as f:
    f.write(content)

print('Fixed escaped quotes')
