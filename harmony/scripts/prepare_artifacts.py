"""准备可直接下载的 HAP 和构建说明，不创建外层归档。"""
from pathlib import Path
import hashlib
import json
import os
import shutil
import re

ROOT = Path(__file__).resolve().parents[1]


def prepare(root=ROOT, env=os.environ):
    packages = list((root / 'entry/build').rglob('*-unsigned.hap'))
    if len(packages) != 1:
        raise ValueError(f'Expected exactly one unsigned HAP, found {len(packages)}')
    app = json.loads((root / 'AppScope/app.json5').read_text())['app']
    version = app['versionName']
    run = env.get('GITHUB_RUN_NUMBER', 'local')
    if not re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+', version) or not re.fullmatch(r'[0-9]+|local', run):
        raise ValueError('Invalid artifact version or build number')
    name = f'Pixmony-{version}-build{run}-unsigned.hap'
    output = root / 'dist'
    output.mkdir(exist_ok=True)
    for old in output.glob('*.hap'):
        old.unlink()
    target = output / name
    shutil.copyfile(packages[0], target)
    digest = hashlib.sha256(target.read_bytes()).hexdigest()
    source = env.get('GITHUB_SERVER_URL', 'https://github.com') + '/' + env.get('GITHUB_REPOSITORY', 'Veynamer/pixmony')
    info = [
        f'Package: {name}',
        f'Version: {version} ({app["versionCode"]})',
        f'Build: {run}',
        f'Source: {source}/tree/{env.get("GITHUB_SHA", "local")}',
        'Toolchain: HarmonyOS SDK 26.0.1.130 (API 26); Command Line Tools 26.0.1.470; Hvigor 6.26.24',
        f'Tools archive SHA256: {env.get("HARMONY_API26_TOOLS_SHA256", "local")}',
        'Language: C++23; standard required; compiler extensions disabled',
        'Architectures: arm64-v8a, x86_64',
        'Signing: unsigned debug HAP; sign before installation',
        'HarmonyOS 7: device validation pending',
        f'SHA256: {digest}',
    ]
    (output / 'BUILD-INFO.txt').write_text('\n'.join(info) + '\n')
    return target


if __name__ == '__main__':
    print(prepare())
