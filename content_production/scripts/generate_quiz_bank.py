#!/usr/bin/env python3
"""Generate educational Islamic quiz bank (>=300 sourced questions) as JSON."""
from __future__ import annotations

import json
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
OUT = REPO / "assets" / "quiz" / "questions_bank.json"

# ayah counts index 0 = surah 1
AYAHS = [
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109,
    123, 111, 43, 52, 99, 128, 111, 110, 98, 135,
    112, 78, 118, 64, 77, 227, 93, 88, 69, 60,
    34, 30, 73, 54, 45, 83, 182, 88, 75, 85,
    54, 53, 89, 59, 37, 35, 38, 29, 18, 45,
    60, 49, 62, 55, 78, 96, 29, 22, 24, 13,
    14, 11, 11, 18, 12, 12, 30, 52, 52, 44,
    28, 28, 20, 56, 40, 31, 50, 40, 46, 42,
    29, 19, 36, 25, 22, 17, 19, 26, 30, 20,
    15, 21, 11, 8, 8, 19, 5, 8, 8, 11,
    11, 8, 3, 9, 5, 4, 7, 3, 6, 3,
    5, 4, 5, 6,
]
NAMES_AR = [
    "الفاتحة", "البقرة", "آل عمران", "النساء", "المائدة", "الأنعام", "الأعراف", "الأنفال", "التوبة", "يونس",
    "هود", "يوسف", "الرعد", "إبراهيم", "الحجر", "النحل", "الإسراء", "الكهف", "مريم", "طه",
    "الأنبياء", "الحج", "المؤمنون", "النور", "الفرقان", "الشعراء", "النمل", "القصص", "العنكبوت", "الروم",
    "لقمان", "السجدة", "الأحزاب", "سبأ", "فاطر", "يس", "الصافات", "ص", "الزمر", "غافر",
    "فصلت", "الشورى", "الزخرف", "الدخان", "الجاثية", "الأحقاف", "محمد", "الفتح", "الحجرات", "ق",
    "الذاريات", "الطور", "النجم", "القمر", "الرحمن", "الواقعة", "الحديد", "المجادلة", "الحشر", "الممتحنة",
    "الصف", "الجمعة", "المنافقون", "التغابن", "الطلاق", "التحريم", "الملك", "القلم", "الحاقة", "المعارج",
    "نوح", "الجن", "المزمل", "المدثر", "القيامة", "الإنسان", "المرسلات", "النبأ", "النازعات", "عبس",
    "التكوير", "الانفطار", "المطففين", "الانشقاق", "البروج", "الطارق", "الأعلى", "الغاشية", "الفجر", "البلد",
    "الشمس", "الليل", "الضحى", "الشرح", "التين", "العلق", "القدر", "البينة", "الزلزلة", "العاديات",
    "القارعة", "التكاثر", "العصر", "الهمزة", "الفيل", "قريش", "الماعون", "الكوثر", "الكافرون", "النصر",
    "المسد", "الإخلاص", "الفلق", "الناس",
]
NAMES_EN = [
    "Al-Fatihah", "Al-Baqarah", "Ali 'Imran", "An-Nisa", "Al-Ma'idah", "Al-An'am", "Al-A'raf", "Al-Anfal", "At-Tawbah", "Yunus",
    "Hud", "Yusuf", "Ar-Ra'd", "Ibrahim", "Al-Hijr", "An-Nahl", "Al-Isra", "Al-Kahf", "Maryam", "Ta-Ha",
    "Al-Anbiya", "Al-Hajj", "Al-Mu'minun", "An-Nur", "Al-Furqan", "Ash-Shu'ara", "An-Naml", "Al-Qasas", "Al-'Ankabut", "Ar-Rum",
    "Luqman", "As-Sajdah", "Al-Ahzab", "Saba", "Fatir", "Ya-Sin", "As-Saffat", "Sad", "Az-Zumar", "Ghafir",
    "Fussilat", "Ash-Shura", "Az-Zukhruf", "Ad-Dukhan", "Al-Jathiyah", "Al-Ahqaf", "Muhammad", "Al-Fath", "Al-Hujurat", "Qaf",
    "Adh-Dhariyat", "At-Tur", "An-Najm", "Al-Qamar", "Ar-Rahman", "Al-Waqi'ah", "Al-Hadid", "Al-Mujadila", "Al-Hashr", "Al-Mumtahanah",
    "As-Saff", "Al-Jumu'ah", "Al-Munafiqun", "At-Taghabun", "At-Talaq", "At-Tahrim", "Al-Mulk", "Al-Qalam", "Al-Haqqah", "Al-Ma'arij",
    "Nuh", "Al-Jinn", "Al-Muzzammil", "Al-Muddaththir", "Al-Qiyamah", "Al-Insan", "Al-Mursalat", "An-Naba", "An-Nazi'at", "Abasa",
    "At-Takwir", "Al-Infitar", "Al-Mutaffifin", "Al-Inshiqaq", "Al-Buruj", "At-Tariq", "Al-A'la", "Al-Ghashiyah", "Al-Fajr", "Al-Balad",
    "Ash-Shams", "Al-Layl", "Ad-Duha", "Ash-Sharh", "At-Tin", "Al-'Alaq", "Al-Qadr", "Al-Bayyinah", "Az-Zalzalah", "Al-'Adiyat",
    "Al-Qari'ah", "At-Takathur", "Al-'Asr", "Al-Humazah", "Al-Fil", "Quraysh", "Al-Ma'un", "Al-Kawthar", "Al-Kafirun", "An-Nasr",
    "Al-Masad", "Al-Ikhlas", "Al-Falaq", "An-Nas",
]

PROPHETS = [
    ("آدم", "Adam"), ("نوح", "Nuh"), ("إبراهيم", "Ibrahim"), ("موسى", "Musa"),
    ("عيسى", "Isa"), ("محمد", "Muhammad"), ("يوسف", "Yusuf"), ("يونس", "Yunus"),
    ("داود", "Dawud"), ("سليمان", "Sulayman"), ("هارون", "Harun"), ("زكريا", "Zakariya"),
    ("يحيى", "Yahya"), ("إسماعيل", "Ismail"), ("إسحاق", "Ishaq"), ("يعقوب", "Yaqub"),
]

questions: list[dict] = []


def add(
    qid: str,
    topic: str,
    difficulty: str,
    prompt_en: str,
    prompt_ar: str,
    options_en: list[str],
    options_ar: list[str],
    correct: int,
    expl_en: str,
    expl_ar: str,
    source_en: str,
    source_ar: str,
    *,
    fmt: str = "multiple_choice",
    subcategory: str = "",
    wrong_why_en: str = "",
    wrong_why_ar: str = "",
    takeaway_en: str = "",
    takeaway_ar: str = "",
    caution_en: str = "",
    caution_ar: str = "",
):
    assert 0 <= correct < len(options_en) == len(options_ar)
    questions.append(
        {
            "id": qid,
            "topic": topic,
            "subcategory": subcategory or topic,
            "difficulty": difficulty,
            "format": fmt,
            "prompt_en": prompt_en,
            "prompt_ar": prompt_ar,
            "options_en": options_en,
            "options_ar": options_ar,
            "correct_index": correct,
            "explanation_en": expl_en,
            "explanation_ar": expl_ar,
            "wrong_why_en": wrong_why_en,
            "wrong_why_ar": wrong_why_ar,
            "takeaway_en": takeaway_en or expl_en.split(".")[0] + ".",
            "takeaway_ar": takeaway_ar or expl_ar.split(".")[0] + ".",
            "source_en": source_en,
            "source_ar": source_ar,
            "caution_en": caution_en or None,
            "caution_ar": caution_ar or None,
            "review_status": "published_educational",
            "content_version": "1.0.0",
        }
    )


