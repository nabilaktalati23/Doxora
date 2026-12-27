"""Full report of the AC1 study from the texts the phone returned (folder `study/`).
CER: character edits / characters of the cleaned truth. WER: word edits / words of the cleaned truth,
words split on white space. Both are pooled (sum over sum) per group. The cleaning is the one of the
tool (`_clean`): Arabic marks, tatweel and bidi controls removed, dashes unified, white space merged."""
import re, io, sys, os, glob, collections, difflib
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
STUDY = sys.argv[1]
T = r'C:\Projects\Doxora\spikes\ocr_compare\_work\truth'
FIRST = r'C:\Projects\Doxora\docs\measurements\p9-ocr\ocr_check_results.txt'
marks = re.compile('[\u064B-\u065F\u0670\u0640\u200E\u200F\u202A-\u202E]')

def clean(s):
    s = marks.sub('', s); s = re.sub('[\u2010-\u2015]', '-', s)
    return re.sub(r'\s+', ' ', s).strip()

def lev(a, b):
    prev = list(range(len(b) + 1))
    for i in range(1, len(a) + 1):
        cur = [i] + [0] * len(b)
        for j in range(1, len(b) + 1):
            cur[j] = min(cur[j - 1] + 1, prev[j] + 1, prev[j - 1] + (a[i - 1] != b[j - 1]))
        prev = cur
    return prev[-1]

truth_cache = {}
def truth(page):
    base = page.replace('_photo', '')
    if base not in truth_cache: truth_cache[base] = clean(open(f'{T}\\{base}.txt', encoding='utf-8').read())
    return truth_cache[base]

def group(page):
    b = page.replace('_photo', '')
    g = 'Arabic' if b.startswith('ar') else 'Turkish' if b.startswith('tr') else 'English' if b.startswith('en') else 'Mixed'
    return g + (' photo' if page.endswith('_photo') else ' clean')

runs = {}   # (kind, setting) -> {page: text}
for f in glob.glob(f'{STUDY}\\*.txt'):
    m = re.match(r'(EXP|FILTER)__(.+?)__(.+)\.txt$', os.path.basename(f))
    if m: runs.setdefault((m.group(1), m.group(2)), {})[m.group(3)] = open(f, encoding='utf-8').read()
if not runs:
    print('no study texts found in', STUDY); sys.exit(1)

order = ['base', 'psm6', 'psm4', 'scale1.5', 'bgnorm', 'otsu', 'bgnorm_otsu', 'unsharp', 'psm6_scale1.5']
keys = sorted(runs, key=lambda k: (k[0] != 'EXP', order.index(k[1]) if k[1] in order else 99, k[1]))
groups = ['Arabic clean', 'Arabic photo', 'Turkish clean', 'Turkish photo', 'English clean', 'English photo', 'Mixed clean', 'Mixed photo']

def score(texts, pages):
    ce = cn = we = wn = 0
    for p in pages:
        t, o = truth(p), clean(texts[p])
        ce += lev(t, o); cn += len(t)
        tw, ow = t.split(' '), o.split(' ')
        we += lev(tw, ow); wn += len(tw)
    return (100 * ce / cn, 100 * we / wn) if cn else (float('nan'), float('nan'))

print('### 1. POOLED CER % / WER % per group and setting (EXP = Tesseract settings, FILTER = scanner filter of the app)')
print(f'{"setting":18}' + ''.join(f'{g:>19}' for g in groups))
cache = {}
for k in keys:
    cells = []
    for g in groups:
        pages = [p for p in runs[k] if group(p) == g]
        if pages:
            c, w = score(runs[k], pages); cache[(k, g)] = (c, w)
            cells.append(f'{c:8.1f} / {w:6.1f}  ')
        else:
            cells.append(f'{"-":>19}')
    print(f'{k[0][0] + ":" + k[1]:18}' + ''.join(f'{c:>19}' for c in cells))

print('\n### 2. Per page CER % (Arabic pages)')
pages = sorted({p for k in keys for p in runs[k] if p.startswith('ar')})
print(f'{"setting":18}' + ''.join(f'{p:>11}' for p in pages))
for k in keys:
    print(f'{k[0][0] + ":" + k[1]:18}' + ''.join(
        f'{100 * lev(truth(p), clean(runs[k][p])) / len(truth(p)):11.1f}' if p in runs[k] else f'{"-":>11}' for p in pages))

