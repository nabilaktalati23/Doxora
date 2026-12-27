# -*- coding: utf-8 -*-
"""Renders every page of pages.py to a 1654 x 2339 PNG (A4 at 200 dpi) with headless
Edge and writes its ground truth. Standard library only.

    python gen.py <work dir>
"""
import html
import os
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from pages import PAGES  # noqa: E402

EDGE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
W, H = 1654, 2339
SCALE = 200 / 96  # CSS px are 1/96 inch


def page_html(p):
    rows = []
    for kind, text in p["blocks"]:
        t = html.escape(text)
        if kind == "title":
            rows.append(f'<h1>{t}</h1>')
        elif kind == "line":
            rows.append(f'<div class="line">{t}</div>')
        elif kind == "pr":
            rows.append(f'<p dir="rtl" style="font-family:\'Tahoma\';text-align:start">{t}</p>')
        else:
            rows.append(f'<p>{t}</p>')
    return f"""<!doctype html><html lang="x"><head><meta charset="utf-8"><style>
@page {{ size: A4; margin: 0 }}
html,body {{ margin:0; background:#fff; }}
body {{ width:794px; height:1123px; box-sizing:border-box; padding:76px 68px;
  font-family:'{p["font"]}'; font-size:{p["size"]}pt; color:#111; direction:{p["dir"]};
  line-height:1.55; overflow:hidden; }}
h1 {{ font-size:1.5em; margin:0 0 .9em; text-align:center; }}
p {{ margin:0 0 .9em; text-align:{p["align"]}; }}
.line {{ margin:0 0 .35em; }}
</style></head><body>{''.join(rows)}</body></html>"""


def truth(p):
    return "\n".join(text for _, text in p["blocks"]) + "\n"


def main():
    work = Path(sys.argv[1])
    (work / "html").mkdir(parents=True, exist_ok=True)
    (work / "png").mkdir(exist_ok=True)
    (work / "truth").mkdir(exist_ok=True)
    for name, p in PAGES.items():
        f = work / "html" / f"{name}.html"
        f.write_text(page_html(p), encoding="utf-8")
        (work / "truth" / f"{name}.txt").write_text(truth(p), encoding="utf-8")
        out = work / "png" / f"{name}.png"
        subprocess.run([
            EDGE, "--headless=new", "--disable-gpu", "--hide-scrollbars",
            f"--force-device-scale-factor={SCALE}", f"--window-size=794,1123",
            f"--screenshot={out}", f.resolve().as_uri(),
        ], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=120)
        print(name, out.stat().st_size)


if __name__ == "__main__":
    main()