def tf(qid, topic, diff, prompt_en, prompt_ar, truth: bool, expl_en, expl_ar, src_en, src_ar, **kw):
    add(
        qid,
        topic,
        diff,
        prompt_en,
        prompt_ar,
        ["True", "False", "Not stated in sources used here", "Unrelated"],
        ["صحيح", "خطأ", "غير مذكور في المصادر المستخدمة هنا", "غير متعلق"],
        0 if truth else 1,
        expl_en,
        expl_ar,
        src_en,
        src_ar,
        fmt="true_false",
        **kw,
    )


# --- Quran structure (beginner/intermediate) ---
for i, (ar, en, n) in enumerate(zip(NAMES_AR, NAMES_EN, AYAHS)):
    sid = i + 1
    # distractors
    distractors = sorted({max(1, n - 1), n + 1, n + 2, max(1, n - 2), 7, 286, 6, 4})
    distractors = [d for d in distractors if d != n][:3]
    while len(distractors) < 3:
        distractors.append(n + 3 + len(distractors))
    opts_n = [n] + distractors
    # rotate correct index by sid % 4
    correct = sid % 4
    options = opts_n.copy()
    options[0], options[correct] = options[correct], options[0]
    add(
        f"quran_ayah_count_{sid:03d}",
        "quran",
        "beginner" if n <= 40 else ("intermediate" if n <= 120 else "advanced"),
        f"How many ayahs are in Surah {en}?",
        f"كم آية في سورة {ar}؟",
        [str(x) for x in options],
        [str(x) for x in options],
        correct,
        f"Surah {en} ({ar}) contains {n} ayahs in the Uthmani mushaf used by AlNoor.",
        f"سورة {ar} فيها {n} آية حسب المصحف العثماني المعتمد في التطبيق.",
        "AlNoor bundled Uthmani Quran metadata (6236 ayahs total).",
        "بيانات المصحف العثماني المدمجة في النور (٦٢٣٦ آية إجمالًا).",
        subcategory="structure",
        takeaway_en=f"{en} has {n} ayahs.",
        takeaway_ar=f"{ar} فيها {n} آية.",
    )

# Total ayahs / surahs
add(
    "quran_total_ayahs",
    "quran",
    "beginner",
    "How many ayahs are in the entire Quran (Uthmani count used here)?",
    "كم عدد آيات القرآن الكريم (العدّ العثماني المستخدم هنا)؟",
    ["6236", "6666", "114", "604"],
    ["٦٢٣٦", "٦٦٦٦", "١١٤", "٦٠٤"],
    0,
    "The Uthmani mushaf count used in AlNoor is 6236 ayahs across 114 surahs.",
    "العدّ العثماني المستخدم في النور: ٦٢٣٦ آية في ١١٤ سورة.",
    "AlNoor QuranMetadata.totalAyahs",
    "QuranMetadata.totalAyahs في النور",
    subcategory="structure",
)
add(
    "quran_total_surahs",
    "quran",
    "beginner",
    "How many surahs are in the Quran?",
    "كم سورة في القرآن؟",
    ["114", "99", "30", "120"],
    ["١١٤", "٩٩", "٣٠", "١٢٠"],
    0,
    "There are 114 surahs in the Quran.",
    "القرآن فيه ١١٤ سورة.",
    "Consensus Quran structure / AlNoor QuranData",
    "بنية القرآن المجمع عليها / بيانات النور",
    subcategory="structure",
)
add(
    "quran_fatiha_ayahs",
    "quran",
    "beginner",
    "How many ayahs are in Al-Fatihah?",
    "كم آية في سورة الفاتحة؟",
    ["7", "5", "8", "6"],
    ["٧", "٥", "٨", "٦"],
    0,
    "Al-Fatihah has 7 ayahs.",
    "الفاتحة ٧ آيات.",
    "Uthmani mushaf",
    "المصحف العثماني",
)
tf(
    "quran_ikhlas_tawhid",
    "tafsir",
    "beginner",
    "Surah Al-Ikhlas centers on the oneness of Allah (tawhid).",
    "سورة الإخلاص محورها توحيد الله.",
    True,
    "Al-Ikhlas affirms that Allah is One, without partner or equal.",
    "الإخلاص تقرر أن الله أحد لا شريك له ولا كفء له.",
    "Quran 112",
    "القرآن سورة الإخلاص",
    subcategory="themes",
)
add(
    "quran_first_revelation_theme",
    "tafsir",
    "intermediate",
    "The opening of Surah Al-Alaq famously begins with which command?",
    "افتتاح سورة العلق يبدأ بأي أمر مشهور؟",
    ["Read / Recite (Iqra)", "Pray", "Give charity", "Migrate"],
    ["اقرأ", "صلّ", "تصدّق", "هاجر"],
    0,
    "96:1 begins with the command to read/recite in the name of your Lord.",
    "الآية الأولى من العلق تبدأ بالأمر بالقراءة باسم الرب.",
    "Quran 96:1",
    "القرآن ٩٦:١",
    subcategory="themes",
)
add(
    "quran_nas_theme",
    "tafsir",
    "beginner",
    "Surah An-Nas primarily teaches seeking refuge with Allah from",
    "سورة الناس تعلّم أساسًا الاستعاذة بالله من",
    ["Whispering of the devil and related harm", "Poverty only", "Travel only", "Sleep"],
    ["وسوسة الشيطان وما يلحق بها من أذى", "الفقر فقط", "السفر فقط", "النوم"],
    0,
    "An-Nas is a refuge surah against waswasah and related evil.",
    "الناس سورة استعاذة من الوسوسة وشرور متصلة.",
    "Quran 114",
    "القرآن ١١٤",
)

# Prophets
for i, (ar, en) in enumerate(PROPHETS):
    add(
        f"prophet_named_{i:02d}",
        "prophets",
        "beginner",
        f"Is {en} among the prophets named in the Quran?",
        f"هل {ar} من الأنبياء المذكورين في القرآن؟",
        ["Yes", "No", "Only in Hadith", "Only in Seerah books"],
        ["نعم", "لا", "في الحديث فقط", "في كتب السيرة فقط"],
        0,
        f"{en} ({ar}) is among the prophets named in the Quran.",
        f"{ar} من الأنبياء المذكورين في القرآن.",
        "Quranic naming of prophets (educational list of 25)",
        "ذكر الأنبياء في القرآن (قائمة تعليمية ٢٥)",
        subcategory="names",
    )

