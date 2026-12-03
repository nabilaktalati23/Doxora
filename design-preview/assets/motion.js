/* Doxora motion engine.
   Every animation is a pure function of time: state(t) -> picture. The storyboard frames and the live demos call the same
   functions, so a frame in a filmstrip is exactly what the animation shows at that millisecond.
   All durations, curves, distances and timings are read from DOXORA_TOKENS.motion (tokens/doxora.tokens.json). */
(function () {
  const TK = DOXORA_TOKENS.motion, ST = DOXORA_TOKENS.state;
  const DUR = TK.duration, TIM = TK.timing, DIST = TK.distance;

  const clamp = (x, a, b) => Math.min(b === undefined ? 1 : b, Math.max(a === undefined ? 0 : a, x));
  const lerp = (a, b, p) => a + (b - a) * p;
  const lerpPt = (A, B, p) => [lerp(A[0], B[0], p), lerp(A[1], B[1], p)];
  const lerpQuad = (A, B, p) => A.map((a, i) => lerpPt(a, B[i], p));
  const centroid = Q => [(Q[0][0] + Q[1][0] + Q[2][0] + Q[3][0]) / 4, (Q[0][1] + Q[1][1] + Q[2][1] + Q[3][1]) / 4];
  const scaleQuad = (Q, s, c) => { c = c || centroid(Q); return Q.map(p => [c[0] + (p[0] - c[0]) * s, c[1] + (p[1] - c[1]) * s]); };
  const hex3 = h => [1, 3, 5].map(i => parseInt(h.substr(i, 2), 16));
  const mixHex = (a, b, p) => { const A = hex3(a), B = hex3(b); return '#' + A.map((v, i) => Math.round(lerp(v, B[i], p)).toString(16).padStart(2, '0')).join(''); };
  const f3 = n => (+n).toFixed(3);

  /* cubic-bezier(x1,y1,x2,y2) -> f(x). Newton with a bisection fallback. y may leave 0..1 (overshoot). */
  function bezier(x1, y1, x2, y2) {
    const cx = 3 * x1, bx = 3 * (x2 - x1) - cx, ax = 1 - cx - bx;
    const cy = 3 * y1, by = 3 * (y2 - y1) - cy, ay = 1 - cy - by;
    const X = t => ((ax * t + bx) * t + cx) * t, Y = t => ((ay * t + by) * t + cy) * t, dX = t => (3 * ax * t + 2 * bx) * t + cx;
    return function (x) {
      if (x <= 0) return 0; if (x >= 1) return 1;
      let t = x;
      for (let i = 0; i < 8; i++) { const e = X(t) - x; if (Math.abs(e) < 1e-6) return Y(t); const d = dX(t); if (Math.abs(d) < 1e-6) break; t -= e / d; }
      let lo = 0, hi = 1; t = x;
      for (let i = 0; i < 30; i++) { const e = X(t); if (Math.abs(e - x) < 1e-6) break; if (e < x) lo = t; else hi = t; t = (lo + hi) / 2; }
      return Y(t);
    };
  }
  const E = {};
  Object.keys(TK.easing).forEach(k => { E[k] = bezier.apply(null, TK.easing[k].curve); });
  /* eased progress of t within [a, b] */
  const seg = (t, a, b, e) => (e || E.standard)(clamp((t - a) / (b - a)));

  const MO = { E, DUR, TIM, DIST, ST, clamp, lerp, lerpPt, lerpQuad, scaleQuad, centroid, mixHex, bezier, seg, reduced: false };
  try { MO.reduced = matchMedia('(prefers-reduced-motion: reduce)').matches; } catch (e) { /* keep false */ }

  /* ======================= 1. THE SIGNATURE: corner-frame lock ======================= */
  const SIG = {
    W: 200, H: 320,
    P: [[34, 70], [166, 60], [176, 238], [24, 256]],          /* the page on the desk, as the camera sees it */
    IDLE: [[26, 46], [174, 46], [174, 262], [26, 262]],       /* the empty frame, waiting */
    FLAT: [[52, 84], [148, 84], [148, 216], [52, 216]],       /* the page, straightened */
    STACK: [166, 292]                                          /* where captured pages collect */
  };
  const tG = DUR.moderate, tHold = TIM.captureHold;
  const tLock = tG + tHold, tFlash = tLock + DUR.fast, tColl = tFlash + DUR.base, tFly = tColl + DUR.moderate, tBadge = tFly - 60, tEnd = tBadge + DUR.base;
  SIG.timeline = { glide: [0, tG], hold: [tG, tLock], tint: [tG, tG + DUR.base], lock: [tLock, tLock + DUR.signature], flash: [tLock, tFlash], flatten: [tFlash, tColl], flight: [tColl, tFly], badge: [tBadge, tEnd], end: tEnd };

  function sigState(t) {
    const s = { t: t, idle: t < 0 };
    const g = t < 0 ? 0 : seg(t, 0, tG, E.settle);
    const l = seg(t, tLock, tLock + DUR.signature, E.lock);                 /* can overshoot slightly: that is the lock */
    let Q = scaleQuad(lerpQuad(SIG.IDLE, SIG.P, g), 1 - 0.04 * l);
    const c = seg(t, tFlash, tColl, E.standard);
    s.quad = lerpQuad(Q, SIG.FLAT, c);
    s.handle = lerp(3.2, 4.6, clamp(l, 0, 1.1));
    s.fill = 0.14 * seg(t, tG, tG + DUR.base, E.standard) * (1 - c);
    s.ring = t < tG ? 0 : (t < tFlash ? clamp((t - tG) / tHold) : 0);
    const p = (t - tLock) / DUR.fast;
    s.flash = (p < 0 || p > 1) ? 0 : (p < .4 ? .55 * E.enter(p / .4) : .55 * (1 - E.exit((p - .4) / .6)));
    s.lockQuad = Q;
    s.frameA = 1 - seg(t, tColl, tColl + DUR.fast, E.exit);
    if (t >= tFlash) {
      const f = seg(t, tColl, tFly, E.settle), sc = lerp(1, DIST.thumbFlightScale, f), cf = centroid(SIG.FLAT);
      const cc = lerpPt(cf, SIG.STACK, f);
      s.thumb = t < tColl ? { quad: s.quad, a: 1 } : { quad: SIG.FLAT.map(pt => [cc[0] + (pt[0] - cf[0]) * sc, cc[1] + (pt[1] - cf[1]) * sc]), a: 1 - seg(t, tFly - 50, tFly, E.exit) };
    } else s.thumb = null;
    const b = (t - tBadge) / DUR.base;
    s.badgeScale = (b < 0 || b > 1) ? 1 : (b < .4 ? lerp(1, 1.18, E.standard(b / .4)) : lerp(1.18, 1, E.settle((b - .4) / .6)));
    s.count = t < tFly ? 2 : 3;
    return s;
  }

  /* overlay only (frame, flash, thumbnail, shutter, stack). The camera scene underneath is static. */
  function sigOverlay(s) {
    const W = SIG.W, H = SIG.H, Q = s.quad;
    const col = s.idle ? '#FFFFFF' : '#F7BD2F';
    const ringC = 2 * Math.PI * 16;
    const ring = '<svg width="44" height="44" viewBox="0 0 44 44" style="position:absolute;left:78px;top:270px"><circle cx="22" cy="22" r="16" fill="none" stroke="#fff" stroke-width="2.4"/>' +
      (s.ring > 0 ? '<circle cx="22" cy="22" r="16" fill="none" stroke="#F7BD2F" stroke-width="3.2" stroke-linecap="round" stroke-dasharray="' + f3(ringC * s.ring) + ' ' + f3(ringC) + '" transform="rotate(-90 22 22)"/>' : '') +
      '<circle cx="22" cy="22" r="12.5" fill="#fff"/></svg>';
    let th = '';
    if (s.thumb && s.thumb.a > 0.01) th = '<div class="sig-thumb" style="opacity:' + f3(s.thumb.a) + ';transform:' + quadMatrix(210, 297, s.thumb.quad) + '">' + docSVG('invoice') + '</div>';
    const stack = '<div class="sig-stack" style="left:' + (SIG.STACK[0] - 15) + 'px;top:' + (SIG.STACK[1] - 20) + 'px"><i style="transform:translateX(-3px) rotate(-8deg)">' + docSVG('contract') + '</i><i style="transform:translateX(-1px) rotate(-2deg)">' + docSVG('id') + '</i><i style="transform:rotate(4deg)">' + docSVG('notes') + '</i>' +
      '<b style="transform:scale(' + f3(s.badgeScale) + ')">' + s.count + '</b></div>';
    return '<div class="sig-bar"></div><svg width="' + W + '" height="' + H + '" viewBox="0 0 ' + W + ' ' + H + '" style="position:absolute;left:0;top:0">' +
      '<g opacity="' + f3(s.frameA * (s.idle ? .75 : 1)) + '">' + quadSVG(Q, { dashed: s.idle, color: col, fill: s.idle ? 'none' : 'rgba(247,189,47,' + f3(s.fill) + ')', len: 15, edge: 1.4, handle: f3(s.handle) }) + '</g>' +
      (s.flash > 0.005 ? '<polygon points="' + s.lockQuad.map(p => p.join(',')).join(' ') + '" fill="#fff" opacity="' + f3(s.flash) + '"/>' : '') + '</svg>' + th + ring + stack;
  }
  const sigScene = () => scene(SIG.W, SIG.H, SIG.P, { props: false });
  const sigRender = t => sigOverlay(sigState(t));
  const sigFrame = t => '<div class="sig">' + sigScene() + '<div class="sig-ov">' + sigRender(t) + '</div></div>';

  /* ======================= 2. Interface motion ======================= */
  /* shared-axis screen transition, dir = +1 (left to right layouts) or -1 (right to left) */
  function axisState(t, dir) {
    const out = seg(t, 0, DUR.moderate * .35, E.exit), inn = seg(t, DUR.moderate * .35, DUR.moderate, E.enter);
    return { outA: 1 - out, outX: -dir * DIST.sharedAxisOut * out, inA: inn, inX: dir * DIST.sharedAxisIn * (1 - inn) };
  }

  /* press feedback: scale, state layer, ripple. Released at 160 ms. */
  function pressState(t) {
    const down = seg(t, 0, DUR.fast, E.standard), up = t > 160 ? seg(t, 160, 160 + DUR.base, E.settle) : 0;
    const rip = seg(t, 0, 280, E.standard);
    return { scale: 1 - (1 - DIST.pressScale) * down * (1 - up), layer: ST.pressed * down * (1 - up), rip: rip, ripA: t < 160 ? .18 * E.enter(clamp(t / DUR.fast)) : .18 * (1 - seg(t, 160, 380, E.exit)) };
  }

  /* breathing frame loader: scale 1 -> .86 -> 1 over one pulse period, only while waiting */
  function loaderState(t) {
    const ph = 0.5 - 0.5 * Math.cos(2 * Math.PI * (t / TIM.pulsePeriod));
    return { scale: 1 - 0.14 * ph, bar: .5 + .5 * (1 - ph), a: seg(t, 0, DUR.base, E.enter) };
  }

  /* success: disc settles, check draws on, the frame closes in */
  function successState(t) {
    return { disc: seg(t, 0, DUR.moderate, E.settle), check: seg(t, 80, 80 + DUR.base + 40, E.standard), frame: seg(t, 0, DUR.moderate, E.settle), label: seg(t, 220, 420, E.enter) };
  }
  /* error: two short shakes that decay, then the error colour holds */
  function shakeState(t) {
    const p = clamp(t / 280);
    return { x: DIST.shake.amplitude * Math.sin(2 * Math.PI * DIST.shake.cycles * p) * (1 - p), edge: seg(t, 0, DUR.fast, E.standard), msg: seg(t, 60, 60 + DUR.base, E.enter) };
  }

  /* theme change: every colour token lerps between the two themes */
  function themeVars(p) {
    const L = DOXORA_TOKENS.color.light, D = DOXORA_TOKENS.color.dark, o = {};
    ['bg.canvas', 'bg.surface', 'bg.surfaceAlt', 'border.subtle', 'text.primary', 'text.secondary', 'brand.primary', 'brand.onPrimary', 'brand.primaryContainer', 'brand.onPrimaryContainer'].forEach(k => { o[k] = mixHex(L[k].value, D[k].value, p); });
    return o;
  }

  /* ======================= 3. Demo plumbing ======================= */
  /* demo({stage, button, dur, rest, end, render}): shows `rest`, plays 0..dur on click, respects reduced motion */
  function demo(o) {
    const show = t => { o.stage.innerHTML = o.render(t); };
    show(o.rest);
    if (!o.button) return { show: show };
    const play = () => {
      if (MO.reduced) { show(o.end === undefined ? o.dur : o.end); return; }
      const t0 = performance.now() - (o.from || 0);
      const tick = now => { const t = now - t0; if (t >= o.dur) { show(o.end === undefined ? o.dur : o.end); return; } show(t); requestAnimationFrame(tick); };
      requestAnimationFrame(tick);
    };
    o.button.addEventListener('click', play);
    return { show: show, play: play };
  }

  Object.assign(MO, { SIG: SIG, sigState: sigState, sigOverlay: sigOverlay, sigScene: sigScene, sigRender: sigRender, sigFrame: sigFrame, axisState: axisState, pressState: pressState, loaderState: loaderState, successState: successState, shakeState: shakeState, themeVars: themeVars, demo: demo, f3: f3 });
  window.MO = MO;
})();
