#!/usr/bin/env python3
"""Validate content_production draft packs against AlNoor structural rules.

Never promotes to published. Exits non-zero on structural failures.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts"
UTHMANI = REPO / "assets" / "quran" / "uthmani.json"
REPORT = REPO / "content_production" / "reports" / "last_validation.json"

ALLOWED_STATUS = {
    "draft",
    "research_complete",
    "validation_required",
    "in_review",
    "approved",
    "rejected",
}
FORBIDDEN_AUTO = {"published"}


def load_uthmani_counts() -> dict[int, int]:
    data = json.loads(UTHMANI.read_text(encoding="utf-8"))
    return {int(k): len(v) for k, v in data.items()}


def validate_ayah_pack(path: Path, counts: dict[int, int], errors: list[str], stats: dict) -> None:
    raw = json.loads(path.read_text(encoding="utf-8"))
    meta = raw.get("_meta", {})
    if meta.get("scholarly_approval") == "granted":
        errors.append(f"{path}: scholarly_approval=granted is not allowed in drafts without review file")
    items = raw.get("items", [])
    stats["ayah_drafts"] = stats.get("ayah_drafts", 0) + len(items)
    for item in items:
        aid = item.get("ayah_id", "")
        status = item.get("status", "")
        if status in FORBIDDEN_AUTO:
            errors.append(f"{path}: {aid} has forbidden status published")
        if status not in ALLOWED_STATUS:
            errors.append(f"{path}: {aid} unknown status {status}")
        body = item.get("body") or {}
        if not (body.get("classical_ar") or "").strip():
            errors.append(f"{path}: {aid} missing classical_ar")
        if not (body.get("egyptian_ar") or "").strip():
            errors.append(f"{path}: {aid} missing egyptian_ar")
        sources = item.get("sources") or []
        if not sources:
            errors.append(f"{path}: {aid} missing sources")
        try:
            surah, ayah = map(int, aid.split(":"))
        except Exception:
            errors.append(f"{path}: bad ayah_id {aid}")
            continue
        expected = counts.get(surah)
        if expected is None or ayah < 1 or ayah > expected:
            errors.append(f"{path}: ayah_id out of range {aid}")
        if item.get("surah_id") not in (surah, None) and item.get("surah_id") != surah:
            errors.append(f"{path}: surah_id mismatch for {aid}")


def validate_surah_overview(path: Path, counts: dict[int, int], errors: list[str], stats: dict) -> None:
    raw = json.loads(path.read_text(encoding="utf-8"))
    items = raw.get("items", [])
    stats["surah_overview_drafts"] = stats.get("surah_overview_drafts", 0) + len(items)
    for item in items:
        sid = int(item.get("surah_id", 0))
        status = item.get("status", "")
        if status in FORBIDDEN_AUTO:
            errors.append(f"{path}: surah {sid} published forbidden")
        if item.get("ayah_count") != counts.get(sid):
            errors.append(
                f"{path}: surah {sid} ayah_count {item.get('ayah_count')} != {counts.get(sid)}"
            )
        sources = item.get("sources") or []
        if not sources:
            errors.append(f"{path}: surah {sid} missing sources")


def main() -> int:
    counts = load_uthmani_counts()
    errors: list[str] = []
    stats: dict = {
        "expected_ayahs": 6236,
        "expected_surahs": 114,
        "expected_prophets": 25,
        "uthmani_surahs": len(counts),
        "uthmani_ayahs": sum(counts.values()),
    }
    for path in sorted(DRAFTS.rglob("*.json")):
        name = path.name
        if "ayah" in name or path.parent.name == "tafsir":
            if "overview" in name or "sections" in name:
                continue
            validate_ayah_pack(path, counts, errors, stats)
        if "overview" in name:
            validate_surah_overview(path, counts, errors, stats)
        if "sections" in name:
            raw = json.loads(path.read_text(encoding="utf-8"))
            stats["surah_section_drafts"] = stats.get("surah_section_drafts", 0) + len(
                raw.get("items", [])
            )
            for item in raw.get("items", []):
                if item.get("status") in FORBIDDEN_AUTO:
                    errors.append(f"{path}: section published forbidden")

    report = {"ok": not errors, "errors": errors, "stats": stats}
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))
    return 0 if not errors else 1


if __name__ == "__main__":
    sys.exit(main())