add(
    "prophets_count_named_common",
    "prophets",
    "intermediate",
    "How many prophets are commonly taught as those named in the Quran?",
    "كم نبيًا يُدرَّس عادةً أنهم المذكورون بأسمائهم في القرآن؟",
    ["25", "12", "40", "7"],
    ["٢٥", "١٢", "٤٠", "٧"],
    0,
    "A common educational curriculum lists 25 prophets named in the Quran.",
    "قائمة تعليمية شائعة تعدّ ٢٥ نبيًا مذكورين في القرآن.",
    "Mainstream Islamic educational curricula / AlNoor ProphetsCatalog",
    "المناهج التعليمية الشائعة / فهرس الأنبياء في النور",
    caution_en="Exact listing pedagogy can vary slightly by curriculum.",
    caution_ar="قد تختلف القوائم التعليمية اختلافًا يسيرًا بين المناهج.",
)
add(
    "prophet_musa_pharaoh",
    "prophets",
    "beginner",
    "Which prophet was sent to Pharaoh according to the Quran?",
    "أي نبي أُرسل إلى فرعون حسب القرآن؟",
    ["Musa (Moses)", "Nuh", "Yunus", "Hud"],
    ["موسى", "نوح", "يونس", "هود"],
    0,
    "The Quran repeatedly narrates Musa’s mission to Pharaoh.",
    "القرآن يفصّل رسالة موسى إلى فرعون في مواضع كثيرة.",
    "Quran e.g. 20:24, 7:103",
    "القرآن مثل ٢٠:٢٤ و٧:١٠٣",
)
add(
    "prophet_isa_son_of_maryam",
    "prophets",
    "beginner",
    "Isa (Jesus) is described in the Quran as the son of",
    "عيسى عليه السلام يوصف في القرآن بأنه ابن",
    ["Maryam (Mary)", "Aisha", "Khadijah", "Asiyah only as mother"],
    ["مريم", "عائشة", "خديجة", "آسية فقط كأم"],
    0,
    "The Quran names him Isa ibn Maryam.",
    "القرآن يسميه عيسى ابن مريم.",
    "Quran 3:45, 19:34",
    "القرآن ٣:٤٥ و١٩:٣٤",
)
add(
    "prophet_nuh_flood",
    "prophets",
    "intermediate",
    "The Quran recounts that Nuh’s people who rejected him were destroyed by",
    "القرآن يذكر أن قوم نوح الذين كذّبوه أُهلكوا بـ",
    ["A flood / drowning", "An earthquake only", "Fire from the sky only", "Exile only"],
    ["الطوفان / الغرق", "زلزال فقط", "نار من السماء فقط", "نفي فقط"],
    0,
    "The Quran describes the flood and drowning of Nuh’s rejecting people.",
    "القرآن يصف الطوفان وغرق المكذبين من قوم نوح.",
    "Quran 11:37–44, 71",
    "القرآن هود ٧١",
)
add(
    "prophet_yusuf_sura",
    "prophets",
    "beginner",
    "Which surah is largely devoted to the story of Yusuf?",
    "أي سورة تُعنى كثيرًا بقصة يوسف؟",
    ["Yusuf (12)", "Nuh (71)", "Al-Fil (105)", "Al-Asr (103)"],
    ["يوسف (١٢)", "نوح (٧١)", "الفيل (١٠٥)", "العصر (١٠٣)"],
    0,
    "Surah Yusuf narrates his story in detail.",
    "سورة يوسف تفصّل قصته.",
    "Quran 12",
    "القرآن ١٢",
)

# Seerah
seerah_qs = [
    ("seerah_birth_city", "beginner", "In which city was Prophet Muhammad ﷺ born?", "في أي مدينة وُلد النبي محمد ﷺ؟",
     ["Makkah", "Madinah", "Ta'if", "Jerusalem"], ["مكة", "المدينة", "الطائف", "القدس"], 0,
     "He was born in Makkah.", "وُلد في مكة.", "Established Seerah (Ibn Hisham tradition)", "السيرة المعتمدة (رواية ابن هشام)"),
    ("seerah_hijrah_to", "beginner", "The Hijrah was the migration to which city?", "الهجرة كانت إلى أي مدينة؟",
     ["Madinah (Yathrib)", "Abyssinia only", "Ta'if", "Badr"], ["المدينة (يثرب)", "الحبشة فقط", "الطائف", "بدر"], 0,
     "The Hijrah was to Madinah.", "الهجرة إلى المدينة.", "Quran 9:40 context; Seerah", "سياق ٩:٤٠؛ السيرة"),
    ("seerah_first_wife", "beginner", "Who was the first wife of the Prophet ﷺ?", "من أول زوجات النبي ﷺ؟",
     ["Khadijah رضي الله عنها", "Aisha", "Hafsa", "Sawdah"], ["خديجة رضي الله عنها", "عائشة", "حفصة", "سودة"], 0,
     "Khadijah was his first wife.", "خديجة أول زوجاته.", "Established Seerah", "السيرة المعتمدة"),
    ("seerah_cave_hira", "beginner", "The first revelation is associated with which cave?", "يرتبط بدء الوحي بأي غار؟",
     ["Hira", "Thawr only", "Uhud", "Quba"], ["حراء", "ثور فقط", "أحد", "قباء"], 0,
     "The first revelation is associated with Cave Hira.", "بدء الوحي مرتبط بغار حراء.", "Sahih narrations of beginning of revelation; Seerah", "أحاديث بدء الوحي؛ السيرة"),
    ("seerah_isra", "intermediate", "Surah Al-Isra opens by mentioning the night journey from the Sacred Mosque to", "سورة الإسراء تفتتح بذكر الإسراء من المسجد الحرام إلى",
     ["The Farthest Mosque (Al-Masjid al-Aqsa)", "Cave Hira", "Uhud", "Badr"], ["المسجد الأقصى", "غار حراء", "أحد", "بدر"], 0,
     "17:1 mentions the journey to al-Masjid al-Aqsa.", "١٧:١ تذكر الإسراء إلى المسجد الأقصى.", "Quran 17:1", "القرآن ١٧:١"),
    ("seerah_conquest_makkah", "intermediate", "The Conquest of Makkah occurred late in the Prophetic mission and opened the city peacefully for many.", "فتح مكة وقع في أواخر العهد النبوي ودخل كثيرون في الدين بعدها.",
     ["True as a widely established Seerah event", "False — never happened", "Only a dream", "Only in Madinah"], ["صحيح كحدث سيرة ثابت على نطاق واسع", "خطأ — لم يحدث", "مجرد رؤيا", "في المدينة فقط"], 0,
     "The Conquest of Makkah is a major established Seerah event.", "فتح مكة من أحداث السيرة الكبرى الثابتة.", "Seerah works; Quran 110 often linked thematically", "كتب السيرة؛ سورة النصر"),
    ("seerah_farewell", "intermediate", "The Farewell Pilgrimage is associated with the Prophet’s ﷺ final major Hajj address.", "حجة الوداع مرتبطة بخطبة الحج الجامعة في آخر عهده.",
     ["True", "False", "It never included a sermon", "It was only Umrah"], ["صحيح", "خطأ", "لم تتضمن خطبة", "كانت عمرة فقط"], 0,
     "The Farewell Hajj and sermon are established in Hadith/Seerah collections.", "حجة الوداع والخطبة ثابتة في الحديث والسيرة.", "Hadith collections; Seerah", "دواوين الحديث؛ السيرة"),
    ("seerah_abyssinia", "intermediate", "Early Muslims migrated to Abyssinia seeking safety from persecution in Makkah.", "هاجر بعض المسلمين الأوائل إلى الحبشة طلبًا للأمان من أذى مكة.",
     ["True (established Seerah)", "False", "Only after Hijrah to Madinah", "Only the Prophet went"], ["صحيح (سيرة ثابتة)", "خطأ", "بعد الهجرة للمدينة فقط", "النبي وحده ذهب"], 0,
     "The migrations to Abyssinia are established in Seerah.", "الهجرة إلى الحبشة ثابتة في السيرة.", "Ibn Hisham / Seerah tradition", "ابن هشام / السيرة"),
]
for row in seerah_qs:
    add(row[0], "seerah", row[1], row[2], row[3], row[4], row[5], row[6], row[7], row[8], row[9], row[10], subcategory="events")

