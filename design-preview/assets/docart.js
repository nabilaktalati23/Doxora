/* Authored document artwork (synthetic demo content) + camera scene.
   Every "paper" is an A4-proportioned SVG (210 x 297) drawn from primitives, so it stays sharp at any scale. */

function RND(seed) {
  let s = (seed >>> 0) || 1;
  return function () { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; };
}

/* rows of "text" as rounded bars */
function tl(x, y, w, n, o) {
  o = o || {};
  const gap = o.gap || 6.4, h = o.h || 2.2, c = o.c || '#C6CBCD', r = RND(o.seed || 3);
  const last = o.last || 0.55, minw = o.minw || 0.62, right = o.align === 'r';
  let out = '';
  for (let i = 0; i < n; i++) {
    const ww = i === n - 1 ? w * last : w * (minw + (1 - minw) * r());
    const xx = right ? x + w - ww : x;
    out += '<rect x="' + xx.toFixed(1) + '" y="' + (y + i * gap).toFixed(1) + '" width="' + ww.toFixed(1) +
      '" height="' + h + '" rx="' + h / 2 + '" fill="' + c + '"/>';
  }
  return out;
}

const INK = '#1D2B2E', MUTE = '#6B7A7D';

const ART = {
  invoice: function () {
    let rows = '';
    const r = RND(11);
    for (let i = 0; i < 6; i++) {
      const y = 116 + i * 15;
      rows += '<rect x="20" y="' + y + '" width="' + (52 + r() * 40).toFixed(0) + '" height="2.4" rx="1.2" fill="#C6CBCD"/>' +
        '<rect x="118" y="' + y + '" width="8" height="2.4" rx="1.2" fill="#C6CBCD"/>' +
        '<rect x="142" y="' + y + '" width="16" height="2.4" rx="1.2" fill="#C6CBCD"/>' +
        '<rect x="170" y="' + y + '" width="20" height="2.4" rx="1.2" fill="#B5BBBD"/>' +
        '<rect x="16" y="' + (y + 8) + '" width="178" height=".5" fill="#E4E8E8"/>';
    }
    let qr = '', q = RND(5);
    for (let a = 0; a < 7; a++) for (let b = 0; b < 7; b++) if (q() > 0.45) qr += '<rect x="' + (16 + a * 4) + '" y="' + (226 + b * 4) + '" width="3.2" height="3.2" fill="#2B3A3D"/>';
    return '<rect x="16" y="16" width="22" height="22" rx="5" fill="#2F6B4F"/>' +
      '<text x="27" y="32.5" text-anchor="middle" font-size="14" font-weight="700" fill="#fff">A</text>' +
      '<text x="44" y="25" font-size="8.5" font-weight="700" fill="' + INK + '">ATLAS MARKET</text>' + tl(44, 30, 62, 2, { seed: 2 }) +
      '<text x="194" y="28" text-anchor="end" font-size="15" font-weight="700" fill="' + INK + '">FATURA</text>' +
      '<text x="194" y="38" text-anchor="end" font-size="5.2" fill="' + MUTE + '">No: 2026-0142</text>' +
      '<text x="194" y="45" text-anchor="end" font-size="5.2" fill="' + MUTE + '">Tarih: 03.12.2026</text>' +
      '<rect x="16" y="54" width="178" height=".6" fill="#D5DADB"/>' +
      '<text x="16" y="67" font-size="5" font-weight="600" fill="' + MUTE + '">FATURA EDİLEN</text>' + tl(16, 72, 72, 3, { seed: 5 }) +
      '<text x="120" y="67" font-size="5" font-weight="600" fill="' + MUTE + '">ÖDEME</text>' + tl(120, 72, 70, 3, { seed: 7 }) +
      '<rect x="16" y="98" width="178" height="12" rx="3" fill="#E9EEEE"/>' +
      '<rect x="20" y="103" width="30" height="2.4" rx="1.2" fill="#8E9A9C"/><rect x="142" y="103" width="16" height="2.4" rx="1.2" fill="#8E9A9C"/><rect x="170" y="103" width="20" height="2.4" rx="1.2" fill="#8E9A9C"/>' +
      rows +
      '<rect x="118" y="214" width="76" height="44" rx="5" fill="#F0F4F3"/>' +
      '<rect x="124" y="222" width="30" height="2.2" rx="1.1" fill="#B5BBBD"/><rect x="166" y="222" width="22" height="2.2" rx="1.1" fill="#B5BBBD"/>' +
      '<rect x="124" y="231" width="24" height="2.2" rx="1.1" fill="#B5BBBD"/><rect x="170" y="231" width="18" height="2.2" rx="1.1" fill="#B5BBBD"/>' +
      '<text x="124" y="242" font-size="5" font-weight="600" fill="' + MUTE + '">TOPLAM</text>' +
      '<text x="188" y="253" text-anchor="end" font-size="9" font-weight="700" fill="' + INK + '">₺ 4.280,00</text>' +
      qr + tl(52, 228, 56, 3, { seed: 9, c: '#D3D8D9' });
  },
  contract: function () {
    let clauses = '';
    for (let i = 0; i < 4; i++) {
      const y = 52 + i * 46;
      clauses += '<text x="18" y="' + y + '" font-size="5.6" font-weight="700" fill="' + INK + '">Madde ' + (i + 1) + '</text>' + tl(18, y + 5, 174, 5, { seed: 20 + i, gap: 6.2 });
    }
    return '<text x="105" y="28" text-anchor="middle" font-size="10.5" font-weight="700" fill="' + INK + '">KİRA SÖZLEŞMESİ</text>' +
      '<rect x="72" y="33" width="66" height=".8" fill="#9AA6A8"/>' + clauses +
      '<path d="M26 258c5-11 9-11 11 0s5 8 9-2 8-6 12 2" fill="none" stroke="#2B4B7A" stroke-width="1.3" stroke-linecap="round"/>' +
      '<path d="M128 256c6-9 9-8 12 0s6 6 10-1 7-4 11 3" fill="none" stroke="#2B4B7A" stroke-width="1.3" stroke-linecap="round"/>' +
      '<rect x="18" y="266" width="56" height=".6" fill="#9AA6A8"/><rect x="124" y="266" width="56" height=".6" fill="#9AA6A8"/>' +
      '<text x="18" y="273" font-size="4.6" fill="' + MUTE + '">Kiraya Veren</text><text x="124" y="273" font-size="4.6" fill="' + MUTE + '">Kiracı</text>';
  },
  letterAr: function () {
    return '<rect x="150" y="16" width="44" height="13" rx="3" fill="#0E6B73"/><rect x="156" y="21" width="22" height="2.6" rx="1.3" fill="#fff" opacity=".85"/>' +
      tl(120, 34, 74, 2, { seed: 4, align: 'r', gap: 5.2 }) +
      tl(16, 22, 40, 1, { seed: 6, last: 1 }) +
      '<text x="194" y="70" text-anchor="end" font-size="8" font-weight="700" fill="' + INK + '">السيد المؤجر المحترم</text>' +
      tl(40, 82, 154, 5, { seed: 8, align: 'r', gap: 7 }) +
      tl(40, 124, 154, 6, { seed: 12, align: 'r', gap: 7 }) +
      tl(40, 172, 154, 4, { seed: 15, align: 'r', gap: 7 }) +
      '<text x="194" y="224" text-anchor="end" font-size="7" fill="' + INK + '">وتفضلوا بقبول فائق الاحترام</text>' +
      '<circle cx="52" cy="250" r="19" fill="none" stroke="#2A5DA8" stroke-width="1.4" opacity=".7"/><circle cx="52" cy="250" r="14" fill="none" stroke="#2A5DA8" stroke-width=".8" opacity=".7"/>' +
      '<path d="M40 252c4-8 8-8 10 0s5 6 8-2 6-4 8 1" fill="none" stroke="#2A5DA8" stroke-width="1.2" opacity=".8"/>' +
      '<path d="M150 252c5-9 9-9 12 0s6 7 10-2 8-5 12 2" fill="none" stroke="#2B4B7A" stroke-width="1.3" stroke-linecap="round"/>';
  },
  id: function () {
    const card = function (y, back) {
      return '<rect x="24" y="' + y + '" width="162" height="102" rx="9" fill="#EBF2F5" stroke="#C3D0D5"/>' +
        '<rect x="24" y="' + y + '" width="162" height="16" rx="9" fill="#2A5C73"/><rect x="24" y="' + (y + 9) + '" width="162" height="7" fill="#2A5C73"/>' +
        '<rect x="34" y="' + (y + 5) + '" width="50" height="3" rx="1.5" fill="#fff" opacity=".85"/>' +
        (back ? tl(34, y + 28, 142, 6, { seed: 31, gap: 9, c: '#B9C7CC' }) + '<rect x="34" y="' + (y + 82) + '" width="142" height="10" rx="2" fill="#D9E4E8"/>'
          : '<rect x="34" y="' + (y + 26) + '" width="40" height="52" rx="4" fill="#B7C5CB"/><circle cx="54" cy="' + (y + 45) + '" r="9" fill="#8FA2AA"/><path d="M38 ' + (y + 76) + 'c2-14 30-14 32 0z" fill="#8FA2AA"/>' +
            tl(86, y + 28, 90, 7, { seed: 33, gap: 8, c: '#B9C7CC' }) + '<rect x="152" y="' + (y + 74) + '" width="24" height="10" rx="2" fill="#D9E4E8"/>');
    };
    return card(38, false) + card(166, true);
  },
  notes: function () {
    let ruled = '';
    for (let y = 58; y < 290; y += 11) ruled += '<rect x="12" y="' + y + '" width="186" height=".5" fill="#CFE0EA"/>';
    return '<rect x="26" y="0" width=".8" height="297" fill="#EAB0B0"/>' + ruled +
      '<text x="34" y="40" font-size="10" font-weight="700" fill="#27465B">Anatomi 4</text>' +
      '<rect x="34" y="62" width="104" height="7" rx="2" fill="#FFD866" opacity=".75"/>' + tl(34, 52, 150, 1, { seed: 41, c: '#6D8794', last: 1 }) +
      tl(34, 74, 150, 3, { seed: 43, c: '#6D8794', gap: 11 }) +
      '<rect x="34" y="118" width="70" height="7" rx="2" fill="#FFD866" opacity=".75"/>' + tl(34, 107, 150, 1, { seed: 45, c: '#6D8794', last: 1 }) +
      '<path d="M60 168c0-14 14-22 30-16s24 20 12 34-34 8-40-6" fill="none" stroke="#8B3A3A" stroke-width="1.6" stroke-linecap="round"/>' +
      '<path d="M104 160l36-14M104 172l40 4" fill="none" stroke="#27465B" stroke-width="1.2" stroke-linecap="round"/>' +
      tl(148, 140, 40, 2, { seed: 47, c: '#6D8794', gap: 8 }) + tl(150, 172, 38, 2, { seed: 49, c: '#6D8794', gap: 8 }) +
      tl(34, 208, 150, 4, { seed: 51, c: '#6D8794', gap: 11 });
  },
  receipt: function () {
    let items = '', r = RND(61);
    for (let i = 0; i < 8; i++) { const y = 76 + i * 12; items += '<rect x="62" y="' + y + '" width="' + (34 + r() * 26).toFixed(0) + '" height="2.4" rx="1.2" fill="#B5BBBD"/><rect x="136" y="' + y + '" width="12" height="2.4" rx="1.2" fill="#9BA3A5"/>'; }
    let bars = '', b = RND(7), bx = 70;
    while (bx < 140) { const w = 1 + Math.floor(b() * 2.5); bars += '<rect x="' + bx + '" y="236" width="' + w + '" height="26" fill="#2B3A3D"/>'; bx += w + 1.6; }
    return '<rect width="210" height="297" fill="#EEF0EE"/><rect x="50" y="12" width="110" height="274" fill="#fff"/>' +
      '<text x="105" y="36" text-anchor="middle" font-size="9" font-weight="700" fill="' + INK + '">ECZANE</text>' + tl(78, 42, 54, 2, { seed: 63, align: 'r', gap: 5, last: .8 }) +
      '<path d="M62 62h86" stroke="#B5BBBD" stroke-width=".7" stroke-dasharray="2 2"/>' + items +
      '<path d="M62 178h86" stroke="#B5BBBD" stroke-width=".7" stroke-dasharray="2 2"/>' +
      '<text x="62" y="194" font-size="7" font-weight="700" fill="' + INK + '">TOPLAM</text><text x="148" y="194" text-anchor="end" font-size="7" font-weight="700" fill="' + INK + '">₺ 186,50</text>' +
      tl(62, 202, 86, 2, { seed: 65, gap: 6 }) + bars;
  },
  report: function () {
    return '<rect width="210" height="132" fill="#27465B"/><rect x="18" y="26" width="26" height="4" rx="2" fill="#F7BD2F"/>' +
      '<text x="18" y="88" font-size="20" font-weight="700" fill="#fff">Q3 Budget</text><text x="18" y="104" font-size="8" fill="#B9CBD6">Finance department</text>' +
      '<rect x="18" y="170" width="20" height="62" rx="2" fill="#0E6B73"/><rect x="46" y="150" width="20" height="82" rx="2" fill="#0E6B73"/><rect x="74" y="184" width="20" height="48" rx="2" fill="#5BA7AD"/><rect x="102" y="136" width="20" height="96" rx="2" fill="#0E6B73"/>' +
      '<rect x="14" y="232" width="116" height=".7" fill="#9AA6A8"/>' + tl(146, 140, 50, 8, { seed: 71, gap: 9 }) + tl(18, 248, 120, 3, { seed: 73 });
  },
  form: function () {
    let boxes = '';
    for (let i = 0; i < 7; i++) {
      const y = 92 + i * 24;
      boxes += '<rect x="18" y="' + y + '" width="8" height="8" rx="2" fill="none" stroke="#7E8C8F" stroke-width="1"/>' + (i % 3 === 0 ? '<path d="M19.6 ' + (y + 4.2) + 'l2 2 3.4-4" fill="none" stroke="#0E6B73" stroke-width="1.4" stroke-linecap="round"/>' : '') +
        tl(34, y + 1, 120, 1, { seed: 81 + i, last: 1, minw: .5 }) + '<rect x="160" y="' + (y + 6) + '" width="34" height=".7" fill="#9AA6A8"/>';
    }
    return '<rect x="0" y="0" width="210" height="52" fill="#E9EEEE"/><rect x="16" y="14" width="24" height="24" rx="6" fill="#A33B3B"/>' +
      '<text x="48" y="25" font-size="8" font-weight="700" fill="' + INK + '">VERGİ FORMU 2026</text>' + tl(48, 30, 70, 1, { seed: 83, last: 1 }) +
      tl(16, 66, 178, 2, { seed: 85 }) + boxes;
  }
};

