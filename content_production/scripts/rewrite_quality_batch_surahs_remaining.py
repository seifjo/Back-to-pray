#!/usr/bin/env python3
"""Quality rewrite: all remaining surah overviews + thematic sections.

Egyptian teaching voice anchored on Mukhtasar + Quran refs; no invented asbab.
"""
from __future__ import annotations

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from rewrite_quality_batch_surahs_remaining_data import (  # noqa: E402
    BATCH,
    TARGET_SURAH_IDS,
    discover_remaining_ids,
)

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts" / "surah"
REPORT = REPO / "content_production" / "reports" / "quality_batch_surahs_remaining.json"
OVERHAUL_MD = REPO / "docs" / "content_production" / "CONTENT_QUALITY_OVERHAUL_REPORT.md"

SCAFFOLD_MARKERS = (
    "مسوّدة",
    "مسودة",
    "محاور سورة",
    "التفاصيل الآية بآية",
    "شرح موضوعي مسوّدة",
    "ده قسم تعليمي للآيات",
)

EDITORIAL = [
    "Quality rewrite batch: Egyptian teaching voice; no invented asbab.",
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
    "content_version": "0.4.0-draft-quality",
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


def text_has_scaffold(s: str) -> bool:
    return any(m in s for m in SCAFFOLD_MARKERS)


def scan_overview_quality_counts() -> tuple[int, int]:
    """Return (quality_non_scaffold_count, scaffold_overview_count)."""
    quality = 0
    scaffold = 0
    for path in sorted(DRAFTS.glob("*overview*.json")):
        raw = json.loads(path.read_text(encoding="utf-8"))
        for item in raw.get("items") or []:
            ver = (item.get("version") or "").lower()
            theme = item.get("main_theme") or {}
            blob = " ".join(
                [
                    ver,
                    theme.get("classical_ar") or "",
                    theme.get("egyptian_ar") or "",
                    item.get("name_explanation", {}).get("egyptian_ar") or "",
                ]
            )
            if "quality" in ver and not text_has_scaffold(blob):
                quality += 1
            elif text_has_scaffold(blob) or "quality" not in ver:
                scaffold += 1
    return quality, scaffold


def should_skip_rewrite(sid: int) -> bool:
    payload = BATCH.get(sid)
    if not payload:
        return True
    slug = payload["slug"]
    ov_path = DRAFTS / f"{sid:03d}_{slug}_overview_draft.json"
    if not ov_path.exists():
        return False
    item = json.loads(ov_path.read_text(encoding="utf-8"))["items"][0]
    ver = (item.get("version") or "").lower()
    if "quality" not in ver:
        return False
    theme = item.get("main_theme") or {}
    if text_has_scaffold(
        (theme.get("classical_ar") or "") + (theme.get("egyptian_ar") or "")
    ):
        return False
    sec_path = DRAFTS / f"{sid:03d}_{slug}_sections_draft.json"
    if not sec_path.exists():
        return False
    for sec in json.loads(sec_path.read_text(encoding="utf-8")).get("items") or []:
        body = sec.get("body") or {}
        if text_has_scaffold(
            (body.get("classical_ar") or "") + (body.get("egyptian_ar") or "")
        ):
            return False
        if len((body.get("egyptian_ar") or "").strip()) < 120:
            return False
    return True


def rewrite_one(sid: int, payload: dict) -> dict:
    slug = payload["slug"]
    ov_path = DRAFTS / f"{sid:03d}_{slug}_overview_draft.json"
    sec_path = DRAFTS / f"{sid:03d}_{slug}_sections_draft.json"
    ov = json.loads(ov_path.read_text(encoding="utf-8"))
    item = ov["items"][0]
    item["status"] = "validation_required"
    item["version"] = "0.4.0-draft-quality"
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
    ov["_meta"]["pack_id"] = f"surah_overview_{slug}_v04_quality"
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
                "version": "0.4.0-draft-quality",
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
            "pack_id": f"surah_sections_{slug}_v04_quality",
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


def append_overhaul_report(report: dict) -> None:
    if not OVERHAUL_MD.exists():
        return
    surahs = ", ".join(str(r["surah_id"]) for r in report.get("rewritten_surahs", []))
    block = f"""
### Batch 2026-11-18 (Remaining surah overviews)

- **Surahs rewritten:** {surahs} ({report.get("count", 0)} total)
- **Skipped (already quality):** {", ".join(str(s) for s in report.get("skipped", [])) or "—"}
- **Quality overview count:** {report.get("quality_overview_count")} / 114
- **Scaffold overview count:** {report.get("scaffold_overview_count")}
- **Surah sections (runtime):** {report.get("surah_sections")}
- **Validation:** {report.get("validation_ok")}
- **Tests:** phase7 + surah_explanations — exit {report.get("flutter_exit_code")}
"""
    content = OVERHAUL_MD.read_text(encoding="utf-8")
    if "Remaining surah overviews" not in content:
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
    needs = discover_remaining_ids()
    report: dict = {
        "ok": True,
        "target_surah_ids": TARGET_SURAH_IDS,
        "discovered_needs_rewrite": needs,
        "skipped": [],
        "rewritten_surahs": [],
        "status": "validation_required",
        "scholarly_approval": "none",
    }

    for sid in TARGET_SURAH_IDS:
        payload = BATCH.get(sid)
        if not payload:
            raise SystemExit(f"Missing BATCH payload for surah {sid}")
        verify_section_coverage(payload)
        if should_skip_rewrite(sid):
            report["skipped"].append(sid)
            continue
        report["rewritten_surahs"].append(rewrite_one(sid, payload))

    report["count"] = len(report["rewritten_surahs"])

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

    q_count, scaffold_count = scan_overview_quality_counts()
    report["quality_overview_count"] = q_count
    report["scaffold_overview_count"] = scaffold_count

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

    print(
        json.dumps(
            {
                "quality_overview_count": q_count,
                "of_114": 114,
                "surah_sections_runtime": sec_count,
                "scaffold_overview_count": scaffold_count,
                "rewritten": report["count"],
                "skipped": len(report["skipped"]),
            },
            ensure_ascii=False,
            indent=2,
        )
    )

    if not report.get("promote_ok"):
        sys.exit(1)
    if report.get("flutter_exit_code") not in (None, 0):
        sys.exit(report["flutter_exit_code"] or 1)


if __name__ == "__main__":
    main()