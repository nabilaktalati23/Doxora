import struct, zlib, sys, glob, os
# montage: all given raw renders side by side (BGRA -> RGBA), 8 px gaps, on a grey ground
files = sys.argv[2:]
imgs = []
for p in files:
    d = open(p, 'rb').read(); w, h, _ = struct.unpack('<III', d[:12]); px = d[12:12 + w * h * 4]
    rows = []
    for y in range(h):
        r = bytearray(px[y * w * 4:(y + 1) * w * 4]); r[0::4], r[2::4] = r[2::4], r[0::4]; rows.append(bytes(r))
    imgs.append((w, h, rows))
H = max(i[1] for i in imgs); W = sum(i[0] for i in imgs) + 8 * (len(imgs) + 1)
out = []
for y in range(H):
    line = bytearray(b'\x90\x90\x90\xff' * W); x = 8
    for w, h, rows in imgs:
        if y < h: line[x * 4:(x + w) * 4] = rows[y]
        x += w + 8
    out.append(b'\x00' + bytes(line))
def ch(t, b): c = struct.pack('>I', len(b)) + t + b; return c + struct.pack('>I', zlib.crc32(t + b) & 0xffffffff)
open(sys.argv[1], 'wb').write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', W, H, 8, 6, 0, 0, 0)) + ch(b'IDAT', zlib.compress(b''.join(out), 1)) + ch(b'IEND', b''))
print(W, H)
