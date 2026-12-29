"""Audit FitSync GIFs with Pillow. Pass --bundle /path/to/FitSync.app after building."""
import argparse
import hashlib
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
MEDIA = ROOT / 'FitSync/ExerciseGIFs'


def catalog():
    swift = (ROOT / 'FitSync/Models/Exercise.swift').read_text()

    def mapping(name):
        body = swift.split('static let ' + name + ' = [')[1].split('    ]')[0]
        return json.loads('{' + body.rstrip().rstrip(',') + '}')

    def key(name):
        return ''.join(c for c in name.lower() if c.isalnum())

    aliases = {key(a): key(b) for a, b in mapping('aliases').items()}
    rows = list(mapping('identifiers').items())
    rows.extend((e['name'], e['id']) for e in json.loads(
        (ROOT / 'FitSync/WorkoutLibrary.json').read_text())['exercises'])
    assets = {}
    ids = set()
    for name, uid in rows:
        token = aliases.get(key(name), key(name))
        if token in ('inclinetreadmillwalking', 'inclinetreadmillwalk'):
            token = 'inclinetreadmill'
        if uid.lower() in ids or token + '-male.gif' in assets:
            raise ValueError('Conflicting mapping for ' + name)
        ids.add(uid.lower())
        for gender in ('male', 'female'):
            assets[f'{token}-{gender}.gif'] = (uid, name, gender)
    return assets


def inspect_gif(path):
    data = path.read_bytes()
    info = dict(file_size_bytes=len(data), sha256=hashlib.sha256(data).hexdigest())
    try:
        with Image.open(path, formats=['GIF']) as im:
            info.update(width=im.width, height=im.height, loop=im.info.get('loop', 'absent'),
                        frame_count=im.n_frames, duration_ms=0)
            changed = False
            for i in range(im.n_frames):
                im.seek(i)
                pixels = im.convert('RGBA').tobytes()
                if not i:
                    first = pixels
                changed |= pixels != first
                info['duration_ms'] += im.info.get('duration', 0)
            if not changed or not data.endswith(b';'):
                raise ValueError('static or missing GIF trailer')
    except Exception as error:
        info['error'] = str(error)
    return info


def import_reviewed(source):
    """Replay only reviewed CSV matches, including corrections to misleading filenames."""
    import csv
    import zipfile
    assets = catalog()
    hashes = {hashlib.sha256(p.read_bytes()).hexdigest() for p in MEDIA.glob('*.gif')}
    copied = 0
    with (ROOT / 'Documentation/ExerciseGIFAudit.csv').open() as audit:
        for row in csv.DictReader(audit):
            if row['integration_status'] != 'IMPORTED':
                continue
            name = row['new_asset']
            if assets.get(name) != (row['exercise_id'], row['exercise_name'], 'male'):
                raise ValueError('Unexpected destination ' + name)
            path = MEDIA / name
            digest = row['sha256']
            if path.exists():
                if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
                    raise ValueError('Existing asset differs ' + name)
                continue
            if digest in hashes:
                raise ValueError('Already stored under another filename ' + name)
            archive, separator, member = row['source_filename'].partition('.zip/')
            origin = (source / (archive + ('.zip' if separator else ''))).resolve()
            if source.resolve() not in origin.parents:
                raise ValueError('Path outside source')
            if separator:
                with zipfile.ZipFile(origin) as batch:
                    if batch.getinfo(member).file_size != int(row['file_size_bytes']):
                        raise ValueError('Unexpected member size ' + member)
                    data = batch.read(member)
            else:
                data = origin.read_bytes()
            if hashlib.sha256(data).hexdigest() != digest:
                raise ValueError('Source differs from reviewed GIF ' + name)
            with path.open('xb') as output:
                output.write(data)
            hashes.add(digest)
            copied += 1
    print('Copied', copied, 'reviewed GIFs')


