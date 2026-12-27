"""Repairs the truth of the real pages against the printed page, and writes it with its
structure (so that the reading order can be measured, not only the letters).

  python fix_truth.py <fetched truth dir> <out dir>

`fetch_real.py` turns wiki code into text and loses what stands inside templates it does
not know: headings, lines of verse, an indented paragraph, table captions. It also leaves
wiki code in the text (`ac|20||ac|15`, a category line, the description of a photograph)
and invisible soft hyphens. An engine that reads such a page correctly was charged with
errors it did not make. Every change below was made by looking at the picture of the page.
A repair whose old text is not found stops the script, so none is skipped in silence.

What is NOT changed: the spelling and the punctuation of the transcription where it is
more modern than the print. The evaluation reports a second figure that sets those apart
(`--fold`), instead of rewriting the truth.

Marks of the working text: `# ` heading, `^ ` running head, `$ ` foot of the page,
`@ ` page number, `| a | b` a row of a table, a blank line between paragraphs.
"""
import json
import re
import sys
from pathlib import Path

SOFT_HYPHEN = chr(0xAD)

TABLE_31 = """Table 3-1 Visibility criteria for STOP sign

| 85th percentile speed of private cars on major road | Visibility distance along major road
| (mph) | (m)
| 20 | 15
| 30 | 30
| 40 | 45
| 50 | 70
| 60 | 90
| 70 | 120
"""
TABLE_32 = """Table 3-2 Size of STOP sign

| 85th percentile speed of private cars approaching on minor road | Size of STOP sign
| (mph) | (mm)
| Up to 30 | 750
| 31 to 40 | 900 (750)
| 41 to 50 | 1200 (900)
| Over 50 | 1200

# GIVE WAY SIGNS
"""
TABLE_33 = """Table 3-3 Size of GIVE WAY sign

| 85th percentile speed of private cars approaching on minor road | Size of GIVE WAY sign
| (mph) | (mm)
| Up to 30 | 600
| 31 to 40 | 750 (600)
| 41 to 50 | 900 (750)
| 51 to 60 | 1200 (900)
| Over 60 | 1200 (1500)
"""
FIGURE_602 = """600 (750) (900) (1200) (1500)

GIVE WAY

602 Junction controlled by a GIVE WAY sign

May be used only in conjunction with the markings to diagrams 1003 and 1023 and may be used with diagram 608, 611.1, 774, 778 or 778.1
"""

