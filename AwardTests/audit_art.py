"""Run from the project root with Pillow. Optionally pass the original batch folder."""
import csv
import hashlib
import json
from pathlib import Path
import sys
from collections import defaultdict
from zipfile import ZipFile
from PIL import Image

root = Path("FitSync")
catalog = json.loads((root / "achievements.json").read_text())
rules = catalog["achievements"]
assert len(rules) == len({r["id"] for r in rules}) == len({r["assetName"] for r in rules}) == 130
assets = root / "Assets.xcassets"
assert {p.stem for p in assets.rglob("award_*.imageset")} == {r["assetName"] for r in rules}
assert len(list(assets.rglob("award_*.imageset"))) == len(rules)
rewards = json.loads((root / "xp_ranks.json").read_text())
families = defaultdict(list)
for rule in rules:
    assert rule['enabled'] and not rule['repeatable'] and rule['operator'] == 'gte'
    assert rule['targetValue'] > 0 and rewards['xpByTier'][rule['tier']] == rule['xpReward']
    families[rule['metric'], json.dumps(rule['parameters'], sort_keys=True)].append(rule)
for group in families.values():
    ordered = sorted(group, key=lambda r: r['targetValue'])
    assert all(a['targetValue'] < b['targetValue'] and a['xpReward'] <= b['xpReward']
               for a, b in zip(ordered, ordered[1:])), group

batches = {}
refresh = '--refresh' in sys.argv
if refresh:
    sys.argv.remove('--refresh')
if len(sys.argv) > 1:
    folder = Path(sys.argv[1])
    starter = folder / "GymAchievements_v1"
    source_records = json.loads((starter / "achievement_manifest.json").read_text())
    originals = {item["achievementId"]: item for item in source_records["imageFiles"]
                 if item.get("classification") == "milestone_artwork"}
    assert len(originals) == 19
    original = json.loads((folder / "GymAchievements_v1/achievements.json").read_text())
    for rule in original["achievements"]:
        rule["artworkStatus"] = "ready"
    assert original == catalog
    source_rewards = folder / 'GymAchievements_v1/xp_ranks.json'
    if source_rewards.exists():
        # V2 deliberately replaces the unreachable 100,000 XP schedule. Keep original payouts.
        v1 = json.loads(source_rewards.read_text())
        assert v1['xpByTier'] == rewards['xpByTier']
        assert [r['minimumXP'] for r in v1['ranks'][:4]] == [r['minimumXP'] for r in rewards['ranks'][:4]]
        assert len(rewards['ranks']) == 100 and rewards['ranks'][-1]['minimumXP'] == 20000
    for path in folder.glob("GymAchievements*.zip"):
        with ZipFile(path) as archive:
            for name in archive.namelist():
                if ".imageset/" in name and name.endswith(".png"):
                    batches[path.name, Path(name).stem] = hashlib.sha256(archive.read(name)).digest()
seen = set()
with open("AwardTests/Inventory.csv") as file:
    rows = list(csv.DictReader(file))
assert len(rows) == len(rules)
for r, row in zip(rules, rows):
    key = r["assetName"]
    assert all((json.dumps(r[field], sort_keys=True) if field == "parameters" else str(r[field])) == row[field] for field in row.keys() & r.keys()), key
    assert r["artworkStatus"] == "ready"
    directory = assets / (key + ".imageset")
    metadata = json.loads((directory / "Contents.json").read_text())
    assert metadata["info"]["version"] == 1
    assert [i["filename"] for i in metadata["images"] if i.get("filename") and i["idiom"] == "universal"] == [key + ".png"]
    png = directory / (key + ".png")
    with Image.open(png) as image:
        image.load()
        assert image.format == "PNG" and image.getchannel("A").getextrema() == (0, 255), key
    digest = hashlib.sha256(png.read_bytes()).digest()
    assert digest not in seen, key
    seen.add(digest)
    evidence = dict(expectedFilename=key + ".png", actualFilename=png.name,
                    bytes=str(png.stat().st_size), width=str(image.width), height=str(image.height),
                    alpha="transparent", sha256=digest.hex(), mapping="exact universal image set",
                    license="unverified", visualReview="pending", enabled=str(r["enabled"]),
                    repeatable=str(r["repeatable"]))
    if refresh:
        row.update(evidence)
    else:
        assert all(row.get(k) == value for k, value in evidence.items()), key
    if len(sys.argv) > 1 and row["source"] == "Existing":
        record = originals[r["id"]]
        source = starter / record["packagePath"]
        assert source.name == png.name and hashlib.sha256(source.read_bytes()).digest() == digest
    if len(sys.argv) > 1 and row["source"].endswith(".zip"):
        assert batches[row["source"], key] == digest, key
print(len(seen), "unique transparent badges,", sum(r["xpReward"] for r in rules), "XP")

if refresh:
    with open("AwardTests/Inventory.csv", "w", newline="") as file:
        writer = csv.DictWriter(file, fieldnames=rows[0], lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
print(len(families), "metric and parameter groups checked")
