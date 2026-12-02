#!/usr/bin/env python3
"""Generate human-review packages (markdown) from validation_required drafts.

Does not approve or publish. Creates checklists for scholarly reviewers.
"""
from __future__ import annotations

import json
from datetime import date
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DRAFTS = REPO / "content_production" / "drafts"
OUT = REPO / "content_production" / "review_packages"
COVERAGE = REPO / "content_production" / "reports" / "coverage_snapshot.json"
VALIDATION = REPO / "content_production" / "reports" / "last_validation.json"


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    cov = json.loads(COVERAGE.read_text(encoding="utf-8")) if COVERAGE.exists() else {}
    val = json.loads(VALIDATION.read_text(encoding="utf-8")) if VALIDATION.exists() else {}
    today = date.today().isoformat()

    surahs = cov.get("surahs_with_complete_ayah_coverage") or []
    md = []
    md.append(f"# AlNoor Review Package — {today}\n")
    md.append("## Governance\n")
    md.append("- Status of all items: `validation_required` (not Approved, not Published).")
    md.append("- Automated validation is **not** scholarly approval.")
    md.append("- Do **not** sign APPROVAL.json until a qualified human reviewer completes checks.")
    md.append("- Runtime `assets/knowledge` published_count must stay **0** until approval + licensing.\n")
    md.append("## Snapshot\n")
    md.append(f"- Complete surah ayah packs: **{cov.get('complete_surah_count', 0)}** → `{surahs}`")
    md.append(f"- Unique ayah drafts: **{cov.get('ayah_drafts_unique', 0)}** / 6236")
    md.append(f"- Surah overviews: **{cov.get('surah_overview_count', 0)}**")
    md.append(f"- Surah sections: **{cov.get('surah_sections', 0)}**")
    md.append(f"- Prophet profiles: **{cov.get('prophet_profiles', 0)}** / 25")
    md.append(f"- Prophet chapters: **{cov.get('prophet_chapters', 0)}**")
    md.append(f"- Seerah periods: **{cov.get('seerah_periods', 0)}** / 14")
    md.append(f"- Seerah chapters: **{cov.get('seerah_chapters', 0)}**")
    md.append(f"- Items marked published in drafts: **{cov.get('items_marked_published_in_drafts', 0)}**")
    md.append(f"- Last validator ok: **{val.get('ok')}**\n")
    md.append("## Reviewer checklist (per surah pack)\n")
    md.append("1. Classical Arabic meaning accurate vs cited source edition.")
    md.append("2. Egyptian teaching paraphrase does not introduce new rulings.")
    md.append("3. Vocabulary terms correct; empty asbab left empty if unverified.")
    md.append("4. Quran ayah_ids match Uthmani numbering.")
    md.append("5. Licensing for each source allows intended redistribution.")
    md.append("6. No Isra'iliyyat presented as fact; disputed points flagged.\n")
    md.append("## Surahs ready for scholarly queue (complete ayah coverage)\n")
    for sid in surahs:
        md.append(f"- [ ] Surah {sid}")
    md.append("\n## Prophets / Seerah\n")
    md.append("- [ ] All 25 prophet index entries + 3 chapters each (scaffold depth).")
    md.append("- [ ] All 14 Seerah periods + 3 chapters each (scaffold depth).")
    md.append("- [ ] Attach exact classical edition pages before Approved.\n")
    md.append("## Paths\n")
    md.append(f"- Drafts: `{DRAFTS.as_posix()}`")
    md.append(f"- Coverage: `{COVERAGE.as_posix()}`")
    md.append(f"- Validation: `{VALIDATION.as_posix()}`\n")

    out_path = OUT / f"REVIEW_PACKAGE_{today}.md"
    out_path.write_text("\n".join(md), encoding="utf-8")
    latest = OUT / "REVIEW_PACKAGE_LATEST.md"
    latest.write_text("\n".join(md), encoding="utf-8")
    print(json.dumps({"wrote": str(out_path), "surahs": len(surahs)}))


if __name__ == "__main__":
    main()
