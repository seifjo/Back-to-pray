#!/usr/bin/env python3
"""Rewrite Prophet Ibrahim and Seerah birth_youth (Quran/Seerah-anchored, Egyptian voice)."""
from __future__ import annotations

import json
from copy import deepcopy
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts"
REPORT = REPO / "content_production" / "reports" / "quality_prophet_ibrahim.json"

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
    "license_note": (
        "No verbatim copyrighted modern Seerah prose bundled. "
        "Draft narrative is original educational scaffolding citing classical tradition."
    ),
    "reviewer_status": "validation_required",
}


def dual(c: str, e: str) -> dict:
    return {"classical_ar": c.strip(), "egyptian_ar": e.strip()}


def patch_profile(item: dict) -> dict:
    out = deepcopy(item)
    out["status"] = "validation_required"
    out["version"] = "0.4.0-draft-quality"
    out["introduction"] = dual(
        """إبراهيم عليه السلام خليل الرحمن وإمام للناس، والقرآن يعرض محاجّته لقومه في التوحيد، وموقفه من الأصنام، ونجاته من النار، وبناء البيت مع إسماعيل، وضيوفه المبشّرين.

القصة في القرآن مركّزة على الدعوة والتوحيد والتوكل، دون تفاصيل إسرائيلية كحقائق.""",
        """خلينا نتعرف على سيدنا إبراهيم عليه السلام.

القرآن بيعرضه خليلًا للرحمن وإمامًا للناس، وبيفصّل قصة دعوته لعبادة الله وحده، وكسر حجج الشرك، وموقفه الشجاع أمام قومه، ثم نجاته من النار، وبناء الكعبة مع إسماعيل، وبعدين قصة الضيوف المبشّرين.

إحنا هنمشي على ما ثبت في القرآن، من غير اختراع حوارات ولا مشاهد تمثيلية.""",
    )
    out["lineage_background"] = dual(
        """يُذكر في القرآن أنه أتى أباه وقومه ببرهان ليبين لهم بطلان ما يعبدون من دون الله، دون تفصيل نسبي يُجزم به كله هنا.""",
        """القرآن بيركز على رسالة إبراهيم مع قومه وأبيه في التوحيد، مش على تفاصيل نسبية كاملة نجزم بيها كلها هنا.""",
    )
    out["mission_summary"] = dual(
        """محاور القرآن: التوحيد، محاجّة القوم، الأصنام والنار، إقامة شعائر البيت مع إسماعيل، البشرى بالولد وحفظ اللوت.""",
        """دعوة إبراهيم باختصار: وحّدوا ربنا، اكشفوا بطلان الأصنام، توكّلوا في النجاة، أقيموا البيت، وخذوا العبرة من البشّرات الإلهية.""",
    )
    out["quran_passage_ayah_ids"] = [
        "2:124",
        "2:125",
        "6:74",
        "6:79",
        "11:69",
        "21:51",
        "21:68",
        "37:83",
        "51:24",
    ]
    out["chronology_certainty_note"] = (
        "الترتيب تعليمي من سور الأنعام والأنبياء وصافات وإبراهيم وهود. "
        "لا نجزم بتسلسل زمني مطلق خارج النص."
    )
    out["editorial_notes"] = EDITORIAL
    out["sources"] = [QURAN, IBN_KATHIR]
    return out


