"""Exact Levenshtein distance by the bit-parallel algorithm of Myers/Hyyro (Python big ints).
Same result as the textbook dynamic programme, thousands of times faster on long texts."""
def lev(a, b):
    if a == b: return 0
    if len(a) < len(b): a, b = b, a        # the bit vector runs over the longer one? either is exact
    m = len(a); n = len(b)
    if n == 0: return m
    peq = {}
    for i, c in enumerate(a): peq[c] = peq.get(c, 0) | (1 << i)
    mask = (1 << m) - 1; hb = 1 << (m - 1)
    vp, vn, score = mask, 0, m
    for c in b:
        eq = peq.get(c, 0)
        xv = eq | vn
        xh = (((eq & vp) + vp) ^ vp) | eq
        hp = vn | ~(xh | vp)
        hn = vp & xh
        if hp & hb: score += 1
        elif hn & hb: score -= 1
        hp = ((hp << 1) | 1) & mask
        hn = (hn << 1) & mask
        vp = (hn | ~(xv | hp)) & mask
        vn = hp & xv
    return score
