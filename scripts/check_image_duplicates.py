#!/usr/bin/env python3
"""Report perceptually similar destination images using pHash.

Install with: python3 -m pip install Pillow ImageHash
This script is local/offline after dependencies are installed.
"""
from __future__ import annotations

import argparse
import json
from itertools import combinations
from pathlib import Path

import imagehash
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
IMAGE_DIR = ROOT / "assets" / "images" / "destinations"
SUPPORTED = {".jpg", ".jpeg", ".png", ".webp"}


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=ROOT / "artifacts" / "image-duplicates",
    )
    parser.add_argument(
        "--threshold",
        type=int,
        default=9,
        help="Report pairs with Hamming distance strictly below this value.",
    )
    args = parser.parse_args()

    args.output_dir.mkdir(parents=True, exist_ok=True)
    files = sorted(
        path for path in IMAGE_DIR.rglob("*")
        if path.is_file() and path.suffix.lower() in SUPPORTED
    )

    hashes: dict[Path, imagehash.ImageHash] = {}
    unreadable: list[dict[str, str]] = []
    for path in files:
        try:
            with Image.open(path) as image:
                hashes[path] = imagehash.phash(image.convert("RGB"))
        except Exception as error:  # keep the audit report complete
            unreadable.append({"file": path.relative_to(ROOT).as_posix(), "error": str(error)})

    pairs = []
    for first, second in combinations(hashes, 2):
        distance = hashes[first] - hashes[second]
        if distance < args.threshold:
            pairs.append({
                "first": first.relative_to(ROOT).as_posix(),
                "second": second.relative_to(ROOT).as_posix(),
                "hamming_distance": distance,
            })

    report = {
        "image_directory": IMAGE_DIR.relative_to(ROOT).as_posix(),
        "images_scanned": len(hashes),
        "unreadable_images": unreadable,
        "threshold": args.threshold,
        "matching_pairs": len(pairs),
        "pairs": pairs,
    }
    json_path = args.output_dir / "report.json"
    markdown_path = args.output_dir / "report.md"
    json_path.write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    lines = [
        "# Destination image pHash audit",
        "",
        f"- Images scanned: **{len(hashes)}**",
        f"- Similarity threshold: Hamming distance **< {args.threshold}**",
        f"- Matching pairs: **{len(pairs)}**",
        f"- Unreadable images: **{len(unreadable)}**",
        "",
    ]
    if pairs:
        lines.extend(["| Image A | Image B | Hamming distance |", "|---|---|---:|"])
        lines.extend(
            f"| `{item['first']}` | `{item['second']}` | {item['hamming_distance']} |"
            for item in pairs
        )
    else:
        lines.append("No perceptually similar pairs were found below the threshold.")
    if unreadable:
        lines.extend(["", "## Unreadable files", ""])
        lines.extend(f"- `{item['file']}`: {item['error']}" for item in unreadable)
    markdown_path.write_text("\n".join(lines) + "\n", encoding="utf-8")

    print(json.dumps(report, indent=2, ensure_ascii=False))
    print(f"\nReports written to: {json_path} and {markdown_path}")
    return 1 if pairs or unreadable else 0


if __name__ == "__main__":
    raise SystemExit(main())
