import re, sys
rows = []
for l in open(sys.argv[1], encoding='utf8', errors='replace'):
    p = re.search(r'TOTAL PSS:\s+(\d+)\s+TOTAL RSS:\s+(\d+)', l)
    d = re.search(r'/dev/block\S+\s+(\d+)\s+(\d+)\s+(\d+)', l)
    if p and d:
        rows.append((float(l.split()[0]), int(p.group(1)) / 1024, int(p.group(2)) / 1024, int(d.group(2)) / 1024))
t0 = rows[0][0]
print('samples', len(rows))
base_pss, base_used = rows[0][1], rows[0][3]
mx = max(rows, key=lambda r: r[1])
print('start: PSS %.0f MB, RSS %.0f MB, /data used %.0f MB' % (rows[0][1], rows[0][2], rows[0][3]))
print('peak PSS %.0f MB (RSS then %.0f) at t+%.0fs; peak RSS %.0f MB' % (mx[1], mx[2], mx[0]-t0, max(r[2] for r in rows)))
print('peak /data used delta: +%.0f MB' % (max(r[3] for r in rows) - base_used))
print('end: PSS %.0f MB, /data used delta %+.0f MB' % (rows[-1][1], rows[-1][3] - base_used))
step = max(1, len(rows) // 24)
print('timeline (t, PSS, used delta):', ' | '.join('%.0fs %.0f %+.0f' % (r[0]-t0, r[1], r[3]-base_used) for r in rows[::step]))
