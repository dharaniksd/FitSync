"""Read-only exercise media checks. Network probes never certify content."""
import argparse
import csv
import hashlib
import io
import json
import re
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.parse import urlsplit
import subprocess
from PIL import Image
from validate_gifs import ROOT, MEDIA, catalog, inspect_gif

DOC = ROOT / 'Documentation'
SEED = (ROOT / 'FitSync/SeedData.swift').read_text()
GIF_BASE = 'https://raw.githubusercontent.com/dharaniksd/GYM/main/exercise_gifs/'
WATCH = 'https://www.youtube.com/watch?v='
OEMBED = 'https://www.youtube.com/oembed?url='
THUMB = 'https://img.youtube.com/vi/'
pattern = r'\(\s*' + r'"([^"]*)"\s*,\s*' * 5 + r'"([^"]*)"\s*\)'
seeds = re.findall(pattern, SEED.split('let exercises:')[1])
gifs = dict(re.findall(r'"([^"]+)": "([^"]+\.gif)"', SEED))
assets = catalog()
names = {name: uid.lower() for uid, name, _ in assets.values()}


def references():
    for name, _, _, _, video, photo in seeds:
        if name not in names:
            continue  # redirects skipped by SeedData
        if video:
            yield name, 'video', WATCH + video
            yield name, 'thumbnail', THUMB + video + '/hqdefault.jpg'
        if photo:
            yield name, 'photo', photo
        if name in gifs:
            yield name, 'remote GIF', GIF_BASE + gifs[name]


def valid(url):
    try:
        parts = urlsplit(url)
        return (parts.scheme == 'https' and parts.netloc in {
            'images.unsplash.com', 'www.youtube.com', 'img.youtube.com',
            'raw.githubusercontent.com'} and not re.search(r'\s', url) and
            bool(parts.path.strip('/')) and
            (parts.netloc != 'www.youtube.com' or
             re.fullmatch(re.escape(WATCH) + r'[\w-]{11}', url, re.ASCII)))
    except ValueError:
        return False


def probe(url):
    target = OEMBED + url + '&format=json' if url.startswith(WATCH) else url
    try:
        result = subprocess.run(['curl', '-q', '-sSL', '--proto', '=https', '--max-time', '12',
                                 '--max-filesize', '16000000', '-w', '\n%{http_code} %{url_effective}',
                                 target], capture_output=True)
        if result.returncode:
            return 'Inconclusive ' + result.stderr.decode(errors='replace').strip()
        data, final = result.stdout.rsplit(b'\n', 1)
        code, effective = final.decode().split(' ', 1)
        redirect = ' redirected to ' + effective if effective != target else ''
        if code != '200':
            return 'Inconclusive HTTP ' + code + redirect
        if url.startswith(WATCH):
            return 'oEmbed ' + json.loads(data)['title'] + redirect
        with Image.open(io.BytesIO(data)) as im:
            for i in range(getattr(im, "n_frames", 1)):
                im.seek(i)
                im.load()
            return f'{im.format} {im.size} frames={getattr(im, "n_frames", 1)} sha256={hashlib.sha256(data).hexdigest()}' + redirect
    except Exception as error:
        return 'Inconclusive ' + str(error)


def network():
    urls = sorted({url for _, _, url in references() if valid(url)})
    with ThreadPoolExecutor(6) as pool:
        return dict(zip(urls, pool.map(probe, urls)))


def playback(url):
    result = subprocess.run(['curl', '-q', '-sSL', '--proto', '=https', '--max-time', '15',
                             '--max-filesize', '6000000', '-w', '\\n%{url_effective}', url],
                            capture_output=True)
    if result.returncode:
        return 'watch request inconclusive'
    page, _, final = result.stdout.decode(errors='replace').rpartition('\n')
    if final != url:
        return 'watch redirected to ' + final
    match = re.search(r'ytInitialPlayerResponse\s*=\s*', page)
    if match:
        try:
            player = json.JSONDecoder().raw_decode(page[match.end():])[0]
            item = player['playabilityStatus']
            return 'player ' + item['status'] + ' ' + item.get('reason', '')
        except (ValueError, KeyError, TypeError):
            pass
    return 'no player evidence'


def inspect_local(path):
    if not path.is_file():
        return 'MISSING_ASSET', 'No local file'
    if path.suffix.lower() == '.gif':
        info = inspect_gif(path)
        if 'error' in info:
            status = 'INVALID_ANIMATION' if 'static' in info['error'] else 'CORRUPTED_ASSET'
            return status, info['error']
        if not info['duration_ms']:
            return 'INVALID_ANIMATION', 'Zero duration'
        return 'MANUAL_REVIEW_REQUIRED', (
            f"{info['width']}x{info['height']} {info['frame_count']} frames "
            f"{info['duration_ms']} ms sha256={info['sha256']}")
    try:
        with Image.open(path) as im:
            im.load()
            return 'MANUAL_REVIEW_REQUIRED', f'{im.format} {im.size} orientation {im.getexif().get(274, 1)}'
    except Exception as error:
        return 'CORRUPTED_ASSET', str(error)


