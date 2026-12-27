"""Deskews every picture of /in with Leptonica's pixDeskewGeneral, with the same
arguments as the Android wrapper's `Skew.deskew(pix, angleAndConfidence)` (sweep
range 30, sweep step 5, the rest default), and writes PNGs to /out. Prints the angle
and the confidence found. Spike only; runs inside the doxora-tess-bench-py image.

  python3 deskew.py /in /out [min_confidence] [min_angle_degrees]
"""
import ctypes, os, sys

lept = ctypes.CDLL('libleptonica.so.6')
lept.pixRead.restype = ctypes.c_void_p
lept.pixRead.argtypes = [ctypes.c_char_p]
lept.pixDeskewGeneral.restype = ctypes.c_void_p
lept.pixDeskewGeneral.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_float, ctypes.c_float,
                                  ctypes.c_int, ctypes.c_int, ctypes.POINTER(ctypes.c_float),
                                  ctypes.POINTER(ctypes.c_float)]
lept.pixWrite.argtypes = [ctypes.c_char_p, ctypes.c_void_p, ctypes.c_int]
lept.pixConvertTo8.restype = ctypes.c_void_p
lept.pixConvertTo8.argtypes = [ctypes.c_void_p, ctypes.c_int]
lept.pixGetWidth.argtypes = [ctypes.c_void_p]
lept.pixGetHeight.argtypes = [ctypes.c_void_p]

src, dst = sys.argv[1], sys.argv[2]
min_conf = float(sys.argv[3]) if len(sys.argv) > 3 else 0.0
min_angle = float(sys.argv[4]) if len(sys.argv) > 4 else 0.5
for name in sorted(os.listdir(src)):
    if not name.lower().endswith(('.png', '.jpg', '.jpeg')):
        continue
    pix = lept.pixRead(os.path.join(src, name).encode())
    grey = lept.pixConvertTo8(pix, 0)          # the app sends 8-bit grey
    angle = ctypes.c_float(0)
    conf = ctypes.c_float(0)
    out = lept.pixDeskewGeneral(grey, 0, 30.0, 5.0, 0, 0, ctypes.byref(angle), ctypes.byref(conf))
    stem = os.path.splitext(name)[0]
    use = out and abs(angle.value) >= min_angle and conf.value >= min_conf
    lept.pixWrite(os.path.join(dst, stem + '.png').encode(), out if use else grey, 3)
    print(f'{stem:34s} angle {angle.value:6.2f}  confidence {conf.value:5.2f}  {"rotated" if use else "kept"}')
