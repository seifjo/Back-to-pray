#!/usr/bin/env python3
"""Build validation_required draft packs for 25 prophets + 14 Seerah periods.

Uses Quranic reference scaffolding and bibliographic classical sources only.
Does not invent Isra'iliyyat, dialogue, or precise disputed dates.
"""
from __future__ import annotations

import json
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
OUT_P = REPO / "content_production" / "drafts" / "prophets"
OUT_S = REPO / "content_production" / "drafts" / "seerah"

PROPHETS = [
    ("adam", "آدم", "Adam", ["2:30", "2:31", "2:34", "7:11", "20:115"], "خلق آدم وتعليمه الأسماء وقصة المعصية والتوبة — فقط ما ثبت في القرآن."),
    ("idris", "إدريس", "Idris", ["19:56", "19:57"], "ذكر إدريس في القرآن بالصدق والنبوة والرفع؛ التفاصيل الزائدة غير المؤكدة تُترك."),
    ("nuh", "نوح", "Nuh", ["11:25", "11:36", "11:40", "71:1", "29:14"], "دعوة نوح ومدة لبثه والطوفان — من نصوص القرآن؛ المدد الزمنية تُقرأ كما وردت دون زيادات."),
    ("hud", "هود", "Hud", ["7:65", "11:50", "46:21"], "دعوة هود لعاد وإهلاك القوم بما قصّه القرآن."),
    ("salih", "صالح", "Salih", ["7:73", "11:61", "27:45"], "دعوة صالح لثمود وناقة الله كما في القرآن."),
    ("ibrahim", "إبراهيم", "Ibrahim", ["2:124", "6:74", "21:51", "37:83", "14:35"], "محاجّة إبراهيم ودعوته وبناء البيت وما ثبت في القرآن؛ الإسرائيليات تُستبعد."),
    ("lut", "لوط", "Lut", ["7:80", "11:77", "15:61", "26:160"], "دعوة لوط ونجاته وإهلاك قومه كما في القرآن."),
    ("ismail", "إسماعيل", "Ismail", ["2:125", "19:54", "37:101"], "إسماعيل في القرآن: الصدق والنبوة وقصة الذبح كما وردت."),
    ("ishaq", "إسحاق", "Ishaq", ["11:71", "19:49", "37:112"], "بشارة إسحاق وما ذكره القرآن دون زيادات نسبية غير ثابتة."),
    ("yaqub", "يعقوب", "Yaqub", ["2:132", "12:4", "12:13"], "يعقوب في سياق يوسف ووصيته لبنيه كما في القرآن."),
    ("yusuf", "يوسف", "Yusuf", ["12:4", "12:21", "12:54", "12:100"], "قصة يوسف مفصّلة في سورة يوسف؛ يُلتزم بالنص القرآني."),
    ("ayyub", "أيوب", "Ayyub", ["21:83", "38:41"], "ابتلاء أيوب ودعائه كما في القرآن؛ تفاصيل المرض الزائدة غير المؤكدة تُعلَّم كخلاف."),
    ("shuayb", "شعيب", "Shuayb", ["7:85", "11:84", "26:177"], "دعوة شعيب لأهل مدين في القرآن."),
    ("musa", "موسى", "Musa", ["20:9", "28:7", "26:10", "7:103", "2:51"], "موسى وفرعون وبني إسرائيل كما فصّله القرآن؛ لا تُزاد تفاصيل التوراة كحقائق."),
    ("harun", "هارون", "Harun", ["20:29", "20:90", "7:142"], "هارون وزير موسى وما ورد في القرآن عن العجل."),
    ("dhul_kifl", "ذو الكفل", "Dhul-Kifl", ["21:85", "38:48"], "ذكر ذو الكفل مع الصابرين؛ هويته التفصيلية محل كلام عند العلماء."),
    ("dawud", "داود", "Dawud", ["2:251", "38:17", "34:10"], "داود والملك والتسبيح كما في القرآن."),
    ("sulayman", "سليمان", "Sulayman", ["27:15", "27:16", "34:12", "38:34"], "سليمان والملك والنعم كما في القرآن؛ القصص الزائدة تُراجع."),
    ("ilyas", "إلياس", "Ilyas", ["37:123", "6:85"], "ذكر إلياس في القرآن؛ التفاصيل الزائدة غير المؤكدة تُستبعد."),
    ("al_yasa", "اليسع", "Al-Yasa", ["6:86", "38:48"], "ذكر اليسع في جملة الأنبياء؛ دون إسرائيليات."),
    ("yunus", "يونس", "Yunus", ["10:98", "21:87", "37:139"], "يونس ودعوة قومه وقصة الحوت كما في القرآن."),
    ("zakariya", "زكريا", "Zakariya", ["3:37", "19:2", "21:89"], "دعاء زكريا وبشارة يحيى كما في القرآن."),
    ("yahya", "يحيى", "Yahya", ["3:39", "19:12", "19:15"], "يحيى النبي كما وصفه القرآن."),
    ("isa", "عيسى", "Isa", ["3:45", "5:110", "19:16", "4:157", "4:171"], "عيسى ابن مريم كما في القرآن؛ نفي الصلب والألوهية حسب النص؛ لا تُنقل عقائد أخرى."),
    ("muhammad", "محمد", "Muhammad", ["33:40", "48:29", "9:128", "33:56"], "خاتم النبيين؛ تفاصيل السيرة الكاملة في قسم السيرة مع المراجع."),
]

