"""A worst case for split: 200 pages that all draw the same 3 MB picture (one shared object)."""
import os
import sys

path = sys.argv[1]
pages = 200
w = h = 1000
img = os.urandom(w * h * 3)  # incompressible, 3,000,000 bytes
objs = {}
objs[1] = b"<< /Type /Catalog /Pages 2 0 R >>"
kids = " ".join("%d 0 R" % (4 + i) for i in range(pages))
objs[2] = ("<< /Type /Pages /Kids [%s] /Count %d >>" % (kids, pages)).encode()
objs[3] = (b"<< /Type /XObject /Subtype /Image /Width %d /Height %d /ColorSpace /DeviceRGB /BitsPerComponent 8 /Length %d >>\nstream\n" % (w, h, len(img))) + img + b"\nendstream"
font = 4 + 2 * pages
for i in range(pages):
    objs[4 + i] = ("<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents %d 0 R /Resources << /XObject << /Im1 3 0 R >> /Font << /F1 %d 0 R >> >> >>" % (4 + pages + i, font)).encode()
for i in range(pages):
    c = ("q 400 0 0 400 100 300 cm /Im1 Do Q BT /F1 24 Tf 72 760 Td (SHARED %d) Tj ET" % (i + 1)).encode()
    objs[4 + pages + i] = b"<< /Length %d >>\nstream\n" % len(c) + c + b"\nendstream"
objs[font] = b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"
out = bytearray(b"%PDF-1.4\n")
off = {}
for n in sorted(objs):
    off[n] = len(out)
    out += b"%d 0 obj\n" % n + objs[n] + b"\nendobj\n"
x = len(out)
size = max(objs) + 1
out += b"xref\n0 %d\n0000000000 65535 f \n" % size
for n in range(1, size):
    out += b"%010d 00000 n \n" % off[n]
out += b"trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" % (size, x)
open(path, "wb").write(out)
print(len(out))