def validate(bundle):
    import csv
    assets = catalog()
    with (ROOT / 'Documentation/ExerciseGIFAudit.csv').open() as audit:
        expected = {r['new_asset']: r for r in csv.DictReader(audit) if r['new_asset']}
    files = {p.relative_to(MEDIA).as_posix(): p for p in MEDIA.rglob('*')
             if p.suffix.lower() == '.gif'}
    errors = []
    seen = {}
    manifest = json.loads((MEDIA / 'provenance.json').read_text())
    docs = ROOT / 'Documentation'
    with (docs / 'FITSYNC_EXERCISE_MEDIA_MANIFEST.csv').open() as stream:
        slots = list(csv.DictReader(stream))
    inventory = {r['expected']: r for r in slots}
    if len(slots) != len(assets) or inventory.keys() != assets.keys():
        errors.append('Stale or repeated media slots')
    for name, (uid, title, gender) in assets.items():
        slot = inventory.get(name, {})
        if (slot.get('id'), slot.get('name'), slot.get('avatar')) != (uid, title, gender):
            errors.append('Slot identity mismatch ' + name)
        if slot.get('existing') != (name if name in files else '') or slot.get('format') != 'gif':
            errors.append('Stale media inventory ' + name)
        if slot.get('source') != manifest.get('bundled:' + name, {}).get('classification', 'unknown'):
            errors.append('Provenance mismatch ' + name)
    jobs = json.loads((docs / 'FITSYNC_AI_GENERATOR_MANIFEST.json').read_text())
    missing = {(uid, name) for name, (uid, _, gender) in assets.items() if gender == 'male' and name not in files}
    requested = [(r['id'], r['filename']) for r in jobs['jobs']]
    if jobs['schemaVersion'] != 1 or len(requested) != len(missing) or set(requested) != missing:
        errors.append('Invalid generator queue')
    for key, record in manifest.items():
        if record.get('classification') not in {'aiGenerated','licensed','manuallyCreated','unknown'}:
            errors.append('Invalid classification ' + key)
        if record.get('isVerified') and not any(record.get(k) for k in ('generationMethod','sourceURL','licenseIdentifier')):
            errors.append('Missing provenance evidence ' + key)
        if key.startswith('bundled:') and (key[8:] not in files or record.get('assetID', key) != key):
            errors.append('Broken provenance mapping ' + key)
    for name, row in expected.items():
        if name not in files or assets.get(name) != tuple(row[k] for k in ('exercise_id', 'exercise_name', 'gender')):
            errors.append('Missing or changed mapping ' + name)
        if row['media_source'] == 'aiGenerated':
            record = manifest.get('bundled:' + name, {})
            if record.get('classification') != 'aiGenerated' or record.get('isVerified') is not True:
                errors.append('Missing disclosure ' + name)
    for name, path in sorted(files.items()):
        info = inspect_gif(path)
        if 'error' in info:
            errors.append(f"Invalid {name}: {info['error']}")
        if name in assets and any(str(info.get(k)) != inventory.get(name, {}).get(k)
                                  for k in ('sha256','width','height','frame_count','duration_ms','file_size_bytes')):
            errors.append('Stale file evidence ' + name)
        if name.lower() != name:
            errors.append('Incorrect case ' + name)
        if name not in assets:
            print('Orphan or retired alias:', name)
        digest = info['sha256']
        if name in expected and expected[name]['sha256'] != digest:
            errors.append('Asset changed since audit ' + name)
        if digest in seen:
            message = f'Duplicate: {name} and {seen[digest]}'
            if name in assets and seen[digest] in assets:
                errors.append(message)
            else:
                print(message)
        if name in assets or digest not in seen:
            seen[digest] = name
    if bundle:
        directory = bundle / 'ExerciseGIFs'
        bundled = {p.relative_to(directory).as_posix(): p for p in directory.rglob('*') if p.is_file()}
        for name, path in {**files, 'provenance.json': MEDIA / 'provenance.json'}.items():
            if name not in bundled or path.read_bytes() != bundled[name].read_bytes():
                errors.append('Missing or changed in bundle ' + name)
    for gender in ('male', 'female'):
        missing = sorted(assets[n][1] for n in assets.keys() - files.keys() if assets[n][2] == gender)
        print(f'Missing {gender} ({len(missing)}):', ', '.join(missing))
    print('WARNING license evidence missing for', sum(not manifest.get('bundled:' + n, {}).get('licenseIdentifier') for n in files), 'files')
    print(len(files), 'GIFs checked,', len(errors), 'errors')
    if errors:
        raise SystemExit('\n'.join(errors))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--bundle', type=Path)
    parser.add_argument('--import-from', type=Path, help='Restore missing reviewed assets from the original batches')
    args = parser.parse_args()
    if args.import_from:
        import_reviewed(args.import_from)
    validate(args.bundle)
