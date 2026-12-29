"""Derive reviewed prescriptions separately from the frozen v2 interval targets."""
import csv
from check_registry import *

def audit(data, write=False):
    cardio = set(re.findall('"([^"]+)"', read('FitSync/SeedData.swift').split('cardioNames: Set<String> = [')[1].split(']')[0]))
    result, matrix = {}, []
    usage = Counter(i['id'] for t in data['templates'] for i in t['items'])
    plan_uses = Counter(resolve(n) for n in re.findall(r'exerciseName: "([^"]+)"', plan))
    template_defaults = {}
    for template in data['templates']:
        for target in template['items']:
            template_defaults.setdefault(target['id'], set()).add(f"{target['value']} {target['unit']}")
    for name, value in re.findall(r'ensureItem\(template: \w+, exerciseName: "([^"]+)", order: \d+, sets: \d+, reps: (\d+)\)', read('FitSync/SeedData.swift')):
        identity = ids.get(redirects.get(name, name))
        if identity:
            usage[identity] += 1
            unit = 'seconds' if name == 'Plank' else 'minutes' if name in ('Treadmill (Cardio)', 'Cycling (Cardio)') else 'reps'
            template_defaults.setdefault(identity, set()).add(f"{value} {unit}")
    seeded = [dict(name=n,id=ids[n],gear=[g],muscle=m,cue=c,family='legacy',
                   unit='seconds' if n.lower() in cardio or m.lower().startswith('cardio') else 'reps')
              for n,m,g,c in rows if n in ids]
    for e in seeded + data['exercises']:
        n,f,u,g = e['name'],e['family'],e['unit'],e['gear']
        old = 'cardio' if u in ('seconds','metres') else 'strength'
        side = u == 'side' or n in """Adductor Rock Back|Ankle Rock|Wall Calf Stretch|Shoulder Cross-Body Stretch|Overhead Triceps Stretch|Thoracic Spine Rotation|Open Book|Thread the Needle|Supine Figure Four|World's Greatest Stretch|Warrior I Pose|Pigeon Pose|Hamstring Stretch|Hip Flexor Stretch|Standing Hip Flexor Stretch|Side Plank|Single-Leg Balance|Supported Single-Leg Stand|Clock Reach|Seated Ankle Circles|Seated Side Bend|Seated Trunk Turn|Standing Torso Rotation|Hip Switches|Suitcase Carry|Kettlebell Rack Carry|One-arm Dumbbell Row|Bulgarian Split Squat|Concentration Curl|Lunges|Jump Lunges|Cable Kickbacks|Rotational Medicine Ball Throw|Supported Hip Extension|Supported Hip Abduction|Kickbacks|Standing Hamstring Hinge""".split('|')
        category = 'strength'
        fields = ['reps']
        load = 'added' if any('Bodyweight' in x or x in ('Suspension trainer','Resistance bands','Stability ball','Pull-up bar','Pull-Up Bar','Bench','Chair','Wall','Ankle Anchor') for x in g) else 'external'
        if set(g) & {'Dumbbells','Barbell','Kettlebells','Machines','Cables'}: load='external'
        if 'Resistance bands' in g: load=None
        if n in ('Assisted Dip','Assisted Pull-Up'): load = 'assistance'
        if n in ('Suitcase Carry','Kettlebell Rack Carry',"Farmer's Walk",'Sled Push','Sled Pull'):
            fields,load = ['distance','duration?'], 'perHand' if n=="Farmer's Walk" else 'external'
        elif n in ('Farmer Hold','Plank','Wall Sit','Hollow Hold','Bear Hover') or (f=='plank' and u=='seconds'):
            fields,load = ['hold'],'perHand' if n=='Farmer Hold' else None
        elif f=='breathing' or 'foam roll' in n.lower(): category,fields,load='recovery',['duration'],None
        elif f=='balance': category,fields,load='balance',['duration'],None
        # A sequence or alternating drill is timed as a whole. The catalogue
        # does not prescribe a repetition count or a single sustained hold.
        elif n in ('Stretching', 'Standing Hamstring Hinge'):
            category, fields, load = 'stretch', ['duration'], None
        elif n == 'Seated Punches':
            category, fields, load = 'mobility', ['duration'], None
        elif f in ('mobility','stretch'):
            category,fields,load='mobility',['reps','duration?'],None
            if (f=='stretch' and n not in ('Ankle Rock','Adductor Rock Back')) or n in ("Child's Pose",'Shoulder Cross-Body Stretch','Overhead Triceps Stretch','Supine Figure Four','Warrior I Pose','Downward Dog'):
                category,fields='stretch',['hold']
        elif f=='jump' or n in ('Box Jumps','Jump Lunges','Jump Squats','Skater Jumps'):
            category,fields,load='plyometric',['reps','duration?'],None
        elif f in ('conditioning','agility','march') or n in ('Mountain Climbers','High Knees','Butt Kicks','Jumping Jacks','Plank Jacks','Burpees','Agility Ladder Drills','Battle Ropes','Marching in Place','Jump Rope'):
            category,fields,load='conditioning',['reps','duration?'] if n in ('Mountain Climbers','Jumping Jacks','Plank Jacks','Burpees','Jump Rope') else ['duration'],None
        elif old=='cardio':
            category,fields,load='cardio',['duration'],None
            if f in ('running','walking','cycling','rowing') or n in ('Running','Walking','Jogging','Sprinting','Sprint Intervals','Brisk Walking','Cycling (Outdoor)','Swimming','Hiking','Trail Running','Rowing (Water)','Kayaking','Treadmill (Cardio)','Hill Running','Water Walking','Stationary Bike','Spin Cycling','Elliptical','Rowing Machine','Ski Erg'): fields.append('distance?')
            if f in ('cycling','rowing') or n in ('Stationary Bike','Spin Cycling','Elliptical','Rowing Machine','Ski Erg','Stair Climber'): fields.append('level?')
        if load: fields.insert(0,load+('?' if load=='added' else ''))
        required=[v for v in fields if '?' not in v]
        optional=[v[:-1] for v in fields if '?' in v]
        if side: optional.append('side')
        config=dict(category=category,required=required,optional=optional)
        result[e['id'].lower()]=config
        review = n == 'Standing Hamstring Hinge'
        evidence = {
            'Kickbacks': 'Both bundled demonstrations show one loaded arm and one supporting hand.',
            'Squats': 'Both demonstrations are unloaded. Seed equipment also permits a barbell.',
            'Battle Ropes': 'The Battle Rope alias has a 30-second plan interval.',
            'Stretching': 'The plan specifies a five-minute sequence of stretches.',
            'Seated Punches': 'All three chair templates prescribe alternating work for 30 or 90 seconds.',
            'Supported Weight Shift': 'Four supported balance templates prescribe 30-second intervals.',
            'Standing Hamstring Hinge': 'Three 30-second targets and a switch cue. Hold versus repeated hinge unspecified.',
        }
        prior=['duration','distance?','level?'] if old=='cardio' else ['external','reps']
        status='AMBIGUOUS — REVIEW REQUIRED' if review else 'INCORRECT CLASSIFICATION' if old!=category else 'INCORRECT TRACKING CONFIGURATION' if prior!=fields else 'INCORRECT LATERALITY' if side else 'VALID'
        units={'reps':'count','hold':'s','duration':'s','distance':'m','level':'1–10','side':'L/R/both'}
        matrix.append(dict(
            id=e['id'], name=n, original=old, classification=category,
            originalTracking=' '.join(prior), tracking=' '.join(fields),
            required=' '.join(required), optional=' '.join(optional),
            laterality='per side' if side else 'no side control',
            units=' '.join(x+'='+units.get(x,'kg') for x in required+optional),
            status=status, reason=f"{f}, {u} prescription. {e['cue']}" + (' ' + evidence[n] if n in evidence else ''),
            confidence='low' if review else 'medium' if n == 'Seated Punches' or (f == 'legacy' and n not in evidence) else 'high',
            review=review, equipment=', '.join(g), muscle=e['muscle'], family=f,
            secondary=', '.join(e.get('secondary', [])), templateReferences=usage[e['id']],
            planReferences=plan_uses[resolve(n)], aliases=' | '.join(a for a,b in aliases.items() if b==n),
            history='preserve raw measurements', originalUnit=u,
            quickDefault='10 reps' if 'reps' in required else '600 seconds' if category=='cardio' else 'unset',
            templateTargets=' | '.join(sorted(template_defaults.get(e['id'], []))),
            defaultCorrection='45 s previously seeded as 30 s' if n=='Plank' else '',
            originalLaterality='each side target' if u=='side' else 'unrecorded',
            classificationChanged=old!=category, trackingChanged=prior!=fields, sideControlAdded=side))
    for template in data['templates']:
        for target in template['items']:
            config=result[target['id']]
            fields=set(config['required']+config['optional'])
            assert fields & ({'duration','hold'} if target['unit']=='seconds' else {'reps'}), target
            assert target['unit']!='side' or 'side' in fields, target
    path=docs/'FITSYNC_EXERCISE_TRACKING_MATRIX.csv'
    if write:
        with path.open('w',newline='') as out:
            writer=csv.DictWriter(out,fieldnames=matrix[0],lineterminator='\n')
            writer.writeheader()
            writer.writerows(matrix)
    else:
        assert result==data['tracking'], 'Regenerate and review the tracking catalogue'
        with path.open() as src: assert list(csv.DictReader(src))==[{k:str(v) for k,v in r.items()} for r in matrix]
    print(len(matrix),Counter(r['status'] for r in matrix),[sum(r[a]!=r[b] for r in matrix) for a,b in [('original','classification'),('originalTracking','tracking')]],sum(r['laterality']=='per side' for r in matrix))
    return result

if __name__=='__main__':
    path=root/'FitSync/WorkoutLibrary.json'
    data=json.loads(path.read_text())
    data['tracking']=audit(data,True)
    path.write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
