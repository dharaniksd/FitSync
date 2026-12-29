"""Compile reviewed source rows to a local, reproducible catalog. No networking."""
from check_registry import *
from math import ceil

def uid(kind,name):
    return str(uuid.uuid5(uuid.NAMESPACE_URL,'fitsync/'+kind+'/'+name))

secondary={
    'squat':['Glutes','Core'],'deadlift':['Glutes','Hamstrings','Lower Back'],'bridge':['Hamstrings','Core'],
    'lunge':['Quadriceps','Glutes'],'step':['Quadriceps','Glutes'],'push-up':['Triceps','Shoulders','Core'],
    'bench-press':['Triceps','Shoulders'],'pull-up':['Biceps','Forearms'],'row':['Biceps','Rear Delts'],
    'overhead':['Triceps','Core'],'pulldown':['Biceps'],'carry':['Core','Forearms'],'plank':['Shoulders','Core'],
    'jump':['Calves','Glutes'],'leg-curl':['Glutes'],'stability':['Core'],'throw':['Core','Shoulders']}
catalog={}
for line in read('scripts/movements.txt').splitlines():
    if line.startswith('#'): continue
    if line.startswith('@'):
        gear,muscle,family,unit,level,impact=line[1:].split('|')
        continue
    name,cue=line.split('|')
    assert unit in ['reps','seconds','metres','side'] and level in '123' and impact in ['low','high']
    assert resolve(name) not in {resolve(n) for n in list(ids)+list(catalog)},name
    assert len(cue)>45 and gear and muscle
    catalog[name]=dict(secondary=[v for v in secondary.get(family,[]) if v!=muscle],id=uid('exercise',name),name=name,gear=gear.split('+'),muscle=muscle,family=family,unit=unit,level=int(level),impact=impact,cue=cue)
assert len(catalog)==len(set(x['id'] for x in catalog.values()))
assert missing - aliases.keys() - ambiguous <= catalog.keys()
print('New movements',len(catalog))
(docs/'EXERCISE_CATALOG.md').write_text('# Exercise catalog v2\n\nRequires fitness-professional review.\n\n| Movement | ID | Primary | Equipment | Unit |\n|---|---|---|---|---|\n'+''.join(f'| {n} | {ids[n]} | {m} | {e} | Legacy |\n' for n,m,e,_ in rows if n in ids)+''.join(f'| {n} | {x["id"]} | {x["muscle"]} | {", ".join(x["gear"])} | {x["unit"]} |\n' for n,x in catalog.items()))
files={p.stem.lower() for p in (root/'FitSync/ExerciseGIFs').glob('*.gif')}
absent={n:[sex for sex in ('male','female') if ('inclinetreadmill' if n == 'Incline Treadmill Walk' else key(n))+'-'+sex not in files] for n in list(ids)+list(catalog)}
print('Missing GIFs',sum(map(len,absent.values())))
(docs/'MISSING_EXERCISE_MEDIA.md').write_text('# Missing bundled demonstrations\n\nInventory by normalized filename. Remote links do not count. No new stills or GIFs supplied. Verify movement and equipment before adding assets.\n\n'+''.join(f'- {n} — {", ".join(v)}\n' for n,v in absent.items() if v))
short=dict(l.split(' ',1) for l in read('scripts/shortcuts.txt').splitlines())
moves=dict(catalog)
for n,m,e,_ in rows:
    if n not in ids: continue
    gear='Bodyweight'
    for g,ls in {'Machines':'legpress hack legext curlleg','Cables':'cablerow pulldown tri cablecurl','Dumbbells':'press curl lateral hammer rear','Barbell':'backsquat bbrow deadlift ohp barcurl brdl pushpress','Barbell+Bench':'bench close','Dumbbells+Bench':'incline onerow','Pull-up bar':'pull','Pull-up bar+Dip belt':'weighted','Cardio equipment':'bike erg elliptical'}.items():
        if n in [short[i] for i in ls.split()]: gear=g
    moves[n]=dict(id=ids[n],name=n,muscle=m,gear=gear.split('+'),level=2 if gear.startswith('Barbell') or n in ['Pull-Up','Running','Jogging','Weighted Pull-Up'] else 1,unit='seconds' if m.startswith('Cardio') else 'reps',impact='high' if n in ['Running','Jogging'] else 'low')
