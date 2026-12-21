#!/usr/bin/env python3
"""Loss-aware, build-time optimization of raster Flutter assets.

Original repository images are never overwritten in Git: this runs only in the
ephemeral CI checkout. JPEG candidates are accepted only when they save at
least 8% and reach a minimum 37.0 dB RGB PSNR. PNG optimization is lossless.
"""
from __future__ import annotations

import math
from pathlib import Path
from tempfile import NamedTemporaryFile

from PIL import Image, ImageChops, ImageStat

ROOT = Path("assets/images")
REPORT = Path("build/asset-optimization-report.txt")
JPEG_QUALITY = 90
MIN_JPEG_SAVING = 0.08
MIN_PSNR_DB = 37.0


def psnr(original: Image.Image, candidate: Image.Image) -> float:
    left = original.convert("RGB")
    right = candidate.convert("RGB")
    if left.size != right.size:
        return 0.0
    diff = ImageChops.difference(left, right)
    rms = math.sqrt(sum(v * v for v in ImageStat.Stat(diff).rms) / 3)
    return float("inf") if rms == 0 else 20 * math.log10(255.0 / rms)


def optimize(path: Path) -> tuple[int, int, str]:
    before = path.stat().st_size
    suffix = path.suffix.lower()
    with Image.open(path) as image:
        image.load()
        original = image.copy()
        info = image.info.copy()
        with NamedTemporaryFile(dir=path.parent, suffix=path.suffix, delete=False) as tmp:
            candidate_path = Path(tmp.name)
        try:
            if suffix in {".jpg", ".jpeg"}:
                save_args = {"quality": JPEG_QUALITY, "optimize": True, "progressive": True}
                if info.get("icc_profile"):
                    save_args["icc_profile"] = info["icc_profile"]
                if info.get("exif"):
                    save_args["exif"] = info["exif"]
                original.save(candidate_path, format="JPEG", **save_args)
                with Image.open(candidate_path) as candidate:
                    candidate.load()
                    quality = psnr(original, candidate)
                after = candidate_path.stat().st_size
                saving = (before - after) / before if before else 0
                if saving >= MIN_JPEG_SAVING and quality >= MIN_PSNR_DB:
                    candidate_path.replace(path)
                    return before, after, f"JPEG optimized; PSNR={quality:.2f} dB"
                return before, before, f"kept original; saving={saving:.1%}, PSNR={quality:.2f} dB"
            if suffix == ".png":
                save_args = {"optimize": True}
                if info.get("icc_profile"):
                    save_args["icc_profile"] = info["icc_profile"]
                if info.get("transparency") is not None:
                    save_args["transparency"] = info["transparency"]
                original.save(candidate_path, format="PNG", **save_args)
                with Image.open(candidate_path) as candidate:
                    candidate.load()
                    diff = ImageChops.difference(original.convert("RGBA"), candidate.convert("RGBA"))\n                    identical = all(channel.getbbox() is None for channel in diff.split())
                after = candidate_path.stat().st_size
                if identical and after < before:
                    candidate_path.replace(path)
                    return before, after, "PNG losslessly optimized"
                return before, before, "kept original; no lossless size improvement"
            return before, before, "skipped unsupported raster format"
        finally:
            candidate_path.unlink(missing_ok=True)


def main() -> None:
    if not ROOT.is_dir():
        raise SystemExit(f"Asset directory not found: {ROOT}")
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    rows: list[tuple[str, int, int, str]] = []
    for path in sorted(ROOT.rglob("*")):
        if path.is_file() and path.suffix.lower() in {".jpg", ".jpeg", ".png"}:
            before, after, note = optimize(path)
            rows.append((path.as_posix(), before, after, note))
    total_before = sum(row[1] for row in rows)
    total_after = sum(row[2] for row in rows)
    saved = total_before - total_after
    lines = [
        "SirSir raster asset optimization report",
        f"Images inspected: {len(rows)}",
        f"Original bytes: {total_before}",
        f"Optimized bytes: {total_after}",
        f"Bytes saved: {saved}",
        f"Reduction: {(saved / total_before * 100) if total_before else 0:.2f}%",
        "",
    ]
    lines.extend(f"{path}\t{before}\t{after}\t{note}" for path, before, after, note in rows)
    REPORT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines[:6]))
    print(f"Full per-image report: {REPORT}")


if __name__ == "__main__":
    main()
