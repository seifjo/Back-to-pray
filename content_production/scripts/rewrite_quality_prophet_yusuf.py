#!/usr/bin/env python3
"""Rewrite Prophet Yusuf (7 chapters) + Seerah revelation_begins period (Quran-anchored)."""
from __future__ import annotations

import json
from copy import deepcopy
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DRAFTS_P = REPO / "content_production" / "drafts" / "prophets"
DRAFTS_S = REPO / "content_production" / "drafts" / "seerah"
REPORT = REPO / "content_production" / "reports" / "quality_prophet_yusuf.json"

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
SEERAH_SRC = {
    "source_id": "seerah_classical_bib",
    "name_ar": "مراجع السيرة الكلاسيكية (ثبت مراجع)",
    "name_en": "Classical Seerah bibliographic scaffold",
    "author_ar": "ابن هشام / روايات ابن إسحاق وغيرها — بحسب الطبعة المعتمدة عند المراجع",
    "author_en": "Ibn Hisham / Ibn Ishaq tradition — edition to be fixed by reviewer",
    "license_note": "No verbatim copyrighted modern Seerah prose bundled.",
    "reviewer_status": "validation_required",
}


def dual(c: str, e: str) -> dict:
    return {"classical_ar": c.strip(), "egyptian_ar": e.strip()}


def patch_profile(item: dict) -> dict:
    out = deepcopy(item)
    out["status"] = "validation_required"
    out["version"] = "0.4.0-draft-quality"
    out["introduction"] = dual(
        """يوسف عليه السلام ابن يعقوب، أكرمه الله برؤيا وابتلاه مكر إخوته والبئر والعبودية في مصر والسجن، ثم رفع مقامه وأحسن لقاء أهله — كما في سورة يوسف.

هذه الفصول تقتصر على ما ورد في القرآن.""",
        """سيدنا يوسف عليه السلام قصته كلها في سورة يوسف.

من رؤيا صغير، لمكر إخوانه، للبئر، ولمصر والسجن، وبعدين العز والعفو — القصة قرآنية واضحة.

هنحكي من السورة بس، من غير مشاهد تمثيلية.""",
    )
    out["lineage_background"] = dual(
        """القرآن يقدّمه: إني ليوسف وإني ليوسف وآبائي إبراهيم وإسحاق ويعقوب (12:4–6)؛ فهو في نسل الأنبياء دون تفاصيل نسبية زائدة.""",
        """هو ابن يعقوب، وحفيد إبراهيم وإسحاق — ده ظاهر من أول القصة في 12:4.""",
    )
    out["mission_summary"] = dual(
        """محاور السورة: الرؤيا، المكر، الصبر، العفو، الحكمة في تدبير مصر — مرجع آيات مختصرة: 12:4، 12:21، 12:54، 12:100.""",
        """رؤيا، مكر، صبر، عفو، حكمة — دي خلاصة القصة في السورة.""",
    )
    out["quran_passage_ayah_ids"] = ["12:4", "12:21", "12:54", "12:100"]
    out["chronology_certainty_note"] = (
        "الترتيب مستند إلى تسلسل سورة يوسف؛ لا نجزم بتفاصيل زمنية خارج النص."
    )
    out["editorial_notes"] = EDITORIAL
    out["sources"] = [QURAN, IBN_KATHIR]
    return out


