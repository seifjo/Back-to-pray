#!/usr/bin/env python3
"""Exact coverage counters for content_production drafts."""
from __future__ import annotations

import json
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts"
OUT = REPO / "content_production" / "reports" / "coverage_snapshot.json"


def main() -> None:
    ayah_ids = set()
    surahs_with_all_ayahs = set()
    overviews = set()
    sections = 0
    prophet_profiles = 0
    prophet_chapters = 0
    seerah_periods = 0
    seerah_chapters = 0
    published = 0

    for path in DRAFTS.rglob("*.json"):
        raw = json.loads(path.read_text(encoding="utf-8"))
        items = raw.get("items") or []
        for item in items:
            if item.get("status") == "published":
                published += 1
            if "ayah_id" in item:
                ayah_ids.add(item["ayah_id"])
            if path.name.endswith("overview_draft.json") or "overview" in path.name:
                if "surah_id" in item:
                    overviews.add(int(item["surah_id"]))
            if "section_id" in item:
                sections += 1
            if "prophet_id" in item and "chapter_id" not in item and "order_index" in item:
                prophet_profiles += 1
            if "chapter_id" in item and str(item.get("chapter_id", "")).count(":") >= 1:
                if "prophet_id" in item:
                    prophet_chapters += 1
                if "period_id" in item:
                    seerah_chapters += 1
            if "period_id" in item and "chapter_id" not in item and "summary" in item:
                seerah_periods += 1

        meta = raw.get("_meta") or {}
        if meta.get("complete_surah") and meta.get("surah_id"):
            surahs_with_all_ayahs.add(int(meta["surah_id"]))

    # Also detect complete surahs from early pilots without complete_surah flag
    by_surah = {}
    for aid in ayah_ids:
        s, a = aid.split(":")
        by_surah.setdefault(int(s), set()).add(int(a))
    uthmani = json.loads((REPO / "assets/quran/uthmani.json").read_text(encoding="utf-8"))
    for sid, nums in by_surah.items():
        if len(nums) == len(uthmani[str(sid)]):
            surahs_with_all_ayahs.add(sid)

    snap = {
        "ayah_drafts_unique": len(ayah_ids),
        "surahs_with_complete_ayah_coverage": sorted(surahs_with_all_ayahs),
        "complete_surah_count": len(surahs_with_all_ayahs),
        "surah_overviews": sorted(overviews),
        "surah_overview_count": len(overviews),
        "surah_sections": sections,
        "prophet_profiles": prophet_profiles,
        "prophet_chapters": prophet_chapters,
        "seerah_periods": seerah_periods,
        "seerah_chapters": seerah_chapters,
        "items_marked_published_in_drafts": published,
        "expected_ayahs": 6236,
        "expected_surahs": 114,
        "expected_prophets": 25,
        "runtime_note": "assets/knowledge published_count must remain 0 until approval",
    }
    OUT.write_text(json.dumps(snap, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(snap, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
