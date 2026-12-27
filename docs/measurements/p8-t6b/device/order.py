import sys
sys.path.insert(0, r'C:\Projects\Doxora\docs\measurements\p8-t6\tools')
from pdfinspect import inspect
src, out = inspect(sys.argv[1]), inspect(sys.argv[2])
sh = [p['content'] for p in src['pages']]
perm = []
for q in out['pages']:
    perm.append(sh.index(q['content']) + 1 if q['content'] in sh and sh.count(q['content']) == 1 else ('?' if q['content'] not in sh else 'dup'))
print('pages src/out:', src['page_count'], out['page_count'], ' bytes', src['file_bytes'], '->', out['file_bytes'])
print('output place i holds source page:', perm)
print('rotate src:', [p['rotate'] for p in src['pages']], ' out:', [p['rotate'] for p in out['pages']])
print('annots src:', [p['annots'] for p in src['pages']], ' out:', [p['annots'] for p in out['pages']])
print('catalog src:', src['catalog_keys'], ' out:', out['catalog_keys'])
print('encrypted:', src['encrypted'], out['encrypted'], ' Info src:', (src['info'] or '')[:80], ' out:', (out['info'] or '')[:80])