print('\n### 3. Against the first check (same pages, same languages, same scoring)')
first = {}
for line in open(FIRST, encoding='utf-8'):
    m = re.match(r'PAGE (\S+) .* cer ([\d.]+) ', line)
    if m: first[m.group(1)] = float(m.group(2))
base = runs.get(('EXP', 'base'), {})
diffs = []
for p in sorted(base):
    c = 100 * lev(truth(p), clean(base[p])) / len(truth(p))
    if p in first: diffs.append((p, first[p], c))
same = [d for d in diffs if abs(d[1] - d[2]) < 0.06]
print(f'pages whose `base` CER equals the first check to 0.05 points: {len(same)} of {len(diffs)}')
for p, a, b in diffs:
    if abs(a - b) >= 0.06: print(f'   differs: {p}: first check {a:.1f}, base now {b:.2f}')

print('\n### 4. Turkish and English: every setting against `base` (pooled CER %, clean and photographed)')
for g in ['Turkish clean', 'Turkish photo', 'English clean', 'English photo']:
    b = cache.get((('EXP', 'base'), g), (float('nan'),))[0]
    print(f'{g}: base {b:.2f} |', ' | '.join(f'{k[1]} {cache[(k, g)][0]:.2f}' for k in keys if (k, g) in cache and k != ('EXP', 'base')))

print('\n### 5. What the errors are, Arabic + mixed pages: setting, then counts over the pages ar1-ar4 and mx2 (clean)')
tokens = re.compile(r'[A-Za-z0-9][A-Za-z0-9@./:\-]{2,}')
print(f'{"setting":18}{"Latin words not on page":>25}{"numbers/codes/Latin exact":>27}{"Arabic comma kept":>19}{"title line found":>18}')
for k in keys:
    alien = got = want = comma_t = comma_k = title = npages = 0
    for p in ['ar1', 'ar2', 'ar3', 'ar4', 'mx2']:
        if p not in runs[k]: continue
        npages += 1
        raw_t = open(f'{T}\\{p}.txt', encoding='utf-8').read(); t = clean(raw_t); o = clean(runs[k][p])
        tl = {m.group(0).lower() for m in re.finditer(r'[A-Za-z]{2,}', t)}
        alien += sum(1 for m in re.finditer(r'[A-Za-z]{2,}', o) if m.group(0).lower() not in tl)
        w = {m.group(0) for m in tokens.finditer(t)}; want += len(w); got += sum(1 for x in w if x in o)
        comma_t += t.count('\u060C'); comma_k += min(t.count('\u060C'), o.count('\u060C'))
        if p != 'mx2': title += clean(raw_t.split('\n')[0])[:12] in o
    print(f'{k[0][0] + ":" + k[1]:18}{alien:25d}{got:20d} of {want:<3d}{comma_k:13d} of {comma_t:<3d}{title:15d} of 4')

print('\n### 6. Examples (base against the setting with the lowest Arabic-clean CER): words of the truth that were wrong')
best = min((k for k in keys if (k, 'Arabic clean') in cache and k[1] != 'base'), key=lambda k: cache[(k, 'Arabic clean')][0], default=None)
for p in ['ar1', 'ar3', 'mx2', 'ar4_photo']:
    if ('EXP', 'base') not in runs or best is None or p not in runs[best]: continue
    tw = truth(p).split(' ')
    def bad(o):
        sm = difflib.SequenceMatcher(None, tw, clean(o).split(' '), autojunk=False)
        return {(' '.join(tw[a:b]), ' '.join(clean(o).split(' ')[c:d])) for tag, a, b, c, d in sm.get_opcodes() if tag != 'equal'}
    b0, b1 = bad(runs[('EXP', 'base')][p]), bad(runs[best][p])
    print(f'-- {p}: wrong words in base {len(b0)}, in {best[1]} {len(b1)}')
    print('   fixed by', best[1] + ':', [x[0][:25] + ' -> (was ' + x[1][:20] + ')' for x in sorted(b0 - {y for y in b1 if True}, key=str) if x[0] not in {y[0] for y in b1}][:5])
    print('   still wrong:', [x[0][:25] + ' -> ' + x[1][:20] for x in sorted(b1, key=str)][:6])
