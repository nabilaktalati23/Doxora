"""Round two of the accuracy study: the candidates on the first set (the original pages and
their photographs) and on the independent second set (three other degradations of the
same twelve pages). Scoring is the one of the study: CER = character edits / characters of
the cleaned truth, WER = word edits / words, both pooled (sum over sum); truth untouched.
usage: python -I round2_report.py <set1 dir with CAND__*.txt> <set1 results> <set2 dir> <set2 results>"""
import re, io, sys, os, glob, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
D1, R1, D2, R2 = sys.argv[1:5]
T = r'C:\Projects\Doxora\spikes\ocr_compare\_work\truth'
marks = re.compile('[\u064B-\u065F\u0670\u0640\u200E\u200F\u202A-\u202E]')
def clean(s):
    s = marks.sub('', s); s = re.sub('[\u2010-\u2015]', '-', s)
    return re.sub(r'\s+', ' ', s).strip()
from fastlev import lev   # exact bit-parallel edit distance (checked against the textbook version)
def baseof(p): return re.sub(r'(_photo|_b\d)$', '', p)
_t = {}
def truth(p):
    b = baseof(p)
    if b not in _t: _t[b] = clean(open(f'{T}\\{b}.txt', encoding='utf-8').read())
    return _t[b]
def kind(p):
    b = baseof(p); return 'Arabic' if b.startswith('ar') else 'Turkish' if b.startswith('tr') else 'English' if b.startswith('en') else 'Mixed'
def safe(s): return re.sub(r'[^A-Za-z0-9_.-]', '_', s)
ORDER = ['base', 'psm6', 'unsharp', 'bgnorm', 'psm6+unsharp', 'psm6+bgnorm', 'bgnorm+unsharp']

class Set:
    def __init__(self, d, results, label):
        self.label = label; self.text = {}; self.ms = collections.defaultdict(list); self.conf = collections.defaultdict(dict); self.rss = 0
        for f in glob.glob(f'{d}\\CAND__*.txt'):
            m = re.match(r'CAND__(.+?)__(.+)\.txt$', os.path.basename(f))
            self.text[(m.group(1), m.group(2))] = clean(open(f, encoding='utf-8').read())
        for line in open(results, encoding='utf-8'):
            m = re.match(r'CAND (\S+) (\S+) read (\d+) ms cer ([\d.]+) conf (\d+) rss (\d+) MB', line)
            if m:
                self.ms[m.group(1)].append((m.group(2), int(m.group(3)))); self.conf[m.group(1)][m.group(2)] = int(m.group(5)); self.rss = max(self.rss, int(m.group(6)))
        self.pages = sorted({p for s, p in self.text})
        self.err = {}; self.werr = {}
        for (s, p), t in self.text.items():
            tr = truth(p); self.err[(s, p)] = lev(tr, t); self.werr[(s, p)] = lev(tr.split(' '), t.split(' '))
    def get(self, s, p): return self.text[(safe(s), p)]
    def e(self, s, p): return self.err[(safe(s), p)]
    def w(self, s, p): return self.werr[(safe(s), p)]
    def groups(self):
        gs = collections.OrderedDict()
        for p in self.pages:
            k = kind(p); v = p[len(baseof(p)):] or ''
            gs.setdefault(f'{k} {"clean" if v == "" else "photo" if v == "_photo" else v[1:]}', []).append(p)
        return gs
    def pooled(self, choice, pages):
        n = sum(len(truth(p)) for p in pages); nw = sum(len(truth(p).split(' ')) for p in pages)
        ce = sum(self.e(choice(p), p) for p in pages); we = sum(self.w(choice(p), p) for p in pages)
        return 100 * ce / n, 100 * we / nw
    def medoid(self, names):
        def pick(p):
            d = {s: sum(lev(self.get(s, p), self.get(o, p)) for o in names if o != s) for s in names}
            return min(names, key=lambda s: (d[s], s != 'base'))
        return pick