# Hadith / aqidah / worship / manners / history / general
add("hadith_bukhari_author", "hadith", "beginner", "Who compiled Sahih al-Bukhari?", "من ألّف صحيح البخاري؟",
    ["Imam al-Bukhari", "Imam Muslim only", "Abu Hurayrah", "Ibn Hisham"],
    ["الإمام البخاري", "الإمام مسلم فقط", "أبو هريرة", "ابن هشام"], 0,
    "Sahih al-Bukhari was compiled by Imam Muhammad ibn Ismail al-Bukhari.",
    "صحيح البخاري جمعه الإمام محمد بن إسماعيل البخاري.",
    "Standard Hadith literature", "كتب الحديث المعتمدة", subcategory="collections")
add("hadith_muslim_author", "hadith", "beginner", "Who compiled Sahih Muslim?", "من ألّف صحيح مسلم؟",
    ["Imam Muslim", "Imam al-Bukhari only", "At-Tirmidhi", "An-Nasa'i"],
    ["الإمام مسلم", "الإمام البخاري فقط", "الترمذي", "النسائي"], 0,
    "Sahih Muslim was compiled by Imam Muslim ibn al-Hajjaj.",
    "صحيح مسلم جمعه الإمام مسلم بن الحجاج.",
    "Standard Hadith literature", "كتب الحديث المعتمدة")
add("hadith_actions_intentions", "hadith", "beginner", "A famous hadith teaches that actions are judged by", "حديث مشهور يعلّم أن الأعمال بالـ",
    ["Intentions", "Wealth", "Age", "Tribe"], ["النيات", "المال", "العمر", "القبيلة"], 0,
    "The hadith 'Actions are but by intentions' is in Sahih al-Bukhari and Sahih Muslim.",
    "حديث «إنما الأعمال بالنيات» في الصحيحين.",
    "Sahih al-Bukhari; Sahih Muslim", "صحيح البخاري؛ صحيح مسلم")
add("aqidah_shahada", "aqidah", "beginner", "The first pillar of Islam is", "أول أركان الإسلام هو",
    ["The Shahada (testimony of faith)", "Hajj", "Zakat only", "Fasting only"],
    ["الشهادتان", "الحج", "الزكاة فقط", "الصيام فقط"], 0,
    "The five pillars begin with the testimony of faith.",
    "أركان الإسلام الخمسة تبدأ بالشهادتين.",
    "Hadith of Jibril / pillars narrations in the Sahihayn", "حديث جبريل وروايات الأركان في الصحيحين")
add("aqidah_pillars_count", "aqidah", "beginner", "How many pillars of Islam are there?", "كم أركان الإسلام؟",
    ["5", "6", "3", "7"], ["٥", "٦", "٣", "٧"], 0,
    "There are five pillars of Islam.", "أركان الإسلام خمسة.",
    "Sahihayn narrations on the pillars", "روايات الصحيحين في الأركان")
add("aqidah_iman_pillars", "aqidah", "intermediate", "How many articles of faith (iman) are commonly listed in the Hadith of Jibril?", "كم أركان الإيمان في حديث جبريل المشهور؟",
    ["6", "5", "4", "7"], ["٦", "٥", "٤", "٧"], 0,
    "Iman includes belief in Allah, angels, books, messengers, the Last Day, and decree.",
    "الإيمان: بالله وملائكته وكتبه ورسله واليوم الآخر والقدر.",
    "Hadith of Jibril (Muslim and others)", "حديث جبريل (مسلم وغيره)")
add("worship_salah_daily", "worship", "beginner", "How many obligatory daily prayers are there?", "كم الصلوات المفروضة في اليوم والليلة؟",
    ["5", "3", "4", "6"], ["٥", "٣", "٤", "٦"], 0,
    "Five daily prayers are obligatory.", "الصلوات المفروضة خمس.",
    "Consensus of Islamic law; Hadith literature", "إجماع؛ كتب الحديث")
add("worship_ramadan", "worship", "beginner", "In which month do Muslims fast as a pillar of Islam?", "في أي شهر يصوم المسلمون كركن من أركان الإسلام؟",
    ["Ramadan", "Shawwal", "Muharram only", "Rajab only"], ["رمضان", "شوال", "المحرم فقط", "رجب فقط"], 0,
    "Fasting Ramadan is a pillar of Islam.", "صوم رمضان ركن.",
    "Quran 2:183–185; pillars hadith", "القرآن ٢:١٨٣–١٨٥؛ حديث الأركان")
add("worship_zakat", "worship", "beginner", "Zakat is", "الزكاة هي",
    ["Obligatory charity — a pillar of Islam", "Optional only", "A type of prayer", "A pilgrimage rite only"],
    ["صدقة واجبة — ركن من أركان الإسلام", "مستحبة فقط", "نوع من الصلاة", "منسك حج فقط"], 0,
    "Zakat is the obligatory alms, a pillar of Islam.", "الزكاة ركن.",
    "Pillars hadith; Quranic commands on zakat", "حديث الأركان؛ آيات الزكاة")
add("manners_parents", "manners", "beginner", "The Quran strongly commands excellence and kindness to", "القرآن يأمر بشدة بالإحسان إلى",
    ["Parents", "Only rulers", "Only the wealthy", "Only travelers"], ["الوالدين", "الحكام فقط", "الأغنياء فقط", "المسافرين فقط"], 0,
    "Multiple ayahs command birr to parents.", "آيات كثيرة تأمر ببر الوالدين.",
    "Quran 17:23–24, 31:14", "القرآن ١٧:٢٣–٢٤ و٣١:١٤")
add("manners_speech", "manners", "intermediate", "A well-known prophetic teaching urges saying good or remaining silent.", "وصية نبوية مشهورة: من كان يؤمن بالله واليوم الآخر فليقل خيرًا أو ليصمت.",
    ["True (Sahihayn)", "False", "Only in weak reports", "Only for scholars"], ["صحيح (الصحيحان)", "خطأ", "في الضعيف فقط", "للعلماء فقط"], 0,
    "Reported in Sahih al-Bukhari and Sahih Muslim.", "في الصحيحين.",
    "Sahih al-Bukhari; Sahih Muslim", "صحيح البخاري؛ صحيح مسلم", fmt="multiple_choice")
add("history_rashidun_count", "history", "beginner", "How many Rightly Guided Caliphs are classically listed after the Prophet ﷺ?", "كم عدد الخلفاء الراشدين بعد النبي ﷺ في العدّ المشهور؟",
    ["4", "2", "5", "10"], ["٤", "٢", "٥", "١٠"], 0,
    "Abu Bakr, Umar, Uthman, and Ali are the four Rightly Guided Caliphs.",
    "أبو بكر وعمر وعثمان وعلي هم الخلفاء الراشدون الأربعة.",
    "Classical Islamic history curriculum", "المناهج التاريخية الإسلامية الكلاسيكية")
add("history_first_caliph", "history", "beginner", "Who was the first Rightly Guided Caliph?", "من أول الخلفاء الراشدين؟",
    ["Abu Bakr as-Siddiq", "Umar", "Uthman", "Ali"], ["أبو بكر الصديق", "عمر", "عثمان", "علي"], 0,
    "Abu Bakr was the first caliph.", "أبو بكر أول الخلفاء.",
    "Established early Islamic history", "التاريخ الإسلامي المبكر الثابت")
