#!/usr/bin/env python3
"""Rewrite quality benchmarks: Adam, Al-Fatihah, one Seerah chapter.

Produces Egyptian storytelling + clear classical educational layers.
Keeps draft status non-published. Does not invent scholarly approval.
"""
from __future__ import annotations

import json
from copy import deepcopy
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts"
REPORT = REPO / "content_production" / "reports" / "quality_benchmark_rewrite.json"

QURAN_SRC = {
    "source_id": "quran_uthmani_ref",
    "name_ar": "المصحف العثماني (مرجع التطبيق)",
    "name_en": "Bundled Uthmani Quran reference",
    "license_note": "Existing AlNoor Quran text; used as reference IDs only.",
    "reviewer_status": "validation_required",
}
MUKHTASAR_SRC = {
    "source_id": "mukhtasar_ar",
    "name_ar": "المختصر في التفسير",
    "name_en": "Al-Mukhtasar fi al-Tafsir",
    "author_ar": "مركز تفسير للدراسات القرآنية",
    "author_en": "Tafsir Center for Quranic Studies",
    "work_ar": "المختصر في تفسير القرآن الكريم",
    "work_en": "Concise Tafsir of the Noble Quran",
    "url": "https://tafsir.net",
    "license_note": (
        "Draft classical layer thematically aligned with Arabic Al-Mukhtasar. "
        "Official HF dataset claims CC BY 4.0 with attribution to Tafsir Center "
        "(https://tafsir.net). Confirm edition before Published."
    ),
    "content_version": "0.4.0-draft-quality",
    "reviewer_status": "validation_required",
}
IBN_KATHIR_SRC = {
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
    "content_version": "0.4.0-draft-quality",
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

EDITORIAL = [
    "Quality rewrite 2026-11-18: Egyptian storytelling; Quran-anchored; no invented dialogue.",
    "Awaiting qualified human scholarly review before scholarly certification.",
]


def dual(classical: str, egyptian: str) -> dict:
    return {"classical_ar": classical.strip(), "egyptian_ar": egyptian.strip()}


def adam_profile_patch(item: dict) -> dict:
    out = deepcopy(item)
    out["status"] = "validation_required"
    out["version"] = "0.4.0-draft-quality"
    out["introduction"] = dual(
        """سيدنا آدم عليه السلام هو أول البشر الذي ذكره القرآن باسمه في قصة الخلق والاستخلاف.

القرآن يبيّن أن الله خلق آدم، وجعله خليفة في الأرض، وعلّمه الأسماء، وأمر الملائكة بالسجود فسجدوا إلا إبليس، ثم يذكر ابتلاء الشجرة وتوبة آدم، ثم الهبوط إلى الأرض.

هذه المقدمة التعليمية تقتصر على المعاني الظاهرة من آيات القرآن، دون إضافة تفاصيل غير ثابتة.""",
        """خلينا نتعرف على سيدنا آدم عليه السلام بهدوء ووضوح.

سيدنا آدم هو أول إنسان يذكره القرآن في قصة بداية البشر.

ربنا سبحانه وتعالى خلقه، وجعله خليفة في الأرض، وعلّمه أسماءً كثيرة، وأمر الملائكة إنهم يسجدوا له، فسجدوا كلهم إلا إبليس رفض.

وبعد كده، القرآن بيشرح موقف الشجرة اللي ربنا نهى عنها، وبعدين توبة آدم، وبعدين النزول إلى الأرض.

إحنا هنا هنمشي مع اللي ثبت في القرآن، من غير ما نزوّد أحداث أو حوارات مش موجودة في النص.""",
    )
    out["lineage_background"] = dual(
        """القرآن يقدّم آدم عليه السلام بوصفه أبا البشر في سياق الخلق، ولا يفصّل سلسلة نسب أرضية قبل وجوده؛ لأنه أول إنسان في هذا البيان القرآني.""",
        """في موضوع النسب: القرآن بيعرّفنا بآدم على إنه بداية البشر في القصة دي.

يعني مفيش «نسب قبل آدم» بالمعنى البشري العادي، لأنه أول إنسان في البيان القرآني.

وده مهم علشان القارئ ما يدورش على تفاصيل مش مذكورة في الوحي.""",
    )
    out["mission_summary"] = dual(
        """المحاور الثابتة في قصة آدم عليه السلام من القرآن: الاستخلاف في الأرض، تعليم الأسماء، أمر السجود وامتناع إبليس، السكن في الجنة مع النهي عن الشجرة، وسوسة الشيطان، التوبة، ثم الهبوط إلى الأرض مع استمرار الهداية لمن اتبعها.""",
        """لو حبينا نلخّص قصة آدم من القرآن في نقاط واضحة:

أولًا: ربنا جعله خليفة في الأرض.

ثانيًا: ربنا علّمه الأسماء.

ثالثًا: أمر الملائكة بالسجود، وإبليس رفض بسبب الكبر.

رابعًا: السكن في الجنة مع النهي عن الاقتراب من شجرة معيّنة.

خامسًا: الشيطان وسوس، فحصلت المخالفة، وبعدين جت التوبة.

سادسًا: الهبوط إلى الأرض، مع إن باب الهداية مفتوح لمن اتبعها.

كل ده ثابت في القرآن، ومش محتاجين نزوّد عليه قصص زيادة.""",
    )
    out["quran_passage_ayah_ids"] = [
        "2:30",
        "2:31",
        "2:34",
        "2:35",
        "2:36",
        "2:37",
        "7:11",
        "7:19",
        "7:23",
        "20:115",
        "20:120",
        "20:122",
    ]
    out["chronology_certainty_note"] = (
        "الترتيب هنا ترتيب تعليمي مستند إلى تسلسل المعاني في البقرة والأعراف وطه. "
        "أي تفصيل زمني خارج النص القرآني يُترك حتى يثبت عند المراجع."
    )
    out["editorial_notes"] = EDITORIAL
    out["sources"] = [QURAN_SRC, IBN_KATHIR_SRC]
    return out


def adam_chapters() -> list[dict]:
    common_src = [QURAN_SRC, IBN_KATHIR_SRC]
    chapters = [
        {
            "chapter_id": "adam:ch:01",
            "order": 1,
            "title_ar": "بداية خلق سيدنا آدم",
            "title_en": "The beginning of Adam's creation",
            "quran_refs": ["2:30", "15:28", "38:71"],
            "lessons_ar": [
                "البشر مخلوقون بأمر الله، وليسوا نتيجة صدفة",
                "مكانة الإنسان في الأرض مرتبطة بمسؤولية الاستخلاف",
            ],
            "certainty_notes": "نكتفي بما ورد في القرآن عن الخلق والاستخلاف دون تفاصيل زائدة غير ثابتة.",
            "narrative": dual(
                """يبدأ القرآن قصة آدم عليه السلام بمشهد عظيم: إخبار الله الملائكة أنه جاعل في الأرض خليفة.

معنى الخلافة هنا يرتبط بتحمل مسؤولية عمارة الأرض وعبادة الله وفق هدايته، لا بمعنى الاستقلال عن أمر الله.

هذا الافتتاح يعلّم أن وجود الإنسان على الأرض مقصود، وله غاية، وله مسؤولية.""",
                """خلينا نبدأ من أول الحكاية، مع سيدنا آدم عليه السلام.

القرآن بيبدأ المشهد بإخبار ربنا للملائكة إنه هيجعل في الأرض خليفة.

يعني وجود الإنسان على الأرض مش حاجة عشوائية؛ ربنا أراده، وله حكمة، وله مسؤولية.

كلمة «خليفة» هنا بتعلّمنا إن الإنسان عليه أمانة كبيرة: يعبد ربنا، ويعيش على الأرض بالطريقة اللي ترضيه، مش يعيش من غير هدف.

ومن هنا نقدر نفهم إن قصة آدم مش مجرد حكاية قديمة؛ دي بداية فهمنا لمين إحنا، وليه إحنا موجودين.""",
            ),
            "source_context": dual(
                "المعتمد هنا آيات الاستخلاف في البقرة وما يوافقها في مواضع الخلق.",
                "بنرجع هنا لآيات الاستخلاف في سورة البقرة، ومن غير ما نضيف تفاصيل برّه النص.",
            ),
        },
        {
            "chapter_id": "adam:ch:02",
            "order": 2,
            "title_ar": "ربنا علّم آدم الأسماء",
            "title_en": "Allah taught Adam the names",
            "quran_refs": ["2:31", "2:32", "2:33"],
            "lessons_ar": [
                "العلم نعمة من الله ترفع قدر الإنسان",
                "الملائكة اعترفوا بعلم الله حين سُئلوا عما لا يعلمون",
            ],
            "certainty_notes": "القرآن يثبت تعليم الأسماء دون تفصيل قائمة الأسماء نفسها.",
            "narrative": dual(
                """بعد ذكر الاستخلاف، يذكر القرآن أن الله علّم آدم الأسماء كلها، ثم عرضهم على الملائكة فاعتذروا بعلمهم المحدود، ثم أنبأهم آدم بما علّمه الله.

هذا المقطع يبيّن أن تكريم آدم اقترن بعلم وهبه الله له، وأن فضل العلم يعود إلى تعليم الله لا إلى استقلال المخلوق.""",
                """بعد موضوع الخلافة، القرآن بيذكر حاجة مهمة جدًا: ربنا علّم آدم الأسماء كلها.

طب إيه فايدة الجزء ده؟

علشان نفهم إن تكريم آدم ماكانش بكبر أو قوة؛ كان بعلم علّمه له ربنا.

لما الملائكة اتسألوا، قالوا إنهم لا يعلمون إلا ما علّمهم الله. وبعدين آدم أنبأهم بما علّمه ربنا.

وده بيعلّمنا إن العلم الحقيقي نعمة من الله، وإن الإنسان لما يتعلم صح بيعرف يتحمل مسؤوليته أحسن.""",
            ),
            "source_context": dual(
                "آيات البقرة 31–33 هي المرجع المباشر لتعليم الأسماء.",
                "المرجع المباشر هنا آيات البقرة من 31 لـ 33.",
            ),
        },
        {
            "chapter_id": "adam:ch:03",
            "order": 3,
            "title_ar": "أمر السجود ورفض إبليس",
            "title_en": "The command to prostrate and Iblis's refusal",
            "quran_refs": ["2:34", "7:11", "7:12", "15:31", "38:74"],
            "lessons_ar": [
                "الكبر يمنع قبول الحق ولو كان الأمر واضحًا",
                "طاعة الله مقدمة على قياس المخلوق لنفسه على غيره",
            ],
            "certainty_notes": "نلتزم بعلة الاستكبار الظاهرة في القرآن، دون اختراع حوارات إضافية.",
            "narrative": dual(
                """أمر الله الملائكة بالسجود لآدم سجود تكريم بأمر الله، فسجدوا جميعًا إلا إبليس أبى واستكبر وكان من الكافرين.

وفي مواضع أخرى يبيّن القرآن أن إبليس احتج بمادته على مادة آدم، فجعل المقارنة سببًا للرفض، وهذا أصل خطر الكبر.""",
                """وهنا حصل موقف مهم جدًا.

ربنا أمر الملائكة إنهم يسجدوا لآدم. والملائكة نفّذوا الأمر، لكن إبليس رفض.

القرآن بيوضّح إن سبب الرفض كان الاستكبار. إبليس شاف نفسه أفضل، وقاس الأمر بمادته مقابل مادة آدم، ورفض طاعة ربنا.

المقصود هنا إن الكبر ممكن يخلّي الإنسان — أو أي مخلوق — يرفض الحق حتى لو الأمر واضح.

وده درس كبير لينا كلنا: الطاعة لله أولى من إننا نكبر على أمره.""",
            ),
            "source_context": dual(
                "السجود هنا تكريم بأمر الله كما تقرره التفاسير المعتمدة إجمالًا؛ والرفض معلل بالاستكبار في النص.",
                "السجود تكريم بأمر ربنا، والرفض سببه الكبر زي ما القرآن بيبيّن.",
            ),
        },
        {
            "chapter_id": "adam:ch:04",
            "order": 4,
            "title_ar": "السكن في الجنة والنهي عن الشجرة",
            "title_en": "Living in the Garden and the forbidden tree",
            "quran_refs": ["2:35", "7:19", "20:117"],
            "lessons_ar": [
                "النعم لا تلغي وجود حدود أمر الله",
                "التحذير من الشيطان جزء أساسي من الهداية",
            ],
            "certainty_notes": "لا نجزم بنوع الشجرة ولا بتفاصيل جغرافية غير مذكورة في القرآن.",
            "narrative": dual(
                """أسكن الله آدم وزوجته الجنة، وأباح لهما الأكل منها رغدًا إلا شجرة واحدة نُهيا عن الاقتراب منها.

وفي طه يبيّن القرآن التحذير من الشيطان عدوًا لهما. فالابتلاء جاء مع نعمة السكن، ومع بيان العداوة.""",
                """بعد كده، القرآن بيذكر إن ربنا أسكن آدم وزوجته الجنة، وأباح لهم الأكل منها براحة، إلا شجرة واحدة نهاهم عنها.

مهم جدًا نفهم إن النعم الكبيرة مش معناها إن مفيش أوامر وحدود.

وكمان القرآن حذّرهم من الشيطان إنه عدو لهم.

إحنا مش هنجزم بنوع الشجرة ولا بتفاصيل زيادة؛ لأن القرآن ما فصّلهاش، والمهم عندنا هو المعنى: فيه أمر واضح، وفيه تحذير واضح.""",
            ),
            "source_context": dual(
                "المعتمد آيات السكن والنهي في البقرة والأعراف وطه دون تعيين نوع الشجرة.",
                "بنلتزم بآيات السكن والنهي، ومن غير تعيين نوع الشجرة.",
            ),
        },
        {
            "chapter_id": "adam:ch:05",
            "order": 5,
            "title_ar": "وسوسة الشيطان والمخالفة",
            "title_en": "Satan's whispering and the disobedience",
            "quran_refs": ["7:20", "7:21", "7:22", "20:120", "20:121"],
            "lessons_ar": [
                "الشيطان يزيّن المعصية بوعود كاذبة",
                "المخالفة تظهر ضعف الإنسان وحاجته إلى رحمة الله",
            ],
            "certainty_notes": "نروي الوسوسة كما في الأعراف وطه دون إضافة مشاهد تمثيلية.",
            "narrative": dual(
                """وسوس الشيطان لهما، وأقسم لهما أنه من الناصحين، وزيّن لهما الأكل من الشجرة بوعد الخلد أو الملك، فأكلا منها فبدت لهما سوءاتهما.

القرآن يعرض هذا الابتلاء ليبين أثر الغواية، لا ليحوّل القصة إلى تمثيل درامي مخترع.""",
                """طب إيه اللي حصل بعد التحذير؟

الشيطان وسوس لهم، وحلف لهم إنه ناصح، وزيّن لهم الأكل من الشجرة بوعد كاذب.

وبعد ما أكلوا، ظهرت لهم سوءاتهم، وبان أثر المخالفة.

القرآن بيعلّمنا من الموقف ده إن الشيطان مش بيجي دايمًا بشكل مخيف؛ ساعات بيجي بوعد حلو وكلام يبان ناصح.

ومن هنا نفهم إن الإنسان محتاج يحتمي بهداية ربنا، مش يعتمد على إحساسه بس.""",
            ),
            "source_context": dual(
                "مرجع الوسوسة والمخالفة: الأعراف 20–22 وطه 120–121.",
                "المرجع هنا آيات الأعراف وطه عن الوسوسة والمخالفة.",
            ),
        },
        {
            "chapter_id": "adam:ch:06",
            "order": 6,
            "title_ar": "التوبة والهبوط إلى الأرض",
            "title_en": "Repentance and descent to earth",
            "quran_refs": ["2:36", "2:37", "2:38", "7:23", "7:24", "20:122"],
            "lessons_ar": [
                "باب التوبة مفتوح بعد الزلل",
                "الحياة في الأرض ابتلاء مستمر مع هداية متاحة",
            ],
            "certainty_notes": "الهبوط ثابت قرآنيًا؛ تفاصيل المسار الجغرافي غير متعيّنة هنا.",
            "narrative": dual(
                """تلقى آدم من ربه كلمات فتاب عليه، إن الله هو التواب الرحيم. ثم كان الهبوط إلى الأرض مع بيان أن من اتبع هداية الله فلا خوف عليه ولا هو يحزن.

هكذا يختم القرآن هذا المقطع بجمع بين المسؤولية والرحمة.""",
                """بعد المخالفة، القرآن بيذكر أجمل جزء في القصة: التوبة.

سيدنا آدم تلقّى من ربه كلمات، فتاب عليه؛ لأن الله هو التواب الرحيم.

وبعد كده جاء الهبوط إلى الأرض. بس الهبوط ماكانش نهاية من غير أمل؛ ربنا بيّن إن اللي يتبع هدايته ما يخافش ولا يحزن.

يعني الدرس مش «حصل خطأ وخلاص»، الدرس إن بعد الزلل فيه توبة، وبعد النزول إلى الأرض فيه هداية ورحمة.""",
            ),
            "source_context": dual(
                "آيات التوبة والهبوط في البقرة والأعراف وطه.",
                "بنعتمد آيات التوبة والهبوط من غير تفاصيل جغرافية زيادة.",
            ),
        },
        {
            "chapter_id": "adam:ch:07",
            "order": 7,
            "title_ar": "أهم الدروس اللي بنتعلمها",
            "title_en": "Key lessons we learn",
            "quran_refs": ["2:30", "2:37", "7:12", "20:122"],
            "lessons_ar": [
                "الكبر مهلك والتوبة منجاة",
                "العلم والطاعة أساس تكريم الإنسان",
                "عداوة الشيطان مستمرة ويُدفع عنها بالاهتداء",
            ],
            "certainty_notes": "الدروس مستنبطة من المعاني الظاهرة للنصوص المذكورة.",
            "narrative": dual(
                """من قصة آدم عليه السلام نتعلم أن تكريم الإنسان مرتبط بالعلم والطاعة، وأن الكبر أخرج إبليس، وأن الزلل يُعالج بالتوبة لا بالإصرار، وأن الحياة في الأرض طريق هداية لا طريق يأس.""",
                """لو حبينا نطلع بدرس عملي من القصة كلها:

أولًا: مكانة الإنسان الحقيقية بتيجي من طاعة ربنا ومن العلم اللي ينفع.

ثانيًا: الكبر خطر كبير؛ هو اللي خلّى إبليس يرفض الحق.

ثالثًا: الغلط ممكن يحصل، لكن الحل مش الهروب؛ الحل التوبة والرجوع لربنا.

رابعًا: الشيطان عدو، فلازم نتعامل مع وسوسته بوعي.

خامسًا: وجودنا على الأرض فرصة للهداية والعمل، مش مجرد عقوبة من غير رحمة.

وبكده قصة آدم تبقى مفهومة للي بيقرأ لأول مرة، ومفيدة للي عايز يراجع أصوله.""",
            ),
            "source_context": dual(
                "خلاصة تعليمية مربوطة بالآيات السابقة دون إضافة أخبار خارج النص.",
                "الخلاصة مربوطة بالآيات اللي فاتت، من غير قصص زيادة.",
            ),
        },
    ]
    items = []
    for ch in chapters:
        items.append(
            {
                "chapter_id": ch["chapter_id"],
                "prophet_id": "adam",
                "order": ch["order"],
                "available": True,
                "status": "validation_required",
                "version": "0.4.0-draft-quality",
                "title_ar": ch["title_ar"],
                "title_en": ch["title_en"],
                "narrative": ch["narrative"],
                "source_context": ch["source_context"],
                "quran_refs": ch["quran_refs"],
                "hadith_refs": [],
                "lessons_ar": ch["lessons_ar"],
                "certainty_notes": ch["certainty_notes"],
                "sources": common_src,
                "editorial_notes": EDITORIAL,
            }
        )
    return items


def rewrite_fatihah_overview(path: Path) -> None:
    raw = json.loads(path.read_text(encoding="utf-8"))
    item = raw["items"][0]
    item["status"] = "validation_required"
    item["version"] = "0.4.0-draft-quality"
    item["name_explanation"] = dual(
        """سورة الفاتحة تُفتتح بها قراءة القرآن وتُقرأ في كل ركعة، ولذلك سُميت فاتحة الكتاب في الاستعمال الشائع عند المسلمين.

الاسم يدل على موقعها الافتتاحي ومعانيها الجامعة للحمد والعبادة والهداية.""",
        """سورة الفاتحة اسمها معروف جدًا لأننا بنبدأ بيها القرآن، وبنقرأها في كل ركعة في الصلاة.

يعني هي مدخل مهم للمعاني الأساسية: الحمد لربنا، وعبادته، وطلب الهداية.

إحنا مش هنخترع سبب تسمية غريب؛ المقصود العملي إنها فاتحة الكتاب وملخص معاني كبيرة في آيات قليلة.""",
    )
    item["main_theme"] = dual(
        """سورة الفاتحة تدور حول توحيد الله بالحمد والربوبية والألوهية، وسؤال الهداية إلى الصراط المستقيم، مع التمييز بين طريق المنعم عليهم وطريق المغضوب عليهم والضالين.""",
        """السورة بتتكلم عن إيه؟

بتتكلم عن إن الحمد كله لله، وإنه رب العالمين، وإن العبادة والاستعانة له وحده، وإن أهم طلب نطلبه هو الهداية إلى الطريق المستقيم.

وكمان بتعلّمنا إن فيه طريق صحيح نسأل ربنا إننا نمشي عليه، وفيه طرق تانية بنسأل ربنا إننا نبعد عنها.""",
    )
    item["objectives"] = dual(
        """تربية قلب القارئ على الحمد، وتصحيح العبادة والاستعانة، وتعليمه الدعاء بالهداية في كل صلاة.""",
        """أهداف السورة العملية بسيطة وواضحة:

نحمد ربنا من قلبنا،

ونفهم إن العبادة والاستعانة لله وحده،

ونتعوّد نطلب الهداية كل يوم في الصلاة.""",
    )
    item["historical_context"] = dual(
        """تُعد سورة الفاتحة من السور المكية في التصنيف الشائع في كثير من المناهج، مع أهمية محلها في الصلاة عند المسلمين. لا يُزاد سبب نزول تفصيلي هنا قبل تثبيت المراجع.""",
        """كتير من المناهج بتعتبر الفاتحة سورة مكية، وهي أساس في الصلاة.

إحنا مش هنركّب قصة نزول تفصيلية من غير مصدر ثابت؛ المهم إن السورة أساسية في حياة المسلم اليومية.""",
    )
    item["adjacent_surah_notes"] = dual(
        """بعد الفاتحة تبدأ البقرة بمزيد من تفصيل الهداية والإيمان، فكأن الفاتحة تفتح الباب والبقرة توسّع البناء.""",
        """بعد الفاتحة مباشرة تيجي البقرة، وفيها تفصيل أكبر عن الهداية والإيمان.

فالموضوع متصل: الفاتحة بتطلب الهداية، والبقرة بتشرح طريق الإيمان بشكل أوسع.""",
    )
    item["editorial_notes"] = EDITORIAL
    item["sources"] = [MUKHTASAR_SRC, IBN_KATHIR_SRC, QURAN_SRC]
    raw["_meta"]["status"] = "validation_required"
    raw["_meta"]["pack_id"] = "surah_overview_al_fatihah_v04_quality"
    path.write_text(json.dumps(raw, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def rewrite_fatihah_sections(path: Path) -> None:
    raw = json.loads(path.read_text(encoding="utf-8"))
    sources = [MUKHTASAR_SRC, IBN_KATHIR_SRC, QURAN_SRC]
    raw["items"] = [
        {
            "section_id": "1:sec:01",
            "surah_id": 1,
            "order": 1,
            "ayah_from": 1,
            "ayah_to": 3,
            "available": True,
            "status": "validation_required",
            "version": "0.4.0-draft-quality",
            "title_ar": "البسملة والحمد ورحمة ربنا",
            "title_en": "Basmalah, praise, and Allah's mercy",
            "body": dual(
                """الآيات 1–3 تفتتح السورة باسم الله، ثم تثني عليه بالحمد، وتبيّن أنه رب العالمين، الرحمن الرحيم.

البسملة تعلّم ابتداء العمل باسم الله. والحمد يثبت أن كل ثناء كامل لله. والربوبية تذكّر بأن الله هو المالك المدبر لكل الخلق. وذكر الرحمن الرحيم يفتح قلب القارئ على سعة الرحمة قبل الانتقال إلى الحديث عن الملك والعبادة.""",
                """خلينا نفهم أول ثلاث آيات بهدوء.

بنبدأ باسم الله. يعني أي قراءة أو عمل نافع ندخله مستعينين بربنا.

بعدين بنقول الحمد لله رب العالمين. يعني المدح الكامل لربنا، لأنه رب كل حاجة ومدبّرها.

وبعدين الرحمن الرحيم. ربنا بيرحّم عباده رحمة واسعة، وده بيطمّن القلب قبل ما نكمل السورة.

الربط بين الآيات دي واضح: بنبدأ باسم الله، بنحمده، ونفتكر رحمته.""",
            ),
            "vocabulary": [
                {
                    "term": "الحمد",
                    "classical_ar": "الثناء الكامل على الجميل الاختياري.",
                    "egyptian_ar": "المدح الكامل لربنا على نعمه وكماله.",
                },
                {
                    "term": "العالمين",
                    "classical_ar": "كل ما سوى الله من الخلق.",
                    "egyptian_ar": "كل المخلوقات غير الله.",
                },
            ],
            "verse_connections": dual(
                "البسملة تمهد، والحمد يؤسس، وذكر الرحمة يهيئ القلب للعبادة والدعاء.",
                "البسملة بتفتح، والحمد بيأسس المعنى، والرحمة بتجهّز القلب للطلب بعد كده.",
            ),
            "lessons_ar": [
                "ابدأ أعمالك باسم الله",
                "اجعل الحمد عادة قلب لا كلمة لسان فقط",
                "تذكّر رحمة الله وأنت تطلب الهداية",
            ],
            "applications_ar": [
                "اقرأ الفاتحة بفهم لا بسرعة فقط",
                "احمد الله عند كل نعمة ظاهرة",
            ],
            "sources": sources,
            "editorial_notes": EDITORIAL,
        },
        {
            "section_id": "1:sec:02",
            "surah_id": 1,
            "order": 2,
            "ayah_from": 4,
            "ayah_to": 5,
            "available": True,
            "status": "validation_required",
            "version": "0.4.0-draft-quality",
            "title_ar": "ملك يوم الدين والعبادة والاستعانة",
            "title_en": "Owner of Judgment Day; worship and seeking help",
            "body": dual(
                """الآية 4 تذكّر بملك يوم الدين، حيث يظهر الحكم الكامل لله. ثم تأتي الآية 5 بإعلان التوحيد العملي: إياك نعبد وإياك نستعين.

هذا قلب السورة العملي: صرف العبادة لله وحده، وطلب العون منه وحده.""",
                """بعد ذكر الرحمة، السورة بتذكّرنا بيوم الدين.

يعني فيه يوم حساب، وربنا هو مالكه.

وبعدين نيجي لجملة من أهم الجمل: إياك نعبد وإياك نستعين.

المقصود هنا إن العبادة لربنا وحده، والاستعانة بربنا وحده.

طب ليه الجملة دي مهمة؟

لأن كتير من الناس ممكن يحمدوا ربنا باللسان، وبعدين يعتمدوا على غير الله في الطلب والخوف والرجاء. الآية بتظبط الاتجاه كله.""",
            ),
            "vocabulary": [
                {
                    "term": "يوم الدين",
                    "classical_ar": "يوم الجزاء والحساب.",
                    "egyptian_ar": "يوم الحساب والجزاء.",
                },
                {
                    "term": "نستعين",
                    "classical_ar": "نطلب العون والمدد.",
                    "egyptian_ar": "بنطلب المساعدة والقوة من ربنا.",
                },
            ],
            "verse_connections": dual(
                "بعد تقرير الربوبية والرحمة يأتي تذكير الجزاء ثم إفراد العبادة والاستعانة.",
                "بعد الحمد والرحمة، السورة بتنقلّنا للتوحيد العملي في العبادة والاستعانة.",
            ),
            "lessons_ar": [
                "لا تُصرف العبادة لغير الله",
                "اطلب العون من الله قبل الأسباب ومعها",
            ],
            "applications_ar": [
                "عند أي هم قل: إياك نستعين وافهم معناها",
                "راجع نيتك في الطاعة: لمن تعمل؟",
            ],
            "sources": sources,
            "editorial_notes": EDITORIAL,
        },
        {
            "section_id": "1:sec:03",
            "surah_id": 1,
            "order": 3,
            "ayah_from": 6,
            "ayah_to": 7,
            "available": True,
            "status": "validation_required",
            "version": "0.4.0-draft-quality",
            "title_ar": "طلب الهداية وبيان الطريق",
            "title_en": "Asking for guidance and the path",
            "body": dual(
                """الآيتان 6–7 هما دعاء الهداية إلى الصراط المستقيم، صراط الذين أنعم الله عليهم، غير المغضوب عليهم ولا الضالين.

بهذا تختم الفاتحة بطلب أهم مطلب للعبد: الثبات على الطريق الصحيح.""",
                """آخر السورة دعاء جميل وواضح: اهدنا الصراط المستقيم.

يعني يا رب دلّنا وثبّتنا على الطريق الصحيح.

وبعدين السورة بتوضّح الطريق ده: طريق اللي ربنا أنعم عليهم، مش طريق اللي استحقوا الغضب ولا طريق التائهين.

وده بيعلّمنا إن الهداية مش معلومة نظرية بس؛ الهداية طريق حياة بنطلبه من ربنا كل يوم في الصلاة.

ولما تخلّص السورة، المفروض تطلع منها بحاجة عملية: إنك عايز تمشي صح، وبتطلب ده من ربنا بصدق.""",
            ),
            "vocabulary": [
                {
                    "term": "الصراط المستقيم",
                    "classical_ar": "الطريق الحق الواضح.",
                    "egyptian_ar": "الطريق الصح الواضح اللي بيرضي ربنا.",
                },
            ],
            "verse_connections": dual(
                "بعد توحيد العبادة والاستعانة يأتي طلب الثمرة: الهداية والثبات عليها.",
                "بعد ما وحدنا العبادة والاستعانة، بنطلب الثمرة: الهداية.",
            ),
            "lessons_ar": [
                "الهداية تُطلب باستمرار لا مرة واحدة",
                "معرفة الطريق الصحيح جزء من الدعاء نفسه",
            ],
            "applications_ar": [
                "عند كل صلاة استحضر معنى اهدنا",
                "اختر القدوات الصالحة في فهم الدين والعمل",
            ],
            "sources": sources,
            "editorial_notes": EDITORIAL,
        },
    ]
    raw["_meta"]["status"] = "validation_required"
    raw["_meta"]["pack_id"] = "surah_sections_al_fatihah_v04_quality"
    raw["_meta"]["count"] = 3
    path.write_text(json.dumps(raw, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def improve_fatihah_ayah_egyptian(path: Path) -> int:
    """Keep classical Mukhtasar; enrich Egyptian teaching voice."""
    raw = json.loads(path.read_text(encoding="utf-8"))
    improved = {
        "1:1": """بنبدأ قراءة القرآن باسم الله، وبنطلب عونه، ونتبرّك بذكر اسمه.

البسملة فيها أسماء عظيمة: (الله) المعبود بحق، و(الرحمن) و(الرحيم) اللي بيبينوا سعة رحمة ربنا.

المقصود هنا إن أي بداية طيبة تبدأ بالاستعانة بربنا.""",
        "1:2": """هنا بنحمد ربنا حمدًا كاملًا.

الحمد معناه إن المدح الكامل لله وحده، لأنه رب العالمين: خالق كل حاجة ومدبّرها.

ومن الآية دي بنتعلم إن الشكر والحمد يرجعوا لربنا قبل أي حد.""",
        "1:3": """بعد الحمد، السورة بتذكّرنا إن ربنا الرحمن الرحيم.

يعني رحمته واسعة، وهو رحيم بعباده.

وده بيربط القلب بالرجاء، قبل ما نفكر في الحساب والطلب.""",
        "1:4": """ربنا هو مالك يوم الدين، يعني يوم الحساب والجزاء.

الآية بتخلّينا نفتكر إن الدنيا مش آخر حاجة، وإن الحكم الكامل يومها لله.

علشان كده الحمد والعبادة ليهم معنى أعمق.""",
        "1:5": """دي من أهم آيات السورة عمليًا.

بنقول لربنا: نعبدك وحدك، ونطلب العون منك وحدك.

يعني مفيش عبادة لغير الله، ومفيش اعتماد حقيقي يغني عن ربنا.

وده بيعلّمنا توحيد العمل والطلب.""",
        "1:6": """بعد ما وحدنا العبادة والاستعانة، بنطلب أهم حاجة: الهداية.

اهدنا الصراط المستقيم معناها: يا رب دلّنا وثبّتنا على الطريق الصح.

وده دعاء بنحتاجه كل يوم، مش مرة واحدة في العمر.""",
        "1:7": """السورة بتوضّح الصراط المستقيم أكتر: طريق اللي ربنا أنعم عليهم.

وبنسأل ربنا إننا ما نمشيش في طريق المغضوب عليهم ولا الضالين.

الخلاصة: عايزين طريق الهداية الواضح، وعايزين نثبت عليه.""",
    }
    n = 0
    for item in raw["items"]:
        aid = item.get("ayah_id")
        if aid in improved:
            item["body"]["egyptian_ar"] = improved[aid].strip()
            item["status"] = "validation_required"
            item["version"] = "0.4.0-draft-quality"
            item["editorial_notes"] = EDITORIAL
            n += 1
    raw["_meta"]["status"] = "validation_required"
    path.write_text(json.dumps(raw, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return n


def rewrite_seerah_lineage_chapter(path: Path) -> str:
    raw = json.loads(path.read_text(encoding="utf-8"))
    target_id = "lineage:ch:02"
    for item in raw["items"]:
        if item.get("chapter_id") != target_id:
            continue
        item["title_ar"] = "نسب النبي ﷺ في إطار قريش وبني هاشم"
        item["title_en"] = "The Prophet's lineage within Quraysh and Banu Hashim"
        item["status"] = "validation_required"
        item["version"] = "0.4.0-draft-quality"
        item["narrative"] = dual(
            """يُنسب النبي محمد ﷺ في المصادر المعتمدة للسيرة إلى قريش، وإلى بني هاشم ضمنها. هذا النسب يوضح بيئته الاجتماعية في مكة قبل البعثة: أسرة معروفة، وقبيلة ذات مكانة في خدمة البيت الحرام والتجارة.

القرآن يشير إلى قريش في سورة قريش في سياق نعمة الأمن والرزق، وهذا يفيد فهم المناخ العام لمكة دون أن يحوّل السورة إلى تفصيل نسب كامل.

المهم تعليميًا: معرفة الإطار القبلي تساعد على فهم أحداث الدعوة لاحقًا؛ من نصر الأقارب أحيانًا، ومن شدة الخصومة أحيانًا أخرى. أما التفاصيل الدقيقة للطبقات والأنساب المتفرعة فثُبت كما في كتب السيرة المعتمدة عند المراجعة العلمية، ولا يُجزم هنا بكل فرع خلاف فيه.""",
            """خلينا نفهم نسب النبي ﷺ بشكل بسيط ومرتب.

النبي محمد ﷺ من قريش، ومن بني هاشم جوه قريش. النسب ده مهم مش علشان فخر دنيوي، لكن علشان نفهم البيئة اللي اتولد ونشأ فيها.

مكة كانت مركز مهم حول البيت الحرام، وقريش ليها دور في التجارة وخدمة البيت. وده بيوضّح ليه كلام الدعوة بعد كده هيتفاعل مع مجتمع له مصالح وعادات ومكانة.

سورة قريش بتذكّر بنعم الأمن والرزق على قريش، وده بيدي خلفية عامة عن نعمة الاستقرار اللي كانت عندهم، من غير ما نحمّل السورة تفاصيل نسب كاملة.

ومن هنا نقدر نفهم: لما نيجي نتكلم عن البعثة والمعارضة والنصرة، إحنا بنتكلم عن ناس يعرفوا النبي ونسبه ومكانة أسرته.

أي تفصيل أنساب دقيق فيه خلاف، هنسيبه لكتب السيرة المعتمدة وقت المراجعة العلمية، ومش هنجزم بيه هنا.""",
        )
        item["historical_background"] = dual(
            """مكة قبل الإسلام مجتمع قبلي مرتبط بالبيت الحرام، وتظهر فيه عصبية النسب إلى جانب القيم التجارية والدينية السائدة آنذاك.""",
            """قبل الإسلام، مكة كانت مجتمع قبلي مربوط بالبيت الحرام. النسب كان مهم في العلاقات، ومعاه عادات التجارة وخدمة البيت.""",
        )
        item["chronology_notes"] = dual(
            """لا يُحتاج لتاريخ ميلادي محدد لفهم أصل النسب؛ الإطار المكي قبل البعثة كافٍ تعليميًا.""",
            """مش لازم نحدد تاريخ بالظبط علشان نفهم النسب؛ المهم الإطار المكي قبل البعثة.""",
        )
        item["personalities"] = ["قريش", "بنو هاشم", "النبي محمد ﷺ"]
        item["quran_refs"] = ["106:1", "106:2", "106:3", "106:4"]
        item["lessons_ar"] = [
            "معرفة البيئة تساعد على فهم السيرة",
            "النسب إطار تاريخي لا بديل عن الإيمان والعمل",
            "تمييز الثابت المشهور عن التفاصيل الخلافية واجب علمي",
        ]
        item["sources"] = [SEERAH_SRC, QURAN_SRC]
        item["editorial_notes"] = EDITORIAL
        raw["_meta"]["status"] = "validation_required"
        path.write_text(json.dumps(raw, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        return target_id
    raise SystemExit(f"missing {target_id}")


def main() -> None:
    prophets_index = DRAFTS / "prophets" / "prophets_index_draft.json"
    prophets_chapters = DRAFTS / "prophets" / "prophets_chapters_draft.json"
    fatihah_overview = DRAFTS / "surah" / "001_al_fatihah_overview_draft.json"
    fatihah_sections = DRAFTS / "surah" / "001_al_fatihah_sections_draft.json"
    fatihah_ayah = DRAFTS / "tafsir" / "fatihah_ayah_draft.json"
    seerah_chapters = DRAFTS / "seerah" / "seerah_chapters_draft.json"

    idx = json.loads(prophets_index.read_text(encoding="utf-8"))
    idx["items"] = [
        adam_profile_patch(i) if i.get("prophet_id") == "adam" else i for i in idx["items"]
    ]
    idx["_meta"]["status"] = "validation_required"
    prophets_index.write_text(json.dumps(idx, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    ch = json.loads(prophets_chapters.read_text(encoding="utf-8"))
    non_adam = [i for i in ch["items"] if i.get("prophet_id") != "adam"]
    adam_new = adam_chapters()
    ch["items"] = adam_new + non_adam
    ch["_meta"]["count"] = len(ch["items"])
    ch["_meta"]["status"] = "validation_required"
    ch["_meta"]["pack_id"] = "prophets_chapters_v04_quality_adam"
    prophets_chapters.write_text(json.dumps(ch, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    rewrite_fatihah_overview(fatihah_overview)
    rewrite_fatihah_sections(fatihah_sections)
    ayah_n = improve_fatihah_ayah_egyptian(fatihah_ayah)
    seerah_id = rewrite_seerah_lineage_chapter(seerah_chapters)

    report = {
        "ok": True,
        "adam_chapters": len(adam_new),
        "fatihah_sections": 3,
        "fatihah_ayahs_improved": ayah_n,
        "seerah_chapter": seerah_id,
        "status": "validation_required",
        "scholarly_approval": "none",
        "note": "Benchmarks rewritten for review; promote separately for educational runtime visibility.",
    }
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
