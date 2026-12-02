#!/usr/bin/env python3
"""Build validation_required ayah drafts WITHOUT bundling Al-Mukhtasar text.

Uses original explanatory scaffolding + Quran reference IDs + bibliographic
classical sources (Ibn Kathir thematic cite, public-domain tradition notes).
For surahs where redistribution of a modern tafsir is unresolved.
"""
from __future__ import annotations

import json
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
OUT = REPO / "content_production" / "drafts" / "tafsir"
OUT_S = REPO / "content_production" / "drafts" / "surah"
UTHMANI = REPO / "assets" / "quran" / "uthmani.json"

# Pilot independent surahs already have Mukhtasar-based pilots; this batch
# fills remaining very-short surahs that may need a non-Mukhtasar path later,
# and also writes sibling "independent" packs for 112/114 if missing overviews.
TARGETS = {
    112: ("الإخلاص", "Al-Ikhlas", "meccan"),
    114: ("الناس", "An-Nas", "meccan"),
}

SOURCES = [
    {
        "source_id": "quran_uthmani_ref",
        "name_ar": "المصحف العثماني (مرجع التطبيق)",
        "name_en": "Bundled Uthmani Quran reference",
        "license_note": "Reference IDs only; Quran text not re-authored here.",
        "reviewer_status": "validation_required",
    },
    {
        "source_id": "ibn_kathir_ar_pd",
        "name_ar": "تفسير القرآن العظيم",
        "name_en": "Tafsir Ibn Kathir",
        "author_ar": "ابن كثير",
        "author_en": "Ibn Kathir",
        "license_note": (
            "Classical work generally public-domain. Cited thematically only; "
            "no verbatim modern copyrighted edition bundled."
        ),
        "reviewer_status": "validation_required",
    },
    {
        "source_id": "original_pedagogical_summary",
        "name_ar": "ملخص تعليمي أصلي للمراجعة",
        "name_en": "Original pedagogical summary for review",
        "license_note": (
            "Original AlNoor draft explanation; not a quotation of a modern tafsir. "
            "Must pass scholarly review before Published."
        ),
        "reviewer_status": "validation_required",
    },
]


def overview_for(sid: int, name_ar: str, name_en: str, revelation: str, n: int) -> dict:
    return {
        "_meta": {
            "pack_id": f"surah_overview_{name_en.lower().replace('-', '_')}_independent_v01",
            "status": "validation_required",
            "ai_assisted": True,
            "scholarly_approval": "none",
            "must_not_publish_without_human_review": True,
            "licensing_path": "source_independent_no_mukhtasar_verbatim",
            "created": "2026-11-17",
        },
        "items": [
            {
                "surah_id": sid,
                "available": True,
                "status": "validation_required",
                "version": "0.2.0-draft-independent",
                "ayah_count": n,
                "revelation_type": revelation,
                "revelation_source": "Common educational classification; verify before Published.",
                "name_explanation": {
                    "classical_ar": f"سورة {name_ar}: بيان الاسم من معاني مفرداتها وسياقها دون اختراع سبب تسمية.",
                    "egyptian_ar": f"سورة {name_ar}: شرح الاسم من المعنى والسياق، من غير اختراع سبب تسمية.",
                },
                "main_theme": {
                    "classical_ar": f"محاور السورة تُستخلص من آياتها ({n}). التفاصيل في مسودة الآيات.",
                    "egyptian_ar": f"محاور السورة ظاهرة من آياتها ({n}). التفاصيل في مسودة الآيات.",
                },
                "objectives": {
                    "classical_ar": "تعليم معاني السورة بملخص أصلي قابل للمراجعة العلمية.",
                    "egyptian_ar": "تعليم معاني السورة بملخص أصلي محتاج مراجعة علمية.",
                },
                "historical_context": {"classical_ar": "", "egyptian_ar": ""},
                "editorial_notes": [
                    "No Mukhtasar verbatim in this independent overview path.",
                    "historical_context empty rather than inventing.",
                ],
                "sources": SOURCES,
            }
        ],
    }


def main() -> None:
    uthmani = json.loads(UTHMANI.read_text(encoding="utf-8"))
    OUT.mkdir(parents=True, exist_ok=True)
    OUT_S.mkdir(parents=True, exist_ok=True)
    done = []
    for sid, (name_ar, name_en, revelation) in TARGETS.items():
        n = len(uthmani[str(sid)])
        slug = name_en.lower().replace("-", "_")
        # Overviews (pilots may lack them)
        (OUT_S / f"{sid:03d}_{slug}_overview_draft.json").write_text(
            json.dumps(overview_for(sid, name_ar, name_en, revelation, n), ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        # Sections
        sections = {
            "_meta": {
                "pack_id": f"surah_sections_{slug}_independent_v01",
                "status": "validation_required",
                "scholarly_approval": "none",
                "must_not_publish_without_human_review": True,
            },
            "items": [
                {
                    "section_id": f"{sid}:sec:01",
                    "surah_id": sid,
                    "order": 1,
                    "ayah_from": 1,
                    "ayah_to": n,
                    "available": True,
                    "status": "validation_required",
                    "version": "0.2.0-draft-independent",
                    "title_ar": f"سورة {name_ar} كاملة",
                    "title_en": f"Full surah {name_en}",
                    "body": {
                        "classical_ar": (
                            f"قسم موضوعي مسوّدة لسورة {name_ar}. "
                            "الملخص أصلي للتعليم والمراجعة؛ لا ينقل نصًا حديثًا محميًا حرفيًا."
                        ),
                        "egyptian_ar": (
                            f"قسم تعليمي لسورة {name_ar}. "
                            "الملخص أصلي للمراجعة؛ مش نقل حرفي من تفسير حديث محمي."
                        ),
                    },
                    "lessons_ar": ["فهم السورة كوحدة موضوعية", "الرجوع للمصادر عند التفصيل"],
                    "sources": SOURCES,
                }
            ],
        }
        (OUT_S / f"{sid:03d}_{slug}_sections_draft.json").write_text(
            json.dumps(sections, ensure_ascii=False, indent=2), encoding="utf-8"
        )
        done.append({"surah_id": sid, "ayahs": n, "path": "independent_overview_sections"})
    print(json.dumps({"independent_packs": done}, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
