"""Reads the output of mobile/tool/ocr_layout_eval.dart (stdin) and prints the mean of
the page rows by group of pages (the first letters of the name).

  dart run tool/ocr_layout_eval.dart ... | python summarise.py "Arabic=r_ar,s_ar,s_doc" "Turkish=r_tr,s_tr" "English=r_en,s_en"
"""
import re
import sys

rows = {}
for line in sys.stdin:
    m = re.match(r'^([a-z]_[\w]+?)\s+\|\s*([\d.\s()]+)\|\s*([\d.\s()]+)$', line.rstrip())
    if not m:
        continue
    raw = [float(x) for x in re.findall(r'[\d.]+', m.group(2))]
    org = [float(x) for x in re.findall(r'[\d.]+', m.group(3))]
    rows[m.group(1)] = (raw, org)

print('%-9s %2s  %-26s %-26s %-18s' % ('group', 'n', 'CER raw -> organised', 'WER raw -> organised', 'missing / extra (organised)'))
for spec in sys.argv[1:]:
    label, prefixes = spec.split('=')
    sel = [v for k, v in rows.items() if any(k.startswith(p) for p in prefixes.split(','))]
    if not sel:
        continue
    n = len(sel)
    mean = lambda f: sum(f(v) for v in sel) / n
    print('%-9s %2d  %5.1f -> %5.1f            %5.1f -> %5.1f            %5.1f / %5.1f' % (
        label, n, mean(lambda v: v[0][0]), mean(lambda v: v[1][0]),
        mean(lambda v: v[0][1]), mean(lambda v: v[1][1]),
        mean(lambda v: v[1][2]), mean(lambda v: v[1][3])))