IBRAHIM_CHAPTERS = [
    {
        "id": "ibrahim:ch:01",
        "order": 1,
        "title_ar": "إبراهيم ودعوة التوحيد",
        "title_en": "Ibrahim and the call to tawhid",
        "refs": ["6:74", "6:75", "6:76", "6:77", "37:83", "37:84"],
        "lessons": ["التوحيد يبدأ بالسؤال والبرهان", "رفض عبادة الكواكب والأصنام"],
        "certainty": "نروي مسار التفكّر في آيات الله كما في الأنعام والصافات دون تفاصيل غير مذكورة.",
        "narrative": dual(
            """بيّن القرآن أن إبراهيم عليه السلام بدأ ببرهان لأبيه وقومه أن ما يعبدون من دون الله لا يملكون له نفعًا ولا ضرًا، وتدرّج في تعليل التوحيد بآيات الله في السماء والأرض.""",
            """خلينا نبدأ من أساس دعوة إبراهيم.\n\nالقرآن بيوضّح إنه جاء قومه ببرهان إن الله وحده يستحق العبادة، وإن ما يعبدونه من دون الله ما ينفعهمش ولا يضرّ.\n\nوبعدين القرآن بيعرض مسار التفكّر في الآيات: الشمس والقمر والنجوم — لحد ما يصل للقول إن وجهه للذي فطر السماوات والأرض.\n\nوده بيعلّمنا إن التوحيد مش شعارات؛ هو فهم وبرهان وإخلاص.""",
        ),
    },
    {
        "id": "ibrahim:ch:02",
        "order": 2,
        "title_ar": "محاجّة قومه",
        "title_en": "Debating his people",
        "refs": ["6:80", "6:81", "6:82", "6:83", "21:52", "21:53", "21:54"],
        "lessons": ["الحق لا يُقابل بالجهل", "الدعوة قد تُعارض من أقرب الناس"],
        "certainty": "ننقل جواب إبراهيم لقومه كما ورد؛ لا نُسقط مواضع خطاب مذكورة في القرآن.",
        "narrative": dual(
            """حاجّ إبراهيم قومه فيما يرفضون الانصراف عن آلهتهم، وبيّن بطلان عبادة ما لا يسمع ولا يبصر ولا ينفعهم. القرآن يعرض موقفًا مستمرًا من الإعراض رغم وضوح البرهان.""",
            """بعد التوحيد، جاءت محاجّة مباشرة مع القوم.\n\nإبراهيم بيقول لهم بالمعنى اللي في القرآن: إنتم وأباؤكم في ضلال مبين في عبادة الأصنام.\n\nالفكرة إن الحق واضح، لكن التعصّب للعادات ممكن يخلّي الناس تصدّ الرسالة.\n\nوده درس لينا: أحيانًا أقرب الناس يصعب عليهم سماع الكلام، والداعية يثبت على الحق بأدب وبرهان.""",
        ),
    },
    {
        "id": "ibrahim:ch:03",
        "order": 3,
        "title_ar": "الأصنام والنار",
        "title_en": "The idols and the fire",
        "refs": ["21:57", "21:58", "21:60", "21:63", "21:68", "21:69"],
        "lessons": ["الشجاعة في إظهار بطلان الباطل", "النجاة من الله حين يشاء"],
        "certainty": "قصة الأصنام والإلقاء في النار ثابتة في الأنبياء؛ لا نفصّل مشهدًا تمثيليًا غير النص.",
        "narrative": dual(
            """جاء في الأنبياء أن إبراهيم عليه السلام كشف عبث الآلهة المزعومة عندما جيّش الأصنام، فعاد القوم إليه باللوم ثم ألقوه في النار. فقال الله: يا نار كوني بردًا وسلامًا على إبراهيم.""",
            """هنا من أشهر مواقف إبراهيم في القرآن.\n\nالقوم اكتشفوا موقفًا شجاعًا من الأصنام اللي كانوا يعبدوها، فغضبوا وجابوا إبراهيم.\n\nورموه في النار.\n\nلكن ربنا قال للنار: كوني بردًا وسلامًا على إبراهيم.\n\nيعني النجاة كانت من عند الله، مش من قوة بشرية.\n\nوده بيعلّمنا التوكل: لما الإنسان يثبت على الحق، ربنا يدبّر له ما لا يتوقعه.""",
        ),
    },
    {
        "id": "ibrahim:ch:04",
        "order": 4,
        "title_ar": "بناء الكعبة مع إسماعيل",
        "title_en": "Building the Kaaba with Ismail",
        "refs": ["2:125", "2:126", "2:127", "22:26", "22:27"],
        "lessons": ["شعائر البيت تربط الأجيال بالتوحيد", "الدعاء بالقبول والهداية"],
        "certainty": "نذكر رفع القواعد وبناء البيت والدعاء كما في البقرة والحج؛ دون تفاصيل بنائية غير ثابتة.",
        "narrative": dual(
            """وثّب الله مكان إبراهيم عند البيت، وأمر بإقامة الصلاة والزكاة، ورفع إبراهيم القواعد من البيت مع إسماعيل، ودعا ربه أن يتقبل منهما ويهدِ قومه.""",
            """بعد محاجّة الشرك ونجاته، نصل لمرحلة مهمة: البيت.\n\nالقرآن بيقول إن إبراهيم وإسماعيل رفعوا قواعد البيت، ودعوا ربهم يتقبل منهم.\n\nوده مش مجرد بناء حجري؛ ده إقامة شعار للتوحيد وعبادة الله، وللناس يجتمعوا عليه.\n\nالدعاء في الآيات واضح: يا رب تقبل منا وتبعث في أمتهم رسولًا يعلّمهم الكتاب والحكمة.\n\nيعني البيت مربوط بالرسالة والهداية لآخر الزمان.""",
        ),
    },
    {
        "id": "ibrahim:ch:05",
        "order": 5,
        "title_ar": "ضيوف إبراهيم والبشّى",
        "title_en": "Ibrahim's guests and glad tidings",
        "refs": ["11:69", "11:70", "11:71", "11:72", "11:73", "15:51", "51:24", "51:28"],
        "lessons": ["كرم الضيافة مع التوحيد", "البشّرات الإلهية بقدر الله"],
        "certainty": "قصص الضيوف وردت في هود وص وذااريات؛ لا نجزم بتفاصيل زمنية بينها.",
        "narrative": dual(
            """جاء ضيوف إلى إبراهيم فبشّروه بغلام عليم، وبشّروا أيضًا بنجاة لوط من قومه. القرآن يبيّن استبشاره وكرم الضيافة وتوكّله في وعد ربه.""",
            """في القرآن فيه مشهد جميل عن ضيوف جاءوا لإبراهيم.\n\nهو استبشروا بهم، وجاءتهم بضيافة، وبعدين جاءتهم البشارة بغلام عليم.\n\nوفي السياق نفسه ظهر خبر نجاة لوط من قومه المتجاوزين.\n\nالفكرة التعليمية هنا: إبراهيم كان معروفًا بالكرم والضيافة، وفي نفس الوقت القصة بتوضّح إن الوعد الإلهي يجي في وقته بقدر الله.\n\nمش هنحكي تفاصيل مش مذكورة؛ المهم المعنى اللي القرآن أراده.""",
        ),
    },
    {
        "id": "ibrahim:ch:06",
        "order": 6,
        "title_ar": "إمامة إبراهيم والدروس",
        "title_en": "Ibrahim's imamah and key lessons",
        "refs": ["2:124", "2:125", "16:120", "16:121", "16:122", "26:87"],
        "lessons": ["الإمامة بالتوحيد والعمل الصالح", "الصبر على الابتلاء", "التوكل والدعاء"],
        "certainty": "الدروس مستنبطة من الآيات؛ لا نُدخل قصص الذبح وغيرها تفصيلًا إن لم تُطلب في هذا الفصل.",
        "narrative": dual(
            """اجتاز إبراهيم ابتلاءات كبيرة كما يشير القرآن، وجعله الله إمامًا للناس، وحبب إليه السلام. قصته تعلّم التوحيد الخالص، والبر بالوالدين حيث أمر، وطاعة الله في البلاء، والتوكل حتى في النار.""",
            """لو نجمع الدروس من القصة كلها:\n\nأولًا: إبراهيم إمام للناس لأن التوحيد والعمل اتجمعوا في سيرته.\n\nثانيًا: المحاجّة بالحكمة أقوى من الصمت على الباطل.\n\nثالثًا: الشجاعة في إظهار الحق قد تعرض الإنسان لعنتِ قومه، لكن ناصرُه الله.\n\nرابعًا: بناء البيت ربط الأجيال بالعبادة.\n\nخامسًا: الكرم والضيافة صفة مؤمنة مرتبطة بالبشارات.\n\nسادسًا: أي ابتلاء آخر مذكور في القرآن (كما في الصافات) يُدرَس في سياقه؛ لكن درسنا الأساس هنا: ثبّت على الحق وتوكّل على الله.\n\nوبكده قصة إبراهيم تبقى حكاية تعليمية واضحة لينا ولأولادنا.""",
        ),
    },
]


