import hashlib
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'scripts/prepare_artifacts.py'
spec = importlib.util.spec_from_file_location('artifacts', SCRIPT)
artifacts = importlib.util.module_from_spec(spec)
spec.loader.exec_module(artifacts)


class ArtifactTests(unittest.TestCase):
    def test_named_hap_and_info_match_source_bytes(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            package = root / 'entry/build/default/entry-default-unsigned.hap'
            package.parent.mkdir(parents=True)
            package.write_bytes(b'package-fixture')
            (root / 'AppScope').mkdir()
            (root / 'AppScope/app.json5').write_text(json.dumps({'app': {
                'versionName': '0.1.0', 'versionCode': 10000}}))
            target = artifacts.prepare(root, {'GITHUB_RUN_NUMBER': '12', 'GITHUB_SHA': 'revision'})
            self.assertEqual(target.name, 'Pixmony-0.1.0-build12-unsigned.hap')
            self.assertEqual(target.read_bytes(), package.read_bytes())
            info = (root / 'dist/BUILD-INFO.txt').read_text()
            self.assertIn(hashlib.sha256(package.read_bytes()).hexdigest(), info)
            self.assertIn('/tree/revision', info)
            self.assertEqual(len(list((root / 'dist').iterdir())), 2)

    def test_missing_or_ambiguous_hap_blocks_publication(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            with self.assertRaisesRegex(ValueError, 'exactly one'):
                artifacts.prepare(root, {})
            path = root / 'entry/build'
            path.mkdir(parents=True)
            for name in ('first', 'second'):
                (path / f'{name}-unsigned.hap').write_bytes(b'fixture')
            with self.assertRaisesRegex(ValueError, 'exactly one'):
                artifacts.prepare(root, {})
