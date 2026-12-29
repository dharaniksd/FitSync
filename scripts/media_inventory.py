"""Reconcile reviewed records without extracting archives or modifying source assets."""
import csv
import hashlib
import json
import zipfile
from collections import Counter
from pathlib import Path
from validate_gifs import ROOT, MEDIA, catalog, inspect_gif
from check_registry import mapping, key

DOC = ROOT / 'Documentation'


def rows(name):
    with (DOC / name).open() as stream:
        return list(csv.DictReader(stream))


def external(folder, audit):
    digests = Counter()
    for path in sorted(folder.rglob('*')):
        if path.suffix.lower() == '.gif':
            digests[hashlib.sha256(path.read_bytes()).hexdigest()] += 1
        elif path.suffix.lower() == '.zip':
            with zipfile.ZipFile(path) as archive:
                for member in archive.infolist():
                    if member.filename.lower().endswith('.gif'):
                        if member.file_size > 32000000:
                            raise ValueError(member.filename)
                        digests[hashlib.sha256(archive.read(member)).hexdigest()] += 1
    expected = Counter(r['sha256'] for r in audit if r['source_filename'])
    if expected != digests:
        raise ValueError(f'Changed external inventory, review required: {digests - expected}, {expected - digests}')
    print('INFO external matches', sum(digests.values()), 'unique', len(digests))


def build():
    matrix = {r['id']: r for r in rows('FITSYNC_EXERCISE_TRACKING_MATRIX.csv')}
    audit = rows('ExerciseGIFAudit.csv')
    reviewed = {r['new_asset']: r for r in audit if r['new_asset']}
    held = {r['exercise_id'] for r in audit if r['integration_status'] == 'AMBIGUOUS_MATCH'}
    provenance = json.loads((MEDIA / 'provenance.json').read_text())
    assets = catalog()
    families = mapping('families')
    inventory, jobs = [], []
    for filename, (uid, name, avatar) in sorted(assets.items()):
        m = matrix[uid.lower()]
        assert m['name'] == name
        row = reviewed.get(filename, {})
        path = MEDIA / filename
        assert path.exists() == bool(row), filename
        source = provenance.get('bundled:' + filename, {})
        status = 'integrated' if row else 'review hold' if avatar == 'male' and uid in held else 'missing'
        inventory.append(dict(id=uid, name=name, aliases=m['aliases'], avatar=avatar, expected=filename,
            existing=row.get('new_asset',''), format='gif', status=status,
            compatibility='animated GIF' if row else '', source=source.get('classification','unknown'),
            license=source.get('licenseIdentifier') or ('unverified' if row else ''),
            motion='review required' if row else '', **{k: row.get(k,'') for k in
            'source_filename file_size_bytes width height frame_count duration_ms sha256 match_method reason'.split()}))
        if avatar == 'male' and not row:
            uses = int(m['templateReferences']) + int(m['planReferences'])
            priority = 'hold' if uid in held or name == 'Standing Hamstring Hinge' else '1' if uses else '2'
            jobs.append(dict(id=uid, name=name, aliases=m['aliases'].split(' | ') if m['aliases'] else [],
                family=families.get(key(name), key(name)) if m['family'] == 'legacy' else m['family'], equipment=m['equipment'], primary=m['muscle'], secondary=m['secondary'],
                instructions=m['reason'].split('prescription. ', 1)[-1] if name != 'Standing Hamstring Hinge' else None, avatar=avatar, highlighting='primary and secondary', camera=None,
                motion='Confirm against reviewed instructions before generation', status=status,
                filename=filename, format='gif', priority=priority))
    with (DOC / 'FITSYNC_EXERCISE_MEDIA_MANIFEST.csv').open('w') as stream:
        writer = csv.DictWriter(stream, inventory[0], lineterminator='\n')
        writer.writeheader()
        writer.writerows(inventory)
    payload = dict(schemaVersion=1, requires=['generation record','model version','avatar rights','license reference',
        'attribution','motion approval','sha256'], jobs=sorted(jobs,key=lambda j:(j['priority'],j['name'])))
    (DOC / 'FITSYNC_AI_GENERATOR_MANIFEST.json').write_text(json.dumps(payload,indent=2,ensure_ascii=False)+'\n')
    print('INFO', Counter(j['priority'] for j in jobs), Counter(r['source'] for r in inventory if r['existing']))


def validate_delivery(path):
    record = json.loads(path.read_text())
    name = record['filename']
    if record['schemaVersion'] != 1 or catalog().get(name, (None,))[0] != record['id']:
        raise ValueError('Unrecognized version or mapping')
    asset = path.parent / name
    if asset.is_symlink() or record['format'] != 'gif' or (MEDIA / name).exists():
        raise ValueError('Unsupported or occupied slot')
    info = inspect_gif(asset)
    if 'error' in info or info['loop'] != 0 or any(info[k] != record[k] for k in
            ('width','height','frame_count','duration_ms','sha256')):
        raise ValueError('Invalid animation or metadata')
    if any(not str(record.get(k) or '').strip() for k in ('license','source','assetVersion','validation','attribution')):
        raise ValueError('Missing evidence')
    if record['source'] not in ('aiGenerated','licensed','manuallyCreated') or (
            record['source'] == 'aiGenerated' and not record.get('model')):
        raise ValueError('Unknown provenance')
    if any(hashlib.sha256(p.read_bytes()).hexdigest() == info['sha256'] for p in MEDIA.glob('*.gif')):
        raise ValueError('Duplicate content')
    print('INFO technical checks only. Motion and rights review required.')


if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument('--external', type=Path)
    parser.add_argument('--delivery', type=Path)
    args = parser.parse_args()
    if args.delivery:
        validate_delivery(args.delivery)
    else:
        if args.external:
            external(args.external, rows('ExerciseGIFAudit.csv'))
        build()
