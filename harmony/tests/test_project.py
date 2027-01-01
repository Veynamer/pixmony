import importlib.util
from pathlib import Path
import json
import tempfile
import unittest
import shutil

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('checker', ROOT / 'scripts/check_project.py')
checker = importlib.util.module_from_spec(spec)
spec.loader.exec_module(checker)


class ProjectChecks(unittest.TestCase):
    def test_project_is_consistent(self):
        self.assertEqual(checker.check(), [])

    def test_checker_blocks_missing_translation(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / 'harmony'
            shutil.copytree(ROOT, root, ignore=shutil.ignore_patterns('__pycache__'))
            strings = root / 'entry/src/main/resources/ru/element/string.json'
            data = json.loads(strings.read_text())
            data['string'].pop()
            strings.write_text(json.dumps(data))
            self.assertTrue(any('translations differ' in e for e in checker.check(root)))

    def test_checker_blocks_wrong_sdk(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / 'harmony'
            shutil.copytree(ROOT, root, ignore=shutil.ignore_patterns('__pycache__'))
            profile = root / 'build-profile.json5'
            profile.write_text(profile.read_text().replace('6.1.1(24)', '7.0.0(99)'))
            self.assertTrue(any('Compile SDK' in e for e in checker.check(root)))
