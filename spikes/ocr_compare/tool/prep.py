"""The reading preparation of the app (OcrChannel.kt, layout mode), done with the same
Leptonica calls so the measurements on this computer follow what the phone does:

  1. straighten the page when the tilt is 1 to 10 degrees and found with confidence
     >= 15 (Skew.deskew);
  2. flatten the background (AdaptiveMap.backgroundNormMorph, reduction 16, size 3,
     background value 200) for the pictures listed in the flatten file, which are the
     ones the app's own rule (needsFlatBackground, tool/ocr_lighting_check.dart) names.

  python3 prep.py /in /out <flatten list file or ->  [deskew yes|no] [flatten yes|no]
Spike only; runs inside the doxora-tess-bench-py image.
"""
import ctypes, os, sys

lept = ctypes.CDLL('libleptonica.so.6')
P = ctypes.c_void_p
lept.pixRead.restype = P
lept.pixRead.argtypes = [ctypes.c_char_p]
lept.pixConvertTo8.restype = P
lept.pixConvertTo8.argtypes = [P, ctypes.c_int]
lept.pixDeskewGeneral.restype = P
lept.pixDeskewGeneral.argtypes = [P, ctypes.c_int, ctypes.c_float, ctypes.c_float, ctypes.c_int, ctypes.c_int,
                                  ctypes.POINTER(ctypes.c_float), ctypes.POINTER(ctypes.c_float)]
lept.pixBackgroundNormMorph.restype = P
lept.pixBackgroundNormMorph.argtypes = [P, P, ctypes.c_int, ctypes.c_int, ctypes.c_int]
lept.pixWrite.argtypes = [ctypes.c_char_p, P, ctypes.c_int]

src, dst = sys.argv[1], sys.argv[2]
flatten_list = set()
if len(sys.argv) > 3 and sys.argv[3] != '-':
    flatten_list = {l.strip() for l in open(sys.argv[3]) if l.strip()}
do_deskew = (sys.argv[4] if len(sys.argv) > 4 else 'yes') == 'yes'
do_flatten = (sys.argv[5] if len(sys.argv) > 5 else 'yes') == 'yes'
for name in sorted(os.listdir(src)):
    if not name.lower().endswith(('.png', '.jpg', '.jpeg')):
        continue
    stem = os.path.splitext(name)[0]
    pix = lept.pixConvertTo8(lept.pixRead(os.path.join(src, name).encode()), 0)
    note = []
    if do_deskew:
        a, c = ctypes.c_float(0), ctypes.c_float(0)
        turned = lept.pixDeskewGeneral(pix, 0, 30.0, 5.0, 0, 0, ctypes.byref(a), ctypes.byref(c))
        if turned and 1.0 <= abs(a.value) <= 10.0 and c.value >= 15.0:
            pix = turned
            note.append('turned %.2f' % a.value)
    if do_flatten and stem in flatten_list:
        pix = lept.pixBackgroundNormMorph(pix, None, 16, 3, 200)
        note.append('flattened')
    lept.pixWrite(os.path.join(dst, stem + '.png').encode(), pix, 3)
    print('%-30s %s' % (stem, ', '.join(note) or 'as is'))
