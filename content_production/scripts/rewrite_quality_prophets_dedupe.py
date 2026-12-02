#!/usr/bin/env python3
"""Dedupe prophet source_context, expand short lessons, strengthen certainty_notes.

Quran-anchored only: no invented Israiliyyat or dialogue.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from detect_prophet_seerah_quality import scan_prophets  # noqa: E402
from surah_meta import SURAH_META  # noqa: E402

REPO = Path(__file__).resolve().parents[2]
DRAFTS_P = REPO / "content_production" / "drafts" / "prophets"
PROPHEts_CH = DRAFTS_P / "prophets_chapters_draft.json"
PROPHEts_IDX = DRAFTS_P / "prophets_index_draft.json"
REPORT = REPO / "content_production" / "reports" / "quality_prophets_dedupe.json"

SHORT_LESSON_MIN = 15
GENERIC_EG_SC = "بنرجع لآيات القرآن من غير قصص زيادة."
GENERIC_CL_PREFIX = "المعتمد آيات قصة"

EDITORIAL_TAG = (
    "Quality dedupe 2026-11-19: per-chapter Quran refs in source_context; "
    "expanded lessons; no Isra'iliyyat as fact."
)


def load_prophet_names() -> dict[str, str]:
    raw = json.loads(PROPHEts_IDX.read_text(encoding="utf-8"))
    return {
        i["prophet_id"]: (i.get("name_ar") or i["prophet_id"])
        for i in raw.get("items") or []
        if i.get("prophet_id")
    }


def surah_from_ref(ref: str) -> int | None:
    part = (ref or "").split(":")[0].strip()
    if part.isdigit():
        return int(part)
    return None


def surah_names_for_refs(refs: list[str]) -> str:
    nums: list[int] = []
    seen: set[int] = set()
    for r in refs or []:
        sn = surah_from_ref(r)
        if sn and sn not in seen:
            seen.add(sn)
            nums.append(sn)
    if not nums:
        return "مواضع قصة هذا النبي في القرآن"
    parts = []
    for n in nums[:6]:
        meta = SURAH_META.get(n)
        parts.append(meta[0] if meta else f"سورة {n}")
    tail = f" وغيرها ({len(nums) - 6})" if len(nums) > 6 else ""
    return "، ".join(parts) + tail


def refs_display(refs: list[str]) -> str:
    if not refs:
        return "—"
    if len(refs) <= 5:
        return "، ".join(refs)
    return "، ".join(refs[:5]) + f" (+{len(refs) - 5})"


def build_source_context(item: dict, prophet_name: str) -> dict:
    title = (item.get("title_ar") or "").strip()
    refs = list(item.get("quran_refs") or [])
    surahs = surah_names_for_refs(refs)
    ref_line = refs_display(refs)
    classical = (
        f"مرجع هذا الفصل («{title}») عن {prophet_name} عليه السلام: "
        f"آيات {ref_line} في {surahs}. "
        f"يُعرض المعنى من القرآن دون إسرائيليات كحقائق شرعية."
    )
    egyptian = (
        f"في فصل «{title}» بنركّز على آيات القرآن ({ref_line}) من سور {surahs}، "
        f"ونمشي مع سيدنا {prophet_name} من غير قصص زيادة أو حوارات مش في النص."
    )
    return {"classical_ar": classical, "egyptian_ar": egyptian}


def expand_lesson(lesson: str, title_ar: str, refs: list[str]) -> str:
    base = (lesson or "").strip()
    words = [w for w in base.split() if w]
    if len(base) >= SHORT_LESSON_MIN and len(words) >= 4:
        return base
    ref_bit = refs_display(refs)
    if len(base) < 3:
        base = "الالتزام بما ثبت في الوحي"
    return (
        f"من فصل «{title_ar}» نستفيد أن {base} — "
        f"بما يثبته القرآن في آيات {ref_bit} دون اختراع تفاصيل."
    )


def strengthen_certainty(item: dict) -> str | None:
    note = (item.get("certainty_notes") or "").strip()
    refs = item.get("quran_refs") or []
    hadith = item.get("hadith_refs") or []
    title = item.get("title_ar") or ""
    quran_markers = ("القرآن", "آيات", "وحي", "آية")
    has_quran_scope = any(m in note for m in quran_markers)
    non_quran_markers = ("إسرائيليات", "حديث", "اجتهاد", "خلاف", "السيرة")
    has_non_quran_scope = any(m in note for m in non_quran_markers)

    if refs and not hadith and (not note or not has_quran_scope):
        prefix = (
            f"هذا الفصل («{title}») يقتصر على نصوص قرآنية ({refs_display(refs)})؛ "
            f"لا تُنقل إسرائيليات كحقائق."
        )
        return f"{prefix} {note}".strip() if note else prefix

    if hadith and not has_non_quran_scope:
        extra = "ما يُذكر من السنة يُعرض بتمييز صريح عن نصوص القرآن حتى مراجعة السند."
        return f"{note} {extra}".strip() if note else extra

    if note and not has_non_quran_scope and not refs:
        return f"{note} أي زيادة خارج القرآن تُعلَّم كخلاف أو اجتهاد لا كقطعية."

    return note if note else None


def patch_chapters(items: list[dict], names: dict[str, str]) -> dict:
    sc_patched = 0
    lessons_patched = 0
    certainty_patched = 0
    examples: list[dict] = []

    for item in items:
        pid = item.get("prophet_id") or ""
        pname = names.get(pid, pid)
        sc = item.get("source_context") or {}
        before = dict(sc)
        new_sc = build_source_context(item, pname)
        if new_sc != sc:
            item["source_context"] = new_sc
            sc_patched += 1
            if len(examples) < 5:
                examples.append(
                    {
                        "chapter_id": item.get("chapter_id"),
                        "before_egyptian": (before.get("egyptian_ar") or "")[:80],
                        "after_egyptian": new_sc["egyptian_ar"][:120],
                    }
                )

        title = item.get("title_ar") or ""
        refs = list(item.get("quran_refs") or [])
        new_lessons: list[str] = []
        for lesson in item.get("lessons_ar") or []:
            expanded = expand_lesson(lesson, title, refs)
            if expanded != (lesson or "").strip():
                lessons_patched += 1
            new_lessons.append(expanded)
        item["lessons_ar"] = new_lessons

        new_cert = strengthen_certainty(item)
        if new_cert and new_cert != (item.get("certainty_notes") or "").strip():
            certainty_patched += 1
            item["certainty_notes"] = new_cert

        notes = list(item.get("editorial_notes") or [])
        if EDITORIAL_TAG not in notes:
            notes.append(EDITORIAL_TAG)
        item["editorial_notes"] = notes
        item["status"] = "validation_required"
        if item.get("version", "").startswith("0.4.0"):
            item["version"] = "0.4.1-draft-dedupe"

    return {
        "source_context_patched": sc_patched,
        "lessons_patched": lessons_patched,
        "certainty_notes_patched": certainty_patched,
        "examples": examples,
    }


def main() -> None:
    before = scan_prophets(
        json.loads(PROPHEts_CH.read_text(encoding="utf-8")).get("items") or []
    )
    names = load_prophet_names()
    raw = json.loads(PROPHEts_CH.read_text(encoding="utf-8"))
    patch_stats = patch_chapters(raw.get("items") or [], names)
    raw["_meta"]["status"] = "validation_required"
    PROPHEts_CH.write_text(json.dumps(raw, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    after = scan_prophets(raw.get("items") or [])
    report = {
        "ok": True,
        "before": {
            "duplicate_source_context_chapter_hits": before[
                "duplicate_source_context_chapter_hits"
            ],
            "short_lessons_count": before["short_lessons_count"],
            "identical_lessons_chapter_hits": before["identical_lessons_chapter_hits"],
        },
        "after": {
            "duplicate_source_context_chapter_hits": after[
                "duplicate_source_context_chapter_hits"
            ],
            "short_lessons_count": after["short_lessons_count"],
            "identical_lessons_chapter_hits": after["identical_lessons_chapter_hits"],
        },
        **patch_stats,
    }
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    REPORT.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    sys.stdout.reconfigure(encoding="utf-8")  # type: ignore[attr-defined]
    print(json.dumps(report, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()