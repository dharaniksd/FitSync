"""Check frozen catalog keys against the actual Swift seed and plan definitions."""
import json, re, uuid
from pathlib import Path
from collections import Counter
root = Path(__file__).resolve().parents[1]
docs = root / 'Documentation'
def read(path):
    return (root / path).read_text()
def mapping(name):
    raw = read('FitSync/Models/Exercise.swift').split('static let ' + name + ' = [')[1].split('    ]')[0]
    return json.loads('{' + raw.rstrip().rstrip(',') + '}')
def key(s):
    return ''.join(c for c in s.lower() if c.isalnum())
aliases, ids, redirects = map(mapping, ['aliases','identifiers','redirects'])
seed = read('FitSync/SeedData.swift').split('let exercises:')[1].split('for ex in exercises')[0]
rows = re.findall(r'\(\s*"([^"]+)",\s*"([^"]*)",\s*"([^"]*)",\s*"([^"]*)"', seed)
names = [r[0] for r in rows]
assert len(set(names)) == len(names) == 125
assert set(ids) == set(names) - redirects.keys()
assert len(set(map(uuid.UUID, ids.values()))) == len(ids)
additional={l.split('|')[0] for l in read('scripts/movements.txt').splitlines() if not l.startswith(('#','@'))}
assert set(aliases.values()) <= ids.keys() | additional
index = {key(a):key(b) for a,b in aliases.items()}
assert len(index) == len(aliases)
def resolve(n):
    return index.get(key(n),key(n))
assert len(set(map(resolve,ids))) == len(ids)
assert all(resolve(n)=='pullup' for n in ['Pull Ups','pull-up','PULL_UP', 'pull—up'])
assert len(set(map(resolve,['Pull-Up','Assisted Pull-Up','Weighted Pull-Up','Bench Press','Dumbbell Bench Press','Deadlift','RDL']))) == 7
assert resolve('OHP') == 'overheadpress' and resolve('KB Swing') == 'kettlebellswings'
plan = read('FitSync/Models/DefaultPlansBuilder.swift')
missing = set(re.findall('exerciseName: "([^"]+)"',plan))-set(names)
assert missing == set(re.findall('^- (.+)$',read('FitSync-Workout-Library.md').split('## 51 plan names')[1].split('## Exercise catalog')[0],re.M))
ambiguous = {'Dumbbell Press','Cable Row','Seated Overhead Press','Tricep Dip'}
variations = {'Battle Rope Waves','Bodyweight Squat','Single Leg Box Jump','Rowing Machine Sprint','Sprint 40m','Treadmill Run','Treadmill Run/Walk','Treadmill Walk'}
def classify(n):
    if n in aliases:
        return 'Formatting' if key(n)==key(aliases[n]) else 'Verified alias'
    if n in ambiguous: return 'Ambiguous'
    if n in variations: return 'Variation'
    return 'Missing'
summary=Counter(map(classify,missing))
if __name__ == "__main__":
    (docs/'EXERCISE_ALIAS_MAPPING.md').write_text('# Exercise aliases\n\n| Plan label | Review | Existing target |\n|---|---|---|\n'+''.join(f'| {n} | {classify(n)} | {aliases.get(n,"—")} |\n' for n in sorted(missing))+'\n## All explicit mappings\n\n'+''.join(f'- {n} → {v}\n' for n,v in aliases.items())+'\nFull Body B does not specify the angle of Dumbbell Press. Cable Row lacks a posture. Seated Overhead Press lacks equipment. Tricep Dip lacks support type. Confirm before substitution.\n')
if __name__ == "__main__":
    (docs/'EXERCISE_DEDUPLICATION_REPORT.md').write_text('# Seed audit\n\n125 names, zero identical strings, seven equivalent pairs, 118 retained IDs.\n\n'+''.join(f'- {a} → {b}\n' for a,b in redirects.items())+'\nBoth rows describe bench-supported single-arm rows, prone curls, standing calf raises, cable pulls, rope skipping (legacy bodyweight label), stationary cycling or overhand pulls. Only seeded rows with the original equipment and matching tracking type qualify. Live install counts depend on the local store.\n\n'+str(dict(summary))+'\n')
print(len(ids),len(aliases),summary)
