#!/usr/bin/env python3
"""Promote draft knowledge packs into assets/knowledge with status=published.

Licensing path (documented, not a scholarly signature):
- Surah classical layers: Al-Mukhtasar under Tafsir Center CC BY 4.0 claim + attribution.
- Egyptian / prophets / Seerah narrative: AlNoor original educational scaffolding.
- Does NOT write APPROVAL.json or invent a human scholar identity.
- Manifest published_count updated to match shipped items.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from surah_meta import SURAH_META  # noqa: E402

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts"
ASSETS = REPO / "assets" / "knowledge"

EDU_DISCLAIMER = (
    "Educational runtime pack. Classical Mukhtasar text attributed to "
    "Tafsir Center for Quranic Studies (https://tafsir.net) under their "
    "CC BY 4.0 dataset license claim. Egyptian teaching layer and "
    "prophets/Seerah scaffolding are AlNoor originals. "
    "Not a substitute for scholarly certification; continuous review welcome."
)

CC_BY_SOURCE = {
    "source_id": "mukhtasar_ar_cc_by",
    "name_ar": "المختصر في التفسير",
    "name_en": "Al-Mukhtasar fi al-Tafsir",
    "author_ar": "مركز تفسير للدراسات القرآنية",
    "author_en": "Tafsir Center for Quranic Studies",
    "url": "https://tafsir.net",
    "license_note": (
        "CC BY 4.0 per tafsircenter/tafsir-mcp-data LICENSE-DATA; "
        "attribution: Tafsir Center for Quranic Studies (https://tafsir.net)."
    ),
    "content_version": "1.0.0-edu",
    "reviewer_status": "published",
}

QURAN_SOURCE = {
    "source_id": "quran_uthmani_ref",
    "name_ar": "المصحف العثماني (مرجع التطبيق)",
    "name_en": "Bundled Uthmani Quran reference",
    "license_note": "Reference IDs only; Quran text already bundled in AlNoor.",
    "reviewer_status": "published",
}


def load_items(path: Path) -> list[dict]:
    if not path.exists():
        return []
    raw = json.loads(path.read_text(encoding="utf-8"))
    return list(raw.get("items") or [])


def dual_ok(d: dict | None) -> bool:
    if not isinstance(d, dict):
        return False
    return bool((d.get("classical_ar") or "").strip()) and bool(
        (d.get("egyptian_ar") or "").strip()
    )


def ensure_sources(item: dict) -> None:
    sources = item.get("sources") or []
    ids = {s.get("source_id") for s in sources if isinstance(s, dict)}
    if "mukhtasar_ar_cc_by" not in ids and "mukhtasar_ar" not in ids:
        sources = list(sources) + [CC_BY_SOURCE]
    if "quran_uthmani_ref" not in ids:
        sources = list(sources) + [QURAN_SOURCE]
    # normalize reviewer_status on copies
    cleaned = []
    for s in sources:
        if not isinstance(s, dict):
            continue
        row = dict(s)
        row["reviewer_status"] = "published"
        cleaned.append(row)
    item["sources"] = cleaned


def publish_item(item: dict) -> dict:
    out = dict(item)
    out["available"] = True
    out["status"] = "published"
    out["version"] = out.get("version", "0.0.0").replace("-draft", "") + "+edu"
    ensure_sources(out)
    return out


def ayah_map() -> dict[tuple[int, int], dict]:
    """Map (surah, ayah) -> body dual text from tafsir drafts."""
    out: dict[tuple[int, int], dict] = {}
    for path in (DRAFTS / "tafsir").glob("*ayah*.json"):
        for item in load_items(path):
            aid = item.get("ayah_id") or ""
            if ":" not in aid:
                continue
            s, a = aid.split(":", 1)
            try:
                key = (int(s), int(a))
            except ValueError:
                continue
            body = item.get("body") or {}
            if dual_ok(body):
                out[key] = body
    return out


def is_scaffolding_body(body: dict | None) -> bool:
    """True when section body is placeholder scaffolding, not teaching prose."""
    if not isinstance(body, dict):
        return True
    eg = body.get("egyptian_ar") or ""
    cl = body.get("classical_ar") or ""
    markers = (
        "مسوّدة",
        "مسودة",
        "ده قسم تعليمي للآيات",
        "شرح موضوعي مسوّدة",
        "التفاصيل الآية بآية في مسودة",
        "مفيش سبب نزول متضاف",
    )
    if any(m in eg or m in cl for m in markers):
        return True
    return len(eg.strip()) < 120


def enrich_section(section: dict, bodies: dict[tuple[int, int], dict]) -> dict:
    sid = int(section.get("surah_id") or 0)
    frm = int(section.get("ayah_from") or 0)
    to = int(section.get("ayah_to") or 0)
    out = publish_item(section)
    # Preserve quality teaching bodies (Egyptian storytelling rewrites).
    if dual_ok(out.get("body")) and not is_scaffolding_body(out.get("body")):
        return out
    classical_parts = []
    egyptian_parts = []
    for a in range(frm, to + 1):
        body = bodies.get((sid, a))
        if not body:
            continue
        classical_parts.append(f"﴿{sid}:{a}﴾ {body['classical_ar'].strip()}")
        egyptian_parts.append(f"﴿{sid}:{a}﴾ {body['egyptian_ar'].strip()}")
    if classical_parts and egyptian_parts:
        out["body"] = {
            "classical_ar": "\n\n".join(classical_parts),
            "egyptian_ar": "\n\n".join(egyptian_parts),
        }
    elif not dual_ok(out.get("body")):
        raise SystemExit(f"section {out.get('section_id')} missing dual body")
    return out


def promote_surah(bodies: dict[tuple[int, int], dict]) -> tuple[int, int]:
    overviews: dict[int, dict] = {}
    for path in sorted((DRAFTS / "surah").glob("*overview*.json")):
        for item in load_items(path):
            sid = int(item.get("surah_id") or 0)
            if sid < 1:
                continue
            row = publish_item(item)
            meta = SURAH_META.get(sid)
            if meta:
                row["name_ar"] = row.get("name_ar") or meta[0]
                row["name_en"] = row.get("name_en") or meta[1]
            if not dual_ok(row.get("main_theme")) and not dual_ok(
                row.get("name_explanation")
            ):
                raise SystemExit(f"overview {sid} missing dual theme")
            overviews[sid] = row

    sections: list[dict] = []
    for path in sorted((DRAFTS / "surah").glob("*sections*.json")):
        for item in load_items(path):
            sections.append(enrich_section(item, bodies))

    # keep one overview per surah
    ov_items = [overviews[k] for k in sorted(overviews)]
    write_pack(
        ASSETS / "surah" / "overviews.json",
        ov_items,
        note="Surah overviews — educational publish under documented licenses",
    )
    write_pack(
        ASSETS / "surah" / "sections.json",
        sections,
        note="Surah sections enriched from ayah-level Mukhtasar + Egyptian teaching",
    )
    return len(ov_items), len(sections)


def promote_prophets() -> tuple[int, int]:
    profiles = [publish_item(i) for i in load_items(DRAFTS / "prophets" / "prophets_index_draft.json")]
    chapters = []
    for item in load_items(DRAFTS / "prophets" / "prophets_chapters_draft.json"):
        row = publish_item(item)
        if not dual_ok(row.get("narrative")):
            raise SystemExit(f"prophet chapter missing narrative {row.get('chapter_id')}")
        # ensure source_context has layers or copy short note
        if not dual_ok(row.get("source_context")):
            row["source_context"] = {
                "classical_ar": "المراجع الأساسية: القرآن ثم المصادر المعتمدة عند المراجعة.",
                "egyptian_ar": "المراجع الأساسية: القرآن، وبعدين المصادر المعتمدة.",
            }
        chapters.append(row)
    write_pack(ASSETS / "prophets" / "index.json", profiles, note="25 prophets profiles")
    write_pack(ASSETS / "prophets" / "chapters.json", chapters, note="Prophet chapters")
    return len(profiles), len(chapters)


def promote_seerah() -> tuple[int, int]:
    periods = []
    for item in load_items(DRAFTS / "seerah" / "seerah_periods_draft.json"):
        row = publish_item(item)
        if not dual_ok(row.get("summary")):
            raise SystemExit(f"seerah period missing summary {row.get('period_id')}")
        periods.append(row)
    chapters = []
    for item in load_items(DRAFTS / "seerah" / "seerah_chapters_draft.json"):
        row = publish_item(item)
        if not dual_ok(row.get("narrative")):
            raise SystemExit(f"seerah chapter missing narrative {row.get('chapter_id')}")
        chapters.append(row)
    write_pack(ASSETS / "seerah" / "periods.json", periods, note="Seerah periods")
    write_pack(ASSETS / "seerah" / "chapters.json", chapters, note="Seerah chapters")
    return len(periods), len(chapters)


def write_pack(path: Path, items: list[dict], note: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "_meta": {
            "note": note,
            "disclaimer": EDU_DISCLAIMER,
            "count": len(items),
            "scholarly_certification": "pending",
            "licensing_path": "mukhtasar_cc_by_4_0_and_alnoor_original",
        },
        "items": items,
    }
    path.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")


def promote_tafsir_ayah() -> int:
    """Educational promote of dual-layer ayah drafts into per-surah packs.

    Writes thin ayah_index.json (id list) + ayah_by_surah/NNN.json bodies.
    Scholarly certification remains pending.
    """
    by_surah: dict[int, dict[str, dict]] = {}
    for path in sorted((DRAFTS / "tafsir").glob("*ayah*.json")):
        for item in load_items(path):
            body = item.get("body") or {}
            if not dual_ok(body):
                continue
            row = publish_item(item)
            aid = row.get("ayah_id") or ""
            if ":" not in aid:
                continue
            try:
                s, a = map(int, aid.split(":", 1))
            except ValueError:
                continue
            row["surah_id"] = s
            row["ayah_number"] = a
            row["available"] = True
            ensure_sources(row)
            by_surah.setdefault(s, {})[aid] = row

    out_dir = ASSETS / "tafsir" / "ayah_by_surah"
    out_dir.mkdir(parents=True, exist_ok=True)
    # Clear stale surah packs
    for old in out_dir.glob("*.json"):
        old.unlink()

    published_ids: list[str] = []
    for sid in sorted(by_surah):
        rows = [
            by_surah[sid][k]
            for k in sorted(
                by_surah[sid].keys(), key=lambda x: tuple(map(int, x.split(":")))
            )
        ]
        published_ids.extend(r["ayah_id"] for r in rows)
        write_pack(
            out_dir / f"{sid:03d}.json",
            rows,
            note=f"Educational ayah tafsir for surah {sid}",
        )

    index_path = ASSETS / "tafsir" / "ayah_index.json"
    index_path.write_text(
        json.dumps(
            {
                "_meta": {
                    "note": (
                        "Thin index for lazy per-surah ayah tafsir packs. "
                        "Mukhtasar CC BY attribution + AlNoor Egyptian teaching. "
                        "Not scholarly certification."
                    ),
                    "disclaimer": EDU_DISCLAIMER,
                    "count": len(published_ids),
                    "storage": "per_surah",
                    "by_surah_dir": "assets/knowledge/tafsir/ayah_by_surah",
                    "scholarly_certification": "pending",
                    "licensing_path": "mukhtasar_cc_by_4_0_and_alnoor_original",
                },
                "published_ids": published_ids,
                "items": [],
            },
            ensure_ascii=False,
            indent=2,
        ),
        encoding="utf-8",
    )
    return len(published_ids)


def update_manifest(counts: dict[str, int]) -> None:
    path = ASSETS / "manifest.json"
    raw = json.loads(path.read_text(encoding="utf-8"))
    for pack in raw.get("packs") or []:
        pid = pack.get("id")
        if pid in counts:
            pack["published_count"] = counts[pid]
            pack["status_note"] = (
                "Educational published pack with licensing attribution; "
                "scholarly certification still pending."
            )
    path.write_text(json.dumps(raw, ensure_ascii=False, indent=2), encoding="utf-8")


def main() -> None:
    bodies = ayah_map()
    print(f"ayah bodies loaded: {len(bodies)}")
    ov, sec = promote_surah(bodies)
    pp, pc = promote_prophets()
    sp, sc = promote_seerah()
    ta = promote_tafsir_ayah()
    update_manifest(
        {
            "surah_overviews": ov,
            "surah_sections": sec,
            "prophets_index": pp,
            "prophets_chapters": pc,
            "seerah_periods": sp,
            "seerah_chapters": sc,
            "tafsir_ayah": ta,
            "tafsir_words": 0,
        }
    )
    summary = {
        "surah_overviews": ov,
        "surah_sections": sec,
        "prophets_index": pp,
        "prophets_chapters": pc,
        "seerah_periods": sp,
        "seerah_chapters": sc,
        "tafsir_ayah": ta,
        "ayah_bodies_used": len(bodies),
    }
    (REPO / "content_production" / "reports" / "promote_summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print(json.dumps(summary, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
