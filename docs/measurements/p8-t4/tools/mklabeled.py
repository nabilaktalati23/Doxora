"""Plain PDFs whose pages say which file and page they are (for the order check of P8-T4)."""
import sys


def build(path, tag, pages):
    objs = {}
    objs[1] = b"<< /Type /Catalog /Pages 2 0 R >>"
    kids = " ".join("%d 0 R" % (3 + i) for i in range(pages))
    objs[2] = ("<< /Type /Pages /Kids [%s] /Count %d >>" % (kids, pages)).encode()
    font = 3 + 2 * pages
    for i in range(pages):
        objs[3 + i] = ("<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents %d 0 R "
                       "/Resources << /Font << /F1 %d 0 R >> >> >>" % (3 + pages + i, font)).encode()
    for i in range(pages):
        text = "BT /F1 40 Tf 72 700 Td (MRG %s%d) Tj ET" % (tag, i + 1)
        data = text.encode()
        objs[3 + pages + i] = b"<< /Length %d >>\nstream\n" % len(data) + data + b"\nendstream"
    objs[font] = b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"
    out = bytearray(b"%PDF-1.4\n")
    offs = {}
    for n in sorted(objs):
        offs[n] = len(out)
        out += b"%d 0 obj\n" % n + objs[n] + b"\nendobj\n"
    x = len(out)
    size = max(objs) + 1
    out += b"xref\n0 %d\n0000000000 65535 f \n" % size
    for n in range(1, size):
        out += b"%010d 00000 n \n" % offs[n]
    out += b"trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" % (size, x)
    open(path, "wb").write(out)


base = sys.argv[1]
for tag, pages in (("A", 3), ("B", 2), ("C", 4)):
    build("%s/dxr_m_%s.pdf" % (base, tag), tag, pages)
print("ok")
