#!/usr/bin/env python3
"""Rewrite Prophet Nuh (Noah) into Egyptian storytelling chapters (Quran-anchored)."""
from __future__ import annotations

import json
from copy import deepcopy
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts" / "prophets"
REPORT = REPO / "content_production" / "reports" / "quality_prophet_nuh.json"

EDITORIAL = [
    "Quality rewrite: Egyptian storytelling; Quran-anchored; no invented dialogue.",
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


def dual(c: str, e: str) -> dict:
    return {"classical_ar": c.strip(), "egyptian_ar": e.strip()}


def patch_profile(item: dict) -> dict:
    out = deepcopy(item)
    out["status"] = "validation_required"
    out["version"] = "0.4.0-draft-quality"
    out["introduction"] = dual(
        """سيدنا نوح عليه السلام من أولى العزم، أرسله الله إلى قومه يدعوهم إلى عبادة الله وحده وينذرهم العذاب.

القرآن يفصّل طول دعوته، وإعراض أكثر قومه، وبناء السفينة، والطوفان، ونجاة المؤمنين.""",
        """خلينا نتعرف على سيدنا نوح عليه السلام.

سيدنا نوح رسول عظيم، ربنا أرسله لقومه يدعوهم لعبادة الله وحده، ويحذّرهم من العذاب.

القرآن بيشرح إن الدعوة اخدت وقت طويل، وإن أغلب قومه رفضوا، وبعدين جاء أمر بناء السفينة، وبعدين الطوفان، ونجا اللي آمنوا.

إحنا هنا هنحكي القصة من القرآن، من غير اختراع تفاصيل زيادة.""",
    )
    out["mission_summary"] = dual(
        """محاور دعوة نوح في القرآن: التوحيد، الإنذار، الصبر الطويل، السفينة، الطوفان، ونجاة المؤمنين.""",
        """دعوة نوح باختصار: وحّدوا ربنا، وصَبر طويل على التكذيب، وبعدين السفينة والطوفان، ونجاة المؤمنين.""",
    )
    out["quran_passage_ayah_ids"] = [
        "7:59",
        "11:25",
        "11:36",
        "11:37",
        "11:40",
        "23:23",
        "26:105",
        "71:1",
        "71:5",
        "71:21",
    ]
    out["chronology_certainty_note"] = (
        "التسلسل تعليمي من سور الأعراف وهود والمؤمنون والشعراء ونوح. "
        "أي تفصيل زمني خارج النص يُترك للمراجعة."
    )
    out["editorial_notes"] = EDITORIAL
    out["sources"] = [QURAN, IBN_KATHIR]
    return out


CHAPTERS = [
    {
        "id": "nuh:ch:01",
        "order": 1,
        "title_ar": "إرسال نوح إلى قومه",
        "title_en": "Nuh sent to his people",
        "refs": ["7:59", "11:25", "23:23", "71:1"],
        "lessons": ["أصل الدعوة توحيد الله", "الإنذار رحمة قبل العذاب"],
        "certainty": "نلتزم بخطاب الدعوة الظاهر في القرآن دون تفاصيل نسب القوم غير المذكورة.",
        "narrative": dual(
            """أرسل الله نوحًا عليه السلام إلى قومه ليقول لهم: اعبدوا الله ما لكم من إله غيره. هذا أصل رسالته في مواضع كثيرة من القرآن.""",
            """خلينا نبدأ من أول الرسالة.\n\nربنا أرسل سيدنا نوح لقومه برسالة واضحة: اعبدوا الله، مفيش إله تاني.\n\nيعني أساس الدعوة من أولها توحيد، مش تفاصيل جانبية.\n\nوده بيعلّمنا إن أهم حاجة في دين الأنبياء واحدة: عبادة الله وحده.""",
        ),
    },
    {
        "id": "nuh:ch:02",
        "order": 2,
        "title_ar": "دعوة طويلة وصبر كبير",
        "title_en": "A long call and great patience",
        "refs": ["71:5", "71:6", "71:7", "71:8", "71:9"],
        "lessons": ["الصبر جزء من الدعوة", "الإعراض لا يُبطل الحق"],
        "certainty": "القرآن يذكر طول الدعوة وتنوع أساليبها؛ لا نجزم بأرقام خارج النص هنا.",
        "narrative": dual(
            """في سورة نوح يبيّن الرسول أنه دعا قومه ليلًا ونهارًا، سرًا وجهرًا، ومع ذلك استكبر كثير منهم وأصروا.""",
            """علشان نفهم الموقف، لازم نعرف إن الدعوة ماكانتش يوم أو يومين.\n\nسيدنا نوح دعا قومه بليل وبنهار، بالسر وبالجهر.\n\nومع كده، ناس كتير كبّروا ورفضوا.\n\nوده بيعلّمنا إن الداعية ما ييأسش بسرعة، وإن رفض الناس مش معناه إن الحق ضعيف.""",
        ),
    },
    {
        "id": "nuh:ch:03",
        "order": 3,
        "title_ar": "التكذيب واستهزاء الملأ",
        "title_en": "Denial and the elite's mockery",
        "refs": ["11:27", "11:32", "23:24", "26:111"],
        "lessons": ["المعيار ليس كثرة الأتباع", "الاستهزاء أسلوب باطل شائع"],
        "certainty": "نروي اعتراض الملأ كما في القرآن دون اختراع أسماء أو مشاهد.",
        "narrative": dual(
            """كذب الملأ من قومه، وطعنوا في أتباعه بأنهم أراذل، وطلبوا آيات على هواهم، واستمر الإعراض.""",
            """وهنا حصل موقف مهم جدًا.\n\nكبراء القوم كذّبوا نوح، واستهزؤوا باللي آمنوا معاه، وطلبوا حاجات على مزاجهم.\n\nالمقصود هنا إن الحق مش بيتقاس بعدد الأغنياء أو المكانة الاجتماعية.\n\nوده درس واضح لينا النهاردة كمان.""",
        ),
    },
    {
        "id": "nuh:ch:04",
        "order": 4,
        "title_ar": "أمر السفينة",
        "title_en": "The command to build the ark",
        "refs": ["11:36", "11:37", "23:27"],
        "lessons": ["طاعة الأمر الإلهي حتى مع الاستهزاء", "النجاة مرتبطة بالإيمان والعمل"],
        "certainty": "لا نفصل هيئة السفينة بصفات غير ثابتة في النص.",
        "narrative": dual(
            """أُوحي إلى نوح أنه لن يؤمن من قومه إلا من قد آمن، وأُمر بصنع السفينة وألا يخاطب ربه في الذين ظلموا.""",
            """بعد طول الدعوة، جاء أمر مهم: ابنِ السفينة.\n\nربنا أوحى لنوح إن الذين آمنوا بقوا هم اللي هيركبوا، وأمره يصنع السفينة، وما يجادلش في أمر الظالمين.\n\nإحنا مش هنتخيل شكل السفينة بتفاصيل مش مذكورة؛ المهم طاعة الأمر في وقت الاستهزاء.""",
        ),
    },
    {
        "id": "nuh:ch:05",
        "order": 5,
        "title_ar": "الطوفان ونجاة المؤمنين",
        "title_en": "The flood and the salvation of believers",
        "refs": ["11:40", "11:42", "11:43", "11:44", "66:10"],
        "lessons": ["العذاب حق على المكذبين", "النجاة بالإيمان لا بالنسب وحده"],
        "certainty": "قصة الابن في هود ثابتة المعنى؛ لا نزيد حوارات تمثيلية.",
        "narrative": dual(
            """جاء أمر الطوفان، وحُمل في السفينة من أمر الله بحمله، وهلك المكذبون. وفي قصة الابن بيان أن النسب لا ينجي بلا إيمان.""",
            """بعد كده جاء الطوفان.\n\nاللي ربنا أمر بحملهم في السفينة نجوا، واللي كذّبوا هلكوا.\n\nوفي قصة ابن نوح درس قاسي وواضح: النسب لوحده مش بينجّي من غير إيمان.\n\nوده من أهم دروس القصة كلها.""",
        ),
    },
    {
        "id": "nuh:ch:06",
        "order": 6,
        "title_ar": "أهم الدروس من قصة نوح",
        "title_en": "Key lessons from Nuh's story",
        "refs": ["11:48", "71:28", "26:119", "26:120"],
        "lessons": ["التوحيد أول الدعوة", "الصبر الطويل", "النجاة بالإيمان"],
        "certainty": "الدروس مستنبطة من المعاني الظاهرة للنصوص.",
        "narrative": dual(
            """قصة نوح تعلّم التوحيد، والصبر، وخطر الاستكبار، وأن النجاة لمن آمن واتبع، لا لمن اغترّ بالنسب أو الكثرة.""",
            """لو تلخّصنا الدروس:\n\nأولًا: الدعوة تبدأ بالتوحيد.\n\nثانيًا: الصبر الطويل جزء من الطريق.\n\nثالثًا: الاستهزاء بالكبار مش دليل صحة.\n\nرابعًا: لما ييجي أمر ربنا، الطاعة هي النجاة.\n\nخامسًا: الإيمان مقدّم على النسب والمصالح.\n\nوبكده قصة نوح تبقى مفهومة ومرتبطة بحياتنا.""",
        ),
    },
]


def main() -> None:
    idx_path = DRAFTS / "prophets_index_draft.json"
    ch_path = DRAFTS / "prophets_chapters_draft.json"
    idx = json.loads(idx_path.read_text(encoding="utf-8"))
    idx["items"] = [
        patch_profile(i) if i.get("prophet_id") == "nuh" else i for i in idx["items"]
    ]
    idx_path.write_text(json.dumps(idx, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    ch = json.loads(ch_path.read_text(encoding="utf-8"))
    others = [i for i in ch["items"] if i.get("prophet_id") != "nuh"]
    new_chapters = []
    for c in CHAPTERS:
        new_chapters.append(
            {
                "chapter_id": c["id"],
                "prophet_id": "nuh",
                "order": c["order"],
                "available": True,
                "status": "validation_required",
                "version": "0.4.0-draft-quality",
                "title_ar": c["title_ar"],
                "title_en": c["title_en"],
                "narrative": c["narrative"],
                "source_context": dual(
                    "المعتمد آيات دعوة نوح والطوفان في القرآن.",
                    "بنرجع لآيات دعوة نوح والطوفان في القرآن.",
                ),
                "quran_refs": c["refs"],
                "hadith_refs": [],
                "lessons_ar": c["lessons"],
                "certainty_notes": c["certainty"],
                "sources": [QURAN, IBN_KATHIR],
                "editorial_notes": EDITORIAL,
            }
        )
    # Keep Adam first for readability, then Nuh, then rest excluding both.
    adam = [i for i in others if i.get("prophet_id") == "adam"]
    rest = [i for i in others if i.get("prophet_id") != "adam"]
    ch["items"] = adam + new_chapters + rest
    ch["_meta"]["count"] = len(ch["items"])
    ch["_meta"]["status"] = "validation_required"
    ch_path.write_text(json.dumps(ch, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    report = {
        "ok": True,
        "prophet": "nuh",
        "chapters": len(new_chapters),
        "total_prophet_chapters": len(ch["items"]),
        "status": "validation_required",
    }
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
