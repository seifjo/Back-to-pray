#!/usr/bin/env python3
"""Rewrite remaining Seerah periods + lineage ch01/ch03 (Quran/Seerah-anchored Egyptian voice)."""
from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from rewrite_quality_seerah_remaining_data import SEERAH_PERIOD_SUMMARIES, SEERAH_REWRITES

REPO = Path(__file__).resolve().parents[2]
DRAFTS_S = REPO / "content_production" / "drafts" / "seerah"
REPORT = REPO / "content_production" / "reports" / "quality_seerah_remaining.json"
ASSETS_SEERAH = REPO / "assets" / "knowledge" / "seerah" / "chapters.json"
OVERHAUL_MD = REPO / "docs" / "content_production" / "CONTENT_QUALITY_OVERHAUL_REPORT.md"

EDITORIAL = [
    "Quality rewrite 2026-11-18: Egyptian storytelling; Quran-anchored; no invented dialogue.",
    "Awaiting qualified human scholarly review before scholarly certification.",
]

QURAN = {
    "source_id": "quran_uthmani_ref",
    "name_ar": "المصحف العثماني (مرجع التطبيق)",
    "name_en": "Bundled Uthmani Quran reference",
    "license_note": "Reference IDs only.",
    "reviewer_status": "validation_required",
}
SEERAH_SRC = {
    "source_id": "seerah_classical_bib",
    "name_ar": "مراجع السيرة الكلاسيكية (ثبت مراجع)",
    "name_en": "Classical Seerah bibliographic scaffold",
    "author_ar": "ابن هشام / روايات ابن إسحاق وغيرها — بحسب الطبعة المعتمدة عند المراجع",
    "author_en": "Ibn Hisham / Ibn Ishaq tradition — edition to be fixed by reviewer",
    "license_note": "No verbatim copyrighted modern Seerah prose bundled.",
    "reviewer_status": "validation_required",
}

SCAFFOLD_MARKERS = (
    "فصل (الإطار والمراجع)",
    "فصل (الأحداث الثابتة)",
    "فصل (ما فيه خلاف",
    "الإطار والمراجع",
    "الأحداث الثابتة",
    "فصل (",
    "ما فيه خلاف أو تفصيل زائد",
    "ملخص مسوّدة",
    "ملخص تعليمي لفترة",
)


def count_scaffold_hits(path: Path) -> dict[str, int]:
    if not path.exists():
        return {}
    text = path.read_text(encoding="utf-8")
    return {m: text.count(m) for m in SCAFFOLD_MARKERS}


def patch_seerah_chapters(raw: dict) -> tuple[int, list[str]]:
    by_id = {b["chapter_id"]: b for b in SEERAH_REWRITES}
    patched_ids: list[str] = []
    for item in raw["items"]:
        cid = item.get("chapter_id")
        if cid not in by_id:
            continue
        b = by_id[cid]
        item["title_ar"] = b["title_ar"]
        item["title_en"] = b["title_en"]
        item["status"] = "validation_required"
        item["version"] = "0.4.0-draft-quality"
        item["narrative"] = b["narrative"]
        item["chronology_notes"] = b["chronology_notes"]
        item["personalities"] = b["personalities"]
        item["quran_refs"] = b["quran_refs"]
        item["historical_background"] = b["historical_background"]
        item["lessons_ar"] = b["lessons_ar"]
        item["sources"] = [SEERAH_SRC, QURAN]
        item["editorial_notes"] = EDITORIAL
        patched_ids.append(cid)
    raw["_meta"]["status"] = "validation_required"
    return len(patched_ids), patched_ids


def patch_seerah_periods(periods: dict) -> list[str]:
    patched: list[str] = []
    for item in periods["items"]:
        pid = item.get("period_id")
        if pid not in SEERAH_PERIOD_SUMMARIES:
            continue
        c, e = SEERAH_PERIOD_SUMMARIES[pid]
        item["status"] = "validation_required"
        item["version"] = "0.4.0-draft-quality"
        item["summary"] = {"classical_ar": c.strip(), "egyptian_ar": e.strip()}
        patched.append(pid)
    return patched


def append_overhaul_report(report: dict) -> None:
    if not OVERHAUL_MD.exists():
        return
    hits = report.get("scaffold_hits_seerah_chapters", {})
    total_hits = sum(hits.values()) if hits else report.get("scaffold_total", -1)
    block = f"""
### Batch 2026-11-18 (Remaining Seerah periods)

- **Seerah periods rewritten:** {", ".join(report["seerah_periods_patched"])}
- **Seerah chapters patched:** {report["seerah_chapters_patched"]}
- **Template phrase hits (`assets/knowledge/seerah/chapters.json`):** {total_hits} ({json.dumps(hits, ensure_ascii=False) if hits else "n/a"})
- **Validation:** {report.get("validation_ok")}
- **Promote:** {report.get("promote_ok")}
- **Flutter tests:** {report.get("flutter_passed")} (exit {report.get("flutter_exit_code")})
"""
    content = OVERHAUL_MD.read_text(encoding="utf-8")
    if "Remaining Seerah periods" not in content:
        OVERHAUL_MD.write_text(content.rstrip() + "\n" + block, encoding="utf-8")


def main() -> None:
    seerah_ch_path = DRAFTS_S / "seerah_chapters_draft.json"
    seerah_per_path = DRAFTS_S / "seerah_periods_draft.json"

    seerah_ch = json.loads(seerah_ch_path.read_text(encoding="utf-8"))
    seerah_n, chapter_ids = patch_seerah_chapters(seerah_ch)
    seerah_ch_path.write_text(
        json.dumps(seerah_ch, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    seerah_per = json.loads(seerah_per_path.read_text(encoding="utf-8"))
    seerah_periods = patch_seerah_periods(seerah_per)
    seerah_per_path.write_text(
        json.dumps(seerah_per, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    report: dict = {
        "ok": True,
        "seerah_chapters_patched": seerah_n,
        "seerah_chapter_ids": chapter_ids,
        "seerah_periods_patched": seerah_periods,
        "status": "validation_required",
    }
    REPORT.parent.mkdir(parents=True, exist_ok=True)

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
    if val.returncode != 0 and val.stderr:
        report["validation_stderr_tail"] = val.stderr.strip()[-800:]

    prom = subprocess.run(
        [sys.executable, str(scripts / "promote_to_runtime_assets.py")],
        cwd=REPO,
        capture_output=True,
        text=True,
    )
    report["promote_ok"] = prom.returncode == 0
    if prom.stdout:
        report["promote_stdout"] = prom.stdout.strip()[:500]

    hits = count_scaffold_hits(ASSETS_SEERAH)
    report["scaffold_hits_seerah_chapters"] = hits
    report["scaffold_total"] = sum(hits.values())

    append_overhaul_report(report)
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=True, indent=2))

    try:
        flutter = subprocess.run(
            [
                "flutter",
                "test",
                "test/phase7_qa_integrity_test.dart",
                "test/seerah_encyclopedia_test.dart",
            ],
            cwd=REPO,
            capture_output=True,
            text=True,
        )
        report["flutter_exit_code"] = flutter.returncode
        report["flutter_passed"] = flutter.returncode == 0
        if flutter.returncode != 0:
            report["flutter_stderr_tail"] = (flutter.stderr or flutter.stdout)[-3000:]
        else:
            m = re.search(r"\+(\d+):\s*All tests passed", flutter.stdout or "")
            if m:
                report["flutter_test_count"] = int(m.group(1))
    except FileNotFoundError:
        report["flutter_passed"] = None
        report["flutter_note"] = "flutter not on PATH; run tests manually"

    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()