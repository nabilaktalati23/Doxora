# -*- coding: utf-8 -*-
"""Writes the run plans (plan_<id>.json) for both engines into <out dir>. Standard library only."""
import json, sys
from pathlib import Path

out = Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
clean = ["ar1", "ar2", "ar3", "ar4", "tr1", "tr2", "tr3", "tr4", "en1", "en2", "mx1", "mx2"]
photo = [p + "_photo" for p in ["ar1", "ar2", "ar3", "ar4", "tr1", "tr2", "tr3", "tr4", "en1", "en2", "mx1"]]
pages = clean + photo

def tess_lang(p):
    p = p.replace("_photo", "")
    if p.startswith("ar") or p == "mx2": return "ara+eng"
    if p.startswith("tr"): return "tur+eng"
    if p.startswith("en"): return "eng"
    return "ara+tur+eng"  # mx1: Turkish and Arabic in one page

def paddle_lang(p):
    p = p.replace("_photo", "")
    if p.startswith("ar") or p == "mx2": return "ar"
    if p.startswith("tr") or p.startswith("en"): return "latin"
    return "auto"  # mx1

def plan(id, items, opts):
    (out / f"plan_{id}.json").write_text(json.dumps({"id": id, "opts": opts, "items": items}), encoding="utf-8")

plan("tess_fast_bylang", [{"page": p, "lang": tess_lang(p)} for p in pages], {"dataset": "fast"})
plan("tess_fast_all3", [{"page": p, "lang": "ara+tur+eng"} for p in pages], {"dataset": "fast"})
plan("tess_best_bylang", [{"page": p, "lang": tess_lang(p)} for p in pages], {"dataset": "best"})
stress = [{"page": ("ar4" if i % 2 == 0 else "ar4_photo"), "lang": "ara+eng"} for i in range(16)]
plan("tess_fast_stress", stress, {"dataset": "fast"})

plan("paddle_bylang_1600", [{"page": p, "lang": paddle_lang(p)} for p in pages], {"detLimit": 1600, "threads": 4})
plan("paddle_auto_1600", [{"page": p, "lang": "auto"} for p in pages], {"detLimit": 1600, "threads": 4})
plan("paddle_bylang_2400", [{"page": p, "lang": paddle_lang(p)} for p in pages], {"detLimit": 2400, "threads": 4})
plan("paddle_stress", [{"page": ("ar4" if i % 2 == 0 else "ar4_photo"), "lang": "ar"} for i in range(16)], {"detLimit": 1600, "threads": 4})
print("plans:", sorted(f.name for f in out.iterdir()))
