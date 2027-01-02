"""无需 SDK 或编译的项目结构检查。"""
from pathlib import Path
import hashlib
import json
import re

ROOT = Path(__file__).resolve().parents[1]


def check(root=ROOT):
    errors = []
    parsed = {}
    for pattern in ('*.json', '*.json5'):
        for path in root.rglob(pattern):
            if any(x in path.parts for x in ('oh_modules', 'build', '.hvigor')):
                continue
            try:
                parsed[path.relative_to(root).as_posix()] = json.loads(path.read_text())
            except (ValueError, OSError) as error:
                errors.append(f'{path}: {error}')
    resources = root / 'entry/src/main/resources'
    baseline = parsed.get('entry/src/main/resources/base/element/string.json', {}).get('string', [])
    names = {item['name'] for item in baseline}
    for path in resources.glob('*/element/string.json'):
        entries = json.loads(path.read_text())['string']
        keys = [item['name'] for item in entries]
        if len(keys) != len(set(keys)) or set(keys) != names or any(not item['value'] for item in entries):
            errors.append(f'Resource keys or translations differ: {path}')
    for path in (root / 'entry/src/main/ets').rglob('*.ets'):
        text = path.read_text()
        for name in re.findall(r"\$r\('app\.string\.([^']+)'", text):
            if name not in names:
                errors.append(f'Missing string {name} in {path}')
        for relative in re.findall(r"from '(\.[^']+)'", text):
            if not path.parent.joinpath(relative + '.ets').is_file():
                errors.append(f'Missing import {relative} in {path}')
    profile = parsed.get('build-profile.json5', {})
    products = profile.get('app', {}).get('products', [])
    if not products or any(any(p.get(key) != '26.0.0' for key in ('compileSdkVersion', 'compatibleSdkVersion', 'targetSdkVersion')) for p in products):
        errors.append('Compile SDK, compatible SDK and target SDK must be 26.0.0 (API 26)')
    pages = parsed.get('entry/src/main/resources/base/profile/main_pages.json', {}).get('src', [])
    for page in pages:
        if not (root / 'entry/src/main/ets' / (page + '.ets')).is_file():
            errors.append(f'Missing page {page}')
    vendor = root / 'entry/src/main/cpp/vendor/json.hpp'
    if not vendor.is_file() or hashlib.sha256(vendor.read_bytes()).hexdigest() != '9bea4c8066ef4a1c206b2be5a36302f8926f7fdc6087af5d20b417d0cf103ea6':
        errors.append('nlohmann/json 3.11.3 checksum mismatch')
    workflow = root.parent / '.github/workflows/build-harmony-hap.yml'
    if not workflow.is_file():
        errors.append('Missing HAP workflow')
    return errors


if __name__ == '__main__':
    problems = check()
    if problems:
        raise SystemExit('\n'.join(problems))
    print('Project, resource, import, SDK and dependency checks passed (no compilation).')
