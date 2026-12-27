import sys, hashlib, zlib
sys.path.insert(0, '.')
import pdfinspect as pi
def dec(path):
    d = open(path, 'rb').read(); objs = pi.load(d); out = []
    for n, (h, st) in objs.items():
        if st is not None and b'/Image' in h:
            raw = zlib.decompress(st) if b'FlateDecode' in h else st
            out.append(hashlib.sha256(raw).hexdigest())
    return sorted(out)
a = dec(sys.argv[1]); b = dec(sys.argv[2])
print('decoded image data identical:', a == b, len(a), len(b))
