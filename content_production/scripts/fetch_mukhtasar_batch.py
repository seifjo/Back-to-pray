#!/usr/bin/env python3
"""Fetch Al-Mukhtasar Arabic ayahs from spa5k CDN into local cache (draft use only)."""
from __future__ import annotations

import argparse
import json
import urllib.request
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
CACHE = REPO / "content_production" / "reports" / "mukhtasar_cache"
BASE = "https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir/ar-tafsir-al-mukhtasar"


def normalize(data) -> list[dict]:
    if isinstance(data, dict) and "text" in data:
        rows = data["text"]
    elif isinstance(data, list):
        rows = data
    else:
        rows = data.get("ayahs") or data.get("data") or data
    norm = []
    if isinstance(rows, dict):
        for k, v in rows.items():
            if isinstance(v, dict):
                norm.append(
                    {
                        "ayah": int(v.get("ayah") or k),
                        "text": v.get("text") or v.get("tafsir") or "",
                    }
                )
            else:
                norm.append({"ayah": int(k), "text": str(v)})
    else:
        for i, v in enumerate(rows, 1):
            if isinstance(v, dict):
                norm.append(
                    {
                        "ayah": int(v.get("ayah") or i),
                        "text": v.get("text") or v.get("tafsir") or "",
                    }
                )
            else:
                norm.append({"ayah": i, "text": str(v)})
    return sorted(norm, key=lambda r: int(r["ayah"]))


def fetch_one(sid: int) -> int:
    CACHE.mkdir(parents=True, exist_ok=True)
    out = CACHE / f"{sid}.json"
    url = f"{BASE}/{sid}.json"
    with urllib.request.urlopen(url, timeout=90) as r:
        data = json.loads(r.read().decode("utf-8"))
    norm = normalize(data)
    out.write_text(json.dumps(norm, ensure_ascii=False, indent=2), encoding="utf-8")
    return len(norm)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--from", dest="start", type=int, required=True)
    ap.add_argument("--to", dest="end", type=int, required=True)
    ap.add_argument("--skip-existing", action="store_true")
    args = ap.parse_args()
    results = []
    for sid in range(args.start, args.end + 1):
        path = CACHE / f"{sid}.json"
        if args.skip_existing and path.exists():
            results.append({"surah": sid, "skipped": True})
            continue
        try:
            n = fetch_one(sid)
            results.append({"surah": sid, "ayahs": n})
            print(f"ok {sid} ayahs={n}")
        except Exception as e:
            results.append({"surah": sid, "error": str(e)})
            print(f"fail {sid}: {e}")
    (CACHE.parent / "fetch_batch_last.json").write_text(
        json.dumps(results, ensure_ascii=False, indent=2), encoding="utf-8"
    )


if __name__ == "__main__":
    main()
