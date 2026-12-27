"""Rewrites r_rich12.pdf with a cross-reference stream and object streams (the structure of modern PDFs) -> r_objstm12.pdf"""
import re, struct, sys, zlib
sys.path.insert(0, '.')
import pdfinspect as pi
data = open('r_rich12.pdf', 'rb').read()
objs = pi.load(data)
root = 1; info = 4
plain = {n: h for n, (h, st) in objs.items() if st is None}
streams = {n: (h, st) for n, (h, st) in objs.items() if st is not None}
osn = max(objs) + 1; xrn = osn + 1
order = sorted(plain)
body = b''; idx = b''
for n in order:
    idx += b'%d %d ' % (n, len(body)); body += plain[n] + b'\n'
first = len(idx)
os_data = zlib.compress(idx + body, 9)
out = bytearray(b'%PDF-1.7\n%\xe2\xe3\xcf\xd3\n'); offs = {}
for n in sorted(streams):
    h, st = streams[n]
    offs[n] = len(out)
    hd = re.sub(rb'/Length\s+\d+', b'', h)
    out += b'%d 0 obj\n' % n + hd.rstrip(b' >') + b' /Length %d >>\nstream\n' % len(st) + st + b'\nendstream\nendobj\n'
offs[osn] = len(out)
out += b'%d 0 obj\n<< /Type /ObjStm /N %d /First %d /Filter /FlateDecode /Length %d >>\nstream\n' % (osn, len(order), first, len(os_data)) + os_data + b'\nendstream\nendobj\n'
xr_off = len(out)
size = xrn + 1
rows = bytearray()
for n in range(size):
    if n == 0: rows += struct.pack('>BIH', 0, 0, 65535)
    elif n in order: rows += struct.pack('>BIH', 2, osn, order.index(n))
    elif n in offs: rows += struct.pack('>BIH', 1, offs[n], 0)
    elif n == xrn: rows += struct.pack('>BIH', 1, xr_off, 0)
    else: rows += struct.pack('>BIH', 0, 0, 0)
xr = zlib.compress(bytes(rows), 9)
out += b'%d 0 obj\n<< /Type /XRef /Size %d /W [1 4 2] /Root %d 0 R /Info %d 0 R /Filter /FlateDecode /Length %d >>\nstream\n' % (xrn, size, root, info, len(xr)) + xr + b'\nendstream\nendobj\n'
out += b'startxref\n%d\n%%%%EOF\n' % xr_off
open('r_objstm12.pdf', 'wb').write(out); print(len(out))
