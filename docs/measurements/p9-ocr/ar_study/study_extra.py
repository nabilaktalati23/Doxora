import re, io, sys, os, glob, collections, difflib
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
R = r'C:\Projects\Doxora\docs\measurements\p9-ocr\ar_study'
T = r'C:\Projects\Doxora\spikes\ocr_compare\_work\truth'
marks = re.compile('[\u064B-\u065F\u0670\u0640\u200E\u200F\u202A-\u202E]')
def clean(s):
    s = marks.sub('', s); s = re.sub('[\u2010-\u2015]', '-', s)
    return re.sub(r'\s+', ' ', s).strip()
def txt(kind, setting, page):
    f = f'{R}\\study\\{kind}__{setting}__{page}.txt'
    return clean(open(f, encoding='utf-8').read())
def truth(page): return clean(open(f'{T}\\{page.replace("_photo","")}.txt', encoding='utf-8').read())

# 1. times
times = collections.defaultdict(list)
for line in open(f'{R}\\study_results.txt', encoding='utf-8'):
    m = re.match(r'(EXP|FILTER) (\S+) (\S+) read (\d+) ms cer ([\d.]+)', line)
    if m: times[(m.group(1), m.group(2))].append((m.group(3), int(m.group(4))))
print('### mean time per page (ms): Arabic clean | Arabic photo | all pages of the setting | slowest page')
for k, v in times.items():
    ac = [ms for p, ms in v if p.startswith('ar') and not p.endswith('_photo')]
    ap = [ms for p, ms in v if p.startswith('ar') and p.endswith('_photo')]
    print(f'{k[0][0]+":"+k[1]:16} {sum(ac)/len(ac):7.0f} {sum(ap)/len(ap):7.0f} {sum(ms for p,ms in v)/len(v):7.0f} {max(ms for p,ms in v):7d}')

# 2. word-level examples
def wrong(page, o):
    tw = truth(page).split(' '); ow = clean(o).split(' ')
    sm = difflib.SequenceMatcher(None, tw, ow, autojunk=False)
    return [(' '.join(tw[a:b]), ' '.join(ow[c:d])) for tag, a, b, c, d in sm.get_opcodes() if tag != 'equal']
print('\n### examples: wrong words of the truth in each setting')
for page in ['mx2', 'ar3', 'ar1_photo', 'ar4_photo', 'ar2_photo', 'en1_photo', 'mx1']:
    print(f'--- {page}')
    for s in ['base', 'psm6', 'unsharp', 'bgnorm']:
        try: o = txt('EXP', s, page)
        except FileNotFoundError: continue
        w = wrong(page, o)
        print(f'  {s:8} {len(w):3d} wrong:', ' | '.join(f'{a[:18]} -> {b[:18]}' for a, b in w[:5]))
# 3. the numbers and codes, mixed pages
print('\n### numbers, codes and Latin words of the page that came out wrong (not exact), per setting')
tok = re.compile(r'[A-Za-z0-9][A-Za-z0-9@./:\-]{2,}')
for page in ['mx2', 'ar2', 'ar3', 'mx1']:
    t = truth(page); want = sorted({m.group(0) for m in tok.finditer(t)})
    for s in ['base', 'psm6', 'unsharp', 'bgnorm']:
        try: o = txt('EXP', s, page)
        except FileNotFoundError: continue
        print(f'  {page:4} {s:8} missing: {[w for w in want if w not in o][:6]}')
