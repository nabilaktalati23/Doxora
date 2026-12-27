"""Test PDFs for the P8-T6 spike: a rich 12-page file (rotations, inherited Rotate, mixed sizes, outline, links,
page labels, form field, Info, XMP, images) and a digitally signed file (a real CMS signature made with openssl)."""
import os, subprocess, sys, zlib, hashlib


def hexu(s):
    return '<FEFF' + s.encode('utf-16-be').hex().upper() + '>'


class W:
    def __init__(self):
        self.objs = {}

    def add(self, n, body):
        self.objs[n] = body if isinstance(body, bytes) else body.encode('latin1')

    def stream(self, n, d, data):
        self.add(n, ('<< %s /Length %d >>\nstream\n' % (d, len(data))).encode('latin1') + data + b'\nendstream')

    def write(self, path, root, info=None):
        out = bytearray(b'%PDF-1.7\n%\xe2\xe3\xcf\xd3\n')
        offs = {}
        for n in sorted(self.objs):
            offs[n] = len(out)
            out += b'%d 0 obj\n' % n + self.objs[n] + b'\nendobj\n'
        x = len(out)
        size = max(self.objs) + 1
        out += b'xref\n0 %d\n0000000000 65535 f \n' % size
        for n in range(1, size):
            out += (b'%010d 00000 n \n' % offs[n]) if n in offs else b'0000000000 65535 f \n'
        tr = '<< /Size %d /Root %d 0 R %s >>' % (size, root, ('/Info %d 0 R' % info) if info else '')
        out += b'trailer\n' + tr.encode('latin1') + b'\nstartxref\n%d\n%%%%EOF\n' % x
        open(path, 'wb').write(out)
        return offs, bytes(out)


