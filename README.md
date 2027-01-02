<div align="center">

<img src="harmony/AppScope/resources/base/media/app_icon.svg" width="88" height="88" alt="Pixmony logo" />

# Pixmony

An open-source Pixiv client for HarmonyOS, forked from [PiPixiv](https://github.com/darriousliu/PiPixiv).

**[Download](#download)** &nbsp;·&nbsp; **[Features](#features)** &nbsp;·&nbsp; **[Development](#development)**

[![Build](https://github.com/Veynamer/pixmony/actions/workflows/build-harmony-hap.yml/badge.svg?branch=harmonyos)](https://github.com/Veynamer/pixmony/actions/workflows/build-harmony-hap.yml)
![ArkUI](https://img.shields.io/badge/UI-ArkUI-0A59F7)
![C++23](https://img.shields.io/badge/Core-C%2B%2B23-00599C)

</div>

## Features

- **Browse:** recommendations, daily rankings, following feed, multi-page artwork and manga.
- **Artwork:** continuous pages, full-resolution zoom, sharing, original downloads and ugoira playback/GIF/ZIP export.
- **Bookmarks:** public collections, private bookmarks and tag editing.
- **Search:** tag discovery, autocomplete, illustration/novel/user results, ID lookup, history and filters.
- **Comments:** replies, stickers, posting, deletion, blocking and reports.
- **Artists:** profiles, follows, public collections, similar artists and manga series.
- **Settings:** browsing, search, history, privacy, cloud mutes, reader, AI, downloads, backups and accounts.
- **Sign in:** Pixiv web login with PKCE, automatic session renewal and secure token storage.
- **Native UI:** ArkUI navigation, HDS floating bottom tabs, system styling and 13 languages.

Early port: full novel markup, manga OCR/translation overlays, adjustable three-pane layouts and device validation are still pending. See [port status](harmony/docs/port-status.md).

## Download

Open the latest successful [GitHub Actions build](https://github.com/Veynamer/pixmony/actions/workflows/build-harmony-hap.yml) and download the two individual artifacts:

- **Pixmony-0.1.0-buildN-unsigned.hap** — application package, without an outer ZIP.
- **BUILD-INFO.txt** — source revision, toolchain and SHA-256.

Sign the HAP before installing. Target: HarmonyOS 7; device compatibility and live sign-in still need verification.

## Development

Source: [harmony/](harmony/). ArkUI/ArkTS handles the interface and platform services; C++23 handles request planning and data models through Node-API.

Builds run in GitHub Actions with SDK 26.0.0 (API 26). Set `HUAWEI_DEVELOPER_COOKIE` to a signed-in Huawei developer session; each run requests a fresh official download link and verifies the pinned archive. Refresh the Secret when the session expires. Local checks require Python 3 and Node.js 24+; no local compilation:

    cd harmony
    python3 scripts/check_project.py
    python3 -m unittest discover -s tests -p 'test_*.py'
    node --test tests/*.test.mjs

[Native UI references](harmony/docs/native-ui.md) · [Build validation](docs/BUILD-VALIDATION.md)

## Credits & license

Based on [darriousliu/PiPixiv](https://github.com/darriousliu/PiPixiv). Upstream sources and history are preserved; the original README is [here](docs/README-upstream.md). Licensed under [Apache-2.0](LICENSE). nlohmann/json is licensed under MIT.
