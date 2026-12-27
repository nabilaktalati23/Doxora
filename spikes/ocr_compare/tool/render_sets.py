"""Draws the PDF pages of the real set at the sizes to compare. Spike only; runs inside the
doxora-tess-bench-pdf image with _work/real2 at /w.

  python3 render_sets.py <set name> <least long side in pixels> <most long side in pixels>

A page is drawn at 200 dpi, larger when its long side would be under the least, smaller when
it would be over the most (the rule of PdfOcrPageSource with the least as the new part).
The resolution of each page goes to /w/sets/<set name>.dpi.
"""
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

PAGES = [
    ('qutb', 61, 'r_ar_qutb61'), ('qutb', 71, 'r_ar_qutb71'), ('amthal', 177, 'r_ar_amthal177'),
    ('amthal', 531, 'r_ar_amthal531'), ('lab', 36, 'r_ar_lab36'), ('biyogaz', 9, 'r_tr_biyogaz9'),
    ('law', 48, 'h_ar_law48'), ('law', 10, 'h_ar_law10'), ('jua', 3, 'h_ar_jua3'), ('jua', 4, 'h_en_jua4'),
    ('rum', 5, 'h_ar_rum5'), ('rep', 25, 'h_ar_rep25'), ('rep', 44, 'h_ar_rep44'), ('rep', 49, 'h_ar_rep49'),
]
name, least, most = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
os.makedirs(f'/w/sets/{name}', exist_ok=True)


def draw(page):
    pdf, number, out = page
    info = subprocess.run(['pdfinfo', '-f', str(number), '-l', str(number), f'/w/pdf/{pdf}.pdf'],
                          capture_output=True, text=True).stdout
    w, h = map(float, re.search(r'Page.*size:\s+([\d.]+) x ([\d.]+)', info).groups())
    long_side = max(w, h) * 200 / 72
    dpi = 200 * min(max(long_side, least), most) / long_side
    subprocess.run(['pdftoppm', '-r', f'{dpi:.3f}', '-f', str(number), '-l', str(number), '-gray', '-singlefile',
                    '-png', f'/w/pdf/{pdf}.pdf', f'/w/sets/{name}/{out}'], check=True)
    return f'{out} {dpi:.0f}\n'


with ThreadPoolExecutor(6) as pool:
    lines = list(pool.map(draw, PAGES))
open(f'/w/sets/{name}.dpi', 'w').writelines(lines)
print(name, ' '.join(l.strip() for l in lines))
