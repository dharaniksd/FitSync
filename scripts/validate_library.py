"""Run from the repository root using python3 scripts/validate_library.py."""
from check_registry import *
import math
data = json.loads(read('FitSync/WorkoutLibrary.json'))
assert data['version'] == 2
from tracking import audit
profiles = audit(data)
for profile in profiles.values():
    required, optional = map(set, (profile['required'], profile['optional']))
    assert required and not required & optional
    assert required | optional <= {'external','added','assistance','perHand','reps','duration','distance','hold','side','level'}
    if profile['category'] in ('mobility','stretch'):
        assert not {'distance','level'} & (required | optional)

def indexed(kind):
    records = data[kind]
    result = {x['id']:x for x in records}
    assert len(records) == len(result)
    assert len({key(x.get('name',x.get('title'))) for x in records}) == len(records)
    for i in result: uuid.UUID(i)
    return result
moves = indexed('exercises')
sessions = indexed('templates')
plans = indexed('plans')
legacy = {i:n for n,i in ids.items()}
assert len(set(legacy)|set(moves)|set(sessions)|set(plans)) == len(legacy)+len(moves)+len(sessions)+len(plans)
all_names = set(ids)|{x['name'] for x in moves.values()}
assert len(set(map(resolve,all_names))) == len(legacy)+len(moves)
assert not (missing - aliases.keys() - all_names - ambiguous)
assert len(re.findall(r'upsertTemplate\(title: "',read('FitSync/SeedData.swift'))) == 8
assert len(re.findall(r'let plan = WorkoutPlan\(',plan)) == 9
for m in moves.values():
    assert m['cue'] and m['gear'] and m['family'] and m['muscle']
    assert m['unit'] in {'reps','seconds','side','metres'}
    assert m['impact'] in {'low','high'} and m['level'] in range(1,4)
    assert m['unit']!='metres' or m['name']=='Sprint 40m'
for t in sessions.values():
    assert t['items'] and t['warm']>0 and t['cool']>0
    total=60*(t['warm']+t['cool'])
    for i in t['items']:
        assert i['id'] in moves or i['id'] in legacy
        assert 1<=i['sets']<=5 and 0<=i['rest']<=300
        assert 0<i['value']<=(3600 if i['unit']=='seconds' else 25)
        if i['id'] in moves:
            m=moves[i['id']]
            assert m['unit']==i['unit']
            assert set(m['gear'])-{'Bodyweight'} <= set(t['gear'])
            assert m['level']<=t['level'] and (t['high'] or m['impact']=='low')
        total+=i['sets']*i['value']*{'seconds':1,'side':8,'reps':4}[i['unit']]+(i['sets']-1)*i['rest']+30
    assert math.ceil(total/60)==t['minutes'] and 3<=t['minutes']<=90
for p in plans.values():
    days=p['days']
    assert len(days)==len(set(days))==len(p['templates']) and set(days)<set(range(1,8))
    assert 2<=len(days)<=4 and p['nextTitle'] in {q['title'] for q in plans.values()}
    linked=[sessions[i] for i in p['templates']]
    assert p['minutes']==max(t['minutes'] for t in linked)
    assert p['level']==max(t['level'] for t in linked)
    assert p['high']==any(t['high'] for t in linked)
    assert set(p['gear'])=={g for t in linked for g in t['gear']}
    if p['level']==1:
        assert not p['high'] and all(i['sets']<=2 for t in linked for i in t['items'])
families=mapping('families')
groups={}
for n in sorted(ids):groups.setdefault(families.get(key(n),key(n)),[]).append(n)
for m in moves.values():groups.setdefault(m['family'],[]).append(m['name'])
shared={k:v for k,v in groups.items() if len(v)>1}
if __name__ == "__main__":
    (docs/'EXERCISE_FAMILIES.md').write_text('# Exercise families\n\nFamily membership helps browsing. Records remain keyed by exercise UUID. Some groups describe a training activity rather than an interchangeable technique.\n\n'+''.join(f'- {k} — {", ".join(v)}\n' for k,v in sorted(shared.items())))
print('Validated',len(all_names),'movements,',len(sessions)+8,'sessions,',len(plans)+9,'plans,',len(groups),'family keys,',len(shared),'multi-member families,',sum(map(len,shared.values())),'related movements')

# M4 cross-checks use reviewed vocabulary, never inferred groups or automatic merges.
assert set(families) <= {key(n) for n in ids}, 'ERROR unknown family member'
assert all(f.strip() for f in families.values()), 'ERROR empty family'
assert all(key(n) == resolve(n) for n in all_names), 'ERROR alias shadows a canonical name'
assert all(resolve(alias) == key(target) for alias, target in aliases.items())
gear = set(re.findall(r'case \w+ = "([^"]+)"', read('FitSync/Helpers/UserSettings.swift')
                      .split('enum Equipment:')[1].split('}')[0]))
gear.update({'Battle ropes', 'Box', 'Chair', 'Cones', 'Foam roller', 'Medicine ball', 'Pull-up bar',
             'Stability ball', 'Suspension trainer', 'Trap bar', 'Wall'})
muscles = set(re.findall(r'case \w+\s*= "([^"]+)"', read('FitSync/Views/Exercises/MuscleMapView.swift')
                         .split('enum MuscleGroup:')[1].split('static func groups')[0]))
muscles.update({'Adductors', 'Back', 'Cardio', 'Core', 'Flexibility', 'Plyometric', 'Quads', 'Trapezius'})
for m in moves.values():
    assert set(m['gear']) <= gear, 'ERROR equipment ' + m['name']
    assert set([m['muscle']] + m['secondary']) <= muscles, 'ERROR muscle ' + m['name']
    assert m['muscle'] not in m['secondary'], 'ERROR overlapping muscle roles'
for profile in profiles.values():
    fields = profile['required'] + profile['optional']
    assert len(fields) == len(set(fields)) and 'side' not in profile['required']
    assert len(set(fields) & {'added','external','perHand','assistance'}) <= 1
    assert not {'hold','duration'} <= set(fields)
print('INFO canonical names, alias targets, family keys, expansion equipment, muscle roles and tracking checked')
