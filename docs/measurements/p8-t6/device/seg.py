import re, sys
t_from, t_to = float(sys.argv[2]), float(sys.argv[3])
rows=[]
for l in open(sys.argv[1], encoding='utf8', errors='replace'):
    p = re.search(r'TOTAL PSS:\s+(\d+)\s+TOTAL RSS:\s+(\d+)', l)
    d = re.search(r'/dev/block\S+\s+(\d+)\s+(\d+)\s+(\d+)', l)
    if p and d: rows.append((float(l.split()[0]), int(p.group(1))/1024, int(p.group(2))/1024, int(d.group(2))/1024))
base=[r for r in rows if r[0] < t_from][-1]
seg=[r for r in rows if t_from <= r[0] <= t_to]
print('base before press: PSS %.0f RSS %.0f used %.0f MB' % (base[1], base[2], base[3]))
for r in seg: print('t+%.1fs PSS %.0f RSS %.0f used %+.0f' % (r[0]-t_from, r[1], r[2], r[3]-base[3]))
print('PEAK PSS %.0f MB, peak RSS %.0f MB, peak disk delta %+.0f MB, end disk delta %+.0f MB' % (max(r[1] for r in seg), max(r[2] for r in seg), max(r[3] for r in seg)-base[3], seg[-1][3]-base[3]))