SEERAH = [
    ("lineage", "النسب والمقدمات", ["106:1", "106:2"], "نسب النبي ﷺ كما في المصادر المعتمدة؛ يُتجنب الجزم بما فيه خلاف."),
    ("birth_youth", "الولادة والنشأة", ["93:6", "93:7"], "الولادة والنشأة في مكة؛ التواريخ الدقيقة قد تختلف بين الروايات."),
    ("pre_prophethood", "قبل الوحي", ["93:6", "93:7", "94:1"], "حياته قبل البعثة: الأمانة والصدق؛ لا تُخترع حوارات."),
    ("revelation_begins", "بداية الوحي", ["96:1", "96:2", "73:1", "74:1"], "بدء الوحي في غار حراء كما في الصحيح؛ التفاصيل الزائدة تُراجع."),
    ("early_mission_makkah", "الدعوة المكية المبكرة", ["26:214", "15:94"], "الدعوة السرية ثم الجهر؛ أسماء السابقين من المصادر الموثوقة فقط."),
    ("hardship_boycott", "الأذى والمقاطعة", ["85:4", "85:5"], "أذى قريش والهجرة إلى الحبشة والمقاطعة؛ التواريخ قد تختلف."),
    ("isra_miraj", "الإسراء والمعراج", ["17:1", "53:13"], "الإسراء ثابت في القرآن؛ تفاصيل المعراج من السنّة مع بيان الدرجات."),
    ("hijrah", "الهجرة", ["9:40", "8:30"], "الهجرة إلى المدينة كما في الصحيح والسيرة المعتمدة."),
    ("madinah_community", "مجتمع المدينة", ["3:103", "9:100"], "المؤاخاة وبناء المسجد والمجتمع؛ دون اختراع بنود."),
    ("major_expeditions", "الغزوات الكبرى", ["3:123", "3:152", "33:9"], "بدر وأحد والأحزاب وغيرها بالمراجع؛ أعداد القتلى قد تختلف."),
    ("treaties_openings", "المعاهدات والفتوح", ["48:1", "48:18"], "صلح الحديبية وما بعده؛ نص الصلح من المصادر."),
    ("conquest_aftermath", "فتح مكة", ["110:1", "110:2", "9:25"], "فتح مكة وحنين؛ روايات التفصيل تُراجع."),
    ("farewell", "حجة الوداع", ["5:3", "2:196"], "خطبة الوداع وحجة الوداع من دواوين الحديث والسيرة."),
    ("final_days", "المرض والوفاة", ["3:144"], "مرض النبي ﷺ ووفاته؛ التواريخ بالهجري مع بيان الخلاف إن وجد."),
]

QURAN_SRC = {
    "source_id": "quran_uthmani_ref",
    "name_ar": "المصحف العثماني (مرجع التطبيق)",
    "name_en": "Bundled Uthmani Quran reference",
    "license_note": "Existing AlNoor Quran text; used as reference IDs only.",
    "reviewer_status": "validation_required",
}

