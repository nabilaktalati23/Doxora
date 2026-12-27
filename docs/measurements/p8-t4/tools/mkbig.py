import sys, os, hashlib
path, payload = sys.argv[1], int(sys.argv[2])
head = b"%PDF-1.4\n"
objs = []
def obj(n, body): return b"%d 0 obj\n" % n + body + b"\nendobj\n"
parts = [head]
off = {}
cur = len(head)
def add(n, body):
    global cur
    b = obj(n, body); off[n] = cur; parts.append(b); cur += len(b)
add(1, b"<< /Type /Catalog /Pages 2 0 R >>")
add(2, b"<< /Type /Pages /Kids [3 0 R] /Count 1 >>")
add(3, b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>")
txt = b"BT /F1 30 Tf 72 700 Td (DXR P8T4 BIG TEST FILE) Tj ET"
add(4, b"<< /Length %d >>\nstream\n" % len(txt) + txt + b"\nendstream")
add(5, b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>")
# object 6: a very large stream that nothing refers to (a valid PDF may hold such an object)
pre = b"6 0 obj\n<< /Length %d >>\nstream\n" % payload
post = b"\nendstream\nendobj\n"
with open(path, "wb") as f:
    for p in parts: f.write(p)
    off[6] = cur
    f.write(pre)
    chunk = b"\x00" * (4 * 1024 * 1024)
    left = payload
    while left > 0:
        n = min(left, len(chunk)); f.write(chunk[:n]); left -= n
    f.write(post)
    xref_at = cur + len(pre) + payload + len(post)
    x = b"xref\n0 7\n0000000000 65535 f \n"
    for n in range(1, 7): x += b"%010d 00000 n \n" % off[n]
    x += b"trailer\n<< /Size 7 /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" % xref_at
    f.write(x)
print(os.path.getsize(path))
