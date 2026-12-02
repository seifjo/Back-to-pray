#!/usr/bin/env python3
"""Detect duplicates, missing fields, and licensing gaps in draft packs."""
from __future__ import annotations

import json
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts"
OUT = REPO / "content_production" / "reports" / "draft_issues.json"


def main() -> None:
    ayah_seen: dict[str, list[str]] = {}
    missing = []
    license_flags = []
    published_forbidden = []

    for path in DRAFTS.rglob("*.json"):
        raw = json.loads(path.read_text(encoding="utf-8"))
        for item in raw.get("items") or []:
            rel = str(path.relative_to(REPO))
            if item.get("status") == "published":
                published_forbidden.append(rel)
            aid = item.get("ayah_id")
            if aid:
                ayah_seen.setdefault(aid, []).append(rel)
                body = item.get("body") or {}
                if not (body.get("classical_ar") or "").strip():
                    missing.append({"file": rel, "ayah_id": aid, "field": "classical_ar"})
                if not (body.get("egyptian_ar") or "").strip():
                    missing.append({"file": rel, "ayah_id": aid, "field": "egyptian_ar"})
                if not item.get("sources"):
                    missing.append({"file": rel, "ayah_id": aid, "field": "sources"})
                for src in item.get("sources") or []:
                    note = (src.get("license_note") or "").lower()
                    if "unresolved" in note or "confirm" in note or "nc-nd" in note:
                        license_flags.append(
                            {
                                "file": rel,
                                "ayah_id": aid,
                                "source_id": src.get("source_id"),
                                "note": src.get("license_note"),
                            }
                        )

    duplicates = {k: v for k, v in ayah_seen.items() if len(v) > 1}
    # Deduplicate license flags by source_id
    license_by_source = {}
    for row in license_flags:
        license_by_source.setdefault(row["source_id"], 0)
        license_by_source[row["source_id"]] += 1

    report = {
        "duplicate_ayah_ids_count": len(duplicates),
        "duplicate_ayah_ids_sample": dict(list(duplicates.items())[:10]),
        "missing_fields_count": len(missing),
        "missing_fields_sample": missing[:20],
        "items_with_license_caveats": len(license_flags),
        "license_caveat_counts_by_source": license_by_source,
        "published_forbidden_hits": published_forbidden,
        "unique_ayah_ids": len(ayah_seen),
    }
    OUT.write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps({k: report[k] for k in report if k != "duplicate_ayah_ids_sample" and k != "missing_fields_sample"}, indent=2))


if __name__ == "__main__":
    main()