SEERAH_SRC = {
    "source_id": "seerah_classical_bib",
    "name_ar": "مراجع السيرة الكلاسيكية (ثبت مراجع)",
    "name_en": "Classical Seerah bibliographic scaffold",
    "author_ar": "ابن هشام / روايات ابن إسحاق وغيرها — بحسب الطبعة المعتمدة عند المراجع",
    "author_en": "Ibn Hisham / Ibn Ishaq tradition — edition to be fixed by reviewer",
    "license_note": (
        "No verbatim copyrighted modern Seerah prose bundled. "
        "Draft narrative is original educational scaffolding citing classical tradition; "
        "reviewer must attach exact edition pages before Published."
    ),
    "reviewer_status": "validation_required",
}


def prophet_pack():
    OUT_P.mkdir(parents=True, exist_ok=True)
    index_items = []
    chapter_items = []
    for order, (pid, ar, en, refs, focus) in enumerate(PROPHETS, 1):
        index_items.append(
            {
                "prophet_id": pid,
                "order_index": order,
                "name_ar": ar,
                "name_en": en,
                "honorific": "عليه السلام" if pid != "muhammad" else "ﷺ",
                "available": True,
                "status": "validation_required",
                "version": "0.2.0-draft",
                "introduction": {
                    "classical_ar": f"نبذة مسوّدة عن النبي {ar}: {focus}",
                    "egyptian_ar": f"مقدمة تعليمية عن النبي {ar}: {focus} محتاجة مراجعة علمية قبل النشر.",
                },
                "lineage_background": {"classical_ar": "", "egyptian_ar": ""},
                "mission_summary": {
                    "classical_ar": f"محاور الدعوة كما تظهر في المواضع القرآنية: {', '.join(refs)}.",
                    "egyptian_ar": f"محاور الدعوة ظاهرة من الآيات: {', '.join(refs)}. من غير اختراع تفاصيل.",
                },
                "quran_passage_ayah_ids": refs,
                "chronology_certainty_note": "الترتيب التعليمي لا يعني جزمًا بتاريخ نسبي مطلق لكل نبي.",
                "sources": [QURAN_SRC, SEERAH_SRC],
            }
        )
        for ch, title in enumerate(
            [
                ("التعريف القرآني", "Quranic identity"),
                ("محاور الدعوة والابتلاء", "Mission and trials"),
                ("الدروس والعبر", "Lessons"),
            ],
            1,
        ):
            chapter_items.append(
                {
                    "chapter_id": f"{pid}:ch:{ch:02d}",
                    "prophet_id": pid,
                    "order": ch,
                    "available": True,
                    "status": "validation_required",
                    "version": "0.2.0-draft",
                    "title_ar": title[0],
                    "title_en": title[1],
                    "narrative": {
                        "classical_ar": (
                            f"فصل مسوّدة ({title[0]}) لسيرة {ar} عليه السلام. "
                            f"{focus} المراجع القرآنية الأساسية: {', '.join(refs)}. "
                            "يُمنع إدراج الإسرائيليات كحقائق، ويُمنع اختراع الحوارات."
                        ),
                        "egyptian_ar": (
                            f"فصل تعليمي ({title[0]}) عن النبي {ar}. "
                            f"{focus} الآيات الأساسية: {', '.join(refs)}. "
                            "مفيش إسرائيليات كحقائق، ومفيش حوارات متخيلة."
                        ),
                    },
                    "source_context": {
                        "classical_ar": "المسودة تعتمد الإحالة للقرآن أولًا ثم مصادر السيرة/القصص المعتمدة بعد المراجعة.",
                        "egyptian_ar": "المسودة بترجع للقرآن أولًا، وبعدين مصادر معتمدة بعد المراجعة.",
                    },
                    "quran_refs": refs,
                    "hadith_refs": [],
                    "lessons_ar": [
                        "الالتزام بما ثبت في الوحي",
                        "تمييز الثابت من المشهور غير المحقق",
                    ],
                    "certainty_notes": "أي تفصيل تاريخي زائد عن النص يُعلَّم كـ(يحتاج توثيق) حتى يعتمد المراجع.",
                    "sources": [QURAN_SRC, SEERAH_SRC],
                }
            )

    (OUT_P / "prophets_index_draft.json").write_text(
        json.dumps(
            {
                "_meta": {
                    "pack_id": "prophets_index_v02",
                    "status": "validation_required",
                    "count": len(index_items),
                    "scholarly_approval": "none",
                    "must_not_publish_without_human_review": True,
                },
                "items": index_items,
            },
            ensure_ascii=False,
            indent=2,
        ),
        encoding="utf-8",
    )
    (OUT_P / "prophets_chapters_draft.json").write_text(
        json.dumps(
            {
                "_meta": {
                    "pack_id": "prophets_chapters_v02",
                    "status": "validation_required",
                    "count": len(chapter_items),
                    "scholarly_approval": "none",
                    "must_not_publish_without_human_review": True,
                },
                "items": chapter_items,
            },
            ensure_ascii=False,
            indent=2,
        ),
        encoding="utf-8",
    )
    return len(index_items), len(chapter_items)