# name -> list of (kind, old, new); kind: 'text' plain, 're' a regular expression (dotall)
FIXES = {
    'r_ar_qutb61': [
        ('start', '', '@ - ٥٧ -\n\n'),
        ('text', 'فى الإنتاج وأشمل', 'فى الإنتاج.\n\nوأشمل'),
        ('text', 'ويعد المجتمع للأفراد.', 'ويعد المجتمع للأفراد.\n\n# مشكلة العمل والأجور'),
        ('text', 'يجعل الدولة من حقوق', 'يجعل للدولة من حقوق'),
    ],
    'r_ar_qutb71': [
        ('start', '', '@ - ٦٧ -\n\n'),
        ('text', 'للعمل ما استطاع.', 'للعمل ما استطاع.\n\n# مشكلات أخرى يحلها الإسلام'),
        ('text', 'التىي تبرز', 'التى نبرز'),
        ('text', 'المجتمعات الدولية فالإسلام', 'المجتمعات الدولية. فالإسلام'),
        ('text', 'ثلاثمائة', 'ثلثمائة'),
    ],
    'r_ar_amthal177': [
        ('start', '', '# حرف التاء\n\n'),
        ('re', r'\n(?=[٠-٩]{3} - «)', '\n\n'),
        ('re', r'»\n', '»\n\n'),
        ('text', 'فى المستطرف بلفظه.', 'فى المستطرف بلفظه.(١)\n\n$ (١) ج ١ ص ٤٣'),
        ('re', r'\n+تصنيف:.*$', ''),
    ],
    'r_ar_amthal531': [
        ('start', '', '# حرف النون\n\n'),
        ('re', r'\n(?=[٠-٩]{4} - «)', '\n\n'),
        ('re', r'» ?\n', '»\n\n'),
        ('text', 'وفى المعنى لبعضهم:',
         'وفى المعنى لبعضهم:\n\nإذا ما رأيت فتى ماجداً فكن بابنه سيىء الاعتقاد\n\nفلست ترى من نجيب نجيبا ولا تلد النار غير الرماد'),
        ('text', 'وقال آخر في عكسه:',
         'وقال آخر في عكسه:\n\nإذا ما رأيت فتى ماجدا فظن بعقل أبيه السخف\n\nفلا يخرج اللب غير القشور ولا يلد الدر غير الصدف'),
        ('re', r'\n+تصنيف:.*$', '\n\n@ (٣٣)'),
    ],
    'r_ar_lab36': [
        ('start', '', '@ - ٣٧ -\n\n'),
        ('first', '{{وسط|}}', '# ص'),
        ('first', '{{وسط|}}', '# ض'),
        ('re', r'\n+تصنيف:.*$', ''),
    ],
    'r_tr_biyogaz9': [
        ('start', '', '^ Halis DEVİREN / Cumali İLKILIÇ / Selman AYDIN\n\n'),
        ('re', r'\n\[Tek başına[^\]]*\]\n', '\n'),
        ('text', '4.3. Biyogazın Diğer', '# 4.3. Biyogazın Diğer'),
        ('text', 'enerjisi üretmektir', 'enerjisi üretimektir'),  # so printed
        ('re', r'çerçevesiz\|250px\n\[[^\]]*\]\n', 'Tarım\n\nBiyogaz\n\nÇevre\n\nEnerji\n'),
        ('text', 'ortak kullanımı. Year/Yıl', 'ortak kullanımı\n\n$ Year/Yıl'),
        ('re', r' 87$', '\n\n@ 87'),
    ],
    'r_tr_madonna25': [('start', '', '^ KÜRK MANTOLU MADONNA 25\n\n')],
    'r_tr_madonna107': [('re', r'^KÜRK MANTOLU MADONNA 107', '^ KÜRK MANTOLU MADONNA 107\n\n')],
    'r_tr_covid': [
        ('start', '', 'TÜRKİYE CUMHURİYETİ CUMHURBAŞKANLIĞI İLETİŞİM BAŞKANLIĞI\n\n'),
        ('re', r'BASIN AÇIKLAMASI ?', '# BASIN AÇIKLAMASI'),
        ('re', r'\nUlaştırma ve Altyapı Bakanlığı Sivil', '\n\n1. Ulaştırma ve Altyapı Bakanlığı Sivil'),
        ('re', r'\nAnılan', '\n\n2. Anılan'),
        ('re', r'\nBaşvuru yapan', '\n\n3. Başvuru yapan'),
        ('re', r'\nBu şekilde', '\n\n4. Bu şekilde'),
        ('text', 'başvuracaldardır', 'başvuracaklardır'),
        ('re', r'alınacaklardır\n\. ?\n', 'alınacaklardır.\n\n'),
    ],
    'r_en_indian228': [('re', r'^182 THE AMERICAN INDIAN', '^ 182 THE AMERICAN INDIAN\n\n')],
    'r_en_uksign14': [
        ('re', r'^Visibility distances', '^ STOP AND GIVE WAY SIGNS\n\n3.9 Visibility distances'),
        ('re', r'\{\|bc.*?ac\|70\|\|ac\|120\n', TABLE_31),
        ('text', ' The visibility distance in table', '3.10 The visibility distance in table'),
        ('text', ' The appropriate size for the STOP', '3.11 The appropriate size for the STOP'),
        ('re', r'\{\|bc.*?ac\|Over 50\|\|ac\|1200\n', TABLE_32),
        ('text', ' Where there is a GIVE WAY sign (diagram 602), regulation 16 requires that:',
         '3.12 Where there is a GIVE WAY sign (diagram 602), regulation 16 requires that:\n\n'
         'No vehicle shall cross the transverse line shown in diagram 1003 nearer to the major road at '
         'the side of which that line is placed, or if that line is not clearly visible, enter that major '
         'road, so as to be likely to endanger the driver of or any passenger in any other vehicle or to '
         'cause that driver to change the speed or course of his vehicle in order to avoid an accident.'),
        ('text', ' The GIVE WAY sign, together', '3.13 The GIVE WAY sign, together'),
    ],
    'r_en_uksign15': [
        ('re', r'^STOP AND GIVE WAY SIGNS\n', '^ STOP AND GIVE WAY SIGNS\n\n'),
        ('text', 'not used in with priority', 'not used in conjuction with priority'),  # so printed
        ('re', r'\{\{right block.*?\}\}', FIGURE_602),
        ('re', r'\{\|ba.*?ac\|1200 \(1500\)\n', TABLE_33),
        ('text', ' The appropriate size for the GIVE', '3.14 The appropriate size for the GIVE'),
        ('text', ' The STOP and GIVE WAY signs must', '# ROAD MARKINGS\n\n3.15 The STOP and GIVE WAY signs must'),
        ('text', ' The signs should be sited as close',
         '# SITING OF STOP AND GIVE WAY SIGNS\n\n3.16 The signs should be sited as close'),
        ('text', ' The signs should be sited on the left', '3.17 The signs should be sited on the left'),
        ('re', r'If there is13$', 'If there is\n\n@ 13'),
    ],
    'r_tr_mektup': [],
}