CHAPTERS = [
    {
        "id": "yusuf:ch:01",
        "order": 1,
        "title_ar": "رؤيا يوسف ومحبّة أبيه",
        "title_en": "Yusuf's dream and his father's love",
        "refs": ["12:4", "12:5", "12:6", "12:7", "12:8"],
        "lessons": ["الحلم الصادق بإذن الله", "حذر الحسد"],
        "certainty": "نقل الرؤيا ونصيحة يعقوب وتحذيره من إخوة يوسف كما في 12:4–8.",
        "narrative": dual(
            """قال يوسف لأبيه: إني رأيت أحد عشر كوكبًا والشمس والقمر رأيتهم لي ساجدين. حذّره يعقوب عليه السلام أن لا يقصّ الرؤيا على إخوته فيفتتنوا به، وقال: إن الشيطان للإنسان عدو مبين.""",
            """يوسف حلم حلم: أحد عشر كوكبًا والشمس والقمر ساجدين له.\n\nأبوه يعقوب فهم إن فيه بشرى من ربنا، لكن حذّره ما يحكيش الحلم لإخوانه عشان الحسد.\n\nالدرس: الرؤيا الصالحة نعمة، بس لازم حكمة في عرضها، لأن الحسد من أخطر الابتلاءات.""",
        ),
    },
    {
        "id": "yusuf:ch:02",
        "order": 2,
        "title_ar": "مكر الإخوة والبئر",
        "title_en": "Brothers' plot and the well",
        "refs": ["12:9", "12:10", "12:14", "12:15", "12:18", "12:19"],
        "lessons": ["خطورة الحسد", "كذب على الوالد"],
        "certainty": "قصة إغواء يعقوب وإلقاء يوسف في الجب كما في منتصف سورة يوسف.",
        "narrative": dual(
            """تآمروا إخوة يوسف ليقتلوه أو يطرحوه أرضًا يخلوا لهم وجه أبيهم، ثم اتفقوا على إلقائه في الجب. جاءوا أباهم بقميص مزّق بدموع كاذبة.""",
            """إخوة يوسف حسدوه وفتكروا يتخلصوا منه — القرآن ذكر إنهم مكروا مكرًا.\n\nألقوه في البئر، وجابوا لأبيهم قميصًا ممزقًا وبكاء كاذب.\n\nالدرس القاسي: الحسد يكسّر العائلة، والكذب يجرّ الوالد لحزن عظيم.""",
        ),
    },
    {
        "id": "yusuf:ch:03",
        "order": 3,
        "title_ar": "بيعه في مصر وامرأة العزيز",
        "title_en": "Sold in Egypt and the Aziz's wife",
        "refs": ["12:19", "12:20", "12:21", "12:23", "12:24", "12:25"],
        "lessons": ["العفة", "نسبة الفتنة للضعفاء"],
        "certainty": "نص 12:21 يقرر حصوله علمًا وحكمًا؛ فتنة المرأة وبراءة يوسف كما وردت.",
        "narrative": dual(
            """اشتراه رجل من مصر بثمن بخس، وقال لامرأته أكرمي مثواه عسى أن ينفعنا. بلغ يوسف وأعطاه الله حكمًا وعلمًا. وفتنته امرأة العزيز فاستعصم بالله.""",
            """رجعوا يوسف من البئر وبيع في مصر بثمن قليل — لكن ربنا كان له خطة.\n\nالعزيز قال لمراته كرّمي مثواه، وربنا علّمه حكمًا وعلمًا.\n\nامرأة العزيز حاولت تفتنه، وهو استعصم بربه.\n\nالدرس: الظلم ممكن ينقلك مكان بعيد، لكن العفة والتقوى ثابتة.""",
        ),
    },
    {
        "id": "yusuf:ch:04",
        "order": 4,
        "title_ar": "السجن والرؤيا",
        "title_en": "Prison and interpreting dreams",
        "refs": ["12:33", "12:35", "12:36", "12:41", "12:42"],
        "lessons": ["الصبر في البلاء", "استعمال العلم للخير"],
        "certainty": "سبب دخول السجن وفتنة النسوة وتأويل رؤيا السجينين كما في الآيات.",
        "narrative": dual(
            """دخل السجن معه فتىان، قال أحدهما: إني أراني أعصر خمرًا. فبشّره يوسف بالخلاص فذكر بعد حين. وطلب الرفيق أن يذكره عند ربه فنسي نفسه حتى حان وقته.""",
            """بسبب الفتنة دخل السجن — وده ابتلاء تقيل.\n\nفي السجن اتعلم رؤيا السجينين: واحد هيتكرّم، وواحد هيتصلب.\n\nيوسف طلب من اللي هيتخلص يذكره عند الملك، لكن الشخص ده نسي فضلّ في السجن سنين.\n\nالدرس: الصبر حتى لو الإنسان نسي حقّك؛ ربنا ما بينساش.""",
        ),
    },
    {
        "id": "yusuf:ch:05",
        "order": 5,
        "title_ar": "رؤيا الملك والخروج من السجن",
        "title_en": "The king's dream and release",
        "refs": ["12:43", "12:46", "12:50", "12:51", "12:54"],
        "lessons": ["تدبير الله", "براءة يوسف"],
        "certainty": "تأويل رؤيا الملك واستدعاء يوسف وبراءته أمام النسوة كما في النص.",
        "narrative": dual(
            """قال الملك: إني أرى سبع بقرات سمان يأكلهن سبع عجاف. قال يوسف: تزرعون سبع سنين دأبًا ثم تأتي من بعد ذلك سبع شداد. وبرئ يوسف نفسه أمام النسوة.""",
            """الملك حلم حلم عن سنين خصب وسنين جدب.\n\nيوسف فسّر الرؤيا بحكمة من ربنا: سنين زرع ثم سنين قحط.\n\nوبعدين طلع من السجن بعد ما برّأ نفسه قدام النسوة.\n\nالدرس: العلم الصالح ممكن يفتح باب عز بعد سجن طويل.""",
        ),
    },
    {
        "id": "yusuf:ch:06",
        "order": 7,
        "title_ar": "الولاية واللقاء والعفو",
        "title_en": "Authority, reunion, and forgiveness",
        "refs": ["12:55", "12:58", "12:83", "12:90", "12:92", "12:100"],
        "lessons": ["العفو", "لا تيأسوا من روح الله"],
        "certainty": "ولاية خزائن الأرض ولقاء الأهل وقوله لا تثريب عليكم اليوم كما في 12:100 وما قبلها.",
        "narrative": dual(
            """قال الملك ائتوني به أستخلصه لنفسي. وجعله على خزائن الأرض. وجاء إخوانه فاحتال ليبقيهم عنده ثم كشف لهم فقال: أنا يوسف وهذا أخي. قالوا: تالله لقد آثرك الله علينا. قال: لا تثريب عليكم اليوم.""",
            """يوسف بقى على خزائن مصر في وقت القحط — نعمة ومسؤولية.\n\nإخوانه جُوا محتاجين أكل، وما عرفوش إنه يوسف.\n\nفي الآخر كشف لهم بقوله: أنا يوسف.\n\nوبدل ما ينتقم، قال: لا تثريب عليكم اليوم — عفا.\n\nالدرس: العفو بعد العز أعلى مقام.""",
        ),
    },
    {
        "id": "yusuf:ch:07",
        "order": 7,
        "title_ar": "عبر السورة",
        "title_en": "Lessons of Surah Yusuf",
        "refs": ["12:3", "12:86", "12:87", "12:111"],
        "lessons": ["أحسن القصص", "الصبر والتقوى", "لا تيأسوا من روح الله"],
        "certainty": "خاتمة السورة تعلن أنها أحسن القصص؛ نقتبس معاني الضحى والابتلاء دون إسرائيليات.",
        "narrative": dual(
            """قال تعالى: لقد كان في قصصهم عبرة لأولي الألباب. وقال يعقوب حين طالت البلوى: إنما أشكو بثّي وحزني إلى الله. والله ختام القصة باجتماع الأهل وإتمام نعمته على يوسف ويعقوب.""",
            """السورة بنفسها بتقول: في قصصهم عبرة.\n\nيعقوب لما طال الحزن قال: أشكو بثّي لله — مش للناس بس.\n\nوالنهاية: ربنا جمع العائلة بعد فراق طويل.\n\nلو نلخص الدروس:\n\n١) الحسد يدمر.\n\n٢) الصبر مع التقوى.\n\n٣) لا تيأس من رحمة الله.\n\n٤) العفو أقوى من الانتقام.\n\n٥) ربنا يدبّر لمن يتوكل.""",
        ),
    },
]

