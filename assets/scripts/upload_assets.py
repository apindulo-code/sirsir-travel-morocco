#!/usr/bin/env python3
"""Download licensed Commons photos, convert to WebP, and batch-upload to a feature branch.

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
GIT_API = f"https://api.github.com/repos/{REPO}/git"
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

def upload_many(files: dict[str, bytes], token: str, message: str):
    headers = {"Authorization": f"Bearer {token}"}
    ref_path = quote(f"heads/{BRANCH}", safe="/")
    ref_response = SESSION.get(f"{GIT_API}/ref/{ref_path}", headers=headers, timeout=30)
    ref_response.raise_for_status()
    parent_sha = ref_response.json()["object"]["sha"]

    parent_response = SESSION.get(
        f"{GIT_API}/commits/{parent_sha}",
        headers=headers,
        timeout=30,
    )
    parent_response.raise_for_status()
    base_tree = parent_response.json()["tree"]["sha"]

    tree_entries = []
    for path, data in files.items():
        blob_response = SESSION.post(
            f"{GIT_API}/blobs",
            headers=headers,
            json={
                "content": base64.b64encode(data).decode("ascii"),
                "encoding": "base64",
            },
            timeout=90,
        )
        blob_response.raise_for_status()
        tree_entries.append({
            "path": path,
            "mode": "100644",
            "type": "blob",
            "sha": blob_response.json()["sha"],
        })

    tree_response = SESSION.post(
        f"{GIT_API}/trees",
        headers=headers,
        json={"base_tree": base_tree, "tree": tree_entries},
        timeout=90,
    )
    tree_response.raise_for_status()
    tree_sha = tree_response.json()["sha"]

    commit_response = SESSION.post(
        f"{GIT_API}/commits",
        headers=headers,
        json={
            "message": message,
            "tree": tree_sha,
            "parents": [parent_sha],
        },
        timeout=90,
    )
    commit_response.raise_for_status()
    commit_sha = commit_response.json()["sha"]

    update_response = SESSION.patch(
        f"{GIT_API}/refs/heads/{quote(BRANCH, safe='/')}",
        headers=headers,
        json={"sha": commit_sha, "force": False},
        timeout=30,
    )
    update_response.raise_for_status()
    return commit_sha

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
    uploads = {}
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
        uploads[repo_path] = webp
        records.append((item["filename"], len(webp)))
        print(f"Prepared {repo_path}: {len(webp)} bytes")

    # Record the actual UTC date only against the images prepared in this run.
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
    uploads["assets/images/CREDITS.md"] = CREDITS.read_bytes()

    commit_sha = upload_many(
        uploads,
        token,
        f"assets: add {len(records)} licensed Morocco destination photos and credits",
    )
    print(f"Uploaded {len(records)} image(s) and updated credits in one commit: {commit_sha}")

if __name__ == "__main__":
    main()
