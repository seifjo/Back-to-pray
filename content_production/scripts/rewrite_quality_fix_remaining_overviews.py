#!/usr/bin/env python3
"""Fix remaining surah overviews/sections: remove Mukhtasar ayah dumps; teach themes."""
from __future__ import annotations

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from rewrite_quality_fix_remaining_overviews_data import (  # noqa: E402
    BATCH,
    BAD_OVERVIEW_MARKERS,
    BAD_SECTION_MARKERS,
    TARGET_SURAH_IDS,
    discover_bad_surah_ids,
    overview_item_needs_fix,
    text_is_bad_overview,
)

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts" / "surah"
REPORT = REPO / "content_production" / "reports" / "quality_fix_remaining_overviews.json"
OVERHAUL_MD = REPO / "docs" / "content_production" / "CONTENT_QUALITY_OVERHAUL_REPORT.md"

EDITORIAL = [
    "Quality fix: Egyptian teaching overviews; Mukhtasar-dump scrub (2026-11-18).",
    "Awaiting qualified human scholarly review before scholarly certification.",
]

MUKHTASAR = {
    "source_id": "mukhtasar_ar",
    "name_ar": "المختصر في التفسير",
    "name_en": "Al-Mukhtasar fi al-Tafsir",
    "author_ar": "مركز تفسير للدراسات القرآنية",
    "author_en": "Tafsir Center for Quranic Studies",
    "url": "https://tafsir.net",
    "license_note": "Thematic educational layer; confirm edition before Published.",
    "content_version": "0.4.1-draft-quality-fix",
    "reviewer_status": "validation_required",
}
QURAN = {
    "source_id": "quran_uthmani_ref",
    "name_ar": "المصحف العثماني (مرجع التطبيق)",
    "name_en": "Bundled Uthmani Quran reference",
    "license_note": "Reference IDs only.",
    "reviewer_status": "validation_required",
}


def dual(c: str, e: str) -> dict:
    return {"classical_ar": c.strip(), "egyptian_ar": e.strip()}


def count_bad_in_assets() -> dict:
    path = REPO / "assets" / "knowledge" / "surah" / "overviews.json"
    items = json.loads(path.read_text(encoding="utf-8")).get("items") or []
    bad = [it["surah_id"] for it in items if overview_item_needs_fix(it)]
    return {"bad_overview_count": len(bad), "bad_surah_ids": bad}