def seerah_pack():
    OUT_S.mkdir(parents=True, exist_ok=True)
    periods = []
    chapters = []
    for order, (pid, title, refs, note) in enumerate(SEERAH, 1):
        periods.append(
            {
                "period_id": pid,
                "order": order,
                "title_ar": title,
                "title_en": title,
                "available": True,
                "status": "validation_required",
                "version": "0.2.0-draft",
                "summary": {
                    "classical_ar": f"ملخص مسوّدة لفترة ({title}): {note}",
                    "egyptian_ar": f"ملخص تعليمي لفترة ({title}): {note} محتاج مراجعة.",
                },
            }
        )
        for ch, (tar, ten) in enumerate(
            [
                ("الإطار والمراجع", "Frame and sources"),
                ("الأحداث الثابتة", "Established events"),
                ("ما فيه خلاف أو تفصيل زائد", "Disputed or extra detail"),
            ],
            1,
        ):
            chapters.append(
                {
                    "chapter_id": f"{pid}:ch:{ch:02d}",
                    "period_id": pid,
                    "order": ch,
                    "available": True,
                    "status": "validation_required",
                    "version": "0.2.0-draft",
                    "title_ar": tar,
                    "title_en": ten,
                    "narrative": {
                        "classical_ar": (
                            f"فصل ({tar}) من فترة {title}. {note} "
                            f"مراجع قرآنية مساعدة: {', '.join(refs)}. "
                            "لا يُجزم بتاريخ أو عدد إن وُجد خلاف مشهور."
                        ),
                        "egyptian_ar": (
                            f"فصل ({tar}) من فترة {title}. {note} "
                            f"آيات مساعدة: {', '.join(refs)}. "
                            "مفيش جزم بتاريخ أو عدد لو فيه خلاف مشهور."
                        ),
                    },
                    "chronology_notes": {
                        "classical_ar": "التواريخ الهجرية/الميلادية تُثبت من مصدر معتمد عند المراجعة.",
                        "egyptian_ar": "التواريخ هتتثبت من مصدر معتمد وقت المراجعة.",
                    },
                    "personalities": [],
                    "quran_refs": refs,
                    "hadith_refs": [],
                    "historical_background": {"classical_ar": "", "egyptian_ar": ""},
                    "lessons_ar": [
                        "أخذ العبرة مع ضبط النقل",
                        "عدم تحويل المشهور إلى قطعي بلا سند",
                    ],
                    "sources": [QURAN_SRC, SEERAH_SRC],
                }
            )

    (OUT_S / "seerah_periods_draft.json").write_text(
        json.dumps(
            {
                "_meta": {
                    "pack_id": "seerah_periods_v02",
                    "status": "validation_required",
                    "count": len(periods),
                    "scholarly_approval": "none",
                    "must_not_publish_without_human_review": True,
                },
                "items": periods,
            },
            ensure_ascii=False,
            indent=2,
        ),
        encoding="utf-8",
    )
    (OUT_S / "seerah_chapters_draft.json").write_text(
        json.dumps(
            {
                "_meta": {
                    "pack_id": "seerah_chapters_v02",
                    "status": "validation_required",
                    "count": len(chapters),
                    "scholarly_approval": "none",
                    "must_not_publish_without_human_review": True,
                },
                "items": chapters,
            },
            ensure_ascii=False,
            indent=2,
        ),
        encoding="utf-8",
    )
    return len(periods), len(chapters)


def main():
    p_i, p_c = prophet_pack()
    s_p, s_c = seerah_pack()
    print(json.dumps({"prophets": p_i, "prophet_chapters": p_c, "seerah_periods": s_p, "seerah_chapters": s_c}))


if __name__ == "__main__":
    main()