def ibrahim_chapter_records() -> list[dict]:
    out = []
    for c in IBRAHIM_CHAPTERS:
        out.append(
            {
                "chapter_id": c["id"],
                "prophet_id": "ibrahim",
                "order": c["order"],
                "available": True,
                "status": "validation_required",
                "version": "0.4.0-draft-quality",
                "title_ar": c["title_ar"],
                "title_en": c["title_en"],
                "narrative": c["narrative"],
                "source_context": dual(
                    "المعتمد آيات سورة الأنعام والأنبياء والبقرة وهود في قصة إبراهيم.",
                    "بنرجع لآيات سورة الأنعام والأنبياء والبقرة وهود في قصة إبراهيم.",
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


BIRTH_YOUTH = [
    {
        "chapter_id": "birth_youth:ch:01",
        "order": 1,
        "title_ar": "ولادة النبي ﷺ في مكة والرعاية",
        "title_en": "Birth in Makkah and early care",
        "narrative": dual(
            """وُلد النبي محمد ﷺ في مكة في أسرة من قريش وبني هاشم، في بيئة مرتبطة بالبيت الحرام. المصادر المعتمدة للسيرة تذكر عادة تسميته وإنباته على ما جرت به عادة أهل مكة من إرسال بعض الأطفال للرعاية في البادية ليتعزّز صحّتهم، دون اختلاف جوهري في الولادة نفسها.

القرآن في سورة الضحى يشير إلى كون النبي ﷺ يتيمًا في سياق رعاية ربه له لاحقًا، وهذا يُفهم بعد وفاة أمه، لا كتفصيل لحظة الولادة.""",
            """خلينا نبدأ فترة الولادة والنشأة بهدوء وبدون مبالغة.\n\nالنبي محمد ﷺ اتولد في مكة، في أسرة من قريش وبني هاشم. البيئة كانت مكية مرتبطة بالبيت والتجارة والعادات القبلية.\n\nكتب السيرة المشهورة بتذكر إن تربية بعض أطفال مكة كانت تتم أحيانًا في البادية مع مرضع، علشان الصحة واللهجة — ده إطار مشهور في النقل، وإحنا مش هنصوّر فيه مشاهد تمثيلية هنا.\n\nسورة الضحى بتقول إن ربنا رعى اليتيم، وده يتكلّم أكتر عن حفظ الله له بعد وفاة أمه، مش تفاصيل لحظة الولادة نفسها.\n\nيعني هنمشي على الإطار المثبت في السيرة من غير جزم بكل تفصيل فيه خلاف بين الرواة.""",
        ),
        "chronology_notes": dual(
            """التاريخ الميلادي والهجري الدقيق للولادة فيه خلاف مشهور بين العلماء؛ لا يُجزم هنا بيوم محدد.""",
            """اليوم أو السنة بالتقويمين الميلادي والهجري فيه خلاف مشهور؛ المراجع يراجعوا التواريخ، وإحنا مش هنجزم هنا.""",
        ),
        "personalities": ["عبد الله بن عبد المطلب", "آمنة بنت وهب", "حليمة السعدية (في إطار السيرة)"],
        "quran_refs": ["93:6", "93:7", "106:1"],
        "historical_background": dual(
            """مكة قبل البعثة مدينة حج وتجارة، وولادة النبي ﷺ فيها تضع أحداث السيرة في قلب هذا المركز.""",
            """مكة كانت مركز حج وتجارة، وولادة النبي ﷺ فيها بتربط حياته بقلب الجزيرة.""",
        ),
        "lessons_ar": [
            "السيرة تُروى بوعي للمصادر لا بالخيال",
            "الفرق بين الإطار المشهور والتفاصيل الخلافية",
        ],
    },
    {
        "chapter_id": "birth_youth:ch:02",
        "order": 2,
        "title_ar": "الطفولة واليتم ورعاية أبي طالب",
        "title_en": "Childhood, orphanhood, and Abu Talib's care",
        "narrative": dual(
            """تذكر السيرة وفاة والد النبي ﷺ قبل ميلاده أو في طفولته المبكرة (بحسب الروايات)، ثم وفاة أمه آمنة في رحلة العودة من المدينة، ثم رعاية جده عبد المطلب، ثم—بعد وفاته—كفالة عمه أبي طالب.

القرآن يذكر: ألم يجدك يتيمًا فآوى، فهو نص قرآني يؤكد رعاية الله له في سياق اليتم، لا كسرد تاريخي بكل الأسماء.""",
            """المرحلة دي فيها ألم حقيقي لكن بلا تهويل.\n\nالسيرة بتذكر إن أباه توفّى وهو صغير، وبعد كده أمه توفيت وهو في سن صغير راجعين من المدينة.\n\nوبعدين جده عبد المطلب تكفّله، ولما جده توفّى كفله عمه أبو طالب.\n\nسورة الضحى بتقول: ألم يجدك يتيمًا فآوى — يعني ربنا دبر له رعاية بعد اليتم.\n\nإحنا بنقول المعلومة في إطار السيرة المعتمدة، من غير حوارات متخيلة بين الشخصيات، ومن غير جزم بكل تفصيل فيه خلاف زمني.""",
        ),
        "chronology_notes": dual(
            """أعمار الوفيات وتسلسل الكفالة قد تختلف في بعض الروايات؛ الإطار العام: يتيم ثم كفالة العم ثابت في أصول السيرة.""",
            """في بعض التواريخ فيه خلاف؛ المشهور إنه يتيم ودخَل في رعاية أبي طالب بعد جده.""",
        ),
        "personalities": ["آمنة بنت وهب", "عبد المطلب", "أبو طالب"],
        "quran_refs": ["93:6", "93:7", "93:8"],
        "historical_background": dual(
            """اليتم في المجتمع الجاهلي كان يحتاج وصاية قبليّة قوية؛ كفالة أبي طالب وضعت النبي ﷺ في بيت له مكانة في قريش.""",
            """اليتيم في الجاهلية كان محتاج وصاية من العشيرة؛ أبو طالب أعطى النبي ﷺ حماية وبيتًا في قريش.""",
        ),
        "lessons_ar": [
            "اليتم لا يمنع العزة بعناية الله",
            "حسن الكفالة أثر اجتماعي عظيم",
            "الصدق في النقل عند اختلاف الروايات",
        ],
    },
    {
        "chapter_id": "birth_youth:ch:03",
        "order": 3,
        "title_ar": "شبابه ﷺ والأمانة قبل البعثة",
        "title_en": "Youth and trustworthiness before prophethood",
        "narrative": dual(
            """تذكر السيرة أن قريشًا أطلقت على محمد ﷺ قبل البعثة لقب الأمين؛ في مشاركته التجارية وبعض أعماله مع بني هاشم، دون أن يصبح ذلك بديلًا عن وحي الله لاحقًا.

لا يُجزم هنا بكل قصة تجارية مفردة إن كانت من روايات فيها اختلاف؛ المهم الإطار: سمعة الصدق والأمانة قبل البعثة، وهي ممهّد لفهم ثقة قومه فيه لاحقًا في بعض المواقف.""",
            """في شبابه قبل الوحي، النبي ﷺ اتعرف عليه أهل مكة بصفة مهمة.\n\nالسيرة بتسمي ده «الأمين» — يعني اللي يُؤتمن على الأمانات والمعاملات.\n\nده مش معناه إنه كان نبيًا بالمعنى الرسالي؛ الوحي لسه مجاش.\n\nلكن ده بيوضّح إن شخصيته كانت معروفة بالصدق قبل الدعوة.\n\nمش هنحكي حوارات تجارية متخيلة أو مشاهد دراما؛ اللي يهمنا الإطار اللي العلماء بيستدلوا بيه لفهم ثقة الناس فيه.\n\nأي قصة فرعية فيها خلاف، بنقول: محتاجة مراجعة، ومش بنقدّمها كحقيقة قطعية.""",
        ),
        "chronology_notes": dual(
            """لقب الأمين مرتبط بمرحلة ما قبل البعثة؛ تفاصيل كل موقف تجاري تُراجع من سند الرواية.""",
            """لقب الأمين قبل البعثة، وتفاصيل المواقف التجارية تُراجع من المصادر.""",
        ),
        "personalities": ["النبي محمد ﷺ", "خديجة رضي الله عنها (في روايات التجارة — مراجعة)"],
        "quran_refs": ["26:214", "68:4"],
        "historical_background": dual(
            """التجارة طريق مكة المعروف، وسمة الأمانة كانت قيمة مرغوبة في المعاملات القبلية.""",
            """مكة كانت مدينة تجارة، والأمانة صفة مطلوبة في السوق.""",
        ),
        "lessons_ar": [
            "تزكية النفس خطوة تمهيدية لفهم الدعوة",
            "الأمانة أساس قبول الكلمة",
            "لا نحرّف السيرة إلى خيال",
        ],
    },
]


def patch_birth_youth_chapters(raw: dict) -> int:
    by_id = {b["chapter_id"]: b for b in BIRTH_YOUTH}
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


def patch_birth_youth_period(periods: dict) -> None:
    for item in periods["items"]:
        if item.get("period_id") != "birth_youth":
            continue
        item["status"] = "validation_required"
        item["version"] = "0.4.0-draft-quality"
        item["summary"] = dual(
            """تغطي هذه الفترة ولادة النبي ﷺ في مكة، تربيته المبكرة، اليتم ورعاية جده ثم عمه أبي طالب، وشبابه المعروف بالأمانة قبل البعثة—بإطار السيرة المعتمدة وضبط الخلاف.""",
            """في الفترة دي بنتكلم عن ولادة النبي ﷺ في مكة، طفولته، اليتم بعد وفاة أمه، رعاية جده وعمه أبي طالب، وشبابه اللي اتعرف فيه بالأمانة.\n\nبنمشي على السيرة المعتمدة من غير خيال، وبنعلّم اللي فيه خلاف إنه يحتاج مراجعة.""",
        )


def main() -> None:
    idx_path = DRAFTS / "prophets" / "prophets_index_draft.json"
    ch_path = DRAFTS / "prophets" / "prophets_chapters_draft.json"
    seerah_ch_path = DRAFTS / "seerah" / "seerah_chapters_draft.json"
    seerah_per_path = DRAFTS / "seerah" / "seerah_periods_draft.json"

    idx = json.loads(idx_path.read_text(encoding="utf-8"))
    idx["items"] = [
        patch_profile(i) if i.get("prophet_id") == "ibrahim" else i for i in idx["items"]
    ]
    idx_path.write_text(json.dumps(idx, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    ch = json.loads(ch_path.read_text(encoding="utf-8"))
    new_ibrahim = ibrahim_chapter_records()
    ch["items"] = splice_prophet_chapters(ch["items"], "ibrahim", new_ibrahim)
    ch["_meta"]["count"] = len(ch["items"])
    ch["_meta"]["status"] = "validation_required"
    ch_path.write_text(json.dumps(ch, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    seerah_ch = json.loads(seerah_ch_path.read_text(encoding="utf-8"))
    seerah_n = patch_birth_youth_chapters(seerah_ch)
    seerah_ch_path.write_text(
        json.dumps(seerah_ch, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    seerah_per = json.loads(seerah_per_path.read_text(encoding="utf-8"))
    patch_birth_youth_period(seerah_per)
    seerah_per_path.write_text(
        json.dumps(seerah_per, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    report = {
        "ok": True,
        "prophet": "ibrahim",
        "ibrahim_chapters": len(new_ibrahim),
        "total_prophet_chapters": len(ch["items"]),
        "seerah_birth_youth_chapters": seerah_n,
        "status": "validation_required",
    }
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()