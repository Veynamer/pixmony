import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('sdk_checker', ROOT / 'scripts/check_sdk.py')
sdk_checker = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sdk_checker)


class InstalledSdkChecks(unittest.TestCase):
    def fixture(self, root, api_version):
        files = {
            'openharmony/ets/oh-uni-package.json': json.dumps({'apiVersion': api_version}),
            'openharmony/ets/api/@ohos.arkui.uiMaterial.d.ts': 'declare namespace uiMaterial {}',
            'openharmony/ets/api/@ohos.arkui.advanced.SegmentButtonV2.d.ets': 'backgroundSystemMaterial',
            'hms/ets/kits/@kit.UIDesignKit.d.ts': 'export {};',
        }
        for name, content in files.items():
            path = root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(content)

    def test_api24_cannot_pass_as_api26(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            self.fixture(root, 24)
            with self.assertRaisesRegex(ValueError, 'must be API 26'):
                sdk_checker.check(root)
            manifest = root / 'openharmony/ets/oh-uni-package.json'
            manifest.write_text(json.dumps({'apiVersion': 26}))
            self.assertEqual(sdk_checker.check(root)['apiVersion'], 26)

    def test_sdk_without_material_api_blocks_build(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            self.fixture(root, 26)
            (root / 'openharmony/ets/api/@ohos.arkui.uiMaterial.d.ts').unlink()
            with self.assertRaisesRegex(ValueError, 'uiMaterial declarations are missing'):
                sdk_checker.check(root)
