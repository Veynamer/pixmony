"""验证 CI 生成的 HAP 是否包含原生库和 ArkUI 字节码。"""
from pathlib import Path
import sys
import zipfile


def inspect(path):
    with zipfile.ZipFile(path) as package:
        names = set(package.namelist())
    required = {'module.json', 'resources.index', 'ets/modules.abc',
                'libs/arm64-v8a/libpixmony.so', 'libs/x86_64/libpixmony.so'}
    missing = required - names
    if missing:
        raise ValueError(f'{path}: missing {sorted(missing)}')


if __name__ == '__main__':
    packages = list(Path(sys.argv[1] if len(sys.argv) > 1 else 'entry/build').rglob('*.hap'))
    if not packages:
        raise SystemExit('No HAP package found')
    for path in packages:
        inspect(path)
        print(f'Package verified: {path}')
