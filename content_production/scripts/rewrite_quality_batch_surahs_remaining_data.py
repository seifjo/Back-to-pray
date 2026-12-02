"""Build teaching payloads for remaining surah quality rewrites (overview + sections)."""
from __future__ import annotations

import json
import re
from functools import lru_cache
from pathlib import Path

from surah_meta import SURAH_META

REPO = Path(__file__).resolve().parents[2]
CACHE_DIR = REPO / "content_production" / "reports" / "mukhtasar_cache"
UTHMANI = REPO / "assets" / "quran" / "uthmani.json"
DRAFTS = REPO / "content_production" / "drafts" / "surah"

from rewrite_quality_batch_surahs_remaining_curated import SLUGS, SECTION_TITLE_LINES  # noqa: E402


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


def load_uthmani_counts() -> dict[int, int]:
    data = json.loads(UTHMANI.read_text(encoding="utf-8"))
    return {int(k): len(v) for k, v in data.items()}


@lru_cache(maxsize=128)
def load_mukhtasar(sid: int) -> list[dict]:
    path = CACHE_DIR / f"{sid}.json"
    rows = json.loads(path.read_text(encoding="utf-8"))
    return sorted(rows, key=lambda r: int(r["ayah"]))


def pick_section_count(ayah_count: int) -> int:
    if ayah_count <= 20:
        return 2 if ayah_count > 10 else 1
    if ayah_count <= 60:
        return 3 if ayah_count > 35 else 2
    if ayah_count <= 150:
        return 4 if ayah_count > 100 else 3
    if ayah_count <= 180:
        return 4
    if ayah_count <= 220:
        return 5
    return 6


def split_ranges(ayah_count: int, n: int) -> list[tuple[int, int]]:
    if n <= 0:
        raise ValueError("n must be positive")
    base, rem = divmod(ayah_count, n)
    ranges: list[tuple[int, int]] = []
    start = 1
    for i in range(n):
        size = base + (1 if i < rem else 0)
        end = start + size - 1
        ranges.append((start, end))
        start = end + 1
    return ranges


_EGYPTIAN_SHIFTS = [
    (r"\bأيها الرسول\b", "يا رسول الله"),
    (r"\bأيها النبي\b", "يا نبي الله"),
    (r"\bالذين\b", "اللي"),
    (r"\bالذي\b", "اللي"),
    (r"\bالتي\b", "اللي"),
    (r"\bما\b", "اللي"),
    (r"\bإن\b", "إن"),
    (r"\bقد\b", ""),
    (r"\s+", " "),
]


def first_sentence(text: str, limit: int = 280) -> str:
    t = (text or "").strip()
    if not t:
        return ""
    for sep in (".", "؟", "!", "؛"):
        if sep in t:
            t = t.split(sep, 1)[0] + sep
            break
    if len(t) > limit:
        t = t[: limit - 1].rsplit(" ", 1)[0] + "…"
    return t.strip()


def egyptian_paragraph(classical: str, limit: int = 360) -> str:
    t = first_sentence(classical, limit=limit + 40)
    for pat, rep in _EGYPTIAN_SHIFTS:
        t = re.sub(pat, rep, t)
    t = t.strip()
    if len(t) > limit:
        t = t[: limit - 1].rsplit(" ", 1)[0] + "…"
    return t


