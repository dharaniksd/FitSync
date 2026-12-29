"""Offline regression fixtures for the M4 intake contract."""
import json
import tempfile
import unittest
from pathlib import Path
from media_inventory import MEDIA, ROOT, catalog, inspect_gif, validate_delivery, rows


class MediaTests(unittest.TestCase):
    def test_mapping_and_missing(self):
        assets = catalog()
        self.assertEqual(len(assets), 678)
        self.assertEqual(assets['inclinetreadmill-male.gif'][1], 'Incline Treadmill Walk')
        self.assertNotIn('pullups-male.gif', assets)
        self.assertEqual(assets['pullup-male.gif'][1], 'Pull-Up')
        self.assertTrue((MEDIA / 'pullup-male.gif').is_file())
        self.assertFalse((MEDIA / 'badminton-male.gif').exists())

    def test_delivery_rejects_corruption_duplicates_and_wrong_id(self):
        filename = 'badminton-male.gif'
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / filename
            path.write_bytes((MEDIA / 'benchpress-male.gif').read_bytes())
            record = dict(inspect_gif(path), filename=filename, format='gif', schemaVersion=1,
                          id=catalog()[filename][0], source='manuallyCreated', assetVersion='fixture',
                          license='fixture', validation='pending', attribution='fixture')
            manifest = path.with_suffix('.json')
            manifest.write_text(json.dumps(record))
            with self.assertRaisesRegex(ValueError, 'Duplicate'):
                validate_delivery(manifest)
            path.write_bytes(b'GIF89a')
            with self.assertRaisesRegex(ValueError, 'Invalid animation'):
                validate_delivery(manifest)
            manifest.write_text(json.dumps(dict(record, id='wrong')))
            with self.assertRaisesRegex(ValueError, 'mapping'):
                validate_delivery(manifest)

    def test_disclosure_routes(self):
        views = ROOT / 'FitSync/Views'
        settings = (views / 'Settings/SettingsView.swift').read_text()
        detail = (views / 'Exercises/ExerciseDetailView.swift').read_text()
        self.assertEqual(settings.count('AIContentDisclosureView()'), 1)
        self.assertEqual(detail.count('Some exercise demonstrations in FitSync are AI-generated.'), 1)
        self.assertIn('return media.provenance.requiresDisclosure', detail)
        self.assertIn('if media.provenance.requiresDisclosure', detail)
        self.assertIn('isThumbnail: true', (views / 'Exercises/ExercisesView.swift').read_text())

    def test_no_regeneration_of_existing_assets(self):
        available = {x['id'] for x in rows('FITSYNC_EXERCISE_MEDIA_MANIFEST.csv')
                     if x['existing'] and x['avatar'] == 'male'}
        manifest = json.loads((ROOT / 'Documentation/FITSYNC_AI_GENERATOR_MANIFEST.json').read_text())
        for job in manifest['jobs']:
            self.assertNotIn(job['id'], available)
            self.assertEqual(job['avatar'], 'male')
            self.assertEqual(job['format'], 'gif')


if __name__ == '__main__':
    unittest.main()
