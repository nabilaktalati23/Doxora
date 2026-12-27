# -*- coding: utf-8 -*-
"""Writes examples of the errors of some runs next to the ground truth (results/error_examples.md)."""
import difflib, json, re, sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
def norm(t):
    t = re.sub('[ً-ٰٟـ‎‏]', '', t)
    t = re.sub('[–—]', '-', t)
    return re.sub(r'\s+', ' ', t).strip()
def pages(run):
    return {r['page']: r for r in map(json.loads, open(root / 'results/raw' / f'{run}.jsonl', encoding='utf8')) if r['type'] == 'page'}
out = []
def diffs(run, page, limit=12):
    t = norm((root / '_work/truth' / f"{page.replace('_photo','')}.txt").read_text(encoding='utf8'))
    g = norm(pages(run)[page]['text'])
    sm = difflib.SequenceMatcher(None, t, g, autojunk=False)
    out.append(f"\n**{run} / {page}** (first {limit} differences; `truth` → `got`)\n")
    n = 0
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == 'equal': continue
        if n >= limit: break
        a, b = t[i1:i2], g[j1:j2]
        ctx = t[max(0, i1 - 8):i1]
        out.append(f"- …{ctx}**{a or '∅'}** → **{b or '∅'}**")
        n += 1
out.append("# Examples of errors\n\nText is compared after removing Arabic marks and bidi controls (same clean-up as the scoring). `∅` means nothing.\n")
out.append("## Tesseract 5.5.1, `best` models, language per page (run `tess_best_bylang`)")
for p in ['ar1', 'ar3', 'mx2', 'ar1_photo', 'ar4_photo', 'tr2_photo']: diffs('tess_best_bylang', p)
out.append("\n## Tesseract 5.5.1, `fast` models, `ara+eng`: Arabic words read as Latin letters (run `tess_fast_bylang`)")
for p in ['ar1']: diffs('tess_fast_bylang', p, 10)
out.append("\n## PaddleOCR PP-OCRv5 mobile, best configuration measured (run `paddle_fix_2400`)")
for p in ['ar1', 'ar3', 'mx2', 'ar1_photo', 'ar4_photo', 'tr2_photo']: diffs('paddle_fix_2400', p)
out.append("\n## PaddleOCR as first written: long lines collapse (run `paddle_bylang_1600`, page `ar4`, the lines the recognizer returned)\n")
for l in pages('paddle_bylang_1600')['ar4']['lines'][:8]:
    out.append(f"- score {l['c']:.2f}, width {l['len']:.0f} px: `{l['t']}`")
(root / 'results/error_examples.md').write_text('\n'.join(out) + '\n', encoding='utf8')
print('written', len(out), 'blocks')
