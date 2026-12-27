import json, sys
names = {}
total = 0
fails = []
skipped = 0
for line in open(sys.argv[1], encoding='utf8', errors='replace'):
    line = line.strip()
    if not line.startswith('{'):
        continue
    try:
        e = json.loads(line)
    except Exception:
        continue
    if e.get('type') == 'testStart':
        names[e['test']['id']] = e['test']['name']
    elif e.get('type') == 'testDone' and not e.get('hidden'):
        total += 1
        if e.get('skipped'):
            skipped += 1
        elif e['result'] != 'success':
            fails.append((names.get(e['testID']), e['result']))
    elif e.get('type') == 'done':
        print('done, success =', e.get('success'))
print('tests:', total, '| failed/errored:', len(fails), '| skipped:', skipped)
for f in fails[:10]:
    print(' ', f)