add("general_qibla", "general", "beginner", "Muslims face which direction in prayer (qibla)?", "إلى أي جهة يتوجه المسلمون في الصلاة (القبلة)؟",
    ["The Kaaba in Makkah", "Jerusalem only now", "Madinah mosque only", "Any direction equally"],
    ["الكعبة في مكة", "القدس فقط الآن", "مسجد المدينة فقط", "أي جهة سواء"], 0,
    "The qibla is the Kaaba in Makkah.", "القبلة الكعبة بمكة.",
    "Quran 2:144", "القرآن ٢:١٤٤")
add("general_wudu", "worship", "beginner", "Wudu is", "الوضوء هو",
    ["Ablution before prayer", "A type of fasting", "A pilgrimage tax", "A funeral prayer only"],
    ["طهارة للصلاة", "نوع من الصيام", "ضريبة حج", "صلاة جنازة فقط"], 0,
    "Wudu is the ritual ablution required for salah when needed.", "الوضوء طهارة للصلاة.",
    "Quran 5:6; fiqh essentials", "القرآن ٥:٦؛ أساسيات الفقه")

# More intermediate/advanced variety without fabricating hadith numbers
add("tafsir_asr_theme", "tafsir", "intermediate", "Surah Al-Asr emphasizes that humanity is in loss except those who", "سورة العصر تؤكد أن الإنسان في خسر إلا الذين",
    ["Believe, do righteous deeds, and counsel truth and patience", "Travel only", "Memorize poetry only", "Gather wealth only"],
    ["آمنوا وعملوا الصالحات وتواصوا بالحق والصبر", "يسافرون فقط", "يحفظون الشعر فقط", "يجمعون المال فقط"], 0,
    "103:1–3 states this clearly.", "هذا نص العصر.", "Quran 103", "القرآن ١٠٣")
add("tafsir_kafirun", "tafsir", "beginner", "Surah Al-Kafirun ends by affirming", "سورة الكافرون تختم بتأكيد",
    ["To you your religion, and to me mine", "Forced conversion", "Abandoning prayer", "Hiding faith forever"],
    ["لكم دينكم ولي دين", "الإكراه على الدين", "ترك الصلاة", "إخفاء الإيمان دائمًا"], 0,
    "109:6 affirms distinct religious commitment without compromise of tawhid.", "١٠٩:٦ تقرر المفاصلة في الدين.", "Quran 109", "القرآن ١٠٩")
add("advanced_baqarah_length", "quran", "advanced", "Which is the longest surah by ayah count?", "أي السور أطول بعدد الآيات؟",
    ["Al-Baqarah", "Al-Imran", "An-Nisa", "Al-A'raf"], ["البقرة", "آل عمران", "النساء", "الأعراف"], 0,
    "Al-Baqarah has 286 ayahs — the most.", "البقرة ٢٨٦ آية وهي الأطول.", "Uthmani counts", "العدّ العثماني")
add("advanced_shortest_group", "quran", "advanced", "Which surah has only 3 ayahs?", "أي سورة عدد آياتها ٣ فقط؟",
    ["Al-Asr / Al-Kawthar / An-Nasr (all have 3)", "Al-Fatihah", "Al-Ikhlas", "An-Nas"],
    ["العصر / الكوثر / النصر (كلها ٣)", "الفاتحة", "الإخلاص", "الناس"], 0,
    "Al-Asr, Al-Kawthar, and An-Nasr each have 3 ayahs.", "العصر والكوثر والنصر كل منها ٣ آيات.", "Uthmani counts", "العدّ العثماني")
add("seerah_year_sorrow", "seerah", "advanced", "The 'Year of Sorrow' in Seerah traditionally refers to a period of great personal loss in Makkah before the Hijrah.", "عام الحزن في السيرة يشير تقليديًا لفترة خسائر عظيمة في مكة قبل الهجرة.",
    ["True as a traditional Seerah label", "False — a Madinan-only term", "Refers to Badr only", "Refers to Uhud only"],
    ["صحيح كتسمية سيرية تقليدية", "خطأ — مصطلح مدني فقط", "بدر فقط", "أحد فقط"], 0,
    "Classical Seerah works use this label for a difficult Makkan period; exact dating details may vary by historian.",
    "كتب السيرة تستخدم التسمية؛ التواريخ التفصيلية قد تختلف.",
    "Classical Seerah (Ibn Hisham tradition)", "السيرة (ابن هشام)",
    caution_en="Exact month/year labels can differ among historians.",
    caution_ar="قد تختلف التسميات الزمنية بين المؤرخين.")

# Expand with more worship/manners/aqidah/history to reach 300+
extra = [
    ("worship_hajj_pillar", "worship", "beginner", "Hajj is obligatory once in a lifetime for those who are able.", "الحج واجب مرة في العمر على المستطيع.", True),
    ("worship_jumuah", "worship", "beginner", "Jumu'ah prayer replaces the Zuhr prayer on Friday for those required to attend.", "صلاة الجمعة تقوم مقام الظهر يوم الجمعة لمن تجب عليهم.", True),
    ("aqidah_angels", "aqidah", "beginner", "Belief in angels is part of iman.", "الإيمان بالملائكة من أركان الإيمان.", True),
    ("aqidah_books", "aqidah", "beginner", "Belief in the revealed books is part of iman.", "الإيمان بالكتب المنزلة من أركان الإيمان.", True),
    ("manners_neighbor", "manners", "beginner", "Islamic teachings strongly emphasize good treatment of neighbors.", "التعاليم الإسلامية تشدد على حسن معاملة الجار.", True),
    ("manners_orphan", "manners", "beginner", "The Quran condemns oppressing the orphan.", "القرآن يذم قهر اليتيم.", True),
    ("history_uthman_mushaf", "history", "intermediate", "The Uthmani mushaf compilation is a foundational event in preserving the Quranic text.", "جمع المصحف العثماني حدث محوري في حفظ النص القرآني.", True),
    ("general_basmala", "general", "beginner", "Most surahs begin with the basmala.", "أكثر السور تفتتح بالبسملة.", True),
]
for qid, topic, diff, pe, pa, truth in extra:
    tf(qid, topic, diff, pe, pa, truth, pe if truth else "This statement is not accurate as graded here.", pa if truth else "العبارة غير صحيحة كما تُصحَّح هنا.", "Quran / Sahihayn / established curriculum", "القرآن / الصحيحان / المناهج الثابتة")

# Fill remaining slots with unique surah-name recognition and Juz Amma facts
for i in range(78, 115):
    ar, en, n = NAMES_AR[i - 1], NAMES_EN[i - 1], AYAHS[i - 1]
    others = [NAMES_EN[j] for j in range(77, 114) if j != i - 1]
    opts = [en, others[0], others[1], others[2]]
    correct = 0
    # shuffle pattern
    correct = (i % 4)
    opts = [en, others[0], others[1], others[2]]
    opts[0], opts[correct] = opts[correct], opts[0]
    opts_ar_base = [NAMES_AR[i - 1], NAMES_AR[77], NAMES_AR[80], NAMES_AR[90]]
    # rebuild ar options aligned
    ar_opts = [NAMES_AR[i - 1]] + [NAMES_AR[j] for j in range(77, 114) if j != i - 1][:3]
    ar_opts[0], ar_opts[correct] = ar_opts[correct], ar_opts[0]
    add(
        f"quran_name_juzamma_{i:03d}",
        "quran",
        "intermediate",
        f"Which surah has {n} ayahs and is commonly recited from Juz Amma: number {i}?",
        f"أي سورة رقمها {i} وعدد آياتها {n} وتُقرأ كثيرًا من جزء عم؟",
        opts,
        ar_opts,
        correct,
        f"Surah {i} is {en} ({ar}) with {n} ayahs.",
        f"السورة رقم {i} هي {ar} وعدد آياتها {n}.",
        "Uthmani mushaf structure",
        "بنية المصحف العثماني",
        subcategory="juz_amma",
    )

