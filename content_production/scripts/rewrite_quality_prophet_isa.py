#!/usr/bin/env python3
"""Rewrite Prophet Isa (6 chapters) — strict Quran-only, no Gospel invention."""
from __future__ import annotations

import json
from copy import deepcopy
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts" / "prophets"
REPORT = REPO / "content_production" / "reports" / "quality_prophet_isa.json"

EDITORIAL = [
    "Quality rewrite: Egyptian storytelling; Quran-anchored; no invented dialogue.",
    "Isa content: Quran only — no Gospel events presented as facts.",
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
        """عيسى ابن مريم عليه السلام في القرآن: كليم الله ورسوله وروح منه وكلمة ألقاها إلى مريم (3:45، 4:171، 19:16).

القرآن يثبت معجزاته بإذن الله (5:110)، وينفي أن يكون إلهًا أو ثالث ثلاثة، وينفي صلبه (4:157).""",
        """سيدنا عيسى عليه السلام في القرآن ابن مريم، رسول وكلمة من الله — مش إله.

القرآن ذكر معجزاته بإذن ربنا (5:110)، ونفى الصلب (4:157)، ونفى ألوهيته صريحًا (4:171).

هنلتزم بالقرآن فقط — من غير أحداث إنجيلية كحقائق.""",
    )
    out["lineage_background"] = dual(
        """القرآن ينسبه إلى مريم دون ذكر أب بشري: إنما عيسى ابن مريم رسول الله وكلمته ألقاها إلى مريم (4:171).""",
        """القرآن قال: عيسى ابن مريم — من غير أب بشري في النص؛ كلمته من الله لها.""",
    )
    out["mission_summary"] = dual(
        """البشارة، الميلاد، الرسالة، المائدة، نفي الصلب والألوهية — 3:45، 5:110، 19:16، 4:157، 4:171.""",
        """بشارة، ولادة، دعوة، معجزات بإذن الله، نفي الصلب، نفي الألوهية — ده إطار الآيات.""",
    )
    out["quran_passage_ayah_ids"] = ["3:45", "5:110", "19:16", "4:157", "4:171"]
    out["chronology_certainty_note"] = (
        "الترتيب تعليمي من آل عمران ومريم والنساء والمائدة؛ لا تفاصيل زمنية من الأناجيل."
    )
    out["editorial_notes"] = EDITORIAL
    out["sources"] = [QURAN, IBN_KATHIR]
    return out