function docSVG(kind, extra) {
  return '<svg class="paper" viewBox="0 0 210 297" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><rect width="210" height="297" fill="#FDFDFB"/>' + ART[kind]() + (extra || '') + '</svg>';
}

/* ---------- geometry: map a w x h box onto 4 arbitrary corners (TL,TR,BR,BL) ---------- */
function quadMatrix(w, h, p) {
  const src = [[0, 0], [w, 0], [w, h], [0, h]];
  const A = [], b = [];
  for (let i = 0; i < 4; i++) {
    const x = src[i][0], y = src[i][1], u = p[i][0], v = p[i][1];
    A.push([x, y, 1, 0, 0, 0, -u * x, -u * y]); b.push(u);
    A.push([0, 0, 0, x, y, 1, -v * x, -v * y]); b.push(v);
  }
  const n = 8;
  for (let i = 0; i < n; i++) {
    let m = i;
    for (let r = i + 1; r < n; r++) if (Math.abs(A[r][i]) > Math.abs(A[m][i])) m = r;
    const ta = A[i]; A[i] = A[m]; A[m] = ta; const tb = b[i]; b[i] = b[m]; b[m] = tb;
    for (let r = i + 1; r < n; r++) {
      const f = A[r][i] / A[i][i];
      for (let c = i; c < n; c++) A[r][c] -= f * A[i][c];
      b[r] -= f * b[i];
    }
  }
  const x = new Array(n);
  for (let i = n - 1; i >= 0; i--) {
    let s = b[i];
    for (let c = i + 1; c < n; c++) s -= A[i][c] * x[c];
    x[i] = s / A[i][i];
  }
  return 'matrix3d(' + [x[0], x[3], 0, x[6], x[1], x[4], 0, x[7], 0, 0, 1, 0, x[2], x[5], 0, 1].join(',') + ')';
}

