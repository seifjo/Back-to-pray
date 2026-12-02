#!/usr/bin/env python3
"""Rewrite short Juz Amma surah overviews/sections into Egyptian teaching prose.

Batch 1 after benchmarks: Ikhlas, Falaq, Nas, Kawthar, Asr, Quraysh.
Keeps draft status non-published. Quran/Mukhtasar-anchored; no invented asbab.
"""
from __future__ import annotations

import json
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts" / "surah"
REPORT = REPO / "content_production" / "reports" / "quality_batch_short_surahs.json"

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


# surah_id -> rewrite payload
BATCH = {
    112: {
        "slug": "al_ikhlas",
        "ayah_count": 4,
        "overview": {
            "name_explanation": dual(
                "سورة الإخلاص تُعرف بهذا الاسم لتركيزها على إخلاص التوحيد لله.",
                "سورة الإخلاص اسمها واضح من موضوعها: بتعلّمنا نوحّد ربنا توحيد صافي من غير شريك.",
            ),
            "main_theme": dual(
                "تقرير توحيد الله: أحد، الصمد، لم يلد ولم يولد، ولم يكن له كفوًا أحد.",
                "السورة بتتكلم عن إيه؟\n\nبتقول لنا بمنتهى الوضوح: الله واحد، وهو الصمد اللي كل الخلق محتاجينه، مفيش ولد ولا والد، ومفيش حد شبهه.\n\nوده أساس الإيمان كله.",
            ),
            "objectives": dual(
                "ترسيخ عقيدة التوحيد ونفي الشريك والمثيل.",
                "نثبت في قلبنا إن ربنا واحد، وننفي عنه أي شريك أو مثيل.",
            ),
        },
        "sections": [
            {
                "from": 1,
                "to": 2,
                "title_ar": "الله الأحد الصمد",
                "title_en": "Allah, the One, the Self-Sufficient",
                "body": dual(
                    "الآيتان تثبتان وحدانية الله وصمديته: هو الأحد الذي لا شريك له، والصمد الذي يُقصد في الحوائج.",
                    "خلينا نبدأ من أول السورة.\n\nربنا بيأمرنا إننا نقول: الله أحد. يعني واحد لا شريك له.\n\nوبعدين: الله الصمد. يعني اللي كل الخلق بيحتاجوه، وهو غني عن الجميع.\n\nالمعنى بسيط وعميق في نفس الوقت: التوحيد أول حاجة في الدين.",
                ),
            },
            {
                "from": 3,
                "to": 4,
                "title_ar": "نفي الولد والكفء",
                "title_en": "Negating offspring and equals",
                "body": dual(
                    "الآيتان تنفيان عن الله الولادة والمماثلة: لم يلد ولم يولد، ولم يكن له كفوًا أحد.",
                    "بعد إثبات الوحدانية، السورة بتنفي الأفكار الغلط عن ربنا.\n\nمفيش ولد، ومفيش والد، ومفيش حد يساويه.\n\nوده بيعلّمنا ننزّه ربنا عن أي تشبيه بالخلق.",
                ),
            },
        ],
    },
    113: {
        "slug": "al_falaq",
        "ayah_count": 5,
        "overview": {
            "name_explanation": dual(
                "سورة الفلق تُستفتح بالاستعاذة برب الفلق، أي الصبح أو الشق الذي يخرج منه النور.",
                "سورة الفلق بتعلّمنا نستعيذ برب الفلق، يعني نطلب الحماية من ربنا اللي بيظهر الصبح والنور.",
            ),
            "main_theme": dual(
                "الاستعاذة بالله من شرور المخلوقات، ومن شر الغاسق إذا وقب، ومن النفاثات في العقد، ومن الحاسد إذا حسد.",
                "السورة بتتكلم عن إيه؟\n\nبتعلّمنا نطلب حماية ربنا من الشرور: شر المخلوقات، وشر الليل لما يجي بظلامه، وشر السحر، وشر الحسد.\n\nيعني المؤمن مش بيتجاهل الشر؛ بيلجأ لربنا منه.",
            ),
            "objectives": dual(
                "تعليم الالتجاء إلى الله عند مخاوف الشرور.",
                "نتعوّد نلجأ لربنا ونطلب حمايته من كل شر.",
            ),
        },
        "sections": [
            {
                "from": 1,
                "to": 3,
                "title_ar": "الاستعاذة من شر المخلوقات والغاسق",
                "title_en": "Refuge from creaturely harm and nightfall",
                "body": dual(
                    "يبدأ الخطاب بالأمر بالقول: أعوذ برب الفلق من شر ما خلق، ومن شر غاسق إذا وقب.",
                    "بنبدأ بطلب العوذ برب الفلق.\n\nيعني يا رب احمنا من شر اللي خلقته، ومن شر الليل لما يدخل بظلامه.\n\nالدرس: الحماية الحقيقية من عند ربنا.",
                ),
            },
            {
                "from": 4,
                "to": 5,
                "title_ar": "الاستعاذة من النفاثات والحسد",
                "title_en": "Refuge from sorcery and envy",
                "body": dual(
                    "ثم الاستعاذة من النفاثات في العقد ومن شر حاسد إذا حسد.",
                    "بعد كده بنستعيذ من شر السحر، ومن شر الحاسد لما يحسد.\n\nالمقصود إن المؤمن مايستهترش بالشرور دي، وفي نفس الوقت مايخافش خوف يوصله للوهم؛ بيحتمي بربنا ويعمل بالأسباب المشروعة.",
                ),
            },
        ],
    },
    114: {
        "slug": "an_nas",
        "ayah_count": 6,
        "overview": {
            "name_explanation": dual(
                "سورة الناس تختم المصحف بالاستعاذة برب الناس ملك الناس إله الناس.",
                "سورة الناس آخر سور المصحف، وبتعلّمنا نستعيذ برب الناس ملك الناس إله الناس.",
            ),
            "main_theme": dual(
                "الاستعاذة بالله من وسوسة الشيطان التي تمس القلوب، من الجنة والناس.",
                "السورة بتتكلم عن إيه؟\n\nبتعلّمنا نحتمي بربنا من وسوسة الشيطان اللي بتلمس الصدور.\n\nالوسوسة ممكن تيجي من شياطين الجن أو من شياطين الإنس، والمؤمن بيردها بالاستعاذة والذكر والوعي.",
            ),
            "objectives": dual(
                "تعميق مراقبة القلب والاستعاذة من الوسوسة.",
                "نخلي بالنا من وساوس القلوب، ونلجأ لربنا منها.",
            ),
        },
        "sections": [
            {
                "from": 1,
                "to": 3,
                "title_ar": "رب الناس ملك الناس إله الناس",
                "title_en": "Lord, King, and God of humankind",
                "body": dual(
                    "الاستعاذة مربوطة بثلاث صفات: الربوبية والملك والألوهية لبني آدم.",
                    "بنستعيذ برب الناس، ملك الناس، إله الناس.\n\nيعني اللي خلقنا ويملك أمرنا ونعبده وحده هو اللي نحتمي بيه.\n\nوده بيربط التوحيد بالحماية.",
                ),
            },
            {
                "from": 4,
                "to": 6,
                "title_ar": "من شر الوسواس الخناس",
                "title_en": "From the evil of the retreating whisperer",
                "body": dual(
                    "المستعاذ منه هو الوسواس الخناس الذي يوسوس في صدور الناس من الجنة والناس.",
                    "الشر هنا هو الوسواس الخناس: اللي بيوسوس وبعدين يخنس ويختفي.\n\nوبيوسوس في الصدور، من الجن ومن الناس.\n\nوده بيعلّمنا إن محاربة الوسوسة جزء من حياة المؤمن اليومية.",
                ),
            },
        ],
    },
    108: {
        "slug": "al_kawthar",
        "ayah_count": 3,
        "overview": {
            "name_explanation": dual(
                "سورة الكوثر تُسمى بما ذكره الله من العطاء: إنا أعطيناك الكوثر.",
                "سورة الكوثر اسمها من العطاء اللي ربنا ذكره للنبي ﷺ.",
            ),
            "main_theme": dual(
                "بيان فضل الله على نبيه بالعطاء، والأمر بالصلاة والنحر، وقطع دعوى الشانئ.",
                "السورة بتتكلم عن فضل ربنا على النبي ﷺ، وبتأمره بالصلاة والنحر شكرًا، وبتبيّن إن شانئه هو الأبتر.\n\nيعني النعمة تُقابَل بالشكر والعبادة، ومش بالانكسار قدام الشماتة.",
            ),
            "objectives": dual(
                "تعليم الشكر العملي عند النعم، وتثبيت النبي والمؤمنين.",
                "نشكر النعم بالطاعة، وما نخليش كلام الشماتة يهزّنا.",
            ),
        },
        "sections": [
            {
                "from": 1,
                "to": 3,
                "title_ar": "العطاء والشكر وقطع الشماتة",
                "title_en": "Gift, gratitude, and cutting off spite",
                "body": dual(
                    "الآيات تخبر عن عطاء الكوثر، ثم تأمر بالصلاة والنحر لرب الله، ثم تقرر أن مبغض النبي هو الأبتر.",
                    "خلينا نفهم السورة كلها مرة واحدة لأنها قصيرة.\n\nربنا بيذكّر نبيه إنه أعطاه الخير الكثير.\n\nوبعدين بيأمره يصلي وينحر شكرًا لربه.\n\nوبعدين بيطمّنه إن اللي بيشمّت فيه هو اللي مقطوع عن الخير.\n\nالدرس لينا: النعمة الكبيرة تُقابَل بشكر عملي، مش بكلام بس.",
                ),
            },
        ],
    },
    103: {
        "slug": "al_asr",
        "ayah_count": 3,
        "overview": {
            "name_explanation": dual(
                "سورة العصر تُفتتح بالقسم بالعصر، وتكثّف ميزان الخسارة والنجاة.",
                "سورة العصر قصيرة جدًا، لكن فيها ميزان واضح للخسارة والنجاة.",
            ),
            "main_theme": dual(
                "الإنسان في خسر إلا من آمن وعمل صالحًا وتواصى بالحق وتواصى بالصبر.",
                "السورة بتتكلم عن إيه؟\n\nبتقول إن الإنسان في خسارة، إلا اللي يجمع أربع حاجات: الإيمان، والعمل الصالح، والتواصي بالحق، والتواصي بالصبر.\n\nيعني النجاة مش شعور؛ النجاة طريق واضح.",
            ),
            "objectives": dual(
                "ضبط ميزان النجاح الأخروي على الإيمان والعمل والتواصي.",
                "نراجع نفسنا: هل إحنا ماشيين على طريق النجاة اللي السورة ذكرته؟",
            ),
        },
        "sections": [
            {
                "from": 1,
                "to": 3,
                "title_ar": "الخسارة والنجاة",
                "title_en": "Loss and salvation",
                "body": dual(
                    "بعد القسم بالعصر يأتي الحكم العام بالخسران، ثم الاستثناء بأركان النجاة الأربعة.",
                    "ربنا بيقسم بالعصر، وبعدين بيبيّن إن الإنسان في خسر.\n\nوبعدين الاستثناء المهم: إلا الذين آمنوا وعملوا الصالحات وتواصوا بالحق وتواصوا بالصبر.\n\nأربع كلمات بتلخّص حياة مستقيمة: إيمان، عمل، نصيحة بالحق، وصبر مع بعض.",
                ),
            },
        ],
    },
    106: {
        "slug": "quraysh",
        "ayah_count": 4,
        "overview": {
            "name_explanation": dual(
                "سورة قريش تخاطب قريشًا بنعم الأمن والرزق المرتبطة برحلة الشتاء والصيف.",
                "سورة قريش بتذكّر قريش بنعم الأمن والرزق اللي ربنا يسّرها لهم.",
            ),
            "main_theme": dual(
                "تذكير قريش بنعمة الإيلاف والأمن من الجوع والخوف، والأمر بعبادة رب البيت.",
                "السورة بتتكلم عن نعم ربنا على قريش في الرحلات والتجارة والأمن.\n\nوبعد التذكير بالنعمة بتيجي النتيجة المطلوبة: فليعبدوا رب هذا البيت.\n\nيعني النعمة تستحق الشكر بالعبادة.",
            ),
            "objectives": dual(
                "ربط النعم بالعبادة، وفهم الخلفية المكية لنسب النبي ﷺ.",
                "نفهم إن الأمن والرزق نعمة، وشكرها عبادة رب البيت.",
            ),
        },
        "sections": [
            {
                "from": 1,
                "to": 4,
                "title_ar": "إيلاف قريش وعبادة رب البيت",
                "title_en": "Quraysh's security and worship of the Lord of the House",
                "body": dual(
                    "السورة تذكّر بإيلاف قريش في الرحلتين، ثم تأمر بعبادة رب البيت الذي أطعمهم من جوع وآمنهم من خوف.",
                    "السورة بتذكّر قريش بنعمة تيسير الرحلات والتجارة.\n\nوبعدين بتأمرهم يعبدوا رب البيت الحرام، اللي أطعمهم من جوع وآمنهم من خوف.\n\nوده خلفية مهمة لفهم مكة قبل البعثة: مجتمع عنده نعم، ومطلوب منه التوحيد والشكر.",
                ),
            },
        ],
    },
}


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


def main() -> None:
    results = [rewrite_one(sid, payload) for sid, payload in BATCH.items()]
    report = {
        "ok": True,
        "rewritten_surahs": results,
        "count": len(results),
        "status": "validation_required",
        "scholarly_approval": "none",
    }
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
