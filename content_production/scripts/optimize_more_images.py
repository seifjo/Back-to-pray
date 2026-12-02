#!/usr/bin/env python3
from pathlib import Path
from PIL import Image

SRC = Path(r"C:\Users\Saif\.cursor\projects\c-DEV-Back-to-pray-update\assets")
DST = Path(__file__).resolve().parents[2] / "assets" / "images" / "more"
DST.mkdir(parents=True, exist_ok=True)

MAPPING = {
    "more_adhkar.jpg": "adhkar.jpg",
    "more_tasbeeh.jpg": "tasbeeh.jpg",
    "more_dua.jpg": "dua_library.jpg",
    "more_worship_empty.jpg": "worship_tracker.jpg",
    "more_journeys.jpg": "journeys.jpg",
    "more_race.jpg": "race.jpg",
    "more_achievements.jpg": "achievements.jpg",
    "more_hadith.jpg": "hadith.jpg",
    "more_asma.jpg": "names_of_allah.jpg",
    "more_surah_explanations.jpg": "surah_explanations.jpg",
    "more_prophets.jpg": "prophets.jpg",
    "more_seerah.jpg": "seerah.jpg",
    "more_search.jpg": "knowledge_search.jpg",
    "more_quiz.jpg": "quiz.jpg",
    "more_hijri.jpg": "hijri_calendar.jpg",
    "more_saved.jpg": "saved_library.jpg",
    "more_nasheed.jpg": "nasheed_library.jpg",
    "more_qibla.jpg": "qibla.jpg",
}


def main() -> None:
    for src_name, out_name in MAPPING.items():
        sp = SRC / src_name
        if not sp.exists():
            print(f"MISSING {src_name}")
            continue
        im = Image.open(sp).convert("RGB")
        w, h = im.size
        max_w = 960
        if w > max_w:
            nh = int(h * max_w / w)
            im = im.resize((max_w, nh), Image.Resampling.LANCZOS)
        out = DST / out_name
        im.save(out, format="JPEG", quality=82, optimize=True, progressive=True)
        print(f"{out_name}: {out.stat().st_size} bytes {im.size}")
    total = sum(p.stat().st_size for p in DST.glob("*.jpg"))
    print(f"total_mb={round(total / 1024 / 1024, 2)}")


if __name__ == "__main__":
    main()