templates={}
for line in read('scripts/sessions.txt').splitlines():
    if line.startswith('#'):continue
    code,title,focus,sequence=line.split('|')
    items=[]
    for token in sequence.split():
        k,_,duration=token.partition(':')
        move=moves[short[k]]
        unit=move['unit']
        assert not duration or unit=='seconds',move
        items.append((move,duration))
    level=max([x['level'] for x,_ in items]+[{'Advanced':3,'Muscle':2,'Power':2,'Sport':2}.get(focus,1)])
    gear=sorted(set(g for x,_ in items for g in x['gear'])-{'Bodyweight'})
    brief=focus in ['Express','Warm-up','Cooldown']
    warm,cool=(1,1) if brief else (5,3) if level>1 else (3,2)
    total=60*(warm+cool)
    prescription=[]
    for x,duration in items:
        timed=x['unit']=='seconds'
        power=x.get('family') in ['power','throw','jump']
        sets=1 if brief or focus in ['Mobility','Endurance','Run'] or (timed and int(duration or 0)>=120) else 3 if focus in ['Muscle','Advanced','Strength'] and level>1 else 2
        value=int(duration or (20 if timed and x.get('family') in ['plank','stability','carry'] else 30 if timed else 3 if power else 5 if focus=='Advanced' else 6 if x['unit']=='side' else 8))
        rest=150 if power or focus=='Advanced' else 90 if focus in ['Strength','Muscle'] else 20 if brief or focus=='Mobility' else 45
        if focus=='Sport':rest=90
        total+=sets*value*(1 if timed else 8 if x['unit']=='side' else 4)+(sets-1)*rest+30
        prescription.append(dict(id=x['id'],sets=sets,unit=x['unit'],value=value,rest=rest))
    assert len({p['id'] for p in prescription})==len(items) and code not in templates
    templates[code]=dict(id=uid('template',code),title=title,focus=focus,level=level,gear=gear,minutes=ceil(total/60),warm=warm,cool=cool,high=any(x['impact']=='high' for x,_ in items),items=prescription)
assert len({x['id'] for x in templates.values()})==len(templates)==len({x['title'] for x in templates.values()})
assert len({tuple((i['id'],i['value']) for i in x['items']) for x in templates.values()})==len(templates)
byid={x['id']:n for n,x in moves.items()}
(docs/'WORKOUT_TEMPLATE_CATALOG.md').write_text('# Reusable sessions\n\n'+''.join(f'- {k} · {s["title"]} · {s["minutes"]} min · '+', '.join(byid[i['id']] for i in s['items'])+'\n' for k,s in templates.items()))
print('Templates',len(templates))
maintenance = {'No Equipment Full Body', 'Apartment Friendly', 'Standing Only', 'Active Aging Foundations',
               'Chair Based Fitness', 'Short Daily Practice', 'Office Breaks', 'Hotel Room Workout',
               'Minimal Equipment Travel', 'Hybrid Strength and Endurance', 'Bodyweight Strength',
               'Dumbbell Full Body', 'Walking Foundations', 'Cycling Endurance'}
plans=[]
for line in read('scripts/programs.txt').splitlines():
    name,goal,keys=line.split('|')
    sessions=[templates[k] for k in keys.split()]
    days={2:[2,5],3:[2,4,6],4:[2,3,5,6]}[len(sessions)]
    if name=='Weekend Strength':days=[7,1]
    level=max(s['level'] for s in sessions)
    high=any(s['high'] for s in sessions)
    assert level>1 or not high
    plans.append(dict(id=uid('plan',name),title=name,goal=goal,maintenance=name in maintenance,level=level,high=high,gear=sorted(set(g for s in sessions for g in s['gear'])),minutes=max(s['minutes'] for s in sessions),days=days,templates=[s['id'] for s in sessions]))
assert len(plans)==len(set(p['id'] for p in plans))==len(set(tuple(p['templates']) for p in plans))
for p in plans:
    options=[q for q in plans if q!=p and q['goal']==p['goal'] and q['level']<=p['level'] and set(q['gear'])<=set(p['gear']) and (not q['high'] or p['high'])]
    p['nextTitle']=options[0]['title'] if options else p['title']
assert {p['title'] for p in plans if p['maintenance']} == maintenance
print('Plans',len(plans))
(docs/'WORKOUT_PLAN_CATALOG.md').write_text('# Four-week foundations\n\nNumbers use Sunday = 1. Unlisted days are recovery days.\n\n'+''.join(f'- {p["title"]} · {p["goal"]} · up to {p["minutes"]} min · '+', '.join(str(d)+' '+next(t['title'] for t in templates.values() if t['id']==i) for d,i in zip(p['days'],p['templates']))+'\n' for p in plans))
data=dict(version=2,exercises=list(catalog.values()),templates=list(templates.values()),plans=plans)
from tracking import audit
data['tracking']=audit(data,True)
(root/'FitSync/WorkoutLibrary.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
