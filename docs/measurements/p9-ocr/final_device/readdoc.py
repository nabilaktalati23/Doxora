"""Reads one document of the library with the OCR screen of the app and scores page 1.
usage: python readdoc.py <document name> <languages: ar,tr,en> <truth name or -> [wait seconds]"""
import re, sys, time, io, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ui
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
name, langs, truth = sys.argv[1], set(sys.argv[2].split(',')), sys.argv[3]
limit = float(sys.argv[4]) if len(sys.argv) > 4 else 240
CHIPS = {'العربية': 'ar', 'Türkçe': 'tr', 'English': 'en'}

def has(pattern):
    return [n for n in ui.nodes() if re.search(pattern, n[0]) or re.search(pattern, n[1])]

# 1. back to the Tools tab
for _ in range(6):
    if has(r'^Araçlar'): break
    ui.guard(); ui.adb('shell', 'input', 'keyevent', '4'); time.sleep(1)
# 2. open the document in "Metin çıkar"
ui.tap_text('^Araçlar'); time.sleep(2)
ui.tap_text('Metin çıkar'); time.sleep(2)
ui.guard()
for _ in range(25):
    ui.adb('shell', 'input', 'swipe', '540', '1300', '540', '2200', '150')
time.sleep(0.6)
pat = '^' + re.escape(name) + ', '
for _ in range(60):
    hit = has(pat)
    if hit: break
    ui.adb('shell', 'input', 'swipe', '540', '2000', '540', '1300', '250'); time.sleep(0.6)
ui.tap_text(pat); time.sleep(3)
# 3. the setup screen (or the text of an earlier read: read it again)
if not has('Metni oku'):
    ui.tap_text('Diğer seçenekler'); time.sleep(1); ui.tap_text('Yeniden oku'); time.sleep(2)
# 4. the languages
for n in ui.raw_nodes():
    pass
for tx, d, x, y, a in ui.raw_nodes():
    if d in CHIPS:
        want = CHIPS[d] in langs
        if (a.get('selected') == 'true') != want:
            ui.tap(x, y); time.sleep(0.5)
# 5. read and time
ui.tap_text('Metni oku')
t = time.time(); status = 'timeout'
while time.time() - t < limit:
    if has(r'Önceki sayfa|Sonraki sayfa'): status = 'done'; break
    if has(r'Tekrar dene|okunamadı|hata|başarısız'): status = 'failed'; break
    time.sleep(1.5)
print(f'{name} [{sys.argv[2]}]: {status} after {time.time() - t:.1f} s')
if status == 'done' and truth != '-':
    import collect_text
    parts = collect_text.collect()
    text = '\n'.join(parts)
    open(rf'{ui.SP}\final\{name}_screen.txt', 'w', encoding='utf-8').write(text)
    from fastlev import lev
    tr = collect_text.clean(open(f'{collect_text.T}\\{truth}.txt', encoding='utf-8').read()); got = collect_text.clean(text)
    print(f'  page 1: {len(parts)} paragraphs | CER {100 * lev(tr, got) / len(tr):.1f} % | WER {100 * lev(tr.split(" "), got.split(" ")) / len(tr.split(" ")):.1f} %')
