"""Teaching payloads for fixing Mukhtasar-dump surah overviews (remaining batch)."""
from __future__ import annotations

import json
import re
from pathlib import Path

from surah_meta import SURAH_META

from rewrite_quality_batch_surahs_remaining_curated import (  # noqa: E402
    SECTION_TITLE_LINES,
    SLUGS,
)

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts" / "surah"
THEMES_JSON = Path(__file__).with_name("rewrite_quality_fix_overview_themes.json")
UTHMANI = REPO / "assets" / "quran" / "uthmani.json"
RUNTIME_OVERVIEWS = REPO / "assets" / "knowledge" / "surah" / "overviews.json"

BAD_OVERVIEW_MARKERS = (
    "يعني مش عنوان بس",
    "تقدم الكلام على نظائرها",
    "تقدّم نَظيرُها",
    "سبق الكلام على نظائرها",
    "سبق الكلام عن نظائرها",
)

BAD_SECTION_MARKERS = (
    "خلينا نفهم المعنى قبل ما نحفظ الأرقام",
    "تقدم الكلام على نظائرها",
    "الدرس: نربط اللي قرأناه بالقلب والعمل، ونرجع للمصادر قبل أي تفصيل خلافي.",
)

GOOD_SURAH_IDS = frozenset(
    {
        1,
        2,
        12,
        14,
        16,
        17,
        18,
        19,
        20,
        24,
        25,
        28,
        32,
        33,
        36,
        48,
        49,
        55,
        56,
        57,
        67,
        99,
        100,
        101,
        102,
        103,
        104,
        105,
        106,
        107,
        108,
        109,
        110,
        111,
        112,
        113,
        114,
    }
)


def d(classical_ar: str, egyptian_ar: str) -> dict:
    return {"classical_ar": classical_ar.strip(), "egyptian_ar": egyptian_ar.strip()}


def sec(
    fr: int, to: int, title_ar: str, title_en: str, classical_ar: str, egyptian_ar: str
) -> dict:
    return {
        "from": fr,
        "to": to,
        "title_ar": title_ar,
        "title_en": title_en,
        "body": d(classical_ar, egyptian_ar),
    }


def text_is_bad_overview(blob: str) -> bool:
    return any(m in blob for m in BAD_OVERVIEW_MARKERS)


def text_is_bad_section(blob: str) -> bool:
    return any(m in blob for m in BAD_SECTION_MARKERS)


def is_coherent_teaching_main_theme(egyptian_ar: str) -> bool:
    """Heuristic: good batches teach in short paragraphs without Mukhtasar voice."""
    if not egyptian_ar or text_is_bad_overview(egyptian_ar):
        return False
    if "ولقد" in egyptian_ar and "يا أيها" in egyptian_ar:
        return False
    if len(egyptian_ar) > 900 and "السورة بتتكلم عن إيه" in egyptian_ar:
        return False
    return True


def overview_item_needs_fix(item: dict) -> bool:
    sid = int(item.get("surah_id") or 0)
    if sid in GOOD_SURAH_IDS:
        theme = item.get("main_theme") or {}
        blob = (theme.get("classical_ar") or "") + (theme.get("egyptian_ar") or "")
        if not text_is_bad_overview(blob) and is_coherent_teaching_main_theme(
            theme.get("egyptian_ar") or ""
        ):
            return False
    theme = item.get("main_theme") or {}
    blob = json.dumps(theme, ensure_ascii=False)
    if text_is_bad_overview(blob):
        return True
    return not is_coherent_teaching_main_theme(theme.get("egyptian_ar") or "")


def discover_bad_surah_ids() -> list[int]:
    bad: set[int] = set()
    if RUNTIME_OVERVIEWS.exists():
        for item in json.loads(RUNTIME_OVERVIEWS.read_text(encoding="utf-8")).get(
            "items"
        ) or []:
            if overview_item_needs_fix(item):
                bad.add(int(item["surah_id"]))
    for path in sorted(DRAFTS.glob("*overview*.json")):
        for item in json.loads(path.read_text(encoding="utf-8")).get("items") or []:
            if overview_item_needs_fix(item):
                bad.add(int(item.get("surah_id") or 0))
    return sorted(x for x in bad if x > 0)