function unitVec(p, q, len) {
  const dx = q[0] - p[0], dy = q[1] - p[1], d = Math.hypot(dx, dy) || 1;
  return [dx / d * len, dy / d * len];
}

/* detection quad: tinted area, edge line, bracket handles on the corners */
function quadSVG(Q, o) {
  o = o || {};
  const col = o.color || '#F7BD2F', len = o.len || 24;
  let br = '';
  for (let i = 0; i < 4; i++) {
    const p = Q[i], a = Q[(i + 1) % 4], c = Q[(i + 3) % 4];
    const u = unitVec(p, a, len), v = unitVec(p, c, len);
    br += '<path d="M' + (p[0] + u[0]).toFixed(1) + ',' + (p[1] + u[1]).toFixed(1) + ' L' + p[0] + ',' + p[1] + ' L' + (p[0] + v[0]).toFixed(1) + ',' + (p[1] + v[1]).toFixed(1) + '"/>';
  }
  const pts = Q.map(function (p) { return p.join(','); }).join(' ');
  return '<polygon points="' + pts + '" fill="' + (o.fill === undefined ? 'rgba(247,189,47,.14)' : o.fill) + '" stroke="' + col + '" stroke-width="' + (o.edge || 2) + '"' + (o.dashed ? ' stroke-dasharray="7 6"' : '') + ' stroke-linejoin="round"/>' +
    '<g fill="none" stroke="' + col + '" stroke-width="' + (o.handle || 5) + '" stroke-linecap="round" stroke-linejoin="round">' + br + '</g>';
}