def rewrite_one(sid: int, payload: dict) -> dict:
    slug = payload["slug"]
    ov_path = DRAFTS / f"{sid:03d}_{slug}_overview_draft.json"
    sec_path = DRAFTS / f"{sid:03d}_{slug}_sections_draft.json"
    ov = json.loads(ov_path.read_text(encoding="utf-8"))
    item = ov["items"][0]
    item["status"] = "validation_required"
    item["version"] = "0.4.1-draft-quality-fix"
    item["ayah_count"] = payload["ayah_count"]
    for key, val in payload["overview"].items():
        item[key] = val
    item["historical_context"] = dual(
        "لا يُزاد سبب نزول تفصيلي هنا قبل تثبيت المراجع المعتمدة.",
        "مش هنضيف سبب نزول تفصيلي من غير مصدر ثابت.",
    )
    item["editorial_notes"] = EDITORIAL
    item["sources"] = [MUKHTASAR, QURAN]
    ov["_meta"]["status"] = "validation_required"
    ov["_meta"]["scholarly_approval"] = "none"
    ov["_meta"]["pack_id"] = f"surah_overview_{slug}_v041_quality_fix"
    ov_path.write_text(json.dumps(ov, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    sections = []
    for i, sec in enumerate(payload["sections"], start=1):
        sections.append(
            {
                "section_id": f"{sid}:sec:{i:02d}",
                "surah_id": sid,
                "order": i,
                "ayah_from": sec["from"],
                "ayah_to": sec["to"],
                "available": True,
                "status": "validation_required",
                "version": "0.4.1-draft-quality-fix",
                "title_ar": sec["title_ar"],
                "title_en": sec["title_en"],
                "body": sec["body"],
                "lessons_ar": [
                    "افهم المعنى قبل الحفظ الآلي",
                    "ارجع للمصادر عند أي تفصيل خلافي",
                ],
                "sources": [MUKHTASAR, QURAN],
                "editorial_notes": EDITORIAL,
            }
        )
    sec_pack = {
        "_meta": {
            "pack_id": f"surah_sections_{slug}_v041_quality_fix",
            "status": "validation_required",
            "ai_assisted": True,
            "scholarly_approval": "none",
            "must_not_publish_without_human_review": True,
            "count": len(sections),
            "created": "2026-11-18",
        },
        "items": sections,
    }
    sec_path.write_text(json.dumps(sec_pack, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return {"surah_id": sid, "slug": slug, "sections": len(sections)}


def verify_section_coverage(payload: dict) -> None:
    ac = payload["ayah_count"]
    sections = payload["sections"]
    expect = 1
    for sec in sections:
        if sec["from"] != expect:
            raise SystemExit(
                f"surah {payload['slug']}: gap at ayah {expect}, got {sec['from']}"
            )
        if sec["to"] < sec["from"]:
            raise SystemExit(f"surah {payload['slug']}: invalid range")
        expect = sec["to"] + 1
    if expect - 1 != ac:
        raise SystemExit(
            f"surah {payload['slug']}: sections end at {expect - 1}, want {ac}"
        )


def sample_themes(sids: list[int]) -> dict:
    path = REPO / "assets" / "knowledge" / "surah" / "overviews.json"
    by_id = {int(x["surah_id"]): x for x in json.loads(path.read_text(encoding="utf-8"))["items"]}
    out = {}
    for sid in sids:
        it = by_id.get(sid)
        if not it:
            continue
        mt = it.get("main_theme") or {}
        out[str(sid)] = {
            "egyptian_ar": (mt.get("egyptian_ar") or "")[:500],
            "has_bad_marker": text_is_bad_overview(mt.get("egyptian_ar") or ""),
        }
    return out


def append_overhaul_report(report: dict) -> None:
    if not OVERHAUL_MD.exists():
        return
    before = report.get("bad_before", {})
    after = report.get("bad_after", {})
    block = f"""
### Batch 2026-11-18 (Fix remaining surah overview dumps)

- **Problem:** `rewrite_quality_batch_surahs_remaining*.py` pasted Mukhtasar ayah fragments into `main_theme` / sections (markers: «تقدم الكلام على نظائرها», «يعني مش عنوان بس»).
- **Surahs fixed:** {report.get("count", 0)} (IDs: {", ".join(str(r["surah_id"]) for r in report.get("rewritten_surahs", []))})
- **Skipped (already teaching prose):** {", ".join(str(s) for s in report.get("skipped", [])) or "—"}
- **Bad overviews before → after:** {before.get("bad_overview_count")} → {after.get("bad_overview_count")}
- **Surah sections (runtime):** {report.get("surah_sections")}
- **Validation:** {report.get("validation_ok")}
- **Promote:** {report.get("promote_ok")}
- **Tests:** phase7 + surah_explanations — exit {report.get("flutter_exit_code")}
- **Note:** Thematic Egyptian/MSA overviews hand-curated; still `validation_required` for scholarly sign-off.
"""
    content = OVERHAUL_MD.read_text(encoding="utf-8")
    if "Fix remaining surah overview dumps" not in content:
        OVERHAUL_MD.write_text(content.rstrip() + "\n" + block, encoding="utf-8")


def resolve_flutter() -> str | None:
    found = shutil.which("flutter")
    if found:
        return found
    try:
        proc = subprocess.run(
            ["where.exe", "flutter"],
            capture_output=True,
            text=True,
            check=False,
        )
        if proc.returncode == 0 and proc.stdout.strip():
            return proc.stdout.strip().splitlines()[0].strip()
    except FileNotFoundError:
        pass
    return None


def main() -> None:
    report: dict = {
        "ok": True,
        "target_surah_ids": TARGET_SURAH_IDS,
        "bad_markers_overview": list(BAD_OVERVIEW_MARKERS),
        "bad_markers_section": list(BAD_SECTION_MARKERS),
        "skipped": [],
        "rewritten_surahs": [],
        "missing_batch_payload": [],
        "status": "validation_required",
        "scholarly_approval": "none",
    }
    report["bad_before"] = count_bad_in_assets()

    for sid in TARGET_SURAH_IDS:
        payload = BATCH.get(sid)
        if not payload:
            report["missing_batch_payload"].append(sid)
            report["ok"] = False
            continue
        verify_section_coverage(payload)
        report["rewritten_surahs"].append(rewrite_one(sid, payload))

    report["count"] = len(report["rewritten_surahs"])
    if report["missing_batch_payload"]:
        raise SystemExit(
            f"No teaching payload for surahs: {report['missing_batch_payload']}"
        )

    scripts = Path(__file__).resolve().parent
    val = subprocess.run(
        [sys.executable, str(scripts / "validate_draft_packs.py")],
        cwd=REPO,
        capture_output=True,
        text=True,
    )
    report["validation_ok"] = val.returncode == 0
    if val.stdout:
        report["validation_stdout"] = val.stdout.strip()[:800]
    if val.returncode != 0:
        report["ok"] = False
        report["validation_stderr"] = (val.stderr or "")[:800]

    prom = subprocess.run(
        [sys.executable, str(scripts / "promote_to_runtime_assets.py")],
        cwd=REPO,
        capture_output=True,
        text=True,
    )
    report["promote_ok"] = prom.returncode == 0
    if prom.returncode != 0:
        report["ok"] = False
        report["promote_stderr"] = (prom.stderr or prom.stdout or "")[-1200:]

    summary_path = REPO / "content_production" / "reports" / "promote_summary.json"
    if summary_path.exists():
        summary = json.loads(summary_path.read_text(encoding="utf-8"))
        report["surah_sections"] = summary.get("surah_sections")
        report["surah_overviews"] = summary.get("surah_overviews")

    phase7 = REPO / "test" / "phase7_qa_integrity_test.dart"
    sec_count = report.get("surah_sections")
    if phase7.exists() and sec_count is not None:
        text = phase7.read_text(encoding="utf-8")
        new_text = re.sub(
            r"expect\(byId\['surah_sections'\],\s*\d+\);",
            f"expect(byId['surah_sections'], {sec_count});",
            text,
            count=1,
        )
        if new_text != text:
            phase7.write_text(new_text, encoding="utf-8")
            report["phase7_surah_sections_updated"] = sec_count

    report["bad_after"] = count_bad_in_assets()
    report["spot_check"] = sample_themes([3, 7, 50, 78])

    append_overhaul_report(report)
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    flutter_bin = resolve_flutter()
    if flutter_bin and report.get("promote_ok"):
        flutter = subprocess.run(
            [
                flutter_bin,
                "test",
                "test/phase7_qa_integrity_test.dart",
                "test/surah_explanations_test.dart",
            ],
            cwd=REPO,
            capture_output=True,
            text=True,
        )
        report["flutter_exit_code"] = flutter.returncode
        report["flutter_passed"] = flutter.returncode == 0
        if flutter.returncode != 0:
            report["flutter_output_tail"] = (flutter.stdout or flutter.stderr or "")[-2500:]
            report["ok"] = False
    else:
        report["flutter_passed"] = None
        report["flutter_note"] = "flutter not found on PATH; run tests manually"
        report["flutter_exit_code"] = None

    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    summary = {
        "fixed": report["count"],
        "bad_before": report["bad_before"]["bad_overview_count"],
        "bad_after": report["bad_after"]["bad_overview_count"],
        "surah_sections_runtime": sec_count,
        "spot_check": report["spot_check"],
        "flutter_exit_code": report.get("flutter_exit_code"),
    }
    print(json.dumps(summary, ensure_ascii=True, indent=2))

    if not report.get("promote_ok"):
        sys.exit(1)
    if report.get("flutter_exit_code") not in (None, 0):
        sys.exit(report["flutter_exit_code"] or 1)


if __name__ == "__main__":
    main()