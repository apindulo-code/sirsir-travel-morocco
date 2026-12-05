#!/usr/bin/env python3
"""Validate SirSir city content and its asset-registry references.

Usage:
  python scripts/validate_content.py
  python scripts/validate_content.py --today 2026-12-05
  python scripts/validate_content.py --cities content/cities --registry content/assets_registry.json
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from datetime import date
from pathlib import Path
from typing import Any
from urllib.parse import urlparse

try:
    import yaml
except ImportError:
    print("ERROR: PyYAML is required. Install it with: python -m pip install PyYAML", file=sys.stderr)
    raise SystemExit(2)

ALLOWED_STATUSES = {"ready", "under_construction", "planned"}
DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
MONTH_RE = re.compile(r"^\d{4}-\d{2}$")
REQUIRED_CITY_FIELDS = {
    "id": "non-empty city identifier",
    "name.ar": "Arabic city name",
    "name.en": "English city name",
    "region": "region",
    "country": "country",
    "coordinates.latitude": "latitude",
    "coordinates.longitude": "longitude",
    "intro.ar": "Arabic city description",
    "intro.en": "English city description",
}


def get_nested(data: dict[str, Any], dotted_path: str) -> Any:
    value: Any = data
    for part in dotted_path.split("."):
        if not isinstance(value, dict) or part not in value:
            return None
        value = value[part]
    return value


def parse_date(value: Any, where: str, errors: list[str]) -> date | None:
    if not isinstance(value, str) or not DATE_RE.fullmatch(value):
        errors.append(f"{where}: expected date in YYYY-MM-DD format")
        return None
    try:
        return date.fromisoformat(value)
    except ValueError:
        errors.append(f"{where}: invalid calendar date {value!r}")
        return None


def walk(value: Any, path: str = ""):
    if isinstance(value, dict):
        for key, child in value.items():
            child_path = f"{path}.{key}" if path else str(key)
            yield str(key), child, child_path
            yield from walk(child, child_path)
    elif isinstance(value, list):
        for index, child in enumerate(value):
            yield from walk(child, f"{path}[{index}]")


def is_https_url(value: Any) -> bool:
    if not isinstance(value, str):
        return False
    parsed = urlparse(value)
    return parsed.scheme == "https" and bool(parsed.netloc)


def validate_city(path: Path, today: date, asset_ids: set[str],
                  global_ids: dict[str, str], errors: list[str]) -> None:
    try:
        data = yaml.safe_load(path.read_text(encoding="utf-8"))
    except (OSError, yaml.YAMLError) as exc:
        errors.append(f"{path}: cannot read YAML: {exc}")
        return
    if not isinstance(data, dict):
        errors.append(f"{path}: root must be a YAML mapping")
        return

    for field, description in REQUIRED_CITY_FIELDS.items():
        value = get_nested(data, field)
        if value is None or (isinstance(value, str) and not value.strip()):
            errors.append(f"{path}: missing required city field {field} ({description})")
        elif field == "coordinates.latitude" and (
            not isinstance(value, (int, float)) or isinstance(value, bool)
            or not -90 <= value <= 90
        ):
            errors.append(f"{path}: {field} must be between -90 and 90")
        elif field == "coordinates.longitude" and (
            not isinstance(value, (int, float)) or isinstance(value, bool)
            or not -180 <= value <= 180
        ):
            errors.append(f"{path}: {field} must be between -180 and 180")

    city_id = data.get("id")
    if not isinstance(city_id, str) or not city_id.strip():
        errors.append(f"{path}: missing non-empty city id")
    else:
        previous = global_ids.get(city_id)
        if previous:
            errors.append(f"{path}: duplicate id {city_id!r} (also in {previous})")
        else:
            global_ids[city_id] = str(path)

    # Check identifiers on nested records as well as the city identifier.
    for key, value, where in walk(data):
        if key == "id" and where != "id":
            if isinstance(value, str) and value.strip():
                previous = global_ids.get(value)
                if previous:
                    errors.append(f"{path}:{where}: duplicate id {value!r} (also in {previous})")
                else:
                    global_ids[value] = f"{path}:{where}"

        if key == "status" and ".stadiums[" in where and value not in ALLOWED_STATUSES:
            errors.append(f"{path}:{where}: stadium status must be one of {sorted(ALLOWED_STATUSES)}")

        if key == "last_verified":
            if value is None:
                continue
            verified = parse_date(value, f"{path}:{where}", errors)
            if verified and verified > today:
                errors.append(f"{path}:{where}: {value} is after today ({today.isoformat()})")

        if key == "source_url" and value not in (None, "") and not is_https_url(value):
            errors.append(f"{path}:{where}: source URL must be an absolute https:// URL")

        if key == "source_urls":
            if not isinstance(value, list):
                errors.append(f"{path}:{where}: source_urls must be a list")
            else:
                for index, url in enumerate(value):
                    if not is_https_url(url):
                        errors.append(f"{path}:{where}[{index}]: source URL must be an absolute https:// URL")

        if key == "asset_id" and value not in (None, "") and value not in asset_ids:
            errors.append(f"{path}:{where}: asset_id {value!r} is absent from assets_registry.json")

        if key == "assets":
            if not isinstance(value, list):
                errors.append(f"{path}:{where}: assets must be a list")
            else:
                for index, asset_id in enumerate(value):
                    if not isinstance(asset_id, str) or asset_id not in asset_ids:
                        errors.append(f"{path}:{where}[{index}]: asset id {asset_id!r} is absent from assets_registry.json")

    for index, stadium in enumerate(data.get("stadiums") or []):
        if not isinstance(stadium, dict):
            errors.append(f"{path}: stadiums[{index}] must be a mapping")
            continue
        status = stadium.get("status")
        where = f"{path}:stadiums[{index}]"

        capacity = stadium.get("capacity")
        if status == "ready" and capacity is None:
            errors.append(f"{where}: 'ready' stadium requires 'capacity'")
        if capacity is not None:
            if not isinstance(capacity, (int, float)) or isinstance(capacity, bool) or capacity <= 0:
                errors.append(f"{where}: capacity must be a positive number")
            elif status != "ready":
                errors.append(f"{where}: capacity is allowed only when status is 'ready'")

        target_capacity = stadium.get("target_capacity")
        if target_capacity is not None:
            if not isinstance(target_capacity, (int, float)) or isinstance(target_capacity, bool) or target_capacity <= 0:
                errors.append(f"{where}: target_capacity must be a positive number")
            if status not in {"under_construction", "planned"}:
                errors.append(f"{where}: target_capacity is allowed only for 'under_construction' or 'planned'")

        completion = stadium.get("expected_completion")
        if completion is not None:
            if status != "under_construction":
                errors.append(f"{where}: expected_completion is allowed only when status is 'under_construction'")
            if not isinstance(completion, str) or not MONTH_RE.fullmatch(completion):
                errors.append(f"{where}: expected_completion must use YYYY-MM format")
            else:
                try:
                    year, month = map(int, completion.split("-"))
                    completion_date = date(year, month, 1)
                    if completion_date <= date(today.year, today.month, 1):
                        errors.append(f"{where}: expected_completion {completion} is not in the future relative to {today:%Y-%m}")
                except ValueError:
                    errors.append(f"{where}: invalid expected_completion month {completion!r}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cities", type=Path, default=Path("content/cities"))
    parser.add_argument("--registry", type=Path, default=Path("content/assets_registry.json"))
    parser.add_argument("--today", type=date.fromisoformat, default=date.today(),
                        help="override validation date (YYYY-MM-DD), useful for reproducible tests")
    args = parser.parse_args()

    errors: list[str] = []
    try:
        registry = json.loads(args.registry.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        print(f"ERROR: cannot read asset registry {args.registry}: {exc}", file=sys.stderr)
        return 2

    assets = registry.get("assets", []) if isinstance(registry, dict) else None
    if not isinstance(assets, list):
        print("ERROR: assets_registry.json must contain an 'assets' list", file=sys.stderr)
        return 2

    asset_ids: set[str] = set()
    for index, asset in enumerate(assets):
        if not isinstance(asset, dict) or not isinstance(asset.get("id"), str) or not asset["id"].strip():
            errors.append(f"{args.registry}:assets[{index}] requires a non-empty id")
            continue
        if asset["id"] in asset_ids:
            errors.append(f"{args.registry}: duplicate asset id {asset['id']!r}")
        asset_ids.add(asset["id"])

    if not args.cities.is_dir():
        print(f"ERROR: city directory does not exist: {args.cities}", file=sys.stderr)
        return 2
    city_files = sorted(args.cities.glob("*.yaml")) + sorted(args.cities.glob("*.yml"))
    if not city_files:
        print(f"ERROR: no city YAML files found in {args.cities}", file=sys.stderr)
        return 2

    global_ids: dict[str, str] = {}
    for city_file in city_files:
        validate_city(city_file, args.today, asset_ids, global_ids, errors)

    if errors:
        print(f"CONTENT VALIDATION FAILED: {len(errors)} issue(s)")
        for error in errors:
            print(f" - {error}")
        return 1

    print(f"CONTENT VALIDATION PASSED: {len(city_files)} city file(s), "
          f"{len(global_ids)} unique content id(s), {len(asset_ids)} registered asset(s); "
          f"date={args.today.isoformat()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
