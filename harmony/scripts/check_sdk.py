"""在 CI 编译前确认实际安装 API 26 及公开材质接口。"""
import json
from pathlib import Path
import sys


def check(sdk):
    sdk = Path(sdk)
    manifest = sdk / 'openharmony/ets/oh-uni-package.json'
    metadata = json.loads(manifest.read_text())
    if str(metadata.get('apiVersion')) != '26':
        raise ValueError('Installed SDK must be API 26')
    api = sdk / 'openharmony/ets/api'
    if not (api / '@ohos.arkui.uiMaterial.d.ts').is_file():
        raise ValueError('API 26 uiMaterial declarations are missing')
    segment = api / '@ohos.arkui.advanced.SegmentButtonV2.d.ets'
    if 'backgroundSystemMaterial' not in segment.read_text():
        raise ValueError('API 26 segmented tab material declarations are missing')
    if not (sdk / 'hms/ets/kits/@kit.UIDesignKit.d.ts').is_file():
        raise ValueError('Huawei UI Design Kit is missing')
    return metadata


if __name__ == '__main__':
    print(json.dumps(check(sys.argv[1]), ensure_ascii=False, indent=2))