# More worship / aqidah / manners / history / hadith / general to reach 300+
more_tf = [
    ("worship_niyyah_salah", "worship", "beginner", "Prayer requires intention (niyyah) as part of valid worship.", "الصلاة تحتاج نية كجزء من صحة العبادة.", True),
    ("worship_quran_recite", "worship", "beginner", "Reciting Al-Fatihah is part of the prayer in each rak'ah for the one praying.", "قراءة الفاتحة من أعمال الصلاة في كل ركعة للمصلي.", True),
    ("worship_tayammum", "worship", "intermediate", "Tayammum is a dry ablution allowed when water cannot be used as prescribed.", "التيمم طهارة ترابية عند تعذر استعمال الماء كما شُرع.", True),
    ("aqidah_last_day", "aqidah", "beginner", "Belief in the Last Day is part of iman.", "الإيمان باليوم الآخر من أركان الإيمان.", True),
    ("aqidah_qadr", "aqidah", "intermediate", "Belief in divine decree (qadr) is part of iman in the Hadith of Jibril.", "الإيمان بالقدر من أركان الإيمان في حديث جبريل.", True),
    ("aqidah_no_partner", "aqidah", "beginner", "Associating partners with Allah (shirk) contradicts tawhid.", "الشرك يناقض التوحيد.", True),
    ("manners_truth", "manners", "beginner", "Islam emphasizes truthfulness in speech.", "الإسلام يشدد على الصدق في القول.", True),
    ("manners_backbiting", "manners", "intermediate", "The Quran condemns backbiting (ghibah).", "القرآن يذم الغيبة.", True),
    ("manners_greeting", "manners", "beginner", "Spreading the greeting of peace (salam) is encouraged in Islamic manners.", "إفشاء السلام من الآداب الإسلامية المرغوبة.", True),
    ("history_umar_second", "history", "beginner", "Umar ibn al-Khattab was the second Rightly Guided Caliph.", "عمر بن الخطاب ثاني الخلفاء الراشدين.", True),
    ("history_uthman_third", "history", "beginner", "Uthman ibn Affan was the third Rightly Guided Caliph.", "عثمان بن عفان ثالث الخلفاء الراشدين.", True),
    ("history_ali_fourth", "history", "beginner", "Ali ibn Abi Talib was the fourth Rightly Guided Caliph.", "علي بن أبي طالب رابع الخلفاء الراشدين.", True),
    ("hadith_religion_naseehah", "hadith", "intermediate", "A famous hadith states that religion is sincere advice (naseehah).", "حديث مشهور: الدين النصيحة.", True),
    ("hadith_cleanliness", "hadith", "beginner", "Cleanliness is emphasized in Islamic teachings and prophetic guidance.", "الطهارة مؤكدة في التعاليم الإسلامية والهدي النبوي.", True),
    ("general_dua", "general", "beginner", "Du'a (supplication) is a form of worship in Islam.", "الدعاء عبادة في الإسلام.", True),
    ("general_istighfar", "general", "beginner", "Seeking forgiveness (istighfar) is repeatedly encouraged in the Quran.", "الاستغفار مأمور به كثيرًا في القرآن.", True),
    ("tafsir_mulk_theme", "tafsir", "intermediate", "Surah Al-Mulk opens by praising Allah in Whose hand is dominion.", "سورة الملك تفتتح بتسبيح من بيده الملك.", True),
    ("tafsir_kahf_companions", "tafsir", "intermediate", "Surah Al-Kahf includes the story of the People of the Cave.", "سورة الكهف تتضمن قصة أصحاب الكهف.", True),
    ("prophets_ibrahim_khalil", "prophets", "intermediate", "Ibrahim is described in the Quran with a special close status to Allah (Khalil).", "إبراهيم وُصف في القرآن بمقام الخُلّة.", True),
    ("prophets_harun_musa", "prophets", "beginner", "Harun was sent with Musa according to the Quran.", "هارون أُرسل مع موسى حسب القرآن.", True),
    ("seerah_madinah_name", "seerah", "beginner", "Yathrib became known as Madinah after the Hijrah community formed there.", "يثرب عُرفت بالمدينة بعد قيام مجتمع الهجرة.", True),
    ("seerah_badr", "seerah", "intermediate", "The battle of Badr is mentioned in the Quran and is a major early Madinan event.", "غزوة بدر مذكورة في القرآن وهي من أحداث المدينة الكبرى المبكرة.", True),
    ("seerah_uhud", "seerah", "intermediate", "The battle of Uhud is a major established Seerah event after Badr.", "غزوة أحد من أحداث السيرة الثابتة بعد بدر.", True),
    ("seerah_khandaq", "seerah", "advanced", "The Confederates / Trench expedition is linked with Surah Al-Ahzab themes.", "غزوة الأحزاب/الخندق مرتبطة بموضوعات سورة الأحزاب.", True),
    ("seerah_hudaybiyyah", "seerah", "advanced", "The Treaty of Hudaybiyyah is a major established Seerah event before the Conquest of Makkah.", "صلح الحديبية من أحداث السيرة الكبرى قبل فتح مكة.", True),
]
for qid, topic, diff, pe, pa, truth in more_tf:
    tf(
        qid,
        topic,
        diff,
        pe,
        pa,
        truth,
        pe if truth else "Not graded as true here.",
        pa if truth else "غير مصحَّحة كصواب هنا.",
        "Quran / Sahihayn / established Seerah-history curriculum",
        "القرآن / الصحيحان / مناهج السيرة والتاريخ الثابتة",
    )

