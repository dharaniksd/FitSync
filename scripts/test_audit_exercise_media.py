import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from PIL import Image
import audit_exercise_media as audit


class AuditTests(unittest.TestCase):
    def test_tennis(self):
        items = {kind: url for name, kind, url in audit.references() if name == 'Tennis'}
        excluded = audit.exclusions()['Tennis']
        self.assertIn(items['video'].removeprefix(audit.WATCH), excluded)
        self.assertIn(items['remote GIF'], excluded)
        self.assertNotIn(items['photo'], excluded)

    def test_urls(self):
        self.assertTrue(audit.valid(audit.WATCH + 'B2ariSf-WJ4'))
        for url in [audit.WATCH + 'bad', 'https://youtube.com.example/watch?v=B2ariSf-WJ4',
                    'http://images.unsplash.com/foo', 'https://[']:
            self.assertFalse(audit.valid(url))

    def test_offline_is_inconclusive(self):
        with patch.object(audit.subprocess, 'run', side_effect=TimeoutError()):
            self.assertTrue(audit.probe(audit.WATCH + 'B2ariSf-WJ4').startswith('Inconclusive'))

    def test_local_failures(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / 'fixture.gif'
            self.assertEqual(audit.inspect_local(path)[0], 'MISSING_ASSET')
            path.write_bytes(b'bad')
            self.assertEqual(audit.inspect_local(path)[0], 'CORRUPTED_ASSET')
            Image.new('RGB', (12, 12)).save(path)
            self.assertEqual(audit.inspect_local(path)[0], 'INVALID_ANIMATION')
            path = path.with_suffix('.png')
            path.write_bytes(b'bad')
            self.assertEqual(audit.inspect_local(path)[0], 'CORRUPTED_ASSET')


if __name__ == '__main__':
    unittest.main()
