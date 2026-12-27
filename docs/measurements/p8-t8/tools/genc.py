"""c_rich_big.pdf for the P8-T8 spike: the rich 12-page file of the P8-T6 spike (outline, links, page labels, form field,
Info, XMP, rotations) with a real JPEG scan page behind the text of every page (6 distinct JPEGs, shared by two pages each).
usage: genc.py scan.pdf out.pdf   (the JPEGs are taken from the DCT streams of scan.pdf)"""
import os, re, sys, zlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen
from gen import W, hexu

scan = open(sys.argv[1], 'rb').read()
jpegs = []
for m in re.finditer(rb'<<([^>]*?/DCTDecode[^>]*?)>>\s*stream\r?\n', scan):
    hdr = m.group(1)
    ln = int(re.search(rb'/Length\s+(\d+)', hdr).group(1))
    wd = int(re.search(rb'/Width\s+(\d+)', hdr).group(1))
    ht = int(re.search(rb'/Height\s+(\d+)', hdr).group(1))
    jpegs.append((scan[m.end():m.end() + ln], wd, ht))
print('jpegs', len(jpegs), [len(j[0]) for j in jpegs])

# Patch the generator: the same file with a /Bg image on every page, drawn first.
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'gen.py')).read()
start = src.index('def rich(path):')
end = src.index('def signed(path):')
code = src[start:end]
code = code.replace("CAT, PAGES, PA, PB, INFO, XMP, OUT, O1, O11, O2, LAB, ACRO, FONT, IMG1, IMG2, FIELD = range(1, 17)",
                    "CAT, PAGES, PA, PB, INFO, XMP, OUT, O1, O11, O2, LAB, ACRO, FONT, IMG1, IMG2, FIELD = range(1, 17)\n    BG0 = 200  # 6 background images: objects 200..205")
# the background XObject in every page's resources and content
code = code.replace("        res = '/Font << /F1 %d 0 R >>' % FONT\n",
                    "        res = '/Font << /F1 %d 0 R >>' % FONT\n        bgi = (i - 1) // 2\n        xo = ' /Bg %d 0 R' % (BG0 + bgi)\n")
code = code.replace("            res += ' /XObject << /Im %d 0 R >>' % IMG1\n", "            xo += ' /Im %d 0 R' % IMG1\n")
code = code.replace("            res += ' /XObject << /Im %d 0 R >>' % IMG2\n", "            xo += ' /Im %d 0 R' % IMG2\n")
code = code.replace("        annots = {1:", "        res += ' /XObject <<%s >>' % xo\n        annots = {1:")
code = code.replace("        t = 'BT /F1 48 Tf 72 700 Td (ROT P%02d) Tj ET' % i\n",
                    "        t = 'q %d 0 0 %d 0 0 cm /Bg Do Q BT /F1 48 Tf 72 700 Td (ROT P%02d) Tj ET' % (wd, ht, i)\n")
code = code.replace("    w.write(path, CAT, INFO)",
                    "    for k, (jd, jw, jh) in enumerate(JPEGS):\n        w.stream(BG0 + k, '/Type /XObject /Subtype /Image /Width %d /Height %d /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode' % (jw, jh), jd)\n    w.write(path, CAT, INFO)")
ns = {'W': W, 'hexu': hexu, 'zlib': zlib, 'JPEGS': jpegs}
exec(code, ns)
ns['rich'](sys.argv[2])
print(sys.argv[2], os.path.getsize(sys.argv[2]))
