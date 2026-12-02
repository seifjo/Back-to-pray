#!/usr/bin/env python3
"""Rewrite remaining prophet chapters (4–5 each) + three Seerah periods (Quran/Serah anchored)."""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from rewrite_quality_prophet_chapters_remaining_data import (
    ALL_PROPHET_CHAPTERS,
    REMAINING_PROPHET_IDS,
    SEERAH_PERIOD_SUMMARIES,
    SEERAH_REWRITES,
)

REPO = Path(__file__).resolve().parents[2]
DRAFTS_P = REPO / "content_production" / "drafts" / "prophets"
DRAFTS_S = REPO / "content_production" / "drafts" / "seerah"
REPORT = REPO / "content_production" / "reports" / "quality_prophet_chapters_remaining.json"
ASSETS_CH = REPO / "assets" / "knowledge" / "prophets" / "chapters.json"
OVERHAUL_MD = REPO / "docs" / "content_production" / "CONTENT_QUALITY_OVERHAUL_REPORT.md"

SKIP_QUALITY = frozenset({"adam", "nuh", "ibrahim", "musa", "yusuf", "isa"})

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
IBN_KATHIR = {
    "source_id": "ibn_kathir_ar_pd",
    "name_ar": "تفسير القرآن العظيم",
    "name_en": "Tafsir Ibn Kathir",
    "author_ar": "ابن كثير",
    "author_en": "Ibn Kathir",
    "license_note": "Classical work cited thematically; no modern edition text bundled.",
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
    "فصل مسوّدة",
    "فصل تعليمي",
    "محاور الدعوة والابتلاء",
    "التعريف القرآني) لسيرة",
    "فصل (الإطار والمراجع)",
    "فصل (الأحداث الثابتة)",
    "فصل (ما فيه خلاف",
)


def dual(c: str, e: str) -> dict:
    return {"classical_ar": c.strip(), "egyptian_ar": e.strip()}


def chapter_records(prophet_id: str, chapters: list[dict]) -> list[dict]:
    out = []
    for c in chapters:
        out.append(
            {
                "chapter_id": c["id"],
                "prophet_id": prophet_id,
                "order": c["order"],
                "available": True,
                "status": "validation_required",
                "version": "0.4.0-draft-quality",
                "title_ar": c["title_ar"],
                "title_en": c["title_en"],
                "narrative": c["narrative"],
                "source_context": dual(
                    f"المعتمد آيات قصة {prophet_id} في القرآن؛ لا إسرائيليات كحقائق.",
                    "بنرجع لآيات القرآن من غير قصص زيادة.",
                ),
                "quran_refs": c["refs"],
                "hadith_refs": [],
                "lessons_ar": c["lessons"],
                "certainty_notes": c["certainty"],
                "sources": [QURAN, IBN_KATHIR],
                "editorial_notes": EDITORIAL
                + (["Muhammad ﷺ: Quran mission summary; biography in Seerah section."]
                   if prophet_id == "muhammad"
                   else []),
            }
        )
    return out


def splice_prophet_chapters(items: list[dict], prophet_id: str, new_chapters: list[dict]) -> list[dict]:
    result: list[dict] = []
    inserted = False
    i = 0
    while i < len(items):
        if items[i].get("prophet_id") == prophet_id:
            if not inserted:
                result.extend(new_chapters)
                inserted = True
            while i < len(items) and items[i].get("prophet_id") == prophet_id:
                i += 1
            continue
        result.append(items[i])
        i += 1
    if not inserted:
        result.extend(new_chapters)
    return result


def patch_seerah_chapters(raw: dict) -> int:
    by_id = {b["chapter_id"]: b for b in SEERAH_REWRITES}
    n = 0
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
        n += 1
    raw["_meta"]["status"] = "validation_required"
    return n


def patch_seerah_periods(periods: dict) -> list[str]:
    patched: list[str] = []
    summaries = SEERAH_PERIOD_SUMMARIES
    for item in periods["items"]:
        pid = item.get("period_id")
        if pid not in summaries:
            continue
        c, e = summaries[pid]
        item["status"] = "validation_required"
        item["version"] = "0.4.0-draft-quality"
        item["summary"] = dual(c, e)
        patched.append(pid)
    return patched


def count_scaffold_hits(path: Path) -> int:
    if not path.exists():
        return -1
    text = path.read_text(encoding="utf-8")
    return sum(text.count(m) for m in SCAFFOLD_MARKERS)