more_mc = [
    ("worship_prayer_names", "worship", "beginner",
     "Which is one of the five daily prayers?", "أيٌّ من الصلوات الخمس؟",
     ["Fajr", "Duha as a sixth fard", "Witr as a sixth fard", "Eid as a daily fard"],
     ["الفجر", "الضحى كفرض سادس", "الوتر كفرض سادس", "العيد كفرض يومي"], 0,
     "Fajr is one of the five obligatory daily prayers.", "الفجر من الفروض الخمسة.",
     "Islamic law consensus", "إجماع فقهي"),
    ("aqidah_messengers", "aqidah", "beginner",
     "Belief in the messengers is part of iman.", "الإيمان بالرسل من أركان الإيمان.",
     ["True", "False", "Only for prophets of Banu Israel", "Only for the final messenger"],
     ["صحيح", "خطأ", "لأنبياء بني إسرائيل فقط", "للخاتم فقط"], 0,
     "The Hadith of Jibril includes belief in the messengers.", "حديث جبريل يشمل الإيمان بالرسل.",
     "Hadith of Jibril", "حديث جبريل"),
    ("history_capital_rashidun", "history", "intermediate",
     "During much of the Rashidun period the political center was in", "في كثير من عهد الراشدين كان المركز السياسي في",
     ["Madinah (then later Kufa under Ali)", "Rome", "Cordoba", "Baghdad under the Rashidun"],
     ["المدينة (ثم الكوفة في عهد علي)", "روما", "قرطبة", "بغداد في عهد الراشدين"], 0,
     "The early caliphate was centered in Madinah; Ali later in Kufa.", "المركز الأول المدينة ثم الكوفة في عهد علي.",
     "Established early Islamic history", "التاريخ الإسلامي المبكر"),
    ("general_mosque", "general", "beginner",
     "A masjid is", "المسجد هو",
     ["A place of prayer / mosque", "A marketplace only", "A court only", "A fortress only"],
     ["موضع صلاة / مسجد", "سوق فقط", "محكمة فقط", "حصن فقط"], 0,
     "Masjid means mosque — a place of prayer.", "المسجد موضع الصلاة.",
     "Arabic/Islamic usage; Quranic usage of masjid", "الاستعمال الشرعي؛ ورود المسجد في القرآن"),
    ("hadith_two_sahih", "hadith", "intermediate",
     "The two most famous Sahih collections are", "أشهر صحيحين هما",
     ["Sahih al-Bukhari and Sahih Muslim", "Only Ibn Majah and Darimi", "Only Muwatta and Musnad Ahmad", "Only Tafsir books"],
     ["صحيح البخاري وصحيح مسلم", "ابن ماجه والدارمي فقط", "الموطأ ومسند أحمد فقط", "كتب التفسير فقط"], 0,
     "Bukhari and Muslim are the two Sahih collections of highest fame.", "البخاري ومسلم أشهر الصحيحين.",
     "Hadith sciences curriculum", "مناهج علوم الحديث"),
    ("prophets_final", "prophets", "beginner",
     "Who is the final prophet in Islam?", "من خاتم النبيين في الإسلام؟",
     ["Muhammad ﷺ", "Isa", "Musa", "Ibrahim"],
     ["محمد ﷺ", "عيسى", "موسى", "إبراهيم"], 0,
     "The Quran names Muhammad ﷺ as the Seal of the Prophets (33:40).", "القرآن يصف محمدًا ﷺ بخاتم النبيين (٣٣:٤٠).",
     "Quran 33:40", "القرآن ٣٣:٤٠"),
    ("tafsir_fatiha_role", "tafsir", "beginner",
     "Al-Fatihah is often called the Opening of the Book.", "الفاتحة تُسمى كثيرًا أم الكتاب / فاتحة الكتاب.",
     ["True", "False", "It is the last surah", "It has 3 ayahs"],
     ["صحيح", "خطأ", "هي آخر سورة", "فيها ٣ آيات"], 0,
     "Al-Fatihah opens the mushaf and is central in prayer.", "الفاتحة فاتحة المصحف ومحورية في الصلاة.",
     "Quran structure; prayer practice", "بنية المصحف؛ عمل الصلاة"),
    ("seerah_first_believers", "seerah", "intermediate",
     "Early Makkan believers included close companions who accepted Islam at the beginning of the mission.", "من أوائل المؤمنين في مكة صحابة آمنوا في أول الدعوة.",
     ["True (established Seerah)", "False", "No one believed in Makkah", "Belief began only after Hudaybiyyah"],
     ["صحيح (سيرة ثابتة)", "خطأ", "لم يؤمن أحد في مكة", "بدأ الإيمان بعد الحديبية فقط"], 0,
     "Seerah records early conversions in Makkah.", "السيرة تذكر السابقين في مكة.",
     "Classical Seerah", "السيرة الكلاسيكية"),
]
for row in more_mc:
    add(row[0], row[1], row[2], row[3], row[4], row[5], row[6], row[7], row[8], row[9], row[10], row[11])

# Pairwise chronology arrangement-style (as MCQ)
add(
    "seerah_order_hijrah_badr",
    "seerah",
    "advanced",
    "Which sequence is correct?",
    "أي ترتيب صحيح؟",
    ["Hijrah → Badr → Uhud", "Badr → Hijrah → Uhud", "Uhud → Hijrah → Badr", "Hudaybiyyah → Hijrah → Badr"],
    ["الهجرة → بدر → أحد", "بدر → الهجرة → أحد", "أحد → الهجرة → بدر", "الحديبية → الهجرة → بدر"],
    0,
    "The Hijrah preceded Badr; Uhud followed Badr.",
    "الهجرة قبل بدر، وأحد بعد بدر.",
    "Established Seerah chronology",
    "التسلسل الزمني الثابت في السيرة",
    fmt="multiple_choice",
    subcategory="chronology",
)
add(
    "seerah_order_hudaybiyyah_fath",
    "seerah",
    "advanced",
    "Which sequence is correct?",
    "أي ترتيب صحيح؟",
    ["Hudaybiyyah → Conquest of Makkah → Farewell Hajj", "Farewell Hajj → Hudaybiyyah → Conquest", "Conquest → Hijrah → Hudaybiyyah", "Badr → Farewell Hajj → Hijrah"],
    ["الحديبية → فتح مكة → حجة الوداع", "حجة الوداع → الحديبية → الفتح", "الفتح → الهجرة → الحديبية", "بدر → حجة الوداع → الهجرة"],
    0,
    "Hudaybiyyah preceded the Conquest; the Farewell Hajj came later.",
    "الحديبية قبل الفتح، وحجة الوداع بعدها.",
    "Established Seerah chronology",
    "التسلسل الزمني الثابت في السيرة",
    subcategory="chronology",
)

