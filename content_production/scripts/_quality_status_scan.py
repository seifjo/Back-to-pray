#!/usr/bin/env python3
import json
import re
from pathlib import Path

root = Path(__file__).resolve().parents[2]
markers = (
    "نبذة مسوّدة",
    "نبذة مسودة",
    "مقدمة تعليمية",
    "شرح موضوعي مسوّدة",
    "ده قسم تعليمي للآيات",
    "محاور سورة",
    "التفاصيل الآية بآية",
    "فصل مسوّدة",
    "فصل تعليمي",
    "الإطار والمراجع",
    "الأحداث الثابتة",
)


def scan(p: Path):
    data = json.loads(p.read_text(encoding="utf-8"))
    hits = sum(
        1
        for it in data["items"]
        if any(m in json.dumps(it, ensure_ascii=False) for m in markers)
    )
    quality = sum(1 for it in data["items"] if "quality" in str(it.get("version", "")))
    return len(data["items"]), hits, quality


print(
    "PROMOTE",
    json.loads(
        (root / "content_production/reports/promote_summary.json").read_text(
            encoding="utf-8"
        )
    ),
)
for rel in [
    "prophets/index.json",
    "prophets/chapters.json",
    "seerah/chapters.json",
    "surah/overviews.json",
    "surah/sections.json",
]:
    n, h, q = scan(root / "assets/knowledge" / rel)
    print(f"{rel}: items={n} scaffold_hits={h} quality_version={q}")

d = tot = 0
for p in (root / "content_production/drafts/surah").glob("*overview*"):
    tot += 1
    it = json.loads(p.read_text(encoding="utf-8"))["items"][0]
    if "quality" in str(it.get("version", "")):
        d += 1
print("draft quality overviews", d, "/", tot)

t = (root / "test/phase7_qa_integrity_test.dart").read_text(encoding="utf-8")
print("phase7 sections", re.search(r"surah_sections'\], (\d+)", t).group(1))
print("phase7 prophets", re.search(r"prophets_chapters'\], (\d+)", t).group(1))

ov = json.loads(
    (root / "assets/knowledge/surah/overviews.json").read_text(encoding="utf-8")
)
for sid in [1, 2, 3, 50, 114]:
    it = next(i for i in ov["items"] if i["surah_id"] == sid)
    eg = it["main_theme"]["egyptian_ar"][:120].replace("\n", " ")
    print(sid, it.get("version"), eg)
