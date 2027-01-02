import hashlib
import importlib.util
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import Mock, patch

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("sdk_fetcher", ROOT / "scripts/fetch_sdk.py")
fetcher = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fetcher)


class HuaweiSdkDownload(unittest.TestCase):
    def listing(self):
        return {"versionTypeList": [{"osType": 4, "versionList": [{
            "buildVersion": fetcher.VERSION, "versionId": "version",
            "packageList": [{"packageName": fetcher.ARCHIVE, "sha256": fetcher.SHA256,
                             "packageSize": str(fetcher.SIZE), "sdkId": "sdk", "packageId": "package"}]
        }]}]}

    def test_resolves_pinned_package_and_rejects_changed_metadata(self):
        url = "https://contentcenter-vali-drcn.dbankcdn.cn/sdk?temporary=link"
        with patch.object(fetcher, "delegate", side_effect=[self.listing(), {"downloadUrl": url}]) as api:
            self.assertEqual(fetcher.resolve("authdata=private; csrfToken=csrf"), url)
            self.assertEqual(api.call_args.args[1], {"sdkId": "sdk", "versionId": "version", "packageId": "package"})
        listing = self.listing()
        listing["versionTypeList"][0]["versionList"][0]["packageList"][0]["sha256"] = "0" * 64
        with patch.object(fetcher, "delegate", return_value=listing) as api:
            with self.assertRaisesRegex(fetcher.SdkError, "metadata differs"):
                fetcher.resolve("csrfToken=csrf")
            self.assertEqual(api.call_count, 1)

    def test_rejected_session_never_exposes_upstream_response(self):
        response = io.BytesIO(json.dumps({"returnCode": "90910005", "description": "private cookie"}).encode())
        opener = Mock()
        opener.open.return_value = response
        with patch.object(fetcher, "build_opener", return_value=opener):
            with self.assertRaises(fetcher.SdkError) as raised:
                fetcher.delegate(fetcher.SVC_LIST, {}, "private cookie", "csrf")
        self.assertEqual(str(raised.exception), fetcher.SESSION_ERROR)

    def test_cdn_url_must_be_official_and_https(self):
        for url in ["http://content.dbankcdn.cn/sdk", "https://dbankcdn.cn.example.org/sdk", "https://user@content.dbankcdn.cn/sdk"]:
            with self.subTest(url=url), patch.object(fetcher, "delegate", side_effect=[self.listing(), {"downloadUrl": url}]):
                with self.assertRaisesRegex(fetcher.SdkError, "official HTTPS"):
                    fetcher.resolve("csrfToken=csrf")

    def test_download_checks_hash_before_replacing_destination_without_cookies(self):
        original = b"original archive bytes"
        with tempfile.TemporaryDirectory() as directory:
            destination = Path(directory) / "sdk.zip"
            for data in [b"x" * len(original), original]:
                destination.write_bytes(b"previous archive")
                opener = Mock()
                opener.open.return_value = io.BytesIO(data)
                with patch.object(fetcher, "SIZE", len(original)), \
                        patch.object(fetcher, "SHA256", hashlib.sha256(original).hexdigest()), \
                        patch.object(fetcher, "build_opener", return_value=opener):
                    if data == original:
                        fetcher.download("https://content.dbankcdn.cn/sdk?secret", destination)
                        self.assertEqual(destination.read_bytes(), original)
                    else:
                        with self.assertRaisesRegex(fetcher.SdkError, "SHA-256 mismatch"):
                            fetcher.download("https://content.dbankcdn.cn/sdk?secret", destination)
                        self.assertEqual(destination.read_bytes(), b"previous archive")
                    self.assertEqual(opener.open.call_args.args[0].header_items(), [])
                self.assertEqual(list(Path(directory).iterdir()), [destination])

    def test_redirects_cannot_forward_credentials(self):
        with self.assertRaisesRegex(fetcher.SdkError, "redirect"):
            fetcher.NoRedirect().redirect_request(None, None, 302, "", {}, "https://example.org")