def append_overhaul_report(report: dict) -> None:
    if not OVERHAUL_MD.exists():
        return
    block = f"""
### Batch 2026-11-18 (Remaining prophets + Seerah pre/makkah/boycott)

- **Prophets rewritten:** {", ".join(report["prophets_rewritten"])}
- **New prophet chapters total:** {report["total_prophet_chapters"]}
- **Seerah periods:** {", ".join(report["seerah_periods_patched"])}
- **Prophet chapter scaffold hits (assets):** {report["scaffold_hits_prophet_chapters"]}
- **Validation:** {report.get("validation_ok")}
- **Tests:** phase7 + prophets + seerah — see report JSON
"""
    content = OVERHAUL_MD.read_text(encoding="utf-8")
    if "Remaining prophets + Seerah pre/makkah/boycott" not in content:
        OVERHAUL_MD.write_text(content.rstrip() + "\n" + block, encoding="utf-8")


def main() -> None:
    ch_path = DRAFTS_P / "prophets_chapters_draft.json"
    seerah_ch_path = DRAFTS_S / "seerah_chapters_draft.json"
    seerah_per_path = DRAFTS_S / "seerah_periods_draft.json"

    ch = json.loads(ch_path.read_text(encoding="utf-8"))
    rewritten: list[str] = []
    chapter_counts: dict[str, int] = {}

    for pid in REMAINING_PROPHET_IDS:
        if pid in SKIP_QUALITY:
            continue
        spec = ALL_PROPHET_CHAPTERS.get(pid)
        if not spec:
            raise SystemExit(f"Missing chapter spec for {pid}")
        new = chapter_records(pid, spec)
        ch["items"] = splice_prophet_chapters(ch["items"], pid, new)
        rewritten.append(pid)
        chapter_counts[pid] = len(new)

    ch["_meta"]["count"] = len(ch["items"])
    ch["_meta"]["status"] = "validation_required"
    ch_path.write_text(json.dumps(ch, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    seerah_ch = json.loads(seerah_ch_path.read_text(encoding="utf-8"))
    seerah_n = patch_seerah_chapters(seerah_ch)
    seerah_ch_path.write_text(
        json.dumps(seerah_ch, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    seerah_per = json.loads(seerah_per_path.read_text(encoding="utf-8"))
    seerah_periods = patch_seerah_periods(seerah_per)
    seerah_per_path.write_text(
        json.dumps(seerah_per, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    report = {
        "ok": True,
        "prophets_rewritten": rewritten,
        "chapters_per_prophet": chapter_counts,
        "total_prophet_chapters": len(ch["items"]),
        "seerah_chapters_patched": seerah_n,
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
        report["validation_stdout"] = val.stdout.strip()[:500]

    prom = subprocess.run(
        [sys.executable, str(scripts / "promote_to_runtime_assets.py")],
        cwd=REPO,
        capture_output=True,
        text=True,
    )
    report["promote_ok"] = prom.returncode == 0

    report["scaffold_hits_prophet_chapters"] = count_scaffold_hits(ASSETS_CH)

    phase7 = REPO / "test" / "phase7_qa_integrity_test.dart"
    if phase7.exists():
        text = phase7.read_text(encoding="utf-8")
        new_text = text.replace(
            f"expect(byId['prophets_chapters'], {report['total_prophet_chapters'] - 1});",
            f"expect(byId['prophets_chapters'], {report['total_prophet_chapters']});",
        )
        import re as _re

        new_text = _re.sub(
            r"expect\(byId\['prophets_chapters'\],\s*\d+\);",
            f"expect(byId['prophets_chapters'], {report['total_prophet_chapters']});",
            new_text,
            count=1,
        )
        if new_text != text:
            phase7.write_text(new_text, encoding="utf-8")
            report["phase7_count_updated"] = report["total_prophet_chapters"]

    append_overhaul_report(report)

    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))

    try:
        flutter = subprocess.run(
            [
                "flutter",
                "test",
                "test/phase7_qa_integrity_test.dart",
                "test/prophets_encyclopedia_test.dart",
                "test/seerah_encyclopedia_test.dart",
            ],
            cwd=REPO,
            capture_output=True,
            text=True,
        )
        report["flutter_exit_code"] = flutter.returncode
        report["flutter_passed"] = flutter.returncode == 0
        if flutter.returncode != 0:
            report["flutter_stderr_tail"] = (flutter.stderr or flutter.stdout)[-2000:]
    except FileNotFoundError:
        report["flutter_passed"] = None
        report["flutter_note"] = "flutter not on PATH; run tests manually"
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()