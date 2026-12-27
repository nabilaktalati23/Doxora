import sys, hashlib, re
sys.path.insert(0, '.')
import pdfinspect as pi
def imgs(path):
    d = open(path, 'rb').read(); objs = pi.load(d); out = []
    for n, (h, st) in objs.items():
        if st is not None and b'/Image' in h: out.append((n, len(st), hashlib.sha256(st).hexdigest()[:10], h[:200]))
    return out, d
a, da = imgs(sys.argv[1]); b, db = imgs(sys.argv[2])
sa = {(l, h) for _, l, h, _ in a}; sb = {(l, h) for _, l, h, _ in b}
print('src images', len(a), 'out images', len(b), 'identical (len,hash) pairs', len(sa & sb))
print('src sample', a[0][1:3], a[0][3][:150]); print('out sample', b[0][1:3], b[0][3][:150])
only = [x for x in b if (x[1], x[2]) not in sa][:3]
print('out not in src', [(x[0], x[1], x[2]) for x in only])
