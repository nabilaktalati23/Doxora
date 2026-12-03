/* Screen renderers. Each returns the inner HTML of a 360 x 780 Android screen.
   Layout uses logical properties only, so dir="rtl" mirrors it exactly as Flutter's Directionality will. */
(function () {
  const sep = '<i class="sep"></i>';
  const dI = function (n, o) { return I(n, Object.assign({ cls: 'dir' }, o || {})); };
  const ST = {
    wifi: '<svg width="15" height="15" viewBox="0 0 24 24" fill="currentColor"><path d="M12 20.5l-3.6-4a5.1 5.1 0 0 1 7.2 0zM5 13a10.7 10.7 0 0 1 14 0l-1.8 2a8.1 8.1 0 0 0-10.4 0zM1.7 9.4a15.6 15.6 0 0 1 20.6 0l-1.8 2a13 13 0 0 0-17 0z"/></svg>',
    sig: '<svg width="13" height="13" viewBox="0 0 24 24" fill="currentColor"><path d="M21 3v18H3z"/></svg>',
    bat: '<svg width="9" height="16" viewBox="0 0 12 22"><rect x="1" y="3" width="10" height="18" rx="2.4" fill="currentColor" opacity=".35"/><rect x="1" y="8" width="10" height="13" rx="2.4" fill="currentColor"/><rect x="4" y="0.5" width="4" height="2.6" rx="1" fill="currentColor"/></svg>'
  };

  function phone(inner, L, T, o) {
    o = o || {};
    return '<div class="phone"><div class="screen theme-' + T + '" dir="' + (L === 'ar' ? 'rtl' : 'ltr') + '" lang="' + L + '">' +
      '<div class="sb"' + (o.sb ? ' style="color:' + o.sb + '"' : '') + '><span class="clock">14:32</span><span class="hole"></span><span class="sys">' + ST.wifi + ST.sig + ST.bat + '</span></div>' +
      inner + '<div class="gp"' + (o.gp ? ' style="background:' + o.gp + '"' : '') + '></div></div></div>';
  }

  function nav(active, L) {
    const s = S[L];
    return '<nav class="nav">' + [['home', 'home', s.home], ['tools', 'tools', s.tools], ['files', 'folder', s.files]].map(function (x) {
      const on = x[0] === active;
      return '<div class="ni' + (on ? ' on' : '') + '"><span class="pill">' + I(x[1], { on: on }) + '</span><span>' + x[2] + '</span></div>';
    }).join('') + '</nav>';
  }

  /* ============================ HOME ============================ */
  function home(L, T) {
    const s = S[L];
    const q = [['merge', s.qMerge], ['split', s.qSplit], ['compress', s.qCompress], ['img2pdf', s.qImg]].map(function (x) {
      return '<div class="q"><i>' + I(x[0], { size: 26 }) + '</i><span>' + x[1] + '</span></div>';
    }).join('');
    const rec = ['invoice', 'contract', 'id', 'notes'].map(function (k) {
      const d = DOCS[k];
      return '<div class="pv"><div class="pv-img">' + docSVG(d.kind) + '</div><div class="pv-t">' + d.name[L] + '</div><div class="pv-m"><span>' + pagesFn(L, d.pages) + '</span>' + sep + '<span>' + whenShort(L, d.when) + '</span></div></div>';
    }).join('');
    return '<div class="page">' +
      '<div class="appbar"><div class="brand">' + mark(30) + '<span class="wm" dir="ltr">Doxora</span></div><i class="grow"></i><button class="icon-btn" aria-label="' + s.settings + '">' + I('gear') + '</button></div>' +
      '<div class="welcome"><h1>' + s.greet + '</h1><p>' + I('lock', { size: 15 }) + '<span>' + s.priv + '</span></p></div>' +
      '<div class="hero"><i class="br a"></i><i class="br b"></i><i class="br c"></i><i class="br d"></i>' +
      '<div class="hero-txt"><b>' + s.heroTitle + '</b><span>' + s.heroSub + '</span></div><div class="hero-go">' + I('scan', { size: 30 }) + '</div></div>' +
      '<div class="sec-h"><h2>' + s.pdfTools + '</h2><span class="link">' + s.allTools + '</span></div><div class="quick">' + q + '</div>' +
      '<div class="sec-h"><h2>' + s.recent + '</h2><span class="link">' + s.seeAll + '</span></div><div class="recent">' + rec + '</div>' +
      '</div>' + nav('home', L);
  }

  /* ============================ SCANNER ============================ */
  function scanner(L, T, st) {
    const s = S[L];
    const Qd = [[58, 172], [302, 154], [322, 514], [42, 552]];
    const Qs = [[108, 250], [282, 236], [294, 450], [96, 478]];
    const search = st === 'search', cap = st === 'captured';
    const Q = search ? Qs : Qd;
    const pct = st === 'detected' ? 0.68 : 0;
    const C = 2 * Math.PI * 40;
    const ring = '<svg class="ring" width="88" height="88" viewBox="0 0 88 88"><circle cx="44" cy="44" r="40" fill="none" stroke="#fff" stroke-width="4"/>' +
      (pct ? '<circle cx="44" cy="44" r="40" fill="none" stroke="#F7BD2F" stroke-width="5" stroke-linecap="round" stroke-dasharray="' + (C * pct).toFixed(1) + ' ' + C.toFixed(1) + '" transform="rotate(-90 44 44)"/>' : '') +
      '<circle cx="44" cy="44" r="32" fill="#fff"/></svg>';
    const hint = search ? '<i class="dot off"></i>' + s.hintCloser : cap ? I('checkCircle', { size: 18 }) + s.added : '<i class="dot"></i>' + s.hintHold;
    const count = search ? 2 : 3;
    return '<div class="cam">' + scene(360, 780, Q, { props: true }) +
      '<svg class="abs" width="360" height="780" viewBox="0 0 360 780" aria-hidden="true">' + quadSVG(Q, { dashed: search, color: cap ? '#5FD083' : '#F7BD2F', fill: search ? 'rgba(247,189,47,.06)' : cap ? 'rgba(123,224,168,.14)' : 'rgba(247,189,47,.14)' }) + '</svg>' +
      '<div class="cam-top"><button class="cbtn" aria-label="' + s.close + '">' + I('close') + '</button><i class="grow"></i><button class="cbtn" aria-label="' + s.flash + '">' + I('flash') + '</button><div class="cchip on">' + I('auto', { size: 18 }) + s.auto + '</div></div>' +
      '<div class="hint' + (cap ? ' ok' : '') + '">' + hint + '</div>' +
      (cap ? '<div class="fly">' + docSVG('invoice') + '</div>' : '') +
      '<div class="cam-bottom"><div class="mode"><span>' + s.single + '</span><span class="on">' + s.multi + '</span></div>' +
      '<div class="srow"><div class="side"><div class="gal">' + I('image') + '</div><span>' + s.imp + '</span></div>' +
      '<div class="shutter">' + ring + '</div>' +
      '<div class="side"><div class="stack"><i class="s1">' + docSVG('contract') + '</i><i class="s2">' + docSVG('id') + '</i><i class="s3">' + docSVG('invoice') + '</i><b class="badge">' + count + '</b></div><span>' + s.done + '</span></div></div></div></div>';
  }

  /* ============================ EDITOR ============================ */
  function pageOf(L) { return { en: 'Page 2 of 5', tr: 'Sayfa 2 / 5', ar: 'الصفحة 2 من 5' }[L]; }
  function edBar(L) {
    const s = S[L];
    return '<div class="appbar ed-bar"><button class="icon-btn" aria-label="' + s.close + '">' + I('close') + '</button><div class="ed-t"><b>' + s.edTitle + '</b><span>' + pageOf(L) + '</span></div><i class="grow"></i>' +
      '<div class="btn btn-primary btn-sm">' + I('download', { size: 18 }) + s.export + '</div></div>';
  }
  function tabs(active, L) {
    const s = S[L];
    return '<div class="tabs">' + [['crop', 'crop', s.tCrop], ['filter', 'filters', s.tFilter], ['adjust', 'adjust', s.tAdjust], ['rotate', 'rotate', s.tRotate]].map(function (x) {
      return '<div class="tab' + (x[0] === active ? ' on' : '') + '">' + I(x[1], { size: 22 }) + '<span>' + x[2] + '</span></div>';
    }).join('') + '</div>';
  }
  function lerp(a, b, t) { return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]; }
  function cropLayer(Qc, W, H) {
    let g = '';
    [1 / 3, 2 / 3].forEach(function (t) {
      const a = lerp(Qc[0], Qc[1], t), b = lerp(Qc[3], Qc[2], t), c = lerp(Qc[0], Qc[3], t), d = lerp(Qc[1], Qc[2], t);
      g += 'M' + a.join(' ') + ' L' + b.join(' ') + ' M' + c.join(' ') + ' L' + d.join(' ');
    });
    let mids = '';
    for (let i = 0; i < 4; i++) {
      const m = lerp(Qc[i], Qc[(i + 1) % 4], .5), u = unitVec(Qc[i], Qc[(i + 1) % 4], 9);
      mids += 'M' + (m[0] - u[0]).toFixed(1) + ' ' + (m[1] - u[1]).toFixed(1) + ' L' + (m[0] + u[0]).toFixed(1) + ' ' + (m[1] + u[1]).toFixed(1);
    }
    return '<svg class="abs" width="' + W + '" height="' + H + '" viewBox="0 0 ' + W + ' ' + H + '" aria-hidden="true">' +
      '<path fill-rule="evenodd" fill="rgba(6,12,14,.6)" d="M0 0H' + W + 'V' + H + 'H0Z M' + Qc.map(function (p) { return p.join(' '); }).join(' L') + 'Z"/>' +
      '<path d="' + g + '" stroke="#fff" stroke-opacity=".32" stroke-width="1" fill="none"/>' +
      quadSVG(Qc, { fill: 'none', len: 22, edge: 1.6 }) +
      '<path d="' + mids + '" stroke="#fff" stroke-width="5" stroke-linecap="round" fill="none"/>' +
      '<circle cx="' + Qc[2][0] + '" cy="' + Qc[2][1] + '" r="7" fill="#F7BD2F" stroke="#fff" stroke-width="2.5"/></svg>';
  }

  function editorCrop(L, T) {
    const s = S[L];
    const P = [[78, 94], [290, 84], [306, 404], [58, 420]], Qc = [[92, 108], [278, 100], [294, 392], [72, 406]];
    const base = scene(360, 440, P, { props: true }) + cropLayer(Qc, 360, 440);
    const k = 2.4, c = Qc[2];
    const loupe = '<div class="loupe"><div class="loupe-in" style="transform:translate(' + (44 - c[0] * k).toFixed(1) + 'px,' + (44 - c[1] * k).toFixed(1) + 'px) scale(' + k + ')">' + base + '</div><i class="lx"></i><i class="ly"></i></div>';
    const strip = [1, 2, 3, 4, 5].map(function (n) {
      return '<div class="pt' + (n === 2 ? ' on' : '') + '"><div class="pt-img">' + docSVG(['contract', 'invoice', 'id', 'notes', 'form'][n - 1]) + '</div><b>' + n + '</b></div>';
    }).join('') + '<div class="pt add"><div class="pt-img">' + I('plus', { size: 22 }) + '</div></div>';
    return '<div class="page ed">' + edBar(L) +
      '<div class="canvas">' + base + loupe + '</div>' +
      '<div class="ed-row"><div class="chip on">' + I('check', { size: 16 }) + s.autoDetect + '</div><div class="chip">' + s.fullPage + '</div><i class="grow"></i>' +
      '<div class="pip" aria-label="' + s.preview + '"><div class="pip-img">' + docSVG('invoice') + '</div></div></div>' +
      tabs('crop', L) + '<div class="strip">' + strip + '</div></div>';
  }

  function editorFilter(L, T) {
    const s = S[L], rtl = L === 'ar';
    const fl = [['fOrig', 'f-orig'], ['fAuto', 'f-auto'], ['fDoc', 'f-doc'], ['fGray', 'f-gray'], ['fBw', 'f-bw']].map(function (x, i) {
      return '<div class="fl' + (i === 1 ? ' on' : '') + '"><div class="fl-img ' + x[1] + '">' + docSVG('invoice') + (i === 0 ? '<i class="cast"></i>' : '') + (i === 1 ? '<b class="fl-ck">' + I('check', { size: 14 }) + '</b>' : '') + '</div><span>' + s[x[0]] + '</span></div>';
    }).join('');
    const clip = rtl ? 'inset(0 52% 0 0)' : 'inset(0 0 0 52%)';
    return '<div class="page ed">' + edBar(L) +
      '<div class="canvas flat"><div class="ba"><div class="ba-l f-orig">' + docSVG('invoice') + '<i class="cast"></i></div><div class="ba-r f-auto" style="clip-path:' + clip + '">' + docSVG('invoice') + '</div>' +
      '<i class="ba-line" style="left:52%"></i><div class="ba-knob" style="left:52%">' + I('chev', { size: 16, cls: 'flip' }) + I('chev', { size: 16 }) + '</div>' +
      '<span class="ba-tag ' + (rtl ? 'r' : 'l') + '">' + s.before + '</span><span class="ba-tag ' + (rtl ? 'l' : 'r') + '">' + s.after + '</span></div></div>' +
      tabs('filter', L) + '<div class="fls">' + fl + '</div>' +
      '<div class="ctl"><div class="sw-row"><span>' + s.shadows + '</span><i class="sw on"></i></div>' +
      '<div class="sl-row"><span>' + s.bright + '</span><div class="sl"><i style="width:58%"></i><b style="inset-inline-start:58%"></b></div><em>+12</em></div>' +
      '<div class="sl-row"><span>' + s.contrast + '</span><div class="sl"><i style="width:68%"></i><b style="inset-inline-start:68%"></b></div><em>+24</em></div></div></div>';
  }

  function editorPages(L, T) {
    const s = S[L];
    const kinds = ['contract', 'invoice', 'id', 'notes', 'form'];
    const cell = function (n, ph) {
      const k = kinds[n - 1];
      return ph ? '<div class="pg ph"><div class="pg-img"></div></div>' :
        '<div class="pg"><div class="pg-img">' + docSVG(k) + '</div><b>' + n + '</b></div>';
    };
    const fname = { en: 'Scan 2026-12-03 14:32', tr: 'Tarama 2026-12-03 14:32', ar: 'مسح <bdi>2026-12-03 14:32</bdi>' }[L];
    const est = { en: '5 pages, about 1.4 MB', tr: '5 sayfa, yaklaşık 1,4 MB', ar: '5 صفحات، حوالي <bdi>1.4 MB</bdi>' }[L];
    return '<div class="page ed pages-ed">' +
      '<div class="appbar"><button class="icon-btn" aria-label="' + s.back + '">' + dI('back') + '</button><div class="title">' + s.pagesT + '</div><button class="icon-btn" aria-label="' + s.addPage + '">' + I('plus') + '</button></div>' +
      '<p class="hintline">' + I('drag', { size: 18 }) + s.drag + '</p>' +
      '<div class="pgrid">' + cell(1) + cell(2) + cell(3) + cell(4, true) + cell(5) + '<div class="pg add"><div class="pg-img">' + I('plus', { size: 26 }) + '</div><span>' + s.addPage + '</span></div>' +
      '<i class="ins"></i><div class="pg lift"><div class="pg-img">' + docSVG('notes') + '</div><b>4</b></div></div>' +
      '<div class="xsheet"><div class="seg"><span class="on">' + s.fPdf + '</span><span>' + s.fImg + '</span></div>' +
      '<label class="field"><small>' + s.fileName + '</small><span class="fv"><span>' + fname + '</span><em dir="ltr">.pdf</em></span></label>' +
      '<p class="est">' + est + '</p>' +
      '<div class="xbtns"><div class="btn btn-tonal">' + I('share', { size: 20 }) + s.share + '</div><div class="btn btn-primary grow">' + I('download', { size: 20 }) + s.savePdf + '</div></div></div></div>';
  }

  /* ============================ TOOLS ============================ */
  function trow(ic, label) { return '<div class="trow"><i>' + I(ic, { size: 22 }) + '</i><span>' + label + '</span>' + dI('chev', { size: 20 }) + '</div>'; }
  function tg(h, rows) { return '<div class="tg"><div class="gh">' + h + '</div><div class="tg-box">' + rows.join('') + '</div></div>'; }

  function toolsList(L, T) {
    const s = S[L];
    return '<div class="page"><div class="appbar big"><div class="title l">' + s.toolsTitle + '</div></div>' +
      tg(s.gOrg, [trow('merge', s.tMerge), trow('split', s.tSplit), trow('reorder', s.tReorder), trow('extract', s.tExtract)]) +
      tg(s.gConv, [trow('img2pdf', s.tImg2pdf), trow('pdf2img', s.tPdf2img)]) +
      tg(s.gOpt, [trow('compress', s.tCompress)]) +
      tg(s.gRec, [trow('ocr', s.tOcr), trow('searchPdf', s.tSearchable)]) +
      '</div>' + nav('tools', L);
  }

  function toolsMerge(L, T) {
    const s = S[L], ks = ['contract', 'id', 'invoice'];
    let pg = 0, mb = 0;
    ks.forEach(function (k) { pg += DOCS[k].pages; mb += DOCS[k].size; });
    const sum = filesFn(L, 3) + (L === 'ar' ? '، ' : ', ') + pagesFn(L, pg) + (L === 'ar' ? '، ' : ', ') + sizeFn(L, mb);
    const rows = ks.map(function (k, i) {
      const d = DOCS[k];
      return '<div class="mrow' + (i === 1 ? ' lift' : '') + '"><b class="ord">' + (i + 1) + '</b><div class="thumb">' + docSVG(d.kind) + '</div>' +
        '<div class="lr-body"><div class="lr-t">' + d.name[L] + '</div><div class="lr-m"><span>' + pagesFn(L, d.pages) + '</span>' + sep + '<span>' + sizeFn(L, d.size) + '</span></div></div>' +
        '<span class="grab">' + I('drag') + '</span></div>';
    }).join('');
    return '<div class="page"><div class="appbar"><button class="icon-btn" aria-label="' + s.back + '">' + dI('back') + '</button><div class="title">' + s.mergeTitle + '</div>' +
      '<button class="btn btn-text btn-sm">' + I('plus', { size: 18 }) + s.addFiles + '</button></div>' +
      '<p class="hintline">' + I('reorder', { size: 18 }) + s.mergeHint + '</p><div class="mlist">' + rows + '<div class="addrow">' + I('plus', { size: 20 }) + s.addMore + '</div></div>' +
      '<p class="sum">' + sum + '</p>' +
      '<label class="field mf"><small>' + s.fileName + '</small><span class="fv"><span>' + s.mergedName + '</span><em dir="ltr">.pdf</em></span></label>' +
      '<div class="foot"><div class="btn btn-primary wide">' + I('merge', { size: 20 }) + s.mergeBtn + '</div></div></div>';
  }

  function toolsCompress(L, T) {
    const s = S[L], d = DOCS.notes, after = 1.6;
    return '<div class="page"><div class="appbar"><button class="icon-btn" aria-label="' + s.back + '">' + dI('back') + '</button><div class="title">' + s.compTitle + '</div></div>' +
      '<div class="cfile"><div class="thumb big">' + docSVG(d.kind) + '</div><div class="lr-body"><div class="lr-t">' + d.name[L] + '.pdf</div><div class="lr-m"><span>' + pagesFn(L, d.pages) + '</span>' + sep + '<span>' + sizeFn(L, d.size) + '</span></div></div></div>' +
      '<div class="seg lvl"><span>' + s.cLight + '</span><span class="on">' + s.cBal + '</span><span>' + s.cStrong + '</span></div>' +
      '<div class="bars"><div class="bar-r"><div class="bar-h"><span>' + s.curSize + '</span><b>' + sizeFn(L, d.size) + '</b></div><div class="track"><i class="full"></i></div></div>' +
      '<div class="bar-r"><div class="bar-h"><span>' + s.estSize + '</span><b>' + sizeFn(L, after) + '</b></div><div class="track"><i class="after" style="width:' + (after / d.size * 100).toFixed(0) + '%"></i><em class="save"><bdi dir="ltr">−72%</bdi></em></div></div></div>' +
      '<p class="note">' + I('checkCircle', { size: 18 }) + '<span>' + s.compNote + '</span></p>' +
      '<div class="optrow"><span>' + s.keepOrig + '</span><i class="sw on"></i></div>' +
      '<div class="foot"><div class="btn btn-primary wide">' + I('compress', { size: 20 }) + s.compBtn + '</div></div></div>';
  }

  /* ============================ LIBRARY ============================ */
  function lrow(L, k, o) {
    o = o || {};
    const d = DOCS[k];
    const meta = '<div class="lr-m"><span>' + pagesFn(L, d.pages) + '</span>' + sep + '<span>' + sizeFn(L, d.size) + '</span>' + (d.srch ? '<span class="srchtag" title="Searchable">' + I('searchPdf', { size: 16 }) + '</span>' : '') + '</div>';
    return '<div class="lrow"><div class="thumb">' + docSVG(d.kind) + '</div><div class="lr-body"><div class="lr-t">' + (o.title || d.name[L]) + '</div>' +
      (o.snip ? '<div class="lr-s">' + o.snip + '</div><div class="lr-m"><span>' + o.pg + '</span></div>' : meta) + '</div><button class="icon-btn sm" aria-label="' + S[L].more + '">' + I('more', { size: 22 }) + '</button></div>';
  }

  function libBrowse(L, T) {
    const s = S[L];
    return '<div class="page lib"><div class="appbar big"><div class="title l">' + s.fTitle + '</div><i class="grow"></i><button class="icon-btn" aria-label="grid">' + I('grid') + '</button></div>' +
      '<div class="search">' + I('search', { size: 22 }) + '<span>' + s.searchPh + '</span></div>' +
      '<div class="chips"><div class="chip on">' + I('check', { size: 16 }) + s.cAll + '</div><div class="chip">' + s.cPdf + '</div><div class="chip">' + s.cImg + '</div><div class="chip">' + s.cScans + '</div><div class="chip">' + s.cImp + '</div></div>' +
      '<div class="sortrow"><span>' + I('sort', { size: 18 }) + s.sortNew + I('chevDown', { size: 16 }) + '</span></div>' +
      '<div class="gh pad">' + s.today + '</div>' + lrow(L, 'invoice') + lrow(L, 'contract') +
      '<div class="gh pad">' + s.yest + '</div>' + lrow(L, 'id') +
      '<div class="gh pad">' + s.week + '</div>' + lrow(L, 'notes') + lrow(L, 'receipt') +
      '</div><div class="fab">' + I('scan', { size: 24 }) + s.scan + '</div>' + nav('files', L);
  }

  const SEARCH = {
    en: { q: 'invoice', r: [['invoice', '<mark>Invoice</mark> No: 2026-0142, dated 03.12.2026, total ₺4,280.00', 'Page 1'], ['contract', '…payment is made against a valid <mark>invoice</mark> or receipt…', 'Page 4'], ['receipt', 'This receipt serves in place of an <mark>invoice</mark>.', 'Page 1']], n: '3 results' },
    tr: { q: 'fatura', r: [['invoice', '<mark>Fatura</mark> No: 2026-0142, Tarih: 03.12.2026, Toplam ₺ 4.280,00', 'Sayfa 1'], ['contract', '…ödeme, geçerli bir <mark>fatura</mark> veya makbuz karşılığında yapılır…', 'Sayfa 4'], ['receipt', 'Bu belge <mark>fatura</mark> yerine geçer.', 'Sayfa 1']], n: '3 sonuç' },
    ar: { q: 'فاتورة', r: [['invoice', '<mark>فاتورة</mark> رقم <bdi>2026-0142</bdi> بتاريخ <bdi>03.12.2026</bdi>، الإجمالي <bdi>4,280.00</bdi>', 'صفحة 1'], ['contract', '…يتم الدفع مقابل <mark>فاتورة</mark> أو إيصال معتمد…', 'صفحة 4'], ['receipt', 'يُعدّ هذا الإيصال بديلاً عن <mark>فاتورة</mark>.', 'صفحة 1']], n: '3 نتائج' }
  };
  function libSearch(L, T) {
    const s = S[L], d = SEARCH[L];
    const hl = function (str) { return str; };
    const names = { invoice: DOCS.invoice.name[L], contract: DOCS.contract.name[L], receipt: DOCS.receipt.name[L] };
    const nameMark = { invoice: L === 'tr' ? '<mark>Fatura</mark>' : null };
    const rows = d.r.map(function (r, i) {
      const k = r[0];
      let title = names[k];
      if (i === 0) title = title.replace(/Atlas Market faturası/, 'Atlas Market <mark>faturası</mark>').replace(/Atlas Market invoice/, 'Atlas Market <mark>invoice</mark>').replace(/فاتورة Atlas Market/, '<mark>فاتورة</mark> Atlas Market');
      return lrow(L, k, { title: title, snip: hl(r[1]), pg: r[2] });
    }).join('');
    return '<div class="page lib"><div class="appbar"><button class="icon-btn" aria-label="' + s.back + '">' + dI('back') + '</button>' +
      '<div class="search live"><span class="qt">' + d.q + '<i class="caret"></i></span><b class="x">' + I('close', { size: 16 }) + '</b></div></div>' +
      '<div class="seg scope"><span>' + s.scopeAll + '</span><span>' + s.scopeNames + '</span><span class="on">' + s.scopeText + '</span></div>' +
      '<div class="gh pad">' + d.n + '</div>' + rows + '</div>';
  }

  function gcard(L, k, sel) {
    const d = DOCS[k];
    return '<div class="gc' + (sel ? ' sel' : '') + '"><div class="gc-img">' + docSVG(d.kind) + '<span class="cb' + (sel ? ' on' : '') + '">' + (sel ? I('check', { size: 16 }) : '') + '</span></div>' +
      '<div class="gc-t">' + d.name[L] + '</div><div class="gc-m"><span>' + pagesFn(L, d.pages) + '</span>' + sep + '<span>' + sizeFn(L, d.size) + '</span></div></div>';
  }
  function libSelect(L, T) {
    const s = S[L];
    const cnt = { en: '2 selected', tr: '2 seçildi', ar: 'تم تحديد 2' }[L];
    const act = function (ic, lb, danger) { return '<div class="act' + (danger ? ' danger' : '') + '">' + I(ic, { size: 24 }) + '<span>' + lb + '</span></div>'; };
    return '<div class="page lib"><div class="appbar sel-bar"><button class="icon-btn" aria-label="' + s.close + '">' + I('close') + '</button><div class="title">' + cnt + '</div><button class="icon-btn" aria-label="all">' + I('checkCircle') + '</button></div>' +
      '<div class="ggrid">' + gcard(L, 'invoice', false) + gcard(L, 'contract', true) + gcard(L, 'id', true) + gcard(L, 'notes', false) + gcard(L, 'report', false) + gcard(L, 'form', false) + '</div></div>' +
      '<div class="actbar">' + act('merge', s.mergeA) + act('share', s.shareA) + act('trash', s.delA, true) + '</div>';
  }

  /* ============================ OCR ============================ */
  function ocr(L, T) {
    const s = S[L];
    const langs = {
      en: [['English', 1], ['Türkçe', 0], ['العربية', 1]],
      tr: [['English', 1], ['Türkçe', 1], ['العربية', 0]],
      ar: [['English', 1], ['Türkçe', 0], ['العربية', 1]]
    }[L].map(function (x) { return '<div class="chip' + (x[1] ? ' on' : '') + '">' + (x[1] ? I('check', { size: 16 }) : '') + x[0] + '</div>'; }).join('');
    const meta = { en: ['Page 1 of 2', '214 words'], tr: ['Sayfa 1 / 2', '214 kelime'], ar: ['الصفحة 1 من 2', '214 كلمة'] }[L];
    const body = {
      en: '<h3 dir="ltr">RENTAL AGREEMENT</h3>' +
        '<p dir="auto">This agreement is made on 12 November 2026 between Mr. Karim Haddad (the Landlord) and Ms. Elif <u class="lc">Yıldız</u> (the Tenant) for the apartment at 14 Cedar Street. Monthly rent is 18,500 TRY, payable by the 5th of each month.</p>' +
        '<p dir="auto">تم إبرام هذا العقد بتاريخ 12 نوفمبر 2026 بين السيد كريم حداد (المؤجر) والسيدة إيليف يلدز (المستأجرة) بخصوص الشقة الواقعة في 14 شارع الأرز. الإيجار الشهري 18,500 ليرة تركية يُدفع قبل اليوم الخامس من كل شهر.</p>',
      tr: '<h3 dir="ltr">KİRA SÖZLEŞMESİ</h3>' +
        '<p dir="auto">İşbu sözleşme, 12 Kasım 2026 tarihinde Kiraya Veren Sayın Karim Haddad ile Kiracı Sayın Elif Yıldız arasında, Çınar Sokak No: 14 adresindeki daire için düzenlenmiştir.</p>' +
        '<p dir="auto"><b>Madde 1.</b> Aylık <mark class="cur">kira</mark> bedeli 18.500 TL olup her ayın en geç 5\'inci günü ödenir. <u class="lc">Kira</u> artışı yasal sınırlar içinde yapılır.</p>' +
        '<p dir="auto"><b>Madde 2.</b> Kiracı, daireyi özenle kullanmayı ve <mark>kira</mark> süresi sonunda eksiksiz teslim etmeyi kabul eder.</p>',
      ar: '<h3 dir="auto">فاتورة ضريبية</h3>' +
        '<p dir="auto">رقم الفاتورة: <bdi>2026-0142</bdi><br>التاريخ: 3 ديسمبر 2026<br>المورِّد: <bdi>Atlas Market</bdi> للتجارة العامة<br>العميل: شركة النور للمقاولات</p>' +
        '<p dir="auto">أسمنت، 40 كيساً، بسعر <bdi>1,600.00</bdi> ر.س<br>حديد تسليح، 2 طن، بسعر <bdi>2,200.00</bdi> ر.س<br><b>المجموع: <bdi>4,280.00</bdi> ر.س</b></p>' +
        '<p dir="auto">تُسدَّد المبالغ خلال 15 يوماً من تاريخ <u class="lc">الفاتورة</u>.</p>'
    }[L];
    const find = L === 'tr' ? '<div class="findbar">' + I('search', { size: 18 }) + '<span class="qt">kira</span><em>1 / 3</em>' + I('chevDown', { size: 18, cls: 'up' }) + I('chevDown', { size: 18 }) + '</div>' : '';
    return '<div class="page ocr"><div class="appbar"><button class="icon-btn" aria-label="' + s.back + '">' + dI('back') + '</button><div class="title">' + s.ocrTitle + '</div><button class="icon-btn" aria-label="' + s.find + '">' + I('search') + '</button></div>' +
      '<div class="langs"><span class="lbl">' + I('globe', { size: 18 }) + s.ocrLangs + '</span><div class="chips">' + langs + '</div></div>' +
      '<div class="seg tt"><span class="on">' + s.tText + '</span><span>' + s.tPage + '</span></div>' +
      '<div class="ocr-panel">' + find + '<div class="ocr-meta"><span>' + meta[0] + '</span>' + sep + '<span>' + meta[1] + '</span></div><div class="ocr-body">' + body + '</div>' +
      '<div class="mksearch">' + '<i>' + I('searchPdf', { size: 22 }) + '</i><div><b>' + s.mkSearch + '</b><span>' + s.mkSub + '</span></div>' + dI('chev', { size: 20 }) + '</div></div>' +
      '<p class="fixhint">' + I('edit', { size: 16 }) + s.fixHint + '</p>' +
      '<div class="bar-bottom"><div class="btn btn-primary grow">' + I('copy', { size: 20 }) + s.copyAll + '</div><button class="sqbtn" aria-label="' + s.ocrShare + '">' + I('share', { size: 22 }) + '</button><button class="sqbtn" aria-label="' + s.ocrExport + '">' + I('download', { size: 22 }) + '</button></div></div>';
  }

  /* ============================ REGISTRY ============================ */
  const SCREENS = {
    home: home, scanner: scanner,
    editor: function (L, T, st) { return st === 'filter' ? editorFilter(L, T) : st === 'pages' ? editorPages(L, T) : editorCrop(L, T); },
    tools: function (L, T, st) { return st === 'merge' ? toolsMerge(L, T) : st === 'compress' ? toolsCompress(L, T) : toolsList(L, T); },
    library: function (L, T, st) { return st === 'search' ? libSearch(L, T) : st === 'select' ? libSelect(L, T) : libBrowse(L, T); },
    ocr: ocr
  };

  const VARIANTS = {
    home: { title: 'Home dashboard', note: 'One dominant action, then tools, then recents. Nothing else competes with Scan.', v: [
      { L: 'en', T: 'light', cap: 'Light · English', sub: 'Resting state. The scan frame wraps the primary action.' },
      { L: 'tr', T: 'dark', cap: 'Dark · Türkçe', sub: 'Same structure on true-dark surfaces. Longer Turkish labels wrap, they never truncate.' },
      { L: 'ar', T: 'light', cap: 'Light · العربية (RTL)', sub: 'Layout mirrors. The wordmark, the document previews and the numerals stay put.' }] },
    scanner: { title: 'Smart scanner', note: 'A dark, quiet camera chrome. Amber means "found": the page edges, and nothing else.', v: [
      { L: 'en', T: 'dark', st: 'detected', sb: '#fff', gp: '#fff', cap: 'Edges found · English', sub: 'Quad snaps to the paper. The shutter ring fills while the page holds still, then it captures itself.' },
      { L: 'tr', T: 'dark', st: 'search', sb: '#fff', gp: '#fff', cap: 'Still searching · Türkçe', sub: 'Dashed quad and a plain instruction when the page is too far away to trust.' },
      { L: 'ar', T: 'dark', st: 'captured', sb: '#fff', gp: '#fff', cap: 'Page captured · العربية (RTL)', sub: 'The thumbnail flies into the stack on the Done side. Controls mirror, the camera image never does.' }] },
    editor: { title: 'Document editing', note: 'Edits are parameters on the original photo: corners, filter, rotation. Nothing is baked until export.', v: [
      { L: 'en', T: 'light', st: 'crop', cap: 'Crop and perspective · English', sub: 'Corners snap to detected edges. The loupe magnifies the dragged corner; the small preview shows the flattened result.' },
      { L: 'tr', T: 'dark', st: 'filter', cap: 'Enhance · Türkçe', sub: 'Before and after on the same page. Four filters, shadow removal, two sliders. Auto is the default.' },
      { L: 'ar', T: 'light', st: 'pages', cap: 'Pages and export · العربية (RTL)', sub: 'Reordering in progress: page 4 is lifted, the amber bar marks where it will land. Page 1 starts at the right.' }] },
    tools: { title: 'PDF tools', note: 'Nine tools in four groups, scannable in one screen. Each tool opens a single-purpose flow.', v: [
      { L: 'en', T: 'light', st: 'list', cap: 'Tools · English', sub: 'Grouped by intent, not by feature count. Plain rows: nothing to decode.' },
      { L: 'tr', T: 'dark', st: 'merge', cap: 'Merge · Türkçe', sub: 'Order numbers are real here: they are the sequence. The lifted row is being dragged.' },
      { L: 'ar', T: 'light', st: 'compress', cap: 'Compress · العربية (RTL)', sub: 'The result is shown before you commit: size now, estimated size after, one honest note.' }] },
    library: { title: 'Document library', note: 'Find by name, or by what is written inside. Filters stay one tap away.', v: [
      { L: 'en', T: 'light', st: 'browse', cap: 'Browse · English', sub: 'Grouped by date. A small mark shows which files are searchable. Scan stays reachable from here.' },
      { L: 'tr', T: 'dark', st: 'search', cap: 'Search inside documents · Türkçe', sub: 'Results show the page and the sentence the word appears in, highlighted like a marker pen.' },
      { L: 'ar', T: 'light', st: 'select', cap: 'Select · العربية (RTL)', sub: 'Long-press starts selection. Merge, share and delete appear where the navigation bar was.' }] },
    ocr: { title: 'OCR workspace', note: 'Recognition languages belong to the document, not to the app. The interface language never decides how text is read.', v: [
      { L: 'en', T: 'light', cap: 'English interface, English and Arabic document', sub: 'Each paragraph takes its own direction from its text. The Arabic paragraph runs right to left inside a left-to-right app.' },
      { L: 'tr', T: 'dark', cap: 'Türkçe interface, Turkish document', sub: 'Find in text with marker highlights. The dotted word is low confidence, tap it to correct.' },
      { L: 'ar', T: 'light', cap: 'Arabic interface, Arabic document', sub: 'Latin names and numbers stay left-to-right inside Arabic lines, isolated so punctuation never jumps.' }] }
  };

  /* one phone, rendered at a given scale (used by the overview) */
  function render(name, i) {
    const v = VARIANTS[name].v[i];
    return phone(SCREENS[name](v.L, v.T, v.st), v.L, v.T, { sb: v.sb, gp: v.gp });
  }

  const NAV = [['index', 'Overview'], ['home', 'Home'], ['scanner', 'Scanner'], ['editor', 'Editing'], ['tools', 'PDF tools'], ['library', 'Library'], ['ocr', 'OCR'], ['brand', 'Brand'], ['motion', 'Motion'], ['tokens', 'Tokens']];
  function navLinks(cur) {
    return '<nav>' + NAV.map(function (n) { return '<a href="' + n[0] + '.html"' + (n[0] === cur ? ' class="on"' : '') + '>' + n[1] + '</a>'; }).join('') + '</nav>';
  }

  function board(name) {
    const B = VARIANTS[name], el = document.getElementById('board');
    const solo = new URLSearchParams(location.search).get('i');
    if (solo !== null) {
      document.body.classList.add('solo');
      el.innerHTML = '<div class="solo-wrap">' + render(name, +solo) + '</div>';
      return;
    }
    el.innerHTML = '<header class="bh"><div class="bh-l">' + mark(44) + '<div><h1>' + B.title + '</h1><p>' + B.note + '</p></div></div>' + navLinks(name) + '</header>' +
      '<div class="phones">' + B.v.map(function (v, i) {
        return '<div class="cell">' + render(name, i) + '<div class="cap"><b>' + v.cap + '</b><span>' + v.sub + '</span></div></div>';
      }).join('') + '</div>';
    document.documentElement.dataset.h = document.documentElement.scrollHeight;
    addEventListener('load', function () { document.documentElement.dataset.h = document.documentElement.scrollHeight; });
  }

  window.Doxora = { SCREENS: SCREENS, VARIANTS: VARIANTS, phone: phone, render: render, board: board, navLinks: navLinks, nav: nav, lrow: lrow };
})();


