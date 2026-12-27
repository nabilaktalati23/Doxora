"""cmp.py source.pdf output.pdf [expected_deltas as comma list] : compares what the independent reader sees."""
import sys, subprocess, json
sys.path.insert(0, '.')
from pdfinspect import inspect

a = inspect(sys.argv[1])
b = inspect(sys.argv[2])
deltas = [int(x) for x in sys.argv[3].split(',')] if len(sys.argv) > 3 else None
print('bytes: %d -> %d (%.2f%%)' % (a['file_bytes'], b['file_bytes'], 100.0 * b['file_bytes'] / a['file_bytes']))
print('pages: %d -> %d' % (a['page_count'], b['page_count']))
print('encrypted: %s -> %s' % (a['encrypted'], b['encrypted']))
print('catalog keys src:', a['catalog_keys'])
print('catalog keys out:', b['catalog_keys'], '  LOST:', sorted(set(a['catalog_keys']) - set(b['catalog_keys'])))
print('marks src:', a['marks'])
print('marks out:', b['marks'])
print('outline titles: %s -> %s ; page labels: %s -> %s' % (a.get('outline_titles'), b.get('outline_titles'), a['has_pagelabels'], b['has_pagelabels']))
print('Info src:', (a['info'] or '')[:160])
print('Info out:', (b['info'] or '')[:160])
print('image stream hashes equal:', a['image_stream_hashes'] == b['image_stream_hashes'], len(a['image_stream_hashes']), len(b['image_stream_hashes']))
bad = 0
for i, (p, q) in enumerate(zip(a['pages'], b['pages'])):
    exp = (p['rotate'] // 90 + (deltas[i] if deltas else 0)) % 4 * 90 if deltas is not None else None
    same_content = p['content'] == q['content']
    flags = []
    if exp is not None and q['rotate'] != exp:
        flags.append('ROTATE WRONG expected %s' % exp)
        bad += 1
    if p['mediabox'] != q['mediabox']:
        flags.append('mediabox %s -> %s' % (p['mediabox'], q['mediabox']))
    if p['cropbox'] != q['cropbox']:
        flags.append('cropbox %s -> %s' % (p['cropbox'], q['cropbox']))
    if p['annots'] != q['annots']:
        flags.append('annots %s -> %s' % (p['annots'], q['annots']))
    if not same_content:
        flags.append('content stream differs')
    print('  page %2d rotate %3s -> %3s  %s' % (i + 1, p['rotate'], q['rotate'], '; '.join(flags) or 'ok'))
print('rotation mismatches vs expected:', bad if deltas is not None else 'n/a')
if len(sys.argv) > 4:
    r = subprocess.run([sys.executable, '-I', 'sigcheck.py', sys.argv[2]], capture_output=True, text=True)
    print('signature of output:', r.stdout.strip().replace('\n', ' | '))
