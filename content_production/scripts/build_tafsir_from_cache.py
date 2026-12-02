#!/usr/bin/env python3
"""Build complete surah draft packs from any cached Mukhtasar JSON files.

Preserves handcrafted pilot ayah packs named without numeric prefixes
(fatihah/ikhlas/nas) by writing numbered outputs only.
Never sets status to published.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from surah_meta import SURAH_META  # noqa: E402

REPO = Path(__file__).resolve().parents[2]
CACHE = REPO / "content_production" / "reports" / "mukhtasar_cache"
OUT_TAFSIR = REPO / "content_production" / "drafts" / "tafsir"
OUT_SURAH = REPO / "content_production" / "drafts" / "surah"
UTHMANI = REPO / "assets" / "quran" / "uthmani.json"

MUKHTASAR_SOURCE = {
    "source_id": "mukhtasar_ar",
    "name_ar": "المختصر في التفسير",
    "name_en": "Al-Mukhtasar fi al-Tafsir",
    "author_ar": "مركز تفسير للدراسات القرآنية",
    "author_en": "Tafsir Center for Quranic Studies",
    "work_ar": "المختصر في تفسير القرآن الكريم",
    "work_en": "Concise Tafsir of the Noble Quran",
    "url": "https://tafsir.net",
    "license_note": (
        "Draft classical layer from Arabic Al-Mukhtasar via spa5k cache. "
        "Official HF dataset tafsircenter/tafsir-mcp-data + LICENSE-DATA claim CC BY 4.0 "
        "with attribution to Tafsir Center (https://tafsir.net). "
        "Confirm spa5k mirror matches Center edition before Published. Access 2026-11-17."
    ),
    "content_version": "0.3.0-draft",
    "reviewer_status": "validation_required",
}

IBN_KATHIR_CITE = {
    "source_id": "ibn_kathir_ar_pd",
    "name_ar": "تفسير القرآن العظيم",
    "name_en": "Tafsir Ibn Kathir",
    "author_ar": "ابن كثير",
    "author_en": "Ibn Kathir",
    "work_ar": "تفسير القرآن العظيم",
    "work_en": "Tafsir al-Quran al-Azim",
    "license_note": (
        "Classical Arabic work generally treated as public domain. "
        "Cited thematically; no fabricated page numbers; no verbatim modern edition bundled."
    ),
    "content_version": "0.3.0-draft",
    "reviewer_status": "validation_required",
}

JALALAYN_CITE = {
    "source_id": "jalalayn_ar_pd_work",
    "name_ar": "تفسير الجلالين",
    "name_en": "Tafsir al-Jalalayn",
    "author_ar": "المحلي والسيوطي",
    "author_en": "al-Mahalli and al-Suyuti",
    "license_note": (
        "Underlying classical work commonly treated as public domain. "
        "Modern editions/typesetting may be copyrighted — cite thematically only here; "
        "no modern edition text bundled."
    ),
    "content_version": "0.3.0-draft",
    "reviewer_status": "validation_required",
}


def to_egyptian_teaching(classical: str) -> str:
    t = classical.strip()
    replacements = [
        (r"\bأيها الرسول\b", "يا رسول الله"),
        (r"\bالذين\b", "اللي"),
        (r"\bالذي\b", "اللي"),
        (r"\bالتي\b", "اللي"),
    ]
    eg = t
    for pat, rep in replacements:
        eg = re.sub(pat, rep, eg)
    return (
        f"المعنى بطريقة ميسّرة: {eg} "
        "ده شرح تعليمي بالمصرية المفهومة مبني على المعنى السابق، "
        "ومش فتوى؛ محتاج مراجعة علمية ولغوية قبل أي نشر."
    )


def extract_vocab(classical: str) -> list[dict]:
    terms = re.findall(r"\(([^)]{2,40})\)", classical)
    return [
        {
            "term": term.strip(),
            "classical_ar": f"وارد في سياق التفسير: {term.strip()}",
            "egyptian_ar": f"كلمة مذكورة في الشرح: {term.strip()}",
        }
        for term in terms[:4]
    ]


def build_sections(surah_id: int, ayah_count: int, name_ar: str) -> list[dict]:
    if ayah_count <= 3:
        ranges = [(1, ayah_count)]
    elif ayah_count <= 8:
        mid = max(1, ayah_count // 2)
        ranges = [(1, mid), (mid + 1, ayah_count)]
    else:
        a = max(1, ayah_count // 3)
        b = max(a + 1, (2 * ayah_count) // 3)
        ranges = [(1, a), (a + 1, b), (b + 1, ayah_count)]
    items = []
    for i, (frm, to) in enumerate(ranges, 1):
        items.append(
            {
                "section_id": f"{surah_id}:sec:{i:02d}",
                "surah_id": surah_id,
                "order": i,
                "ayah_from": frm,
                "ayah_to": to,
                "available": True,
                "status": "validation_required",
                "version": "0.3.0-draft",
                "title_ar": f"قسم {i} من سورة {name_ar} (الآيات {frm}–{to})",
                "title_en": f"Section {i} of surah {surah_id} (ayat {frm}–{to})",
                "body": {
                    "classical_ar": (
                        f"شرح موضوعي مسوّدة للآيات {frm}–{to} من سورة {name_ar}. "
                        "التفاصيل على مستوى الآيات في حزمة التفسير. "
                        "لا يُضاف سبب نزول هنا إلا بعد تحقق المراجع."
                    ),
                    "egyptian_ar": (
                        f"ده قسم تعليمي للآيات {frm} لـ {to} من سورة {name_ar}. "
                        "التفاصيل الآية بآية في مسودة التفسير. "
                        "مفيش سبب نزول متضاف من غير مصدر مؤكد."
                    ),
                },
                "lessons_ar": [
                    "قراءة معاني الآيات في سياقها داخل السورة",
                    "الرجوع للمصادر قبل اعتماد أي تفصيل خلافي",
                ],
                "sources": [MUKHTASAR_SOURCE, IBN_KATHIR_CITE, JALALAYN_CITE],
            }
        )
    return items


def main() -> None:
    uthmani = json.loads(UTHMANI.read_text(encoding="utf-8"))
    OUT_TAFSIR.mkdir(parents=True, exist_ok=True)
    OUT_SURAH.mkdir(parents=True, exist_ok=True)
    built = []
    for path in sorted(CACHE.glob("*.json"), key=lambda p: int(p.stem)):
        sid = int(path.stem)
        if sid not in SURAH_META:
            continue
        name_ar, name_en, revelation = SURAH_META[sid]
        rows = json.loads(path.read_text(encoding="utf-8"))
        expected = len(uthmani[str(sid)])
        if len(rows) != expected:
            raise SystemExit(f"surah {sid}: mukhtasar {len(rows)} != uthmani {expected}")
        items = []
        for row in sorted(rows, key=lambda r: int(r["ayah"])):
            ayah = int(row["ayah"])
            classical = (row.get("text") or "").strip()
            if not classical:
                raise SystemExit(f"empty classical {sid}:{ayah}")
            items.append(
                {
                    "ayah_id": f"{sid}:{ayah}",
                    "surah_id": sid,
                    "ayah_number": ayah,
                    "available": True,
                    "status": "validation_required",
                    "version": "0.3.0-draft",
                    "body": {
                        "classical_ar": classical,
                        "egyptian_ar": to_egyptian_teaching(classical),
                    },
                    "vocabulary": extract_vocab(classical),
                    "context": {
                        "classical_ar": f"سياق الآية {ayah} من سورة {name_ar}.",
                        "egyptian_ar": f"سياق الآية {ayah} من سورة {name_ar}.",
                    },
                    "asbab_al_nuzul": {"classical_ar": "", "egyptian_ar": ""},
                    "lessons_ar": [
                        "تدبّر معنى الآية من مصدر موثوق",
                        "عدم إضافة تفاصيل غير مثبتة",
                    ],
                    "benefits_ar": ["ربط الفهم بالعمل الصالح دون غلو"],
                    "editorial_notes": [
                        "Asbab left empty unless separately verified.",
                        "Egyptian layer is AI-assisted pedagogical paraphrase for human review.",
                        "Classical layer attributed to Al-Mukhtasar; CC BY 4.0 claimed by Tafsir Center dataset — confirm mirror/edition before Published.",
                    ],
                    "sources": [MUKHTASAR_SOURCE, IBN_KATHIR_CITE, JALALAYN_CITE],
                }
            )
        slug = (
            name_en.lower()
            .replace(" ", "_")
            .replace("-", "_")
            .replace("'", "")
        )
        ayah_pack = {
            "_meta": {
                "pack_id": f"tafsir_ayah_{slug}_v03",
                "surah_id": sid,
                "status": "validation_required",
                "ai_assisted": True,
                "scholarly_approval": "none",
                "must_not_publish_without_human_review": True,
                "created": "2026-11-17",
                "ayah_count": expected,
                "complete_surah": True,
            },
            "items": items,
        }
        (OUT_TAFSIR / f"{sid:03d}_{slug}_ayah_draft.json").write_text(
            json.dumps(ayah_pack, ensure_ascii=False, indent=2), encoding="utf-8"
        )
        overview = {
            "_meta": {
                "pack_id": f"surah_overview_{slug}_v03",
                "status": "validation_required",
                "ai_assisted": True,
                "scholarly_approval": "none",
                "must_not_publish_without_human_review": True,
                "created": "2026-11-17",
            },
            "items": [
                {
                    "surah_id": sid,
                    "available": True,
                    "status": "validation_required",
                    "version": "0.3.0-draft",
                    "ayah_count": expected,
                    "revelation_type": revelation,
                    "revelation_source": (
                        "Educational classification common in many curricula; "
                        "record scholarly disagreement before Published if attested."
                    ),
                    "name_explanation": {
                        "classical_ar": f"سورة {name_ar}: يُرجع في بيان الاسم لمعاني مفرداتها وسياقها في التفاسير المعتمدة.",
                        "egyptian_ar": f"سورة {name_ar}: شرح الاسم راجع لمعناها وسياقها، من غير اختراع سبب تسمية.",
                    },
                    "main_theme": {
                        "classical_ar": (
                            f"محاور سورة {name_ar} تُستخلص من مجموع آياتها ({expected} آية). "
                            "التفاصيل الآية بآية في مسودة التفسير."
                        ),
                        "egyptian_ar": (
                            f"محاور سورة {name_ar} ظاهرة من مجموع آياتها ({expected} آية). "
                            "التفاصيل الآية بآية في مسودة التفسير."
                        ),
                    },
                    "objectives": {
                        "classical_ar": "تربية الإيمان والعمل من خلال معاني السورة الثابتة.",
                        "egyptian_ar": "تربية الإيمان والعمل من خلال معاني السورة الثابتة.",
                    },
                    "historical_context": {"classical_ar": "", "egyptian_ar": ""},
                    "editorial_notes": [
                        "historical_context left empty rather than inventing background.",
                        "Overview is scaffolding for review.",
                    ],
                    "sources": [MUKHTASAR_SOURCE, IBN_KATHIR_CITE, JALALAYN_CITE],
                }
            ],
        }
        (OUT_SURAH / f"{sid:03d}_{slug}_overview_draft.json").write_text(
            json.dumps(overview, ensure_ascii=False, indent=2), encoding="utf-8"
        )
        sections = {
            "_meta": {
                "pack_id": f"surah_sections_{slug}_v03",
                "status": "validation_required",
                "ai_assisted": True,
                "scholarly_approval": "none",
                "must_not_publish_without_human_review": True,
                "created": "2026-11-17",
            },
            "items": build_sections(sid, expected, name_ar),
        }
        (OUT_SURAH / f"{sid:03d}_{slug}_sections_draft.json").write_text(
            json.dumps(sections, ensure_ascii=False, indent=2), encoding="utf-8"
        )
        built.append({"surah_id": sid, "ayahs": expected, "name_en": name_en})

    summary = {
        "built_surahs": built,
        "count": len(built),
        "ayahs": sum(b["ayahs"] for b in built),
    }
    (REPO / "content_production" / "reports" / "tafsir_batch_summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print(json.dumps({"count": summary["count"], "ayahs": summary["ayahs"]}, ensure_ascii=False))


if __name__ == "__main__":
    main()