def diagrams():
    source = (ROOT / 'FitSync/Views/Exercises/MuscleMapView.swift').read_text()
    layers = set(re.findall(r'Layer\(\.\w+, "(\w+)"', source)) - {'glutes', 'forearms'}
    expected = {'Recovery_forearms'} | {
        f'Recovery_{gender}_{layer}' for gender in ('male', 'female')
        for layer in layers | {'front', 'back'}}
    sets = {p.stem: p for p in (ROOT / 'FitSync/Assets.xcassets').rglob('Recovery_*.imageset')}
    for key in sorted(expected | sets.keys()):
        if key not in sets:
            yield key, 'MISSING_ASSET', 'Missing imageset'
            continue
        images = json.loads((sets[key] / 'Contents.json').read_text())['images']
        files = [i['filename'] for i in images if i.get('filename')]
        if not files:
            yield key, 'MISSING_ASSET', 'Empty imageset'
        for filename in files:
            yield key, *inspect_local(sets[key] / filename)


def exclusions():
    source = (ROOT / 'FitSync/Models/ExerciseMedia.swift').read_text()
    body = source.split('let excluded: [String: Set<String>] = [')[1].split('    ]')[0]
    return json.loads('{' + body.rstrip().rstrip(',') + '}')


def validate(online=False):
    errors = []
    excluded = exclusions()
    refs = list(references())
    redirects = (ROOT / 'FitSync/Models/Exercise.swift').read_text().split('static let redirects = [')[1].split('    ]')[0]
    retired = set(re.findall(r'"([^"]+)":', redirects))
    registry = (ROOT / 'FitSync/Models/Exercise.swift').read_text().split('static let identifiers = [')[1].split('    ]')[0]
    expected = set(json.loads('{' + registry.rstrip().rstrip(',') + '}')) | retired
    if len(seeds) != len(expected) or {row[0] for row in seeds} != expected:
        errors.append('Check seed tuple parsing or duplicate definitions')
    if set(gifs) - names.keys() - retired or {s[0] for s in seeds} - names.keys() - retired:
        errors.append('Unknown exercise in seed mappings')
    if gifs != json.loads((ROOT / 'exercise_gifs/mapping.json').read_text()):
        errors.append('GIF mapping differs from SeedData')
    pairs = {(n, u.removeprefix(WATCH)) for n, _, u in refs}
    for n, values in excluded.items():
        for value in values:
            if (n, value) not in pairs:
                errors.append(f'Stale exclusion {n} {value}')
    provenance = json.loads((MEDIA / 'provenance.json').read_text())
    manifest = {}
    with (DOC / 'FITSYNC_EXERCISE_MEDIA_MANIFEST.csv').open() as stream:
        for row in csv.DictReader(stream):
            key = row['expected']
            if key in manifest or assets.get(key) != (row['id'], row['name'], row['avatar']):
                errors.append('Unknown ID or invalid mapping ' + key)
            manifest[key] = row
    if manifest.keys() != assets.keys():
        errors.append('Incomplete manifest')
    seen = {}
    missing = Counter()
    for key in sorted(assets.keys() | {p.name for p in MEDIA.glob('*.gif')}):
        status, detail = inspect_local(MEDIA / key)
        row = manifest.get(key, {})
        if status == 'MISSING_ASSET':
            missing[assets[key][2]] += 1
            print(status, key)
            if row.get('existing'):
                errors.append('Lost mapped asset ' + key)
            continue
        if status != 'MANUAL_REVIEW_REQUIRED':
            errors.append(f'{key} {status} {detail}')
        if not row:
            print('Unmapped bundle file', key)
            continue
        if row['existing'] != key or not row['sha256'] or row['sha256'] not in detail:
            errors.append('Check filename or checksum ' + key)
        digest = row['sha256']
        if digest in seen:
            errors.append('Duplicate active GIF ' + seen[digest] + ' ' + key)
        seen[digest] = key
        record = provenance.get('bundled:' + key, {})
        if not record.get('classification') or not record.get('licenseIdentifier'):
            print('Missing source or license metadata', key)
    for key, status, detail in diagrams():
        if status != 'MANUAL_REVIEW_REQUIRED':
            errors.append(f'{key} {status} {detail}')
    for filename in set(gifs.values()):
        if Path(filename).name != filename:
            errors.append('Invalid path ' + filename)
            continue
        status, detail = inspect_local(ROOT / 'exercise_gifs' / filename)
        if status != 'MANUAL_REVIEW_REQUIRED':
            errors.append(f'{filename} {status} {detail}')
    results = network() if online else {}
    videos = defaultdict(list)
    for n, kind, url in refs:
        if not valid(url):
            errors.append('Invalid URL ' + url)
            continue
        if kind == 'video':
            videos[url].append(n)
        if kind != 'thumbnail' and not provenance.get(('youtubeVideo:' if kind == 'video' else 'remoteImage:') + url.removeprefix(WATCH)):
            print('Missing source metadata', n, kind)
    for url, exercises in videos.items():
        if len(exercises) > 1:
            print('Shared video ID', url, exercises)
    if online:
        with ThreadPoolExecutor(4) as pool:
            for url, result in zip(videos, pool.map(playback, videos)):
                results[url] += ' | ' + result
        for url, result in results.items():
            print(url, result)
    print(len(names), 'exercises', len(videos), 'unique video IDs, gaps', missing)
    for error in errors:
        print('ERROR', error)
    return bool(errors)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--network', action='store_true')
    raise SystemExit(validate(parser.parse_args().network))