def load_themes() -> dict[int, dict]:
    raw = json.loads(THEMES_JSON.read_text(encoding="utf-8"))
    return {int(k): v for k, v in raw.items()}


def section_title_list(sid: int, n: int, name_ar: str) -> list[str]:
    raw = SECTION_TITLE_LINES.get(sid, "")
    titles = [x.strip() for x in raw.split("|") if x.strip()] if raw else []
    if len(titles) >= n:
        return titles[:n]
    while len(titles) < n:
        titles.append(f"محور {len(titles) + 1} من سورة {name_ar}")
    return titles


def title_en_fallback(title_ar: str, fr: int, to: str | int) -> str:
    return f"{title_ar} ({fr}–{to})"


def thematic_section_body(
    name_ar: str, title_ar: str, fr: int, to: int, theme_line: str
) -> tuple[str, str]:
    classical = (
        f"في سورة {name_ar}، محور «{title_ar}» (الآيات {fr}–{to}): "
        f"عرض تربوي للمعنى العام دون نسخ تفسير آية بآية."
    )
    hook = theme_line.strip().rstrip(".")
    egyptian = (
        f"في «{title_ar}» بنمشي في الآيات {fr}–{to} من سورة {name_ar}.\n\n"
        f"الفكرة اللي بنركز عليها هنا: {hook}.\n\n"
        f"هنربط المعنى بقلبنا وعملنا، من غير ما نلصق شروح الآيات زي ما هي من المختصر.\n\n"
        f"اقرأ بهدوء واسأل نفسك: إيه الدرس العملي اللي ربنا بيعلّمهنا في القسم ده؟"
    )
    return classical, egyptian


def read_existing_section_ranges(sid: int, slug: str) -> list[tuple[int, int]]:
    path = DRAFTS / f"{sid:03d}_{slug}_sections_draft.json"
    if not path.exists():
        raise FileNotFoundError(path)
    items = json.loads(path.read_text(encoding="utf-8")).get("items") or []
    items = sorted(items, key=lambda x: int(x.get("order") or 0))
    return [(int(s["ayah_from"]), int(s["ayah_to"])) for s in items]


def build_payload(sid: int, theme: dict) -> dict:
    slug = SLUGS[sid]
    name_ar, _name_en, _rev = SURAH_META[sid]
    ayah_data = json.loads(UTHMANI.read_text(encoding="utf-8"))
    ayah_count = len(ayah_data[str(sid)])
    ranges = read_existing_section_ranges(sid, slug)
    titles_ar = section_title_list(sid, len(ranges), name_ar)
    theme_line = (theme.get("theme_hook_ar") or "").strip()
    if not theme_line:
        theme_line = (theme["main_theme"]["classical_ar"] or "")[:160]

    overview = {
        "name_explanation": d(
            theme["name_explanation"]["classical_ar"],
            theme["name_explanation"]["egyptian_ar"],
        ),
        "main_theme": d(
            theme["main_theme"]["classical_ar"],
            theme["main_theme"]["egyptian_ar"],
        ),
        "objectives": d(
            theme["objectives"]["classical_ar"],
            theme["objectives"]["egyptian_ar"],
        ),
    }

    section_blurbs: list[str] = theme.get("section_hooks_ar") or []
    sections: list[dict] = []
    for i, ((fr, to), title_ar) in enumerate(zip(ranges, titles_ar), start=1):
        blurb = section_blurbs[i - 1] if i - 1 < len(section_blurbs) else title_ar
        c, e = thematic_section_body(name_ar, title_ar, fr, to, blurb)
        title_en = title_en_fallback(title_ar, fr, to)
        sections.append(sec(fr, to, title_ar, title_en, c, e))

    return {
        "slug": slug,
        "ayah_count": ayah_count,
        "overview": overview,
        "sections": sections,
    }


TARGET_SURAH_IDS = discover_bad_surah_ids()
_THEMES = load_themes()
BATCH: dict[int, dict] = {
    sid: build_payload(sid, _THEMES[sid])
    for sid in TARGET_SURAH_IDS
    if sid in _THEMES
}