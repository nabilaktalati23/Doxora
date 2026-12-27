"""Protected test PDFs with AES: V4/R4 (AESV2, 128-bit) and V5/R6 (AESV3, 256-bit), made from the specification with
the AES of the openssl command line. usage: mkaes.py out_dir"""
import hashlib, os, struct, subprocess, sys

PAD = bytes.fromhex('28BF4E5E4E758A4164004E56FFFA01082E2E00B6D0683E802F0CA9FE6453697A')


def aes(key, iv, data, pad=True, ecb=False):
    bits = len(key) * 8
    mode = 'ecb' if ecb else 'cbc'
    cmd = ['openssl', 'enc', '-aes-%d-%s' % (bits, mode), '-K', key.hex()]
    if not ecb:
        cmd += ['-iv', iv.hex()]
    if not pad:
        cmd += ['-nopad']
    return subprocess.run(cmd, input=data, capture_output=True, check=True).stdout


def rc4(key, data):
    S = list(range(256)); j = 0
    for i in range(256):
        j = (j + S[i] + key[i % len(key)]) & 255; S[i], S[j] = S[j], S[i]
    i = j = 0; out = bytearray()
    for b in data:
        i = (i + 1) & 255; j = (j + S[i]) & 255; S[i], S[j] = S[j], S[i]; out.append(b ^ S[(S[i] + S[j]) & 255])
    return bytes(out)


def pad32(p): return (p.encode('latin1') + PAD)[:32]


def build(path, enc_dict, enc_stream, pages=3, id_hex=''):
    objs = {1: b'<< /Type /Catalog /Pages 2 0 R >>'}
    objs[2] = ('<< /Type /Pages /Kids [%s] /Count %d >>' % (' '.join('%d 0 R' % (3 + i) for i in range(pages)), pages)).encode()
    font = 3 + 2 * pages
    for i in range(pages):
        objs[3 + i] = ('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents %d 0 R /Resources << /Font << /F1 %d 0 R >> >> >>' % (3 + pages + i, font)).encode()
        n = 3 + pages + i
        txt = ('BT /F1 40 Tf 72 700 Td (AES TEST P%d) Tj ET' % (i + 1)).encode()
        enc = enc_stream(n, txt)
        objs[n] = b'<< /Length %d >>\nstream\n' % len(enc) + enc + b'\nendstream'
    objs[font] = b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>'
    encn = font + 1
    objs[encn] = enc_dict
    out = bytearray(b'%PDF-1.7\n'); offs = {}
    for n in sorted(objs):
        offs[n] = len(out); out += b'%d 0 obj\n' % n + objs[n] + b'\nendobj\n'
    x = len(out); N = max(objs) + 1
    out += b'xref\n0 %d\n0000000000 65535 f \n' % N
    for n in range(1, N): out += b'%010d 00000 n \n' % offs[n]
    out += b'trailer\n<< /Size %d /Root 1 0 R /Encrypt %d 0 R /ID [<%s> <%s>] >>\nstartxref\n%d\n%%%%EOF\n' % (N, encn, id_hex.encode(), id_hex.encode(), x)
    open(path, 'wb').write(out)


def aes128(path, user, owner):
    P = -4
    fid = hashlib.md5(b'doxora-aes128').digest()
    h = hashlib.md5(pad32(owner)).digest()
    for _ in range(50): h = hashlib.md5(h).digest()
    k = h[:16]; O = rc4(k, pad32(user))
    for i in range(1, 20): O = rc4(bytes(b ^ i for b in k), O)
    h = hashlib.md5(pad32(user) + O + struct.pack('<i', P) + fid).digest()
    for _ in range(50): h = hashlib.md5(h[:16]).digest()
    key = h[:16]
    u = hashlib.md5(PAD + fid).digest(); u = rc4(key, u)
    for i in range(1, 20): u = rc4(bytes(b ^ i for b in key), u)
    U = u + b'\x00' * 16

    def stream(n, data):
        okey = hashlib.md5(key + struct.pack('<I', n)[:3] + b'\x00\x00' + b'sAlT').digest()[:16]
        iv = os.urandom(16)
        return iv + aes(okey, iv, data)

    d = ('<< /Filter /Standard /V 4 /R 4 /Length 128 /P %d /O <%s> /U <%s> /CF << /StdCF << /AuthEvent /DocOpen /CFM /AESV2 /Length 16 >> >> /StmF /StdCF /StrF /StdCF >>' % (P, O.hex(), U.hex())).encode()
    build(path, d, stream, id_hex=fid.hex())


def hash2b(pw, salt, udata):
    K = hashlib.sha256(pw + salt + udata).digest()
    i = 0
    while True:
        K1 = (pw + K + udata) * 64
        E = aes(K[:16], K[16:32], K1, pad=False)
        m = sum(E[:16]) % 3
        K = [hashlib.sha256, hashlib.sha384, hashlib.sha512][m](E).digest()
        i += 1
        if i >= 64 and E[-1] <= i - 32:
            break
    return K[:32]


def aes256(path, user, owner):
    P = -4
    fk = os.urandom(32)
    upw, opw = user.encode(), owner.encode()
    vs, ks = os.urandom(8), os.urandom(8)
    U = hash2b(upw, vs, b'') + vs + ks
    UE = aes(hash2b(upw, ks, b''), b'\x00' * 16, fk, pad=False)
    ovs, oks = os.urandom(8), os.urandom(8)
    O = hash2b(opw, ovs, U) + ovs + oks
    OE = aes(hash2b(opw, oks, U), b'\x00' * 16, fk, pad=False)
    perms = struct.pack('<i', P) + b'\xff\xff\xff\xff' + b'T' + b'adb' + os.urandom(4)
    PERMS = aes(fk, b'', perms, pad=False, ecb=True)

    def stream(n, data):
        iv = os.urandom(16)
        return iv + aes(fk, iv, data)

    d = ('<< /Filter /Standard /V 5 /R 6 /Length 256 /P %d /O <%s> /OE <%s> /U <%s> /UE <%s> /Perms <%s> /CF << /StdCF << /AuthEvent /DocOpen /CFM /AESV3 /Length 32 >> >> /StmF /StdCF /StrF /StdCF >>' % (P, O.hex(), OE.hex(), U.hex(), UE.hex(), PERMS.hex())).encode()
    build(path, d, stream, id_hex=hashlib.md5(b'doxora-aes256').hexdigest())


if __name__ == '__main__':
    d = sys.argv[1]
    aes128(os.path.join(d, 'r_prot_aes128.pdf'), 'aes128pw', 'owner128')
    aes256(os.path.join(d, 'r_prot_aes256.pdf'), 'aes256pw', 'owner256')
    for f in ('r_prot_aes128.pdf', 'r_prot_aes256.pdf'):
        print(f, os.path.getsize(os.path.join(d, f)))