def table(S, title, merge_b=False):
    print(f'\n##### {title}')
    pol = collections.OrderedDict()
    for s in ORDER: pol[f'always {s}'] = (lambda s: (lambda p: s))(s)
    pol['AGREE3 base/psm6/unsharp'] = S.medoid(['base', 'psm6', 'unsharp'])
    pol['AGREE4 + bgnorm'] = S.medoid(['base', 'psm6', 'unsharp', 'bgnorm'])
    pol['AGREE7 all seven'] = S.medoid(ORDER)
    pol['ORACLE of the 7 (ceiling)'] = lambda p: min(ORDER, key=lambda s: S.e(s, p))
    gs = S.groups()
    if merge_b:   # one column per kind for the three variants together, then per variant for Arabic
        cols = collections.OrderedDict()
        for k in ['Arabic', 'Turkish', 'English', 'Mixed']:
            cols[f'{k} (b1-b3)'] = [p for p in S.pages if kind(p) == k]
        for v in ['b1', 'b2', 'b3']:
            cols[f'Arabic {v}'] = [p for p in S.pages if kind(p) == 'Arabic' and p.endswith('_' + v)]
    else:
        cols = gs
    print(f'{"policy":28}' + ''.join(f'{c[:17]:>20}' for c in cols) + '   worse-than-base pages')
    for name, ch in pol.items():
        cells = []
        for c, ps in cols.items():
            ce, we = S.pooled(ch, ps); cells.append(f'{ce:8.1f} /{we:6.1f}    ')
        worse = [p for p in S.pages if S.e(ch(p), p) > S.e('base', p)]
        print(f'{name:28}' + ''.join(f'{c:>20}' for c in cells) + f'   {len(worse)} of {len(S.pages)}')
    print('(each cell: CER % / WER %)')
    return pol

S1 = Set(D1, R1, 'set 1'); S2 = Set(D2, R2, 'set 2')
p1 = table(S1, 'SET 1: the original 12 pages and their 11 photographs (same pages as step A)')
p2 = table(S2, 'SET 2: independent set, 12 pages x 3 other degradations', merge_b=True)

print('\n##### time per page (ms, mean) and peak RSS of the tool; confidence of the engine (mean)')
for S in (S1, S2):
    print(S.label, 'peak RSS during the run:', S.rss, 'MB')
    print(f'{"setting":16}{"Arabic":>9}{"Turkish":>9}{"English":>9}{"Mixed":>9}{"all":>8}{"conf Arabic":>13}')
    for s in ORDER:
        if s not in S.ms: continue
        def mean(k): v = [ms for p, ms in S.ms[s] if kind(p) == k]; return sum(v) / len(v) if v else 0
        cf = [c for p, c in S.conf[s].items() if kind(p) == 'Arabic']
        print(f'{s:16}{mean("Arabic"):9.0f}{mean("Turkish"):9.0f}{mean("English"):9.0f}{mean("Mixed"):9.0f}{sum(ms for p, ms in S.ms[s]) / len(S.ms[s]):8.0f}{sum(cf) / len(cf) if cf else 0:13.1f}')

print('\n##### set 1 against set 2, Arabic photographs, CER % / WER %: does the choice hold on pictures it was not chosen on?')
a1 = [p for p in S1.pages if kind(p) == 'Arabic' and p.endswith('_photo')]
a2 = [p for p in S2.pages if kind(p) == 'Arabic']
print(f'{"policy":28}{"set 1 (4 photos)":>22}{"set 2 (12 pictures)":>24}')
for name in p1:
    c1, w1 = S1.pooled(p1[name], a1); c2, w2 = S2.pooled(p2[name], a2)
    print(f'{name:28}{c1:12.1f} /{w1:6.1f}{c2:14.1f} /{w2:6.1f}')
print('\nper Arabic page of set 2: CER % of base | psm6 | unsharp | AGREE3 choice')
ag = p2['AGREE3 base/psm6/unsharp']
for p in a2:
    print(f'  {p:9} {100*S2.e("base",p)/len(truth(p)):5.1f} | {100*S2.e("psm6",p)/len(truth(p)):5.1f} | {100*S2.e("unsharp",p)/len(truth(p)):5.1f} | {ag(p)} -> {100*S2.e(ag(p),p)/len(truth(p)):5.1f}')
