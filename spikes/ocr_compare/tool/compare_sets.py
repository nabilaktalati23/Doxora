"""Puts the figures of several results of run_set.sh side by side. Run from mobile/.

  python ../spikes/ocr_compare/tool/compare_sets.py [-m "org cer"] <result> <result> ...

Metrics: raw|org and cer|wer|miss|extra|order. The first letter of a page says which group it
is in: r_ development pages, h_ held-out pages. Each result is scored at the same time.
"""
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

args = sys.argv[1:]
metric = 'org cer'
if args[0] == '-m':
    metric, args = args[1], args[2:]
side, what = metric.split()
column = ['cer', 'wer', 'miss', 'extra', 'order'].index(what)
work = Path('../spikes/ocr_compare/_work/real2')


def score(name):
    r = work / 'res' / name
    out = subprocess.run(['dart', 'run', 'tool/ocr_layout_eval.dart', '--truth', str(work / 'truth'),
                          '--ocr', str(r / 'ocr'), '--strips', str(r / 'strips'), '--blacklist', str(r / 'bl'),
                          '--no-structure'], capture_output=True, text=True, encoding='utf-8', shell=True).stdout
    rows = {}
    for line in out.splitlines():
        m = re.match(r'^([a-z]_\w+)\s+\|(.*)\|(.*)$', line)
        if m:
            cells = re.findall(r'[\d.]+', m.group(2 if side == 'raw' else 3))
            rows[m.group(1)] = float(cells[column])
    return rows


with ThreadPoolExecutor(4) as pool:
    results = list(pool.map(score, args))
pages = [p for p in results[0] if all(p in r for r in results)]
print(f'{metric:18s}' + ''.join(f'{a:>10s}' for a in args))
for group in ('r_ar', 'r_tr', 'r_en', 'h_'):
    sel = [p for p in pages if p.startswith(group)]
    for p in sel:
        print(f'{p:18s}' + ''.join(f'{r[p]:10.1f}' for r in results))
    if sel:
        print(f'  mean {group} ({len(sel)})'.ljust(18) + ''.join(f'{sum(r[p] for p in sel) / len(sel):10.1f}' for r in results))
