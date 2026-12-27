"""Times the readings of every picture of /in with Tesseract (the settings of the app),
and the peak memory of each. Spike only; runs inside the doxora-tess-bench-py image.

  python3 timing.py /in /strips <runs>

For each page: the main reading (psm 3, 200 dpi, noise filter off), the same with the
Latin letters forbidden (the second reading of an Arabic page), and the foot strip
(psm 6). Each is run `runs` times; the median wall time and the peak resident memory of
the process are printed. The numbers are of this computer (inside Docker), not of a phone.
"""
import os, subprocess, sys, time, statistics

src, strips, runs = sys.argv[1], sys.argv[2], int(sys.argv[3])
LATIN = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'
BASE = ['--tessdata-dir', '/tessdata', '--dpi', '200', '-c', 'textord_noise_rejrows=0']


def langs(name):
    return 'ara+eng' if name.startswith(('s_ar', 'r_ar', 's_doc')) else 'tur+eng' if name.startswith(('s_tr', 'r_tr')) else 'eng'


def run(path, lang, extra):
    cmd = ['tesseract', path, '/tmp/out', '-l', lang] + BASE + extra + ['-c', 'tessedit_create_hocr=1']
    t = time.perf_counter()
    p = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    _, status, ru = os.wait4(p.pid, 0)
    return (time.perf_counter() - t) * 1000, ru.ru_maxrss / 1024


def median_run(path, lang, extra):
    r = [run(path, lang, extra) for _ in range(runs)]
    return statistics.median(x[0] for x in r), max(x[1] for x in r)


print('%-18s %-7s %9s %9s %9s %9s' % ('page', 'langs', 'main ms', '2nd ms', 'strip ms', 'peak MB'))
for name in sorted(os.listdir(src)):
    if not name.lower().endswith(('.jpg', '.png')):
        continue
    stem = os.path.splitext(name)[0]
    lang = langs(stem)
    main_ms, mem = median_run(os.path.join(src, name), lang, [])
    second = ''
    if 'ara' in lang:
        ms, _ = median_run(os.path.join(src, name), lang, ['-c', 'tessedit_char_blacklist=' + LATIN])
        second = '%9.0f' % ms
    strip_path = os.path.join(strips, name)
    strip = ''
    if os.path.exists(strip_path):
        ms, _ = median_run(strip_path, lang, ['--psm', '6'])
        strip = '%9.0f' % ms
    print('%-18s %-7s %9.0f %9s %9s %9.0f' % (stem, lang, main_ms, second or '-', strip or '-', mem))