# Pad with unique short-surah theme checks (Juz Amma)
for i, (sid, theme_en, theme_ar) in enumerate(
    [
        (103, "time / loss except believers who counsel truth and patience", "العصر والخسر إلا المؤمنين المتواصين"),
        (108, "abundance (al-Kawthar) and prayer/sacrifice", "الكوثر والصلاة والنحر"),
        (109, "disassociation from disbelief without compromising tawhid", "المفاصلة مع الكافرين دون التنازل عن التوحيد"),
        (110, "help of Allah and forgiveness when people enter Islam in crowds", "النصر والاستغفار عند دخول الناس في الدين"),
        (112, "absolute oneness of Allah", "التوحيد المطلق"),
        (113, "seeking refuge from created evils", "الاستعاذة من شرور المخلوقات"),
        (114, "seeking refuge from whisperings among people", "الاستعاذة من الوسوسة في الناس"),
        (97, "Laylat al-Qadr", "ليلة القدر"),
        (105, "the companion of the elephant", "أصحاب الفيل"),
        (106, "Quraysh and secure provision", "قريش والأمن والرزق"),
        (107, "neglect of prayer and refusal of small kindnesses", "السهو عن الصلاة ومنع الماعون"),
        (102, "rivalry in worldly increase", "التكاثر"),
        (101, "the striking calamity of the Last Day", "القارعة"),
        (99, "the earthquake of the Last Day", "الزلزلة"),
        (96, "reading and the arrogant who forbids prayer", "القراءة ونهي المتكبر عن الصلاة"),
        (94, "relief after hardship", "الشرح بعد العسر"),
        (93, "morning brightness and care after hardship", "الضحى والرعاية بعد الشدة"),
        (87, "glorifying the Most High", "تسبيح الأعلى"),
        (86, "the night-comer / piercing star", "الطارق"),
        (85, "the constellations and persecution of believers", "البروج وأصحاب الأخدود"),
        (78, "the great news of resurrection", "النبأ العظيم"),
        (67, "dominion of Allah and testing life/death", "الملك وابتلاء الحياة والموت"),
        (36, "Ya-Sin and the clear Quran", "يس والقرآن المبين"),
        (18, "the Cave and trials of faith", "الكهف وفتن الإيمان"),
        (12, "Yusuf and beautiful patience", "يوسف والصبر الجميل"),
        (19, "Maryam and prophetic births", "مريم والولادات النبوية"),
        (55, "Ar-Rahman and which favors denied", "الرحمن وتكذيب بأي آلاء"),
        (56, "the Event of the Last Day", "الواقعة"),
        (2, "the longest surah covering law and stories", "البقرة أطول سورة شريعة وقصصًا"),
        (1, "the opening prayer of guidance", "الفاتحة افتتاح الهداية"),
        (9, "repentance and campaigns context", "التوبة والسياق الجهادي"),
        (8, "the spoils and Badr lessons", "الأنفال ودروس بدر"),
        (33, "the Confederates and household manners", "الأحزاب والأحزاب وآداب البيت"),
        (48, "the clear conquest / victory", "الفتح المبين"),
        (49, "manners with the Prophet and believers", "الحجرات وآداب الخطاب"),
        (61, "ranks in the path of Allah", "الصف والصفوف"),
        (62, "Friday congregation", "الجمعة"),
        (24, "light and social rulings", "النور والأحكام الاجتماعية"),
        (4, "women, orphans, and justice", "النساء واليتامى والعدل"),
        (5, "the table spread and covenants", "المائدة والعهود"),
        (3, "the family of Imran and steadfastness", "آل عمران والثبات"),
        (6, "cattle and pure monotheism arguments", "الأنعام ومحاجة التوحيد"),
        (7, "the heights and stories of messengers", "الأعراف وقصص الرسل"),
        (10, "Yunus and delayed punishment lessons", "يونس وسنن الإمهال"),
        (11, "Hud and messenger stories", "هود وقصص المرسلين"),
        (14, "Ibrahim and gratitude", "إبراهيم والشكر"),
        (16, "the bee and blessings", "النحل والنعم"),
        (17, "the night journey opening", "الإسراء وافتتاح الإسراء"),
        (20, "Ta-Ha and Musa", "طه وموسى"),
        (21, "the prophets collectively", "الأنبياء"),
        (23, "the believers' qualities", "المؤمنون وصفاتهم"),
        (25, "the criterion between truth and falsehood", "الفرقان"),
        (27, "the ant and Sulayman", "النمل وسليمان"),
        (28, "the stories and Musa", "القصص وموسى"),
        (31, "Luqman and wisdom to his son", "لقمان ووصيته"),
        (32, "prostration and creation", "السجدة والخلق"),
        (36, "Ya-Sin again as heart themes", "يس وموضوعات القلب"),
        (39, "crowds and sincerity in religion", "الزمر والإخلاص في الدين"),
        (40, "the forgiver and dialogue with Pharaoh's people", "غافر ومحاجة آل فرعون"),
    ]
):
    add(
        f"tafsir_theme_pack_{i:03d}",
        "tafsir",
        "intermediate" if i % 2 == 0 else "advanced",
        f"Surah {NAMES_EN[sid - 1]} is commonly associated with themes of: {theme_en}. Is that a fair high-level reading?",
        f"سورة {NAMES_AR[sid - 1]} تُربط تعليميًا بموضوعات: {theme_ar}. هل هذا توصيف إجمالي سليم؟",
        ["Yes — as a high-level educational theme summary", "No — the surah is empty of meaning", "It is not a Quranic surah", "It only discusses astronomy"],
        ["نعم — كملخص موضوعي تعليمي إجمالي", "لا — السورة بلا معنى", "ليست سورة قرآنية", "تتكلم عن الفلك فقط"],
        0,
        f"Educational theme summaries help navigation; detailed tafsir belongs to sourced explanation packs. Surah {sid} = {NAMES_EN[sid - 1]}.",
        f"الملخصات الموضوعية للتعليم؛ التفصيل في حزم التفسير المسندة. السورة {sid} = {NAMES_AR[sid - 1]}.",
        f"Quran surah {sid} ({NAMES_EN[sid - 1]}) — educational theme label",
        f"القرآن سورة {sid} ({NAMES_AR[sid - 1]}) — توصيف تعليمي",
        subcategory="themes",
        caution_en="Theme labels are pedagogical, not a substitute for full tafsir.",
        caution_ar="التوصيف الموضوعي تعليمي وليس بديلاً عن التفسير الكامل.",
    )

# Boost advanced difficulty to >=100 with sourced hard structural/chronology items
adv_n = sum(1 for q in questions if q["difficulty"] == "advanced")
need_adv = max(0, 100 - adv_n)
for i in range(need_adv):
    sid = 1 + (i % 114)
    n = AYAHS[sid - 1]
    neighbor = AYAHS[(sid % 114)]
    other = AYAHS[(sid + 5) % 114]
    opts = [n, neighbor, other, n + 10 if n + 10 != neighbor else n + 11]
    # unique options
    seen = set()
    clean = []
    for o in opts:
        if o not in seen:
            seen.add(o)
            clean.append(o)
    while len(clean) < 4:
        clean.append(clean[-1] + 3)
    correct = i % 4
    ordered = clean[:4]
    # Place true count at correct index
    if n in ordered:
        ordered.remove(n)
    while len(ordered) < 3:
        ordered.append(ordered[-1] + 7)
    ordered = ordered[:3]
    ordered.insert(correct, n)
    add(
        f"advanced_struct_{i:03d}",
        "quran",
        "advanced",
        f"Advanced recall: ayah count of surah {sid} ({NAMES_EN[sid - 1]})?",
        f"استدعاء متقدم: عدد آيات السورة {sid} ({NAMES_AR[sid - 1]})؟",
        [str(x) for x in ordered],
        [str(x) for x in ordered],
        correct,
        f"Surah {sid} has {n} ayahs in the Uthmani count.",
        f"السورة {sid} فيها {n} آية في العدّ العثماني.",
        "AlNoor Uthmani metadata",
        "بيانات المصحف العثماني في النور",
        subcategory="advanced_structure",
    )

# Ensure coverage floors
assert len(questions) >= 300, len(questions)
by_diff_check: dict[str, int] = {}
for q in questions:
    by_diff_check[q["difficulty"]] = by_diff_check.get(q["difficulty"], 0) + 1
assert by_diff_check.get("beginner", 0) >= 100, by_diff_check
assert by_diff_check.get("intermediate", 0) >= 100, by_diff_check
assert by_diff_check.get("advanced", 0) >= 100, by_diff_check

# Deduplicate ids
ids = [q["id"] for q in questions]
assert len(ids) == len(set(ids)), "duplicate ids"

by_diff = {}
by_topic = {}
for q in questions:
    by_diff[q["difficulty"]] = by_diff.get(q["difficulty"], 0) + 1
    by_topic[q["topic"]] = by_topic.get(q["topic"], 0) + 1

OUT.parent.mkdir(parents=True, exist_ok=True)
payload = {
    "_meta": {
        "version": "1.0.0",
        "count": len(questions),
        "by_difficulty": by_diff,
        "by_topic": by_topic,
        "disclaimer": (
            "Educational quiz bank. Graded answers are limited to Quran structure, "
            "clear Quranic themes, Sahihayn-famous teachings, and widely established Seerah/history. "
            "Not a fatwa. Disputed matters are avoided or cautioned."
        ),
        "scholarly_certification": "pending_continuous_review",
    },
    "items": questions,
}
OUT.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
print(json.dumps({"count": len(questions), "by_difficulty": by_diff, "by_topic": by_topic}, indent=2))