CHAPTERS = [
    {
        "id": "isa:ch:01",
        "order": 1,
        "title_ar": "بشارة الملائكة لمريم",
        "title_en": "Angels' glad tidings to Maryam",
        "refs": ["3:45", "3:46", "3:47", "19:16", "19:17", "19:19"],
        "lessons": ["قدرة الله على ما يشاء", "طهارة مريم"],
        "certainty": "نقل البشارة بروح الله وكلمة منه دون تفاصيل إنجيلية خارج النص.",
        "narrative": dual(
            """إذ قالت الملائكة يا مريم إن الله يبشّرك بكلمة منه اسمه المسيح عيسى ابن مريم وجيهًا في الدنيا والآخرة ومن المقربين. وفي مريم: قالت رب أنى يكون لي ولد ولم يمسسني بشر؛ قال كذلك الله يخلق ما يشاء.""",
            """الملائكة بشّرت مريم بكلمة من الله — عيسى ابن مريم.\n\nمريم استغربت: إزاي يكون لها ولد ومفيش زواج؟\n\nالجواب القرآني: كذلك الله يخلق ما يشاء — قدرة ربنا.\n\nمش هنضيف قصص ميلاد من الأناجيل؛ القرآن كافٍ هنا.""",
        ),
    },
    {
        "id": "isa:ch:02",
        "order": 2,
        "title_ar": "ميلاد عيسى بإذن الله",
        "title_en": "Isa born by Allah's will",
        "refs": ["19:20", "19:21", "19:22", "19:27", "19:33"],
        "lessons": ["آية للناس", "رحمة الله"],
        "certainty": "قصة الميلاد في مريم كما وردت؛ لا نذكر أعياد أو تواريخ إنجيلية.",
        "narrative": dual(
            """فحملته فانتبذت به مكانًا قصيًا. فأجاءها المخاض إلى جذع النخلة. فناداها من تحتها ألا تحزني فقد جعل ربك تحتك سريًا. وهزّي إليكِ بجذع النخلة تساقط عليكِ رطبًا جنيًا.""",
            """مريم ولدت عيسى بإذن الله في مكان بعيد.\n\nالآية بتعلّمها: لا تحزني، ربنا رزقك ماء ورطب.\n\nالطفل تكلم في المهد كمعجزة وآية — ده في القرآن.\n\nمن غير ما ننقل أي تفصيل إنجيلي مش في السورة.""",
        ),
    },
    {
        "id": "isa:ch:03",
        "order": 3,
        "title_ar": "رسالة عيسى إلى بني إسرائيل",
        "title_en": "Isa's message to Bani Isra'il",
        "refs": ["3:49", "5:110", "5:111", "43:63", "61:6"],
        "lessons": ["التوحيد", "الأعمال الصالحة"],
        "certainty": "المعجزات بإذن الله وبيان التوراة والإنجيل كما في المائدة دون أحداث إنجيلية غير مذكورة.",
        "narrative": dual(
            """أحيي الموتى بإذن الله وأنبئكم بما تأكلون وما تدخرون في بيوتكم. ومصدّقًا لما بين يدي من التوراة. يا بني إسرائيل إني قد جئتكم بآية من ربكم أني أخلق لكم من الطين كهيئة الطير فأنفخ فيه فيكون طيرًا بإذن الله.""",
            """القرآن بيقول إن عيسى دعا قومه لتوحيد الله وأكد التوراة، وبإذن ربنا عمل معجزات: إحياء موتى، إخبار بخبايا، وخلق طير من الطين.\n\nالمهم: كل ده بإذن الله — مش بقوته هو.\n\nمش هنحكي معجزات من الأناجيل مش في القرآن.""",
        ),
    },
    {
        "id": "isa:ch:04",
        "order": 4,
        "title_ar": "المائدة والحواريون في القرآن",
        "title_en": "The table and disciples in the Quran",
        "refs": ["5:111", "5:112", "5:113", "5:114", "5:115"],
        "lessons": ["شكر النعمة", "سؤال الحواريين وإنزال المائدة"],
        "certainty": "قصة المائدة في 5:112–115 فقط؛ لا أسماء تلاميذ إنجيلية كحقائق.",
        "narrative": dual(
            """إذ قال الحواريون يا عيسى ابن مريم هل يستطيع ربك أن ينزل علينا مائدة من السماء. قال اتقوا الله إن كنتم مؤمنين. قالوا نريد أن نأكل منها وتطمئن قلوبنا. قال الله إني منزله عليكم فمن يكفر بعد منكم فإني أعذبه عذابًا لا أعذبه أحدًا من العالمين.""",
            """الحواريون في القرآن سألوا مائدة من السماء تأكيدًا لقلوبهم.\n\nعيسى حذّرهم من طلب غير مشروط، لكن ربنا أنزلها بشرط التقوى.\n\nمش هنسمّي تلاميذ بأسماء إنجيلية؛ القرآن قال الحواريون بس.""",
        ),
    },
    {
        "id": "isa:ch:05",
        "order": 5,
        "title_ar": "نفي الصلب ونفي الألوهية",
        "title_en": "Denial of crucifixion and divinity claims",
        "refs": ["4:157", "4:158", "4:171", "5:116", "5:117", "19:30", "19:31", "19:32"],
        "lessons": ["عيسى عبد الله ورسوله", "لا تطروني إلهين"],
        "certainty": "ننقل نفي الصلب وقوله في المهد والموقف يوم القيامة في المائدة حرفيًا في المعنى دون تفصيل إنجيلي.",
        "narrative": dual(
            """وما قتلوه وما صلبوه ولكن شُبّه لهم. وقالوا ثلاثة كنوهوا عنه إنه إلا إله واحد سبحانه أن يكون له ولد. ما المسيح ابن مريم إلا رسول قد خلت من قبله الرسل وأمه صديقة. وقال إني عبد الله آتاني الكتاب وجعلني نبيًا.""",
            """مهم جدًا في القرآن: ما صلبوهوش — شُبّه لهم.\n\nونفي إن المسيح يكون إله أو ثالث ثلاثة — رب واحد.\n\nالطفل قال في المهد: إني عبد الله ورسوله.\n\nويوم القيامة يسأله ربنا: آلله اتخذت مريم وابنها إلهين؟\n\nده كل اللي نقدر نقوله عن الصلب والألوهية من القرآن.""",
        ),
    },
    {
        "id": "isa:ch:06",
        "order": 6,
        "title_ar": "عبر وموقف إيماني",
        "title_en": "Lessons and the Muslim stance",
        "refs": ["4:172", "5:72", "5:73", "5:75", "43:61"],
        "lessons": ["التوحيد", "احترام الأنبياء بلا غلو", "القرآن حكم بين الناس"],
        "certainty": "لا نجزم بقدوم عيسى قبل الساعة بتفاصيل غير ثابتة؛ نذكر الآية مع ضبط المراجعة.",
        "narrative": dual(
            """لن يستنكف المسيح أن يكون عبدًا لله. لقد كفر الذين قالوا إن الله ثالث ثلاثة. ما المسيح ابن مريم إلا رسول. وإنه لعلم للساعة فلا تمترن بها واتبعوني هذا صراط مستقيم.""",
            """الخلاصة من القرآن:\n\n١) عيسى عبد الله ورسوله — مش إله.\n\n٢) من قال ثالث ثلاثة فقد كفر.\n\n٣) نحترم مريم وعيسى كما وصفهم القرآن، بلا غلو ولا إنكار.\n\n٤) الآية تشير لعلمه بالساعة — التفاصيل عند العلماء ونقول: مراجعة.\n\nده موقف مسلم قرآني، من غير عداوة ولا نقل أعياد أو عقائد أخرى كحقائق.""",
        ),
    },
]


