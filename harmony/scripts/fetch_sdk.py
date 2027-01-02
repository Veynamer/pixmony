"""使用华为会话获取临时链接，流式校验固定版本的官方原始归档。"""
import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import secrets
import sys
import tempfile
from urllib.parse import urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener

API = "https://svc-drcn.developer.huawei.com/svc/community/common/v1/delegate"
PAGE = "https://developer.huawei.com/consumer/cn/download/command-line-tools-for-hmos"
SVC_LIST = "PartnerCommunityService/v1/developer/downloadCenter/getToolVersionList"
SVC_URL = "PartnerCommunityService/v1/developer/downloadCenter/getToolVersionDownloadUrl"
VERSION = "26.0.0.865"
ARCHIVE = f"commandline-tools-linux-x64-{VERSION}.zip"
SIZE = 2348134673
SHA256 = "e5fda7d37eef11263588203d724d1b72380273d3c07535bb7d361a1d0e95cf34"
SESSION_ERROR = "Huawei session rejected; refresh HUAWEI_DEVELOPER_COOKIE after signing in and accepting the SDK agreement."


class SdkError(Exception):
    pass


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise SdkError("Unexpected Huawei redirect; download stopped.")


def delegate(service, payload, cookie, csrf):
    body = json.dumps({"svc": service, "reqType": 1,
                       "reqJson": json.dumps(payload, separators=(",", ":"))}).encode()
    request = Request(API, data=body, headers={
        "Content-Type": "application/json",
        "Origin": "https://developer.huawei.com", "Referer": PAGE,
        "User-Agent": "Mozilla/5.0 (X11; Linux x86_64) Firefox/160.0",
        "Accept": "application/json, text/plain, */*",
        "X-HD-DATE": datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ"),
        "X-HD-SERIALNO": secrets.token_hex(4),
        "X-HD-CSRF": csrf, "Cookie": cookie,
    }, method="POST")
    try:
        with build_opener(NoRedirect()).open(request, timeout=60) as response:
            outer = json.loads(response.read(4 * 1024 * 1024))
        if str(outer.get("returnCode")) != "0":
            raise SdkError(SESSION_ERROR)
        inner = json.loads(outer["resJson"])
        if not isinstance(inner.get("value"), dict):
            raise SdkError(SESSION_ERROR)
        return inner["value"]
    except SdkError:
        raise
    except Exception:
        # 响应、异常和临时链接均可能含凭据，禁止写入日志。
        raise SdkError("Huawei API request failed; check connectivity and HUAWEI_DEVELOPER_COOKIE.") from None


def resolve(cookie):
    pairs = dict(part.strip().split("=", 1) for part in cookie.split(";") if "=" in part)
    csrf = pairs.get("csrfToken")
    if not cookie or not csrf or any(ord(char) < 32 for char in cookie):
        raise SdkError("Configure HUAWEI_DEVELOPER_COOKIE with the Huawei developer session and csrfToken.")
    listing = delegate(SVC_LIST, {"toolAlias": "command-line-tools-for-hmos", "language": "cn"}, cookie, csrf)
    try:
        group = next(g for g in listing["versionTypeList"] if g["osType"] == 4)
        version = next(v for v in group["versionList"] if v["buildVersion"] == VERSION)
        package = next(p for p in version["packageList"] if p["packageName"] == ARCHIVE)
        if package["sha256"].lower() != SHA256 or int(package["packageSize"]) != SIZE:
            raise SdkError("Huawei SDK metadata differs from the pinned archive.")
        payload = {"sdkId": package["sdkId"], "versionId": version["versionId"],
                   "packageId": package["packageId"]}
    except (KeyError, StopIteration, TypeError, ValueError):
        raise SdkError("Pinned Linux SDK is missing from the Huawei download listing.") from None
    result = delegate(SVC_URL, payload, cookie, csrf)
    url = result.get("downloadUrl", "")
    try:
        parsed = urlsplit(url)
        valid = (parsed.scheme == "https" and parsed.hostname is not None and
                 parsed.hostname.endswith(".dbankcdn.cn") and not parsed.username and
                 not parsed.password and parsed.port in (None, 443))
    except ValueError:
        valid = False
    if not valid:
        raise SdkError("Huawei did not return an official HTTPS download URL; refresh HUAWEI_DEVELOPER_COOKIE.")
    return url


def download(url, destination):
    destination = Path(destination)
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="sdk-download-", dir=destination.parent) as directory:
        path = Path(directory) / ARCHIVE
        digest = hashlib.sha256()
        size = 0
        try:
            # CDN 请求不携带开发者 Cookie，也不接受重定向。
            with build_opener(NoRedirect()).open(Request(url), timeout=120) as response, path.open("wb") as output:
                while block := response.read(1024 * 1024):
                    size += len(block)
                    if size > SIZE:
                        raise SdkError("SDK download exceeds the pinned archive size.")
                    digest.update(block)
                    output.write(block)
        except SdkError:
            raise
        except Exception:
            raise SdkError("Huawei SDK download failed; rerun to request a fresh link.") from None
        if size != SIZE or digest.hexdigest() != SHA256:
            raise SdkError("Huawei SDK archive size or SHA-256 mismatch.")
        path.replace(destination)
    print(f"Verified original Huawei SDK {VERSION}: {SHA256}", flush=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    try:
        download(resolve(os.environ.get("HUAWEI_DEVELOPER_COOKIE", "")), args.destination)
    except Exception as error:
        print(str(error) if isinstance(error, SdkError) else "SDK retrieval failed; no credentials were logged.", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