def sample_rows(rows: list[dict], fr: int, to: int, max_n: int = 4) -> list[dict]:
    chunk = [r for r in rows if fr <= int(r["ayah"]) <= to]
    if not chunk:
        return []
    if len(chunk) <= max_n:
        return chunk
    step = max(1, len(chunk) // max_n)
    out = [chunk[0]]
    for i in range(step, len(chunk) - 1, step):
        out.append(chunk[i])
        if len(out) >= max_n:
            break
    if chunk[-1] not in out:
        out.append(chunk[-1])
    return out[:max_n]


def section_titles(sid: int, n: int, name_ar: str) -> list[str]:
    raw = SECTION_TITLE_LINES.get(sid, "")
    titles = [x.strip() for x in raw.split("|") if x.strip()] if raw else []
    if len(titles) >= n:
        return titles[:n]
    while len(titles) < n:
        titles.append(f"جزء {len(titles) + 1} من سورة {name_ar}")
    return titles


def title_en_fallback(title_ar: str, fr: int, to: int) -> str:
    return f"Thematic section ({fr}–{to})"


def synthesize_section_bodies(
    sid: int, fr: int, to: int, name_ar: str, title_ar: str
) -> tuple[str, str]:
    rows = load_mukhtasar(sid)
    picks = sample_rows(rows, fr, to, max_n=4 if (to - fr) > 25 else 3)
    classical_bits = [first_sentence(p.get("text") or "") for p in picks if p.get("text")]
    classical = " ".join(x for x in classical_bits if x).strip()
    if not classical:
        classical = f"معانٍ تربوية في الآيات {fr}–{to} من سورة {name_ar} وفق المختصر في التفسير."

    eg_lines = [
        f"في «{title_ar}» بنمشي في الآيات {fr}–{to} من سورة {name_ar}.",
        "خلينا نفهم المعنى قبل ما نحفظ الأرقام.",
    ]
    for p in picks:
        para = egyptian_paragraph(p.get("text") or "")
        if para:
            eg_lines.append(para)
    eg_lines.append(
        "الدرس: نربط اللي قرأناه بالقلب والعمل، ونرجع للمصادر قبل أي تفصيل خلافي."
    )
    egyptian = "\n\n".join(eg_lines)
    if len(egyptian) < 120:
        egyptian += (
            "\n\nالمعنى العام مبني على المختصر في التفسير كطبقة تعليمية تحتاج مراجعة بشرية."
        )
    return classical, egyptian


def build_overview(sid: int, slug: str, ayah_count: int) -> dict:
    name_ar, name_en, _rev = SURAH_META[sid]
    rows = load_mukhtasar(sid)
    idxs = sorted({0, max(0, len(rows) // 3), max(0, (2 * len(rows)) // 3), len(rows) - 1})
    classical_bits = [first_sentence(rows[i].get("text") or "") for i in idxs if rows]
    theme_c = " ".join(x for x in classical_bits if x)
    if len(theme_c) > 520:
        theme_c = theme_c[:500].rsplit(" ", 1)[0] + "…"

    eg_parts = [
        f"السورة بتتكلم عن إيه?\n",
        egyptian_paragraph(rows[0].get("text") or f"افتتاح سورة {name_ar}."),
    ]
    if len(rows) > 6:
        eg_parts.append(egyptian_paragraph(rows[len(rows) // 2].get("text") or ""))
    if len(rows) > 2:
        eg_parts.append(egyptian_paragraph(rows[-1].get("text") or ""))
    theme_e = "\n\n".join(p for p in eg_parts if p.strip())
    theme_e += "\n\nيعني مش عنوان بس؛ دي رسالة تربوية نمشيها قسم قسم."

    return {
        "name_explanation": d(
            f"سورة {name_ar} ({name_en}): يُرجع بيان الاسم لسياقها في التفاسير المعتمدة دون اختلاق.",
            f"سورة {name_ar} اسمها معروف في التفسير، ومش هنختلق سبب تسمية من غير مصدر ثابت.",
        ),
        "main_theme": d(theme_c, theme_e),
        "objectives": d(
            "فهم المحور التربوي للسورة لا حفظ أرقام الآيات فقط.",
            f"نمشي في سورة {name_ar} محور محور ونفهم دروسها قبل ما نغرق في التفاصيل.",
        ),
    }


def build_payload(sid: int) -> dict:
    slug = SLUGS[sid]
    ayah_count = load_uthmani_counts()[sid]
    name_ar, _name_en, _rev = SURAH_META[sid]
    n = pick_section_count(ayah_count)
    ranges = split_ranges(ayah_count, n)
    titles_ar = section_titles(sid, n, name_ar)
    sections: list[dict] = []
    for i, ((fr, to), title_ar) in enumerate(zip(ranges, titles_ar), start=1):
        title_en = title_en_fallback(title_ar, fr, to)
        c, e = synthesize_section_bodies(sid, fr, to, name_ar, title_ar)
        sections.append(sec(fr, to, title_ar, title_en, c, e))
    return {
        "slug": slug,
        "ayah_count": ayah_count,
        "overview": build_overview(sid, slug, ayah_count),
        "sections": sections,
    }


def discover_remaining_ids() -> list[int]:
    SCAFFOLD_MARKERS = (
        "مسوّدة",
        "مسودة",
        "محاور سورة",
        "التفاصيل الآية بآية",
        "شرح موضوعي مسوّدة",
        "ده قسم تعليمي للآيات",
    )

    def text_has_scaffold(s: str) -> bool:
        return any(m in s for m in SCAFFOLD_MARKERS)

    out: list[int] = []
    for path in sorted(DRAFTS.glob("*overview*.json")):
        raw = json.loads(path.read_text(encoding="utf-8"))
        for item in raw.get("items") or []:
            sid = int(item.get("surah_id") or 0)
            ver = (item.get("version") or "").lower()
            theme = item.get("main_theme") or {}
            blob = " ".join(
                [
                    ver,
                    theme.get("classical_ar") or "",
                    theme.get("egyptian_ar") or "",
                    item.get("name_explanation", {}).get("egyptian_ar") or "",
                ]
            )
            if ("quality" not in ver) or text_has_scaffold(blob):
                out.append(sid)
    return sorted(set(out))


TARGET_SURAH_IDS = discover_remaining_ids()
BATCH: dict[int, dict] = {sid: build_payload(sid) for sid in TARGET_SURAH_IDS}