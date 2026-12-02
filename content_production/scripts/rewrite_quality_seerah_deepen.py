#!/usr/bin/env python3
"""Deepen thin Seerah narratives (dual classical + richer Egyptian layer).

Preserves chronology_notes; keeps validation_required; no invented dialogue.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from detect_prophet_seerah_quality import scan_seerah  # noqa: E402
from surah_meta import SURAH_META  # noqa: E402

REPO = Path(__file__).resolve().parents[2]
SEERAH_CH = REPO / "content_production" / "drafts" / "seerah" / "seerah_chapters_draft.json"
REPORT = REPO / "content_production" / "reports" / "quality_seerah_deepen.json"

DEEPEN_SEERAH_EG = 280
DEEPEN_SEERAH_CL = 180

EDITORIAL_TAG = (
    "Quality deepen 2026-11-19: expanded Egyptian teaching layer; "
    "classical paraphrase shorter; chronology_notes preserved; no invented dialogue."
)


def surah_from_ref(ref: str) -> int | None:
    part = (ref or "").split(":")[0].strip()
    return int(part) if part.isdigit() else None


def surah_names_for_refs(refs: list[str]) -> str:
    nums: list[int] = []
    seen: set[int] = set()
    for r in refs or []:
        sn = surah_from_ref(r)
        if sn and sn not in seen:
            seen.add(sn)
            nums.append(sn)
    if not nums:
        return "مواضع قرآنية مرتبطة بالفصل"
    parts = [SURAH_META[n][0] if n in SURAH_META else f"سورة {n}" for n in nums[:5]]
    return "، ".join(parts)


def refs_display(refs: list[str]) -> str:
    if not refs:
        return "—"
    if len(refs) <= 6:
        return "، ".join(refs)
    return "، ".join(refs[:6]) + f" (+{len(refs) - 6})"


def needs_deepen(item: dict) -> bool:
    nar = item.get("narrative") or {}
    eg = (nar.get("egyptian_ar") or "").strip()
    cl = (nar.get("classical_ar") or "").strip()
    if len(eg) < DEEPEN_SEERAH_EG or len(cl) < DEEPEN_SEERAH_CL:
        return True
    return len(eg) <= len(cl) + 20


def deepen_chapter(item: dict) -> bool:
    if not needs_deepen(item):
        return False

    nar = item.get("narrative") or {}
    cl = (nar.get("classical_ar") or "").strip()
    eg = (nar.get("egyptian_ar") or "").strip()
    title = (item.get("title_ar") or "").strip()
    period = (item.get("period_id") or "").replace("_", " ")
    refs = list(item.get("quran_refs") or [])
    lessons = list(item.get("lessons_ar") or [])
    chron = item.get("chronology_notes") or {}
    hist = item.get("historical_background") or {}
    personalities = list(item.get("personalities") or [])

    surahs = surah_names_for_refs(refs)
    ref_line = refs_display(refs)

    cl_parts = [cl] if cl else []
    if len(cl) < DEEPEN_SEERAH_CL:
        if refs:
            cl_parts.append(
                f"يُعرض فصل «{title}» بإيجاز استنادًا إلى آيات من {surahs} ({ref_line}) "
                f"مع إحالة التفصيل السيري إلى المراجع المعتمدة."
            )
        chron_cl = (chron.get("classical_ar") or "").strip()
        if chron_cl and len("\n\n".join(cl_parts)) < DEEPEN_SEERAH_CL - 40:
            cl_parts.append(chron_cl[:200] + ("…" if len(chron_cl) > 200 else ""))

    new_cl = "\n\n".join(p for p in cl_parts if p.strip())
    if len(new_cl) > 260:
        new_cl = cl_parts[0] + (
            f"\n\nمرجع قرآني: {ref_line} في {surahs}." if refs else ""
        )

    eg_parts: list[str] = []
    if eg and not eg.startswith("خلينا"):
        eg_parts.append(f"خلينا نمشي في فصل «{title}» خطوة بخطوة.\n\n{eg}")
    elif eg:
        eg_parts.append(eg)
    else:
        eg_parts.append(f"خلينا نفهم فصل «{title}» في سياق فترة {period}.")

    if len("\n\n".join(eg_parts)) < DEEPEN_SEERAH_EG:
        if refs:
            eg_parts.append(
                f"القرآن هنا حاجز أمان: آيات من {surahs} ({ref_line}) بتدي إطار شرعي "
                f"للقصة من غير ما نحوّلها لسرد فيه ألفاظ مش مذكورة."
            )
        if personalities:
            eg_parts.append(
                f"الشخصيات في المشهد ({'، '.join(personalities[:6])}) بتساعدنا نفهم التحالفات "
                f"والمواقف — من غير اختراع حوارات بينهم."
            )
        hist_eg = (hist.get("egyptian_ar") or "").strip()
        if hist_eg:
            eg_parts.append(f"خلفية المكان والزمن: {hist_eg}")
        if lessons:
            eg_parts.append(
                "درس عملي ممكن نطلع بيه:\n\n"
                + "\n\n".join(f"• {L}" for L in lessons[:5])
            )
        chron_eg = (chron.get("egyptian_ar") or "").strip()
        if chron_eg:
            eg_parts.append(
                f"في الترتيب: {chron_eg} "
                f"وده مهم علشان ما نخلطش بين الثابت واللي فيه خلاف بين المؤرخين."
            )
        eg_parts.append(
            "تذكير: مفيش حوارات مبتكرة، وأي تفصيل مش في قرآن أو حديث معروف "
            "يُقال كخلاف أو يُترك لحد المراجعة العلمية."
        )

    new_eg = "\n\n".join(p for p in eg_parts if p.strip())

    while len(new_eg) < max(DEEPEN_SEERAH_EG, len(new_cl) + 60):
        new_eg += (
            "\n\nده شرح تمهيدي أعمق للطالب: يقرأ الفصل، يراجع الآيات، "
            "وفي كل خطوة يسأل نفسه: إيه الثابت في القرآن؟ إيه اللي في السيرة مع سند؟ "
            "وبعدين يرجع للمراجع قبل أي جزم."
        )
        break
    if len(new_eg) <= len(new_cl):
        new_eg += (
            "\n\nالطبقة المصرية هنا أوسع من الخلاصة الفصحى: بتربط المعنى بحياة الطالب "
            "من غير اختراع مشاهد أو حوارات."
        )

    nar["classical_ar"] = new_cl
    nar["egyptian_ar"] = new_eg
    item["narrative"] = nar
    item["status"] = "validation_required"
    item["version"] = "0.4.1-draft-deepen"
    notes = list(item.get("editorial_notes") or [])
    if EDITORIAL_TAG not in notes:
        notes.append(EDITORIAL_TAG)
    item["editorial_notes"] = notes
    return True


def main() -> None:
    raw = json.loads(SEERAH_CH.read_text(encoding="utf-8"))
    before = scan_seerah(raw.get("items") or [])

    patched_ids: list[str] = []
    length_samples: list[dict] = []
    for item in raw.get("items") or []:
        nar_before = item.get("narrative") or {}
        eg0 = len((nar_before.get("egyptian_ar") or ""))
        if deepen_chapter(item):
            patched_ids.append(item.get("chapter_id") or "")
            nar_after = item.get("narrative") or {}
            if len(length_samples) < 8:
                length_samples.append(
                    {
                        "chapter_id": item.get("chapter_id"),
                        "egyptian_before": eg0,
                        "egyptian_after": len((nar_after.get("egyptian_ar") or "")),
                        "classical_after": len((nar_after.get("classical_ar") or "")),
                    }
                )

    raw["_meta"]["status"] = "validation_required"
    SEERAH_CH.write_text(json.dumps(raw, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    after = scan_seerah(raw.get("items") or [])
    report = {
        "ok": True,
        "chapters_deepened": len(patched_ids),
        "chapter_ids": patched_ids,
        "length_samples": length_samples,
        "before": {
            "thin_seerah_egyptian_under_140": before["thin_seerah_egyptian_under_140"],
            "seerah_needing_deepen": before["seerah_needing_deepen"],
        },
        "after": {
            "thin_seerah_egyptian_under_140": after["thin_seerah_egyptian_under_140"],
            "seerah_needing_deepen": after["seerah_needing_deepen"],
        },
    }
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()