def chapter_records() -> list[dict]:
    out = []
    for c in CHAPTERS:
        out.append(
            {
                "chapter_id": c["id"],
                "prophet_id": "isa",
                "order": c["order"],
                "available": True,
                "status": "validation_required",
                "version": "0.4.0-draft-quality",
                "title_ar": c["title_ar"],
                "title_en": c["title_en"],
                "narrative": c["narrative"],
                "source_context": dual(
                    "المعتمد سور آل عمران ومريم والنساء والمائدة وغيرها؛ حظر إدراج الأناجيل كحقائق.",
                    "القرآن بس — ممنوع نحكي إنجيل كحقيقة شرعية.",
                ),
                "quran_refs": c["refs"],
                "hadith_refs": [],
                "lessons_ar": c["lessons"],
                "certainty_notes": c["certainty"],
                "sources": [QURAN, IBN_KATHIR],
                "editorial_notes": EDITORIAL,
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


def main() -> None:
    idx_path = DRAFTS / "prophets_index_draft.json"
    ch_path = DRAFTS / "prophets_chapters_draft.json"

    idx = json.loads(idx_path.read_text(encoding="utf-8"))
    idx["items"] = [
        patch_profile(i) if i.get("prophet_id") == "isa" else i for i in idx["items"]
    ]
    idx_path.write_text(json.dumps(idx, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    ch = json.loads(ch_path.read_text(encoding="utf-8"))
    new_isa = chapter_records()
    ch["items"] = splice_prophet_chapters(ch["items"], "isa", new_isa)
    ch["_meta"]["count"] = len(ch["items"])
    ch["_meta"]["status"] = "validation_required"
    ch_path.write_text(json.dumps(ch, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    report = {
        "ok": True,
        "prophet": "isa",
        "isa_chapters": len(new_isa),
        "total_prophet_chapters": len(ch["items"]),
        "status": "validation_required",
    }
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()