# A page that is one table of rows whose first columns are often empty: each printed row is
# one row of the truth.
ROWS = {'r_en_dnb152'}


def rows_of_errata(text):
    """The rows of the errata page: a row starts at a page, column or line number and ends
    after its remark."""
    body = text.split('&#160;', 1)[1].rsplit('}', 1)[0]
    parts = [p.strip() for p in body.split('\n') if p.strip() and p.strip() != 'valign=top']
    number = re.compile(r'^(\d+(-\d+)?|i{1,2}|l\.l\.|\d+(-\d+)? f\.e\.)$')
    rows, now = [], []
    for p in parts:
        now.append(p)
        if not number.match(p):
            rows.append(now)
            now = []
    rows = [[' '.join(r)] for r in rows]
    text = '^ ERRATA-VOLUME XXIII\n\n| Page Col. Line\n' + '\n'.join('| ' + r[0] for r in rows) + '\n\n@ 142'
    # two entries whose names stand inside links the fetch dropped
    for old, new in (('for (1778-1866) [q. v.]. read , afterwards',
                      'for Charles Grant (1778-1866) [q. v.]. read Thomas Spring-Rice, afterwards'),
                     ('181 ii 25 Grey, Elizabeth', 'ii 25 Grey, Elizabeth')):
        assert old in text, old
        text = text.replace(old, new)
    return text


def fix(name, text):
    text = text.replace(SOFT_HYPHEN, '').replace('\r', '')
    if name in ROWS:
        return rows_of_errata(text)
    for kind, old, new in FIXES[name]:
        if kind == 'start':
            text = new + text.lstrip()
        elif kind in ('text', 'first'):
            assert old in text, f'{name}: not found: {old!r}'
            text = text.replace(old, new, 1)
        else:
            text, n = re.subn(old, lambda _: new, text, flags=re.S)
            assert n, f'{name}: no match: {old!r}'
    return text


def blocks_of(text):
    out = []
    for part in re.split(r'\n\s*\n', text):
        part = part.strip()
        if not part:
            continue
        lines = part.split('\n')
        if all(l.lstrip().startswith('|') for l in lines):
            rows = [[c.strip() for c in l.strip().lstrip('|').split('|')] for l in lines]
            out.append({'type': 'table', 'rows': rows})
            continue
        mark, rest = part[:2], ' '.join(part.split())
        kind = {'# ': 'heading', '^ ': 'header', '$ ': 'footer', '@ ': 'pagenum'}.get(mark)
        block = {'type': kind or 'paragraph', 'text': rest[2:] if kind else rest}
        if kind == 'heading':
            block['level'] = 1
        out.append(block)
    return out


def plain(blocks):
    parts = []
    for b in blocks:
        parts.append('\n'.join('\t'.join(r) for r in b['rows']) if b['type'] == 'table' else b['text'])
    return '\n\n'.join(parts) + '\n'


def main(src, dst):
    src, dst = Path(src), Path(dst)
    dst.mkdir(parents=True, exist_ok=True)
    for f in sorted(src.glob('*.txt')):
        blocks = blocks_of(fix(f.stem, f.read_text(encoding='utf-8')))
        rtl = f.stem.startswith('r_ar')
        (dst / f.name).write_text(plain(blocks), encoding='utf-8', newline='\n')
        (dst / f'{f.stem}.json').write_text(
            json.dumps({'dir': 'rtl' if rtl else 'ltr', 'blocks': blocks}, ensure_ascii=False), encoding='utf-8')
        print(f'{f.stem:18s} {len(blocks):3d} blocks')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