def rich(path):
    w = W()
    N = 12
    CAT, PAGES, PA, PB, INFO, XMP, OUT, O1, O11, O2, LAB, ACRO, FONT, IMG1, IMG2, FIELD = range(1, 17)
    pg = {i: 20 + 3 * (i - 1) for i in range(1, N + 1)}  # page object, content object, spare

    def ct(i):
        return pg[i] + 1

    w.add(CAT, '<< /Type /Catalog /Pages %d 0 R /Outlines %d 0 R /PageLabels %d 0 R /AcroForm %d 0 R /Lang (en-US) /Metadata %d 0 R >>' % (PAGES, OUT, LAB, ACRO, XMP))
    w.add(PAGES, '<< /Type /Pages /Kids [%d 0 R %d 0 R] /Count %d >>' % (PA, PB, N))
    w.add(PA, '<< /Type /Pages /Parent %d 0 R /Kids [%s] /Count 6 >>' % (PAGES, ' '.join('%d 0 R' % pg[i] for i in range(1, 7))))
    w.add(PB, '<< /Type /Pages /Parent %d 0 R /Rotate 90 /Kids [%s] /Count 6 >>' % (PAGES, ' '.join('%d 0 R' % pg[i] for i in range(7, 13))))
    w.add(INFO, '<< /Title %s /Author %s /Subject (rotation spike) /Creator (spike generator) /CreationDate (D:20261201120000Z) >>' % (hexu('Başlık ve عنوان'), hexu('Doxora Spike')))
    xmp = b'<?xpacket begin="\xef\xbb\xbf" id="W5M0MpCehiHzreSzNTczkc9d"?><x:xmpmeta xmlns:x="adobe:ns:meta/"><rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"><rdf:Description xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title><rdf:Alt><rdf:li xml:lang="x-default">XMP-TITLE-MARK</rdf:li></rdf:Alt></dc:title></rdf:Description></rdf:RDF></x:xmpmeta><?xpacket end="w"?>'
    w.stream(XMP, '/Type /Metadata /Subtype /XML', xmp)
    w.add(FONT, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>')

    def img(seed):
        raw = bytes(((x * 4 + seed) & 255, (y * 4) & 255, (x + y + seed) & 255)[c] for y in range(64) for x in range(64) for c in range(3))
        return zlib.compress(raw, 9)

    w.stream(IMG1, '/Type /XObject /Subtype /Image /Width 64 /Height 64 /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode', img(10))
    w.stream(IMG2, '/Type /XObject /Subtype /Image /Width 64 /Height 64 /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode', img(90))
    w.add(OUT, '<< /Type /Outlines /First %d 0 R /Last %d 0 R /Count 3 >>' % (O1, O2))
    w.add(O1, '<< /Title %s /Parent %d 0 R /Next %d 0 R /First %d 0 R /Last %d 0 R /Count 1 /Dest [%d 0 R /XYZ 0 800 0] >>' % (hexu('Bölüm 1'), OUT, O2, O11, O11, pg[1]))
    w.add(O11, '<< /Title %s /Parent %d 0 R /Dest [%d 0 R /XYZ 0 800 0] >>' % (hexu('القسم 1.1'), O1, pg[3]))
    w.add(O2, '<< /Title (Chapter 2) /Parent %d 0 R /Prev %d 0 R /Dest [%d 0 R /XYZ 0 800 0] >>' % (OUT, O1, pg[7]))
    w.add(LAB, '<< /Nums [0 << /S /r >> 4 << /S /D /St 1 /P (p-) >>] >>')
    w.add(ACRO, '<< /Fields [%d 0 R] /DA (/Helv 0 Tf 0 g) >>' % FIELD)
    sizes = {i: (595, 842) for i in range(1, N + 1)}
    sizes[2] = (612, 792)
    sizes[6] = (842, 595)
    own = {2: 90, 3: 180, 4: 270, 11: 0, 12: 180}  # /Rotate on the page itself
    GOTO, URI, NOTE = 90, 91, 92
    for i in range(1, N + 1):
        wd, ht = sizes[i]
        box = '[0 0 %d %d]' % (wd, ht)
        extra = ''
        if i == 9:
            box = '[-50 -50 545 792]'
            extra += ' /CropBox [0 0 500 700]'
        if i in own:
            extra += ' /Rotate %d' % own[i]
        res = '/Font << /F1 %d 0 R >>' % FONT
        if i == 1:
            res += ' /XObject << /Im %d 0 R >>' % IMG1
        if i == 3:
            res += ' /XObject << /Im %d 0 R >>' % IMG2
        annots = {1: [GOTO, URI], 2: [NOTE], 3: [FIELD]}.get(i)
        a = (' /Annots [%s]' % ' '.join('%d 0 R' % x for x in annots)) if annots else ''
        parent = PA if i <= 6 else PB
        w.add(pg[i], '<< /Type /Page /Parent %d 0 R /MediaBox %s%s /Contents %d 0 R /Resources << %s >>%s >>' % (parent, box, extra, ct(i), res, a))
        t = 'BT /F1 48 Tf 72 700 Td (ROT P%02d) Tj ET' % i
        if i in (1, 3):
            t += ' q 128 0 0 128 72 500 cm /Im Do Q'
        w.stream(ct(i), '', t.encode())
    w.add(GOTO, '<< /Type /Annot /Subtype /Link /Rect [72 400 300 440] /Border [0 0 1] /Dest [%d 0 R /XYZ 0 800 0] >>' % pg[5])
    w.add(URI, '<< /Type /Annot /Subtype /Link /Rect [72 340 300 380] /Border [0 0 1] /A << /S /URI /URI (https://example.com/doxora-link) >> >>')
    w.add(NOTE, '<< /Type /Annot /Subtype /Text /Rect [400 700 430 730] /Contents (NOTE-MARK) /Name /Note >>')
    w.add(FIELD, '<< /Type /Annot /Subtype /Widget /FT /Tx /T (name) /V (FIELD-VALUE-MARK) /Rect [72 300 300 330] /F 4 /P %d 0 R /DA (/Helv 12 Tf 0 g) >>' % pg[3])
    w.write(path, CAT, INFO)


def signed(path):
    d = os.path.dirname(os.path.abspath(path))
    key, crt = os.path.join(d, 'k.pem'), os.path.join(d, 'c.pem')
    if not os.path.exists(crt):
        subprocess.run(['openssl', 'req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-keyout', key, '-out', crt, '-days', '30', '-subj', '/CN=Doxora Spike'], check=True, capture_output=True)
    SIGLEN = 8192
    w = W()
    CAT, PAGES, P1, P2, C1, C2, FONT, ACRO, SIG, ANN = range(1, 11)
    w.add(CAT, '<< /Type /Catalog /Pages %d 0 R /AcroForm %d 0 R >>' % (PAGES, ACRO))
    w.add(PAGES, '<< /Type /Pages /Kids [%d 0 R %d 0 R] /Count 2 >>' % (P1, P2))
    w.add(FONT, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>')
    w.add(P1, '<< /Type /Page /Parent %d 0 R /MediaBox [0 0 595 842] /Contents %d 0 R /Resources << /Font << /F1 %d 0 R >> >> /Annots [%d 0 R] >>' % (PAGES, C1, FONT, ANN))
    w.add(P2, '<< /Type /Page /Parent %d 0 R /MediaBox [0 0 595 842] /Contents %d 0 R /Resources << /Font << /F1 %d 0 R >> >> >>' % (PAGES, C2, FONT))
    w.stream(C1, '', b'BT /F1 40 Tf 72 700 Td (SIGNED P1) Tj ET')
    w.stream(C2, '', b'BT /F1 40 Tf 72 700 Td (SIGNED P2) Tj ET')
    w.add(ACRO, '<< /Fields [%d 0 R] /SigFlags 3 >>' % ANN)
    w.add(ANN, '<< /Type /Annot /Subtype /Widget /FT /Sig /T (Signature1) /Rect [72 100 300 160] /F 132 /P %d 0 R /V %d 0 R >>' % (P1, SIG))
    PH = '<' + '0' * (SIGLEN * 2) + '>'
    br = '/ByteRange [0 0000000000 0000000000 0000000000]'
    w.add(SIG, '<< /Type /Sig /Filter /Adobe.PPKLite /SubFilter /adbe.pkcs7.detached %s /Contents %s /M (D:20261212100000Z) /Name (Doxora Spike) >>' % (br, PH))
    offs, data = w.write(path, CAT)
    cstart = data.index(b'/Contents <' + b'0' * 16) + len(b'/Contents ')
    cend = cstart + len(PH)
    new = '/ByteRange [0 %010d %010d %010d]' % (cstart, cend, len(data) - cend)
    assert len(new) == len(br)
    data = data.replace(br.encode(), new.encode())
    signed_part = data[:cstart] + data[cend:]
    open(os.path.join(d, 'sp.bin'), 'wb').write(signed_part)
    r = subprocess.run(['openssl', 'cms', '-sign', '-binary', '-in', os.path.join(d, 'sp.bin'), '-signer', crt, '-inkey', key, '-outform', 'DER', '-md', 'sha256', '-noattr'], capture_output=True, check=True)
    sig = r.stdout.hex().upper()
    assert len(sig) <= SIGLEN * 2
    data = data[:cstart] + b'<' + sig.ljust(SIGLEN * 2, '0').encode() + b'>' + data[cend:]
    open(path, 'wb').write(data)


if __name__ == '__main__':
    d = sys.argv[1]
    rich(os.path.join(d, 'r_rich12.pdf'))
    signed(os.path.join(d, 'r_signed.pdf'))
    for f in ('r_rich12.pdf', 'r_signed.pdf'):
        print(f, os.path.getsize(os.path.join(d, f)), hashlib.sha256(open(os.path.join(d, f), 'rb').read()).hexdigest()[:16])