/* Camera scene: dark desk with grain, soft vignette, an A4 invoice pinned to quad P, a coffee cup and a pen. */
let SCENE_N = 0;
function scene(W, H, P, o) {
  o = o || {};
  const id = 'sc' + (SCENE_N++);
  const m = quadMatrix(210, 297, P);
  const shadow = P.map(function (p) { return (p[0] + 7) + ',' + (p[1] + 11); }).join(' ');
  const props = o.props === false ? '' :
    '<g transform="translate(' + (W - 22) + ' 112)"><circle r="44" fill="#000" opacity=".35" transform="translate(5 8)"/><circle r="40" fill="url(#' + id + 'cup)"/><circle r="33" fill="#E8E3DA"/><circle r="29" fill="url(#' + id + 'cof)"/><ellipse cx="-8" cy="-9" rx="10" ry="5" fill="#fff" opacity=".12" transform="rotate(-30)"/></g>' +
    '<g transform="translate(18 ' + (H * 0.62) + ') rotate(9)"><rect x="-7" y="-70" width="14" height="150" rx="7" fill="#000" opacity=".3" transform="translate(5 6)"/><rect x="-6" y="-70" width="12" height="148" rx="6" fill="url(#' + id + 'pen)"/><rect x="-6" y="-70" width="12" height="20" rx="6" fill="#F7BD2F"/></g>';
  return '<div class="scene" style="width:' + W + 'px;height:' + H + 'px">' +
    '<svg class="desk" width="' + W + '" height="' + H + '" viewBox="0 0 ' + W + ' ' + H + '" aria-hidden="true"><defs>' +
    '<filter id="' + id + 'n" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="0.012 0.42" numOctaves="3" seed="4"/><feColorMatrix values="0 0 0 0 .55  0 0 0 0 .6  0 0 0 0 .6  0 0 0 .55 0"/></filter>' +
    '<filter id="' + id + 'b"><feGaussianBlur stdDeviation="9"/></filter>' +
    '<linearGradient id="' + id + 'g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#2F3A3C"/><stop offset="1" stop-color="#1B2325"/></linearGradient>' +
    '<radialGradient id="' + id + 'v" cx=".5" cy=".46" r=".78"><stop offset=".55" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".62"/></radialGradient>' +
    '<radialGradient id="' + id + 'cup"><stop offset=".8" stop-color="#F2EEE6"/><stop offset="1" stop-color="#C9C2B6"/></radialGradient>' +
    '<radialGradient id="' + id + 'cof" cx=".4" cy=".35"><stop offset="0" stop-color="#5A3A26"/><stop offset="1" stop-color="#2A180E"/></radialGradient>' +
    '<linearGradient id="' + id + 'pen" x1="0" x2="1"><stop offset="0" stop-color="#16494F"/><stop offset=".5" stop-color="#2F8A93"/><stop offset="1" stop-color="#0E383D"/></linearGradient></defs>' +
    '<rect width="' + W + '" height="' + H + '" fill="url(#' + id + 'g)"/><rect width="' + W + '" height="' + H + '" filter="url(#' + id + 'n)" opacity=".5"/>' +
    props +
    '<polygon points="' + shadow + '" fill="#000" opacity=".5" filter="url(#' + id + 'b)"/></svg>' +
    '<div class="sheet3d" style="width:210px;height:297px;transform:' + m + '">' + docSVG('invoice') +
    '<i class="sheet-light"></i></div>' +
    '<svg class="desk" width="' + W + '" height="' + H + '" viewBox="0 0 ' + W + ' ' + H + '" aria-hidden="true"><rect width="' + W + '" height="' + H + '" fill="url(#' + id + 'v)"/></svg></div>';
}
