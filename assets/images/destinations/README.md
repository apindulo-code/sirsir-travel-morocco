# Destination photo assets

The seven optimized WebP destination photographs listed in `../CREDITS.md` are committed in this directory and bundled locally by Flutter through the `assets/images/` entries in `pubspec.yaml`.

| File | Git object size |
|---|---:|
| `oued-laou.webp` | 194,222 bytes |
| `al-hoceima.webp` | 179,472 bytes |
| `stehat.webp` | 177,812 bytes |
| `chefchaouen.webp` | 191,832 bytes |
| `tangier.webp` | 181,580 bytes |
| `tetouan.webp` | 179,132 bytes |
| `asilah.webp` | 183,376 bytes |

All seven files are locally bundled; the app does not need to download these photographs at runtime. Their authors, source pages, and CC BY-SA 4.0 attribution details are recorded in `../CREDITS.md`.

The uploader script at `../../scripts/upload_assets.py` documents the original download/conversion workflow. It is not required to build the app when these committed assets are already present.
