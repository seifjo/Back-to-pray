#!/usr/bin/env python3
"""Detect prophet chapter duplicates / thin lessons and thin Seerah narratives."""
from __future__ import annotations

import json
import sys
from collections import defaultdict
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
PROPHETS_CH = REPO / "content_production" / "drafts" / "prophets" / "prophets_chapters_draft.json"
SEERAH_CH = REPO / "content_production" / "drafts" / "seerah" / "seerah_chapters_draft.json"
OUT = REPO / "content_production" / "reports" / "narrative_duplicates.json"

SHORT_LESSON_MIN = 15
THIN_SEERAH_EG = 140
DEEPEN_SEERAH_EG = 280
DEEPEN_SEERAH_CL = 180


def sc_key(item: dict) -> tuple[str, str]:
    sc = item.get("source_context") or {}
    return (
        (sc.get("classical_ar") or "").strip(),
        (sc.get("egyptian_ar") or "").strip(),
    )


def scan_prophets(items: list[dict]) -> dict:
    dupe_groups: list[dict] = []
    dupe_chapter_hits = 0
    by_prophet: dict[str, defaultdict] = defaultdict(lambda: defaultdict(list))

    for item in items:
        pid = item.get("prophet_id") or ""
        by_prophet[pid][sc_key(item)].append(item.get("chapter_id"))

    for pid, groups in sorted(by_prophet.items()):
        for key, chapter_ids in groups.items():
            if len(chapter_ids) < 2:
                continue
            dupe_chapter_hits += len(chapter_ids) - 1
            dupe_groups.append(
                {
                    "prophet_id": pid,
                    "chapter_ids": chapter_ids,
                    "source_context_classical_sample": key[0][:120],
                    "source_context_egyptian_sample": key[1][:120],
                }
            )

    short_lessons: list[dict] = []
    for item in items:
        cid = item.get("chapter_id")
        for i, lesson in enumerate(item.get("lessons_ar") or []):
            t = (lesson or "").strip()
            if len(t) < SHORT_LESSON_MIN:
                short_lessons.append(
                    {"chapter_id": cid, "index": i, "lesson_ar": t, "length": len(t)}
                )

    identical_lessons: list[dict] = []
    identical_chapter_hits = 0
    for pid in sorted({i.get("prophet_id") for i in items}):
        bucket: dict[tuple, list[str]] = defaultdict(list)
        for item in items:
            if item.get("prophet_id") != pid:
                continue
            lessons = item.get("lessons_ar") or []
            if not lessons:
                continue
            bucket[tuple(lessons)].append(item.get("chapter_id") or "")
        for lessons_tuple, cids in bucket.items():
            if len(cids) < 2:
                continue
            identical_chapter_hits += len(cids)
            identical_lessons.append(
                {
                    "prophet_id": pid,
                    "chapter_ids": cids,
                    "lessons_ar": list(lessons_tuple),
                }
            )

    return {
        "duplicate_source_context_groups": len(dupe_groups),
        "duplicate_source_context_chapter_hits": dupe_chapter_hits,
        "duplicate_source_context_samples": dupe_groups[:25],
        "short_lessons_count": len(short_lessons),
        "short_lessons_sample": short_lessons[:30],
        "identical_lessons_groups": len(identical_lessons),
        "identical_lessons_chapter_hits": identical_chapter_hits,
        "identical_lessons_samples": identical_lessons[:20],
    }


def scan_seerah(items: list[dict]) -> dict:
    thin: list[dict] = []
    deepen: list[dict] = []
    for item in items:
        nar = item.get("narrative") or {}
        eg = (nar.get("egyptian_ar") or "").strip()
        cl = (nar.get("classical_ar") or "").strip()
        row = {
            "chapter_id": item.get("chapter_id"),
            "egyptian_len": len(eg),
            "classical_len": len(cl),
        }
        if len(eg) < THIN_SEERAH_EG:
            thin.append(row)
        if len(eg) < DEEPEN_SEERAH_EG or len(cl) < DEEPEN_SEERAH_CL:
            deepen.append(row)
    return {
        "thin_seerah_egyptian_under_140": len(thin),
        "thin_seerah_sample": thin,
        "seerah_needing_deepen": len(deepen),
        "seerah_deepen_sample": deepen[:30],
    }


def main() -> None:
    prophets_raw = json.loads(PROPHETS_CH.read_text(encoding="utf-8"))
    seerah_raw = json.loads(SEERAH_CH.read_text(encoding="utf-8"))

    prophet_scan = scan_prophets(prophets_raw.get("items") or [])
    seerah_scan = scan_seerah(seerah_raw.get("items") or [])

    report = {
        "prophets_chapters_total": len(prophets_raw.get("items") or []),
        "seerah_chapters_total": len(seerah_raw.get("items") or []),
        **prophet_scan,
        **seerah_scan,
        "thresholds": {
            "short_lesson_min_chars": SHORT_LESSON_MIN,
            "thin_seerah_egyptian": THIN_SEERAH_EG,
            "deepen_egyptian_min": DEEPEN_SEERAH_EG,
            "deepen_classical_min": DEEPEN_SEERAH_CL,
        },
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    summary = {
        k: report[k]
        for k in report
        if not k.endswith("_sample") and k != "duplicate_source_context_samples"
    }
    sys.stdout.reconfigure(encoding="utf-8")  # type: ignore[attr-defined]
    print(json.dumps(summary, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()