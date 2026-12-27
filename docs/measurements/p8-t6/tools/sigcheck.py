"""Verifies the CMS signature of a PDF against its own /ByteRange with openssl.
usage: sigcheck.py file.pdf  ->  prints: no signature | ByteRange does not cover the file | signature VALID | signature INVALID"""
import re, subprocess, sys, os, tempfile

d = open(sys.argv[1], 'rb').read()
m = re.search(rb'/ByteRange\s*\[\s*(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s*\]', d)
if not m:
    print('no signature (no /ByteRange)')
    sys.exit(0)
a, b, c, e = map(int, m.groups())
covers = (a == 0 and c + e == len(d))
print('ByteRange', (a, b, c, e), 'file length', len(d), 'covers whole file:', covers)
if not (b <= len(d) and c <= len(d)):
    print('signature INVALID (ByteRange outside the file)')
    sys.exit(0)
region = d[b:c]
hexs = re.sub(rb'[^0-9A-Fa-f]', b'', region).decode()
hexs = hexs.rstrip('0')
if len(hexs) % 2:
    hexs += '0'
if not hexs:
    print('signature INVALID (empty Contents)')
    sys.exit(0)
tmp = tempfile.mkdtemp()
open(tmp + '/sig.der', 'wb').write(bytes.fromhex(hexs))
open(tmp + '/data.bin', 'wb').write(d[a:a + b] + d[c:c + e])
r = subprocess.run(['openssl', 'cms', '-verify', '-inform', 'DER', '-in', tmp + '/sig.der', '-content', tmp + '/data.bin', '-binary', '-noverify', '-out', os.devnull], capture_output=True)
print('signature VALID (digest matches the signed bytes)' if r.returncode == 0 else 'signature INVALID: ' + r.stderr.decode()[:120].strip())
