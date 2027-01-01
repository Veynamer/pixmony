import importlib.util
from pathlib import Path
import tempfile
import unittest
import zipfile

SCRIPT = Path(__file__).resolve().parents[1] / 'scripts/check_package.py'
spec = importlib.util.spec_from_file_location('package_check', SCRIPT)
package_check = importlib.util.module_from_spec(spec)
spec.loader.exec_module(package_check)


class PackageCheck(unittest.TestCase):
    def test_rejects_hap_without_cpp_core(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'incomplete.hap'
            with zipfile.ZipFile(path, 'w') as package:
                for name in ['module.json', 'resources.index', 'ets/modules.abc']:
                    package.writestr(name, b'fixture')
            with self.assertRaisesRegex(ValueError, 'libpixmony.so'):
                package_check.inspect(path)

    def test_accepts_required_package_structure(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'complete.hap'
            with zipfile.ZipFile(path, 'w') as package:
                for name in ['module.json', 'resources.index', 'ets/modules.abc',
                             'libs/arm64-v8a/libpixmony.so', 'libs/x86_64/libpixmony.so']:
                    package.writestr(name, b'fixture')
            package_check.inspect(path)