# Fix order for ch:06 - should be order 6
CHAPTERS[5]["order"] = 6
CHAPTERS[6]["order"] = 7


REVELATION_BEGINS = [
    {
        "chapter_id": "revelation_begins:ch:01",
        "order": 1,
        "title_ar": "التعبد في غار حراء قبل الوحي",
        "title_en": "Worship in Hira before revelation",
        "narrative": dual(
            """قبل البعثة كان النبي ﷺ يتعبد في غار حراء ويخلو بنفسه للعبادة والتفكر، في بيئة مكة التي لم تكن على دين الإسلام.

القرآن يمهّد لهذه المرحلة بسور تشير إلى خلوة الليل والتذكير: اقرأ، يا أيها المُدثِّر — دون أن نجزم بتفصيل كل ليلة في الغار.""",
            """قبل ما ييجي الوحي، النبي ﷺ كان بيتعود يخلوا بنفسه في غار حراء.\n\nده إطار مشهور في السيرة: تعبد وتفكّر بعيدًا عن ضجيج مكة.\n\nالقرآن في أوّل الوحي بيكلّمه عن القراءة والتنبيه — 96:1 و73:1 و74:1 مراجعنا.\n\nمش هنمثل مشاهد خيالية في الغار؛ بنقول الإطار المعتمد في السيرة الصحيحة من غير حوارات متخيلة.""",
        ),
        "chronology_notes": dual(
            """سن البعثة وتاريخ أول وحي فيه خلاف؛ يُراجع من مصادر السنة المعتمدة.""",
            """العمر بالضبط والتاريخ فيه خلاف؛ المراجع يحددوا ذلك.""",
        ),
        "personalities": ["محمد ﷺ"],
        "quran_refs": ["96:1", "96:2", "73:1", "73:2"],
        "historical_background": dual(
            """مكة قبل الإسلام مركز للحج والتجارة؛ الخلوة في حراء استثناء يمهّد لانكسار الوحي.""",
            """مكة مدينة تجارة وحج؛ الخلوة في الجبل خطوة روحية قبل الرسالة.""",
        ),
        "lessons_ar": ["التأهّل بالعبادة قبل الأمانة", "الفرق بين التعبد والوحي"],
    },
    {
        "chapter_id": "revelation_begins:ch:02",
        "order": 2,
        "title_ar": "نزول أول الوحي",
        "title_en": "The first revelation",
        "narrative": dual(
            """يُروى في الصحيح عن عائشة أن الملك جاءه في غار حراء فقال: اقرأ، وكان أول ما نزل اقرأ باسم ربك الذي خلق (96:1–5).

ننقل الإطار كما في حديث بدء الوحي دون اختراع ألفاظ فرعية أو مشاهد درامية، ونربطه بسور العلق والمزمل والمدثر في القرآن.""",
            """أول الوحي مشهور في السيرة الصحيحة: جبريل عليه السلام جاء في غار حراء وقال للنبي ﷺ اقرأ.\n\nأول الآيات اللي نزلت: اقرأ باسم ربك الذي خلق — سورة العلق 96.\n\nالنبي ﷺ رجع مرتعدًا خائفًا فواسته خديجة رضي الله عنها — ده المشهور في الحديث، من غير ما نكمل حوارات تمثيلية.\n\nبعد كده جت سور المزمل والمدثر اللي بتنبّهه للإنذار — 73 و74.""",
        ),
        "chronology_notes": dual(
            """ألفاظ الحديث ورقمه يُثبتان عند المراجعة العلمية؛ الإطار ثابت في الصحيح.""",
            """رقم الحديث والطبعة للمراجع؛ القصة نفسها مشهورة في الصحيح.""",
        ),
        "personalities": ["محمد ﷺ", "جبريل عليه السلام", "خديجة رضي الله عنها"],
        "quran_refs": ["96:1", "96:2", "96:3", "96:4", "96:5"],
        "historical_background": dual(
            """الوحي يبدأ بالقراءة والخلق والقلم، فيؤسس أن الرسالة علم ووحي لا سحر.""",
            """الوحي بدأ بـ اقرأ — يعني العلم والوحي، مش خرافة.""",
        ),
        "lessons_ar": ["رعاية الله عند الفزع", "دور الزوج الصالح في التثبيت", "بداية الرسالة بالعلم"],
    },
    {
        "chapter_id": "revelation_begins:ch:03",
        "order": 3,
        "title_ar": "فترة الوحي والاستعداد للإنذار",
        "title_en": "Pause, then preparing to warn",
        "narrative": dual(
            """بعد العلق جاءت سورة المزمل بأمر القيام الليلي والصبر، ثم المدثر بأمر الإنذار وتنزيه الرب عن الولد.

يُروى في السيرة فترة توقف للوحي ثم عودته؛ مدتها في خلاف، فلا نجزم بعدد الأيام دون مرجع محدد.""",
            """بعد أوّل الوحي فيه فترة مشهورة توقف فيها الوحي فزهق، وبعدين رجع — المدة فيها خلاف بين العلماء.\n\nسورة المزمل بتقول قم الليل إلا قليلًا — تدريب على الصبر.\n\nوسورة المدثر بتأمر قم فأنذِر — يعني الدعوة هتبدأ.\n\nهنمشي على المعنى العام: تأهيل، ثم إنذار، من غير جزم بأيام الفترة.""",
        ),
        "chronology_notes": dual(
            """مدة فترة الوحي اختلاف معروف؛ تُعرض كخلاف لا كقطعية.""",
            """مدة التوقف خلافية — بنعلّم ده بوضوح.""",
        ),
        "personalities": ["محمد ﷺ"],
        "quran_refs": ["73:1", "73:2", "74:1", "74:2", "74:3"],
        "historical_background": dual(
            """المرحلة تمهّد لجهر الدعوة في مكة لاحقًا؛ القرآن يربط الصبر بالتبليغ.""",
            """المرحلة دي بتجهّز للدعوة اللي هتكبر بعدين في مكة.""",
        ),
        "lessons_ar": ["الصبر قبل الأمر الكبير", "عدم الجزم بالخلاف الزمني", "الإنذار أمانة"],
    },
]


