"""Extract premium 3D feature illustrations from the two reference sheets."""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SRC1 = Path(
    r"C:\Users\Saif\.cursor\projects\c-DEV-Back-to-pray-update\assets"
    r"\WhatsApp_Image_2026-11-19_at_11.48.07_AM-8700e103-7717-46c6-a95c-4b2fa32605d9.jpg"
)
SRC2 = Path(
    r"C:\Users\Saif\.cursor\projects\c-DEV-Back-to-pray-update\assets"
    r"\WhatsApp_Image_2026-11-19_at_11.48.08_AM-1c311c76-3f83-4c39-8e4d-7c75a88f6de3.jpg"
)
# Prefer in-repo copies if already present.
ALT1 = ROOT / "assets" / "feature_illustrations" / "source" / "reference_sheet_01.jpg"
ALT2 = ROOT / "assets" / "feature_illustrations" / "source" / "reference_sheet_02.jpg"

OUT = ROOT / "assets" / "feature_illustrations"
SRC_OUT = OUT / "source"
RAW = OUT / "raw"
PREV = OUT / "_previews"


def find_separators(mean_1d: np.ndarray, n_cells: int = 5) -> list[int]:
    length = len(mean_1d)
    k = max(3, length // 80)
    kernel = np.ones(k) / k
    smooth = np.convolve(mean_1d, kernel, mode="same")
    approx = np.linspace(0, length - 1, n_cells + 1)
    bounds = [0]
    for i in range(1, n_cells):
        center = approx[i]
        lo = int(center - length / (n_cells * 2.2))
        hi = int(center + length / (n_cells * 2.2))
        lo = max(1, lo)
        hi = min(length - 1, hi)
        rel = int(np.argmin(smooth[lo:hi]))
        bounds.append(lo + rel)
    bounds.append(length)
    for i in range(1, len(bounds)):
        if bounds[i] <= bounds[i - 1]:
            bounds[i] = bounds[i - 1] + 1
    return bounds


def crop_grid(im: Image.Image, inset_frac: float = 0.032):
    a = np.asarray(im.convert("RGB"))
    row_mean = a.mean(axis=(1, 2))
    col_mean = a.mean(axis=(0, 2))
    yb = find_separators(row_mean, 5)
    xb = find_separators(col_mean, 5)
    cells = []
    for r in range(5):
        for c in range(5):
            y0, y1 = yb[r], yb[r + 1]
            x0, x1 = xb[c], xb[c + 1]
            dy = int((y1 - y0) * inset_frac)
            dx = int((x1 - x0) * inset_frac)
            box = (x0 + dx, y0 + dy, x1 - dx, y1 - dy)
            cells.append(((r, c), im.crop(box)))
    return cells, xb, yb


def save_webp(im: Image.Image, path: Path, max_side: int = 720) -> None:
    w, h = im.size
    scale = min(1.0, max_side / max(w, h))
    if scale < 1.0:
        im = im.resize((int(w * scale), int(h * scale)), Image.Resampling.LANCZOS)
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path, "WEBP", quality=92, method=6)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    SRC_OUT.mkdir(parents=True, exist_ok=True)
    RAW.mkdir(parents=True, exist_ok=True)
    PREV.mkdir(parents=True, exist_ok=True)

    src1 = ALT1 if ALT1.exists() else SRC1
    src2 = ALT2 if ALT2.exists() else SRC2
    if not src1.exists() or not src2.exists():
        raise SystemExit(f"Missing reference sheets:\n  {src1}\n  {src2}")

    # Preserve originals inside the project tree.
    (SRC_OUT / "reference_sheet_01.jpg").write_bytes(src1.read_bytes())
    (SRC_OUT / "reference_sheet_02.jpg").write_bytes(src2.read_bytes())

    img1_labels = [
        "quran_stack_rehal",
        "open_book_quill",
        "mosque_night",
        "hadith_scroll_ink",
        "adhkar_beads",
        "mosque_pin",
        "hijri_calendar_alt",
        "qibla_alt",
        "achievements_alt",
        "library_shelf",
        "nasheed_alt",
        "quiz_alt",
        "dua_hands_alt",
        "digital_counter",
        "heart_leaf",
        "progress_alt",
        "journey_path",
        "shield",
        "saved_folder_alt",
        "search_alt",
        "settings_alt",
        "day_night",
        "notifications_bell",
        "language",
        "logout_door",
    ]
    img2_labels = [
        "tasbeeh",
        "dua_hands",
        "quran_rehal",
        "mosque_dome",
        "achievements_trophy",
        "hadith_books",
        "seerah_scroll",
        "surah_book",
        "prophets_journey",
        "nabawi",
        "nasheed",
        "worship_tracker",
        "quiz",
        "knowledge_search",
        "names_of_allah",
        "kaaba",
        "hijri_calendar",
        "qibla",
        "journeys_map",
        "notes_pad",
        "library_books",
        "saved_folder",
        "progress_chart",
        "heart_growth",
        "settings_gear",
    ]

    im1 = Image.open(src1)
    im2 = Image.open(src2)
    cells1, xb1, yb1 = crop_grid(im1, inset_frac=0.028)
    cells2, xb2, yb2 = crop_grid(im2, inset_frac=0.032)
    print("img1 bounds x", xb1, "y", yb1)
    print("img2 bounds x", xb2, "y", yb2)

    for (rc, cell), label in zip(cells1, img1_labels):
        save_webp(cell, RAW / f"img1_r{rc[0]}c{rc[1]}_{label}.webp", max_side=640)
    for (rc, cell), label in zip(cells2, img2_labels):
        save_webp(cell, RAW / f"img2_r{rc[0]}c{rc[1]}_{label}.webp", max_side=640)

    cells_by = {
        "img1": {rc: im for rc, im in cells1},
        "img2": {rc: im for rc, im in cells2},
    }

    # Canonical feature outputs used by the Flutter catalog.
    mapping = {
        "adhkar": ("img1", 0, 4, "adhkar.webp"),
        "tasbeeh": ("img2", 0, 0, "digital_tasbeeh.webp"),
        "dua_library": ("img2", 0, 1, "dua_library.webp"),
        "worship_tracker": ("img2", 2, 1, "worship_tracker.webp"),
        "race": ("img2", 0, 2, "quran_race.webp"),
        "hadith": ("img2", 1, 0, "hadith_library.webp"),
        "names_of_allah": ("img2", 2, 4, "allah_names.webp"),
        "surah_explanations": ("img2", 1, 2, "surah_explanations.webp"),
        # Manuscript scroll — symbolic stories; no prophetic portrait.
        "prophets": ("img2", 1, 1, "prophets_stories.webp"),
        "seerah": ("img2", 1, 4, "prophet_seerah.webp"),
        "knowledge_search": ("img2", 2, 3, "knowledge_search.webp"),
        "quiz": ("img2", 2, 2, "islamic_quiz.webp"),
        "nasheed_library": ("img2", 2, 0, "nasheed_library.webp"),
        "hijri_calendar": ("img2", 3, 1, "hijri_calendar.webp"),
        "qibla": ("img2", 3, 2, "qibla.webp"),
        "journeys": ("img2", 3, 3, "islamic_journeys.webp"),
        "achievements": ("img2", 0, 4, "achievements.webp"),
        "saved_library": ("img2", 4, 1, "saved_library.webp"),
    }

    for fid, (sheet, r, c, filename) in mapping.items():
        cell = cells_by[sheet][(r, c)]
        save_webp(cell, OUT / filename, max_side=720)
        save_webp(cell, PREV / filename, max_side=256)
        print(f"  {fid} -> {filename} ({sheet} r{r}c{c} {cell.size})")

    print(f"Done. Feature WebPs: {len(mapping)}; raw cells: {len(list(RAW.glob('*.webp')))}")


if __name__ == "__main__":
    main()
