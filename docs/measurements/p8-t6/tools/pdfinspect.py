"""A small independent reader for the spike (shares no code with Doxora or pdfrx): objects (also in object streams), the
page tree with inherited attributes, annotations, outline, labels, metadata and image stream hashes.
usage: pdfinspect.py file.pdf [--json]"""
import hashlib, json, re, sys, zlib

OBJ = re.compile(rb'(?<![0-9])(\d+)\s+(\d+)\s+obj\b')


def load(data):
    objs = {}      # num -> (dict_text_bytes, stream_bytes_or_None)
    for m in OBJ.finditer(data):
        n = int(m.group(1))
        start = m.end()
        end = data.find(b'endobj', start)
        if end < 0:
            continue
        body = data[start:end]
        s = body.find(b'stream')
        stream = None
        head = body
        if s >= 0 and (body[:s].count(b'<<') >= 1):
            # stream data: between 'stream\r?\n' and the last 'endstream'
            ds = s + 6
            if body[ds:ds + 2] == b'\r\n':
                ds += 2
            elif body[ds:ds + 1] in (b'\n', b'\r'):
                ds += 1
            de = body.rfind(b'endstream')
            lm = re.search(rb'/Length\s+(\d+)(?!\s+\d+\s+R)', body[:s])
            if lm and ds + int(lm.group(1)) <= len(body):
                stream = body[ds:ds + int(lm.group(1))]
            else:
                stream = body[ds:de].rstrip(b'\r\n') if de >= 0 else body[ds:]
            head = body[:s]
        objs[n] = (head.strip(), stream)
    # object streams
    for n, (h, st) in list(objs.items()):
        if st is not None and b'/ObjStm' in h:
            try:
                raw = zlib.decompress(st)
            except Exception:
                continue
            cnt = int(re.search(rb'/N\s+(\d+)', h).group(1))
            first = int(re.search(rb'/First\s+(\d+)', h).group(1))
            nums = list(map(int, raw[:first].split()))
            for i in range(cnt):
                num, off = nums[2 * i], nums[2 * i + 1]
                nxt = nums[2 * i + 3] if i + 1 < cnt else len(raw) - first
                objs[num] = (raw[first + off:first + nxt].strip(), None)
    return objs


def ref(b, key):
    m = re.search(rb'/' + key + rb'\s+(\d+)\s+\d+\s+R', b)
    return int(m.group(1)) if m else None


def refs(b, key):
    m = re.search(rb'/' + key + rb'\s*\[(.*?)\]', b, re.S)
    return [int(x) for x in re.findall(rb'(\d+)\s+\d+\s+R', m.group(1))] if m else []


def num(b, key):
    m = re.search(rb'/' + key + rb'\s+(-?\d+)(?![\d.])', b)
    return int(m.group(1)) if m else None


def arr(b, key):
    m = re.search(rb'/' + key + rb'\s*\[([^\]]*)\]', b)
    return [float(x) for x in m.group(1).split()] if m else None


def inspect(path):
    data = open(path, 'rb').read()
    objs = load(data)
    out = {'file_bytes': len(data), 'objects': len(objs), 'encrypted': b'/Encrypt' in data[-4096:] or any(b'/Encrypt' in h for h, _ in list(objs.values())[:3])}
    trailer = data[data.rfind(b'trailer'):] if b'trailer' in data else b''
    root = ref(trailer, b'Root')
    if root is None:  # xref stream
        for n, (h, st) in objs.items():
            if b'/Type /XRef' in h or b'/Type/XRef' in h:
                root = ref(h, b'Root')
    cat = objs[root][0] if root in objs else b''
    out['catalog_keys'] = sorted(set(k.decode() for k in re.findall(rb'/([A-Za-z]+)', cat)) & {'Outlines', 'PageLabels', 'AcroForm', 'Metadata', 'Lang', 'Names', 'OpenAction', 'StructTreeRoot', 'MarkInfo', 'Dests', 'ViewerPreferences'})
    # pages in order
    pages = []

    def walk(n, inh):
        h = objs[n][0]
        cur = dict(inh)
        for k in (b'Rotate', b'MediaBox', b'CropBox'):
            v = num(h, k) if k == b'Rotate' else arr(h, k)
            if v is not None:
                cur[k.decode()] = v
        kids = refs(h, b'Kids')
        if kids and b'/Type /Pages' in h.replace(b'/Type/Pages', b'/Type /Pages'):
            for k in kids:
                walk(k, cur)
        else:
            pages.append((n, cur, h))

    if ref(cat, b'Pages') in objs:
        walk(ref(cat, b'Pages'), {})
    out['page_count'] = len(pages)
    out['pages'] = []
    for n, cur, h in pages:
        an = []
        for a in refs(h, b'Annots'):
            ah = objs.get(a, (b'', None))[0]
            st = re.search(rb'/Subtype\s*/(\w+)', ah)
            kind = st.group(1).decode() if st else '?'
            if kind == 'Link':
                kind += ':URI' if b'/URI' in ah else (':Dest' if b'/Dest' in ah or b'/GoTo' in ah else '')
            an.append(kind)
        # content hash
        cts = ref(h, b'Contents')
        chash = None
        if cts in objs and objs[cts][1] is not None:
            raw = objs[cts][1]
            if b'FlateDecode' in objs[cts][0]:
                try:
                    raw = zlib.decompress(raw)
                except Exception:
                    pass
            chash = hashlib.sha256(raw).hexdigest()[:12]
        out['pages'].append({'obj': n, 'rotate': cur.get('Rotate', 0) % 360, 'mediabox': cur.get('MediaBox'), 'cropbox': cur.get('CropBox'), 'annots': an, 'content': chash})
    imgs = []
    for n, (h, st) in objs.items():
        if st is not None and b'/Subtype /Image' in h.replace(b'/Subtype/Image', b'/Subtype /Image'):
            imgs.append(hashlib.sha256(st).hexdigest()[:12])
    out['image_stream_hashes'] = sorted(imgs)
    info = ref(trailer, b'Info')
    out['info'] = objs[info][0].decode('latin1')[:300] if info in objs else None
    out['marks'] = {m.decode(): (m in data) for m in (b'XMP-TITLE-MARK', b'NOTE-MARK', b'FIELD-VALUE-MARK', b'doxora-link')}
    ol = ref(cat, b'Outlines')
    if ol in objs:
        out['outline_titles'] = len(re.findall(rb'/Title', b' '.join(h for h, _ in objs.values() if b'/Title' in h and b'/Parent' in h)))
    out['has_pagelabels'] = (b'/PageLabels' in cat) or b'/Nums' in data
    out['has_sig'] = b'/ByteRange' in data
    return out


if __name__ == '__main__':
    r = inspect(sys.argv[1])
    if '--json' in sys.argv:
        print(json.dumps(r))
    else:
        for k, v in r.items():
            if k == 'pages':
                for i, p in enumerate(v, 1):
                    print('  page', i, p)
            else:
                print(k, v)
