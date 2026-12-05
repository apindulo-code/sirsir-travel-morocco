# Destination photo assets

This directory is reserved for the seven locally bundled, optimized WebP photographs listed in `../CREDITS.md`.

Expected files:
- `oued-laou.webp`
- `al-hoceima.webp`
- `stehat.webp`
- `chefchaouen.webp`
- `tangier.webp`
- `tetouan.webp`
- `asilah.webp`

The files are not present yet because the current execution environment cannot reach Wikimedia Commons to download the binary originals. Run `python assets/scripts/upload_assets.py` from the repository root on a network-enabled computer after installing `requests` and `Pillow`, with a temporary fine-grained GitHub token limited to Contents read/write for this repository. The script downloads, converts, size-checks and uploads each actual image to the feature branch. Do not substitute generated illustrations for these destination photographs.