def chapter_records() -> list[dict]:
    out = []
    for c in CHAPTERS:
        out.append(
            {
                "chapter_id": c["id"],
                "prophet_id": "yusuf",
                "order": c["order"],
                "available": True,
                "status": "validation_required",
                "version": "0.4.0-draft-quality",
                "title_ar": c["title_ar"],
                "title_en": c["title_en"],
                "narrative": c["narrative"],
                "source_context": dual(
                    "المعتمد سورة يوسف كاملة؛ لا إسرائيليات.",
                    "هنمشي على سورة يوسف من غير قصص زيادة.",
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


def patch_revelation_chapters(raw: dict) -> int:
    by_id = {b["chapter_id"]: b for b in REVELATION_BEGINS}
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


def patch_revelation_period(periods: dict) -> None:
    for item in periods["items"]:
        if item.get("period_id") != "revelation_begins":
            continue
        item["status"] = "validation_required"
        item["version"] = "0.4.0-draft-quality"
        item["summary"] = dual(
            """تغطي هذه الفترة خلوة حراء، نزول أول الوحي في العلق، ثم سور المزمل والمدثر استعدادًا للإنذار — بإطار الصحيح والقرآن دون جزم بالخلاف الزمني.""",
            """في الفترة دي: تعبد في حراء، أول آية اقرأ، فترة الوحي، وبعدين أمر الإنذار في المدثر.\n\nبنمشي على السيرة الصحيحة والقرآن من غير خيال، ونعلّم اللي فيه خلاف إنه مراجعة.""",
        )


def main() -> None:
    idx_path = DRAFTS_P / "prophets_index_draft.json"
    ch_path = DRAFTS_P / "prophets_chapters_draft.json"
    seerah_ch_path = DRAFTS_S / "seerah_chapters_draft.json"
    seerah_per_path = DRAFTS_S / "seerah_periods_draft.json"

    idx = json.loads(idx_path.read_text(encoding="utf-8"))
    idx["items"] = [
        patch_profile(i) if i.get("prophet_id") == "yusuf" else i for i in idx["items"]
    ]
    idx_path.write_text(json.dumps(idx, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    ch = json.loads(ch_path.read_text(encoding="utf-8"))
    new_yusuf = chapter_records()
    ch["items"] = splice_prophet_chapters(ch["items"], "yusuf", new_yusuf)
    ch["_meta"]["count"] = len(ch["items"])
    ch["_meta"]["status"] = "validation_required"
    ch_path.write_text(json.dumps(ch, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    seerah_ch = json.loads(seerah_ch_path.read_text(encoding="utf-8"))
    seerah_n = patch_revelation_chapters(seerah_ch)
    seerah_ch_path.write_text(
        json.dumps(seerah_ch, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    seerah_per = json.loads(seerah_per_path.read_text(encoding="utf-8"))
    patch_revelation_period(seerah_per)
    seerah_per_path.write_text(
        json.dumps(seerah_per, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    report = {
        "ok": True,
        "prophet": "yusuf",
        "yusuf_chapters": len(new_yusuf),
        "total_prophet_chapters": len(ch["items"]),
        "seerah_revelation_begins_chapters": seerah_n,
        "status": "validation_required",
    }
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()