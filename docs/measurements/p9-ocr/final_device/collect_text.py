"""Collects the text the OCR screen shows for the current page (scrolling it) and scores it against a truth file.
usage: python collect_text.py <truth name or -> [out.txt]"""
import re, sys, time, io, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ui
from fastlev import lev

T = r'C:\Projects\Doxora\spikes\ocr_compare\_work\truth'
marks = re.compile('[\u064B-\u065F\u0670\u0640\u200E\u200F\u202A-\u202E]')
def clean(s):
    s = marks.sub('', s); s = re.sub('[\u2010-\u2015]', '-', s)
    return re.sub(r'\s+', ' ', s).strip()
SKIP = re.compile(r'^(Geri|Diğer seçenekler|Önceki sayfa|Sonraki sayfa|Sayfa \d+ / \d+)$')

def collect(max_swipes=12):
    seen, order, stable = set(), [], 0
    for _ in range(max_swipes):
        new = 0
        for tx, d, x, y, c, b in ui.nodes():
            if tx and len(tx) > 3 and not SKIP.match(tx) and y > 250 and y < 2250 and tx not in seen:
                seen.add(tx); order.append(tx); new += 1
        stable = stable + 1 if new == 0 else 0
        if stable >= 2: break
        ui.adb('shell', 'input', 'swipe', '540', '1700', '540', '900', '300'); time.sleep(0.8)
    for _ in range(max_swipes):  # back to the top
        ui.adb('shell', 'input', 'swipe', '540', '900', '540', '1900', '150')
    return order

if __name__ == '__main__':
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
    parts = collect()
    text = '\n'.join(parts)
    if len(sys.argv) > 2: open(sys.argv[2], 'w', encoding='utf-8').write(text)
    print(f'{len(parts)} paragraphs, {len(clean(text))} characters on the screen')
    if sys.argv[1] != '-':
        tr = clean(open(f'{T}\\{sys.argv[1]}.txt', encoding='utf-8').read()); got = clean(text)
        print(f'CER vs {sys.argv[1]}: {100 * lev(tr, got) / len(tr):.1f} %  ({lev(tr, got)} edits / {len(tr)} chars) | WER {100 * lev(tr.split(" "), got.split(" ")) / len(tr.split(" ")):.1f} %')
