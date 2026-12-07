#!/usr/bin/env python3
"""Download licensed Commons photos, convert to WebP, and upload to an explicit feature branch.

Requires: python -m pip install requests pillow
Set GITHUB_TOKEN and GITHUB_BRANCH in the environment. Optionally set
ASSET_FILTER to a comma-separated list of output filenames. The script refuses
to write to main. Use a narrowly scoped token and never paste it into this file.
"""
from __future__ import annotations

import base64
import os
import re
import sys
from datetime import datetime, timezone
from io import BytesIO
from pathlib import Path
from urllib.parse import quote

import requests
from PIL import Image, ImageOps

REPO = "apindulo-code/sirsir-travel-morocco"
BRANCH = os.environ.get("GITHUB_BRANCH", "").strip()
ROOT = Path(__file__).resolve().parents[1]  # assets/
CREDITS = ROOT / "images" / "CREDITS.md"
DEST = ROOT / "images" / "destinations"
API = f"https://api.github.com/repos/{REPO}/contents"
SESSION = requests.Session()
SESSION.headers.update({
    "Accept": "application/vnd.github+json",
    "X-GitHub-Api-Version": "2022-11-28",
    "User-Agent": "SirSir-Travel-Morocco-assets-uploader/1.0",
})

def parse_manifest(text: str):
    rows = []
    for line in text.splitlines():
        if not line.startswith("|") or line.startswith("|---") or "Output file" in line:
            continue
        cols = [x.strip() for x in line.strip("|").split("|")]
        if len(cols) == 6 and cols[0].endswith(".webp"):
            rows.append({
                "filename": cols[0], "title": cols[1], "author": cols[2],
                "license": cols[3], "page": cols[4], "downloaded": cols[5],
            })
    if len(rows) < 7:
        raise SystemExit(f"Expected at least 7 credit rows, found {len(rows)}; refusing partial upload.")
    return rows

def compact_webp(raw: bytes) -> bytes:
    image = Image.open(BytesIO(raw))
    image = ImageOps.exif_transpose(image).convert("RGB")
    image.thumbnail((1600, 1600), Image.Resampling.LANCZOS)
    for quality in (88, 82, 76, 70, 64, 58, 52, 46):
        out = BytesIO()
        image.save(out, format="WEBP", quality=quality, method=6)
        data = out.getvalue()
        if 5 * 1024 <= len(data) <= 200 * 1024:
            return data
    raise ValueError(f"Could not fit image into 5–200 KB range (last size {len(data)} bytes)")

def upload(path: str, data: bytes, token: str, message: str):
    url = f"{API}/{path}"
    headers = {"Authorization": f"Bearer {token}"}
    existing = SESSION.get(url, headers=headers, params={"ref": BRANCH}, timeout=30)
    if existing.status_code == 200:
        sha = existing.json().get("sha")
    elif existing.status_code == 404:
        sha = None
    else:
        existing.raise_for_status()
    payload = {
        "message": message,
        "content": base64.b64encode(data).decode("ascii"),
        "branch": BRANCH,
    }
    if sha:
        payload["sha"] = sha
    response = SESSION.put(url, headers=headers, json=payload, timeout=90)
    response.raise_for_status()
    return response.json()["commit"]["sha"]

def main():
    if not BRANCH:
        raise SystemExit("GITHUB_BRANCH is missing. Set an explicit feature branch; main is not allowed.")
    if BRANCH == "main":
        raise SystemExit("Refusing to upload image assets directly to main.")
    token = os.environ.get("GITHUB_TOKEN", "").strip()
    if not token:
        raise SystemExit("GITHUB_TOKEN is missing. Set it as an environment variable; do not put it in the script.")
    credits_text = CREDITS.read_text(encoding="utf-8")
    manifest = parse_manifest(credits_text)
    requested = {
        name.strip()
        for name in os.environ.get("ASSET_FILTER", "").split(",")
        if name.strip()
    }
    if requested:
        available = {item["filename"] for item in manifest}
        missing = requested - available
        if missing:
            raise SystemExit(f"Unknown ASSET_FILTER filename(s): {', '.join(sorted(missing))}")
        manifest = [item for item in manifest if item["filename"] in requested]
    if not manifest:
        raise SystemExit("No assets selected for upload.")
    DEST.mkdir(parents=True, exist_ok=True)
    download_date = datetime.now(timezone.utc).date().isoformat()
    records = []
    for item in manifest:
        source_url = "https://commons.wikimedia.org/wiki/Special:FilePath/" + quote(item["title"], safe="") + "?width=1800"
        response = SESSION.get(source_url, headers={"User-Agent": "SirSirTravelMorocco/1.0 (Wikimedia Commons licensed asset download)"}, timeout=60)
        response.raise_for_status()
        content_type = response.headers.get("Content-Type", "")
        if not content_type.startswith("image/"):
            raise RuntimeError(f"Commons did not return an image for {item['title']}: {content_type}")
        webp = compact_webp(response.content)
        if not 5 * 1024 <= len(webp) <= 200 * 1024:
            raise RuntimeError(f"Size gate failed for {item['filename']}: {len(webp)} bytes")
        local_path = DEST / item["filename"]
        local_path.write_bytes(webp)
        repo_path = f"assets/images/destinations/{item['filename']}"
        commit = upload(repo_path, webp, token, f"assets: add licensed {item['filename']}")
        records.append((item["filename"], len(webp), commit))
        print(f"Uploaded {repo_path}: {len(webp)} bytes; commit {commit[:12]}")

    # Record the actual UTC date only against the images uploaded in this run.
    lines = credits_text.splitlines()
    for item in manifest:
        for index, line in enumerate(lines):
            if line.startswith(f"| {item['filename']} |"):
                columns = [column.strip() for column in line.strip("|").split("|")]
                columns[5] = download_date
                lines[index] = "| " + " | ".join(columns) + " |"
                break
        else:
            raise RuntimeError(f"Could not find credits row for {item['filename']}")
    credits_text = "\n".join(lines) + "\n"
    CREDITS.write_text(credits_text, encoding="utf-8")
    credits_commit = upload("assets/images/CREDITS.md", CREDITS.read_bytes(), token, "docs(assets): record per-image download dates")
    print(f"Updated per-image credits dates on branch; commit {credits_commit[:12]}")
    print(f"Completed {len(records)} image upload(s). Commit SHA values are listed above.")

if __name__ == "__main__":
    main()
