"""Reads a folder of pages the way the app does (OcrChannel.kt, layout mode), in parallel.
Spike only; runs inside the doxora-tess-bench-pdf image.

  python3 run_set.py /in /out [--dpi-file f] [--flat f] [--workers 4] [--only a,b]
                     [--no-second] [--no-strip] [--arabic langs] [--tessdata dir] [-- extra tesseract arguments]

For each page: made smaller when over 2,600 pixels, straightened (1 to 10 degrees, confidence >= 15), flattened when its name is
in --flat (the pages needsFlatBackground names, tool/ocr_lighting_check.dart), read with
psm 3 and the noise filter off (ocr/), its foot strip from 88 % with psm 6 (strips/), and for
a page with Arabic the second reading with the Latin letters forbidden (bl/).

--dpi-file has `name dpi` lines: the app gives the resolution only for a page drawn from a
PDF; a picture gets none and the engine guesses.

Languages by name, as a person would choose them: ?_ar*, s_doc* ara+eng; ?_tr* tur+eng;
?_en* eng; anything else all three.

Time and peak memory of each reading go to /out/times.tsv. They are of this computer.
"""
import ctypes
import os
import subprocess
import sys
import time
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor

LATIN = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'
P = ctypes.c_void_p
lept = ctypes.CDLL('libleptonica.so.6')
for name, res, args in [
    ('pixRead', P, [ctypes.c_char_p]),
    ('pixConvertTo8', P, [P, ctypes.c_int]),
    ('pixDeskewGeneral', P, [P, ctypes.c_int, ctypes.c_float, ctypes.c_float, ctypes.c_int, ctypes.c_int,
                             ctypes.POINTER(ctypes.c_float), ctypes.POINTER(ctypes.c_float)]),
    ('pixBackgroundNormMorph', P, [P, P, ctypes.c_int, ctypes.c_int, ctypes.c_int]),
    ('pixScale', P, [P, ctypes.c_float, ctypes.c_float]),
    ('pixClipRectangle', P, [P, P, P]),
    ('boxCreate', P, [ctypes.c_int] * 4),
    ('pixGetWidth', ctypes.c_int, [P]),
    ('pixGetHeight', ctypes.c_int, [P]),
    ('pixWrite', ctypes.c_int, [ctypes.c_char_p, P, ctypes.c_int]),
]:
    f = getattr(lept, name)
    f.restype, f.argtypes = res, args


def option(name, fallback=None):
    return argv[argv.index(name) + 1] if name in argv else fallback


argv = sys.argv[1:]
extra = []
if '--' in argv:
    i = argv.index('--')
    argv, extra = argv[:i], argv[i + 1:]
src, dst = argv[0], argv[1]
workers = int(option('--workers', '4'))
only = set(option('--only', '').split(',')) - {''}
flat = {l.strip() for l in open(option('--flat'))} if option('--flat') else set()
dpis = dict(l.split() for l in open(option('--dpi-file')) if l.strip()) if option('--dpi-file') else {}
for d in ('prep', 'prep_strips', 'ocr', 'strips', 'bl'):
    os.makedirs(os.path.join(dst, d), exist_ok=True)


def langs(name):
    kind = name[1:4]
    if kind == '_ar' or name.startswith('s_doc'):
        return option('--arabic', 'ara+eng')
    return {'_tr': 'tur+eng', '_en': 'eng'}.get(kind, 'ara+tur+eng')


def prepare(name, path):
    pix = lept.pixConvertTo8(lept.pixRead(path.encode()), 0)
    notes = []
    longest = max(lept.pixGetWidth(pix), lept.pixGetHeight(pix))
    if longest > 2600:  # ocrLongSide
        pix = lept.pixScale(pix, 2600 / longest, 2600 / longest)
        notes.append('made smaller')
    a, c = ctypes.c_float(0), ctypes.c_float(0)
    turned = lept.pixDeskewGeneral(pix, 0, 30.0, 5.0, 0, 0, ctypes.byref(a), ctypes.byref(c))
    if turned and 1.0 <= abs(a.value) <= 10.0 and c.value >= 15.0:
        pix = turned
        notes.append('turned %.2f' % a.value)
    if name in flat:
        pix = lept.pixBackgroundNormMorph(pix, None, 16, 3, 200)
        notes.append('flattened')
    w, h = lept.pixGetWidth(pix), lept.pixGetHeight(pix)
    top = int(h * 0.88 + 0.5)
    page, strip = f'{dst}/prep/{name}.png', f'{dst}/prep_strips/{name}.png'
    lept.pixWrite(page.encode(), pix, 3)
    lept.pixWrite(strip.encode(), lept.pixClipRectangle(pix, lept.boxCreate(0, top, w, h - top), None), 3)
    return page, strip, f'{w}x{h}', notes


def read(job):
    name, kind, path, out, more = job
    dpi = ['--dpi', dpis[name]] if name in dpis else []
    cmd = ['tesseract', path, out, '-l', langs(name), '--tessdata-dir', option('--tessdata', '/tessdata'), *dpi, *more, *extra,
           '-c', 'tessedit_create_txt=1', '-c', 'tessedit_create_hocr=1']
    t = time.perf_counter()
    p = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                         env={**os.environ, 'OMP_THREAD_LIMIT': '1'})
    _, status, use = os.wait4(p.pid, 0)
    return name, kind, (time.perf_counter() - t) * 1000, use.ru_maxrss / 1024, status


jobs, info = [], {}
files = [f for f in sorted(os.listdir(src))
         if os.path.splitext(f)[1].lower() in ('.png', '.jpg', '.jpeg') and (not only or os.path.splitext(f)[0] in only)]
# In processes of their own: the peak memory the system reports for a child starts from
# the size of the process that starts it, so this one must stay small.
with ProcessPoolExecutor(min(workers, 4)) as pool:
    prepared = dict(zip(files, pool.map(prepare, [os.path.splitext(f)[0] for f in files],
                                        [os.path.join(src, f) for f in files])))
for file in files:
    name, ext = os.path.splitext(file)
    page, strip, size, notes = prepared[file]
    info[name] = (size, notes)
    rows = ['-c', 'textord_noise_rejrows=0']
    jobs.append((name, 'main', page, f'{dst}/ocr/{name}', rows))
    if '--no-strip' not in argv:
        jobs.append((name, 'strip', strip, f'{dst}/strips/{name}', [*rows, '--psm', '6']))
    if langs(name) != 'eng' and '_tr' not in name and '--no-second' not in argv:
        jobs.append((name, 'second', page, f'{dst}/bl/{name}', [*rows, '-c', 'tessedit_char_blacklist=' + LATIN]))
start = time.perf_counter()
with ThreadPoolExecutor(workers) as pool:
    done = list(pool.map(read, jobs))
with open(f'{dst}/times.tsv', 'w') as f:
    for name, kind, ms, mb, status in done:
        f.write(f'{name}\t{kind}\t{ms:.0f}\t{mb:.0f}\t{status}\n')
        if status:
            print('FAILED', name, kind, status)
for name, (size, notes) in info.items():
    print(f'{name:18s} {size:>10s} dpi {dpis.get(name, "-"):>4s} {", ".join(notes)}')
print(f'{len(done)} readings in {time.perf_counter() - start:.0f} s')
