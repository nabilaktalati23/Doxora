/* Verifies the token source of truth.
   Run:  node tokens/verify-tokens.js     (from design-preview/). Requires only Node. Exit code 1 if anything fails.
   1. every approved decision is present in doxora.tokens.json, and nothing contradicts it
   2. generated files (tokens.css, tokens.js) match the source
   3. WCAG contrast for every text, container and control pair, in light and dark
   4. reduced-motion support is wired in */
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const root = path.join(__dirname, '..');
const J = JSON.parse(fs.readFileSync(path.join(__dirname, 'doxora.tokens.json'), 'utf8'));
const P = J.primitive;
const resolve = v => { const m = /^\{(\w+)\.(\w+)\}$/.exec(v); return m ? P[m[1]][m[2]] : v; };
const C = { light: {}, dark: {} };
Object.keys(J.color).forEach(n => { C.light[n] = resolve(J.color[n].light); C.dark[n] = resolve(J.color[n].dark); });

const lum = h => { const c = [1, 3, 5].map(i => parseInt(h.substr(i, 2), 16) / 255).map(v => v <= .03928 ? v / 12.92 : Math.pow((v + .055) / 1.055, 2.4)); return .2126 * c[0] + .7152 * c[1] + .0722 * c[2]; };
const cr = (a, b) => { const x = lum(a), y = lum(b); return (Math.max(x, y) + .05) / (Math.min(x, y) + .05); };
const hue = h => { const [r, g, b] = [1, 3, 5].map(i => parseInt(h.substr(i, 2), 16) / 255); const mx = Math.max(r, g, b), mn = Math.min(r, g, b), d = mx - mn; if (!d) return 0; let H = mx === r ? ((g - b) / d) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4; H *= 60; return Math.round(H < 0 ? H + 360 : H); };
const hd = (a, b) => { const d = Math.abs(hue(a) - hue(b)); return Math.min(d, 360 - d); };
const same = (a, b) => a.toLowerCase() === b.toLowerCase();
const bezier = (x1, y1, x2, y2) => { const cx = 3 * x1, bx = 3 * (x2 - x1) - cx, ax = 1 - cx - bx, cy = 3 * y1, by = 3 * (y2 - y1) - cy, ay = 1 - cy - by; const X = t => ((ax * t + bx) * t + cx) * t, Y = t => ((ay * t + by) * t + cy) * t; return x => { let lo = 0, hi = 1, t = x; for (let i = 0; i < 40; i++) { const e = X(t); if (Math.abs(e - x) < 1e-7) break; if (e < x) lo = t; else hi = t; t = (lo + hi) / 2; } return Y(t); }; };

const out = []; let fails = 0;
const log = s => { out.push(s); console.log(s); };
const check = (label, ok, detail) => { if (!ok) fails++; log((ok ? '  PASS  ' : '  FAIL  ') + label + (detail ? '   [' + detail + ']' : '')); };

log('DOXORA TOKEN VERIFICATION   ' + J.$meta.name + ' ' + J.$meta.version + ' (' + J.$meta.status + ', approved ' + J.$meta.approved + ')');

/* ---------------- 1. approved decisions ---------------- */
log('\n1. APPROVED DECISIONS');
const L = J.brand.logo;
check('1  D-frame mark has standard, small and micro optical sizes, four brackets each', ['standard', 'small', 'micro'].every(k => L.optical[k] && L.optical[k].paths.length === 4 && L.optical[k].bar.length === 4 && L.optical[k].stroke > 0) && L.opticalBreakpoints.microMaxPx < L.opticalBreakpoints.smallMaxPx);
const grepFiles = [];
const walk = d => fs.readdirSync(d, { withFileTypes: true }).forEach(e => { const p = path.join(d, e.name); if (e.isDirectory()) { if (!['png', '_withdrawn'].includes(e.name)) walk(p); } else if (/\.(html|js|svg|md|json|css)$/.test(e.name)) grepFiles.push(p); });
walk(root);
const dupes = grepFiles.filter(f => !/doxora\.tokens\.json$|tokens\.js$|[\\/]svg[\\/]/.test(f) && fs.readFileSync(f, 'utf8').includes(L.optical.standard.paths[1]));
check('1  logo geometry is defined once (no second copy in scripts or boards)', dupes.length === 0, dupes.map(f => path.relative(root, f)).join(', '));
check('2  Petrol #0E6B73 is the primary brand colour', same(C.light['brand.primary'], '#0E6B73') && same(P.petrol['700'], '#0E6B73'), C.light['brand.primary']);
const marker = '#F7BD2F';
const markerUsers = Object.keys(C.light).filter(n => same(C.light[n], marker) || same(C.dark[n], marker));
check('3  Amber #F7BD2F is the accent, in both themes', same(C.light['accent.marker'], marker) && same(C.dark['accent.marker'], marker));
check('3  amber is used only by accent.marker and the scanner frame (never a status colour)', markerUsers.every(n => /^accent\.marker$|^scanner\.frame$|^accent\.markerInk$/.test(n)) && !Object.keys(J.color).filter(n => /^(success|warning|error|info)\./.test(n)).some(n => /\{marker\./.test(J.color[n].light + J.color[n].dark)), markerUsers.join(', '));
check('4  Warning #B54A00 is its own semantic colour', same(C.light['warning.solid'], '#B54A00'), C.light['warning.solid']);
check('4  warning, success, error and amber are at least 15 degrees apart in hue', [['warning.solid', 'error.solid'], ['warning.solid', 'success.solid']].every(p => hd(C.light[p[0]], C.light[p[1]]) >= 15) && hd(C.light['warning.solid'], marker) >= 15, 'warning/marker ' + hd(C.light['warning.solid'], marker) + ' deg, warning/error ' + hd(C.light['warning.solid'], C.light['error.solid']) + ' deg');
check('5  Information is identical to Petrol (solid, on-solid, container, on-container, both themes)', ['solid:primary', 'onSolid:onPrimary', 'container:primaryContainer', 'onContainer:onPrimaryContainer'].every(s => { const [a, b] = s.split(':'); return same(C.light['info.' + a], C.light['brand.' + b]) && same(C.dark['info.' + a], C.dark['brand.' + b]); }));
check('6  Readex Pro for all three scripts', J.typography.family.primary === 'Readex Pro' && ['Latin', 'Latin Extended (Turkish)', 'Arabic'].every(s => J.typography.family.scripts.includes(s)));
check('6  font licence verified (OFL 1.1) and local bundling is required, no runtime download', J.typography.family.licence.id === 'OFL-1.1' && !!J.typography.family.licence.verified && J.typography.family.bundling.required === true && J.typography.family.bundling.runtimeDownload === false);
const D = J.motion.duration;
check('7  duration scale is 0 / 120 / 200 / 280 / 400 / 520 ms', D.instant === 0 && D.fast === 120 && D.base === 200 && D.moderate === 280 && D.slow === 400 && D.signature === 520);
const lock = bezier.apply(null, J.motion.easing.lock.curve); let peak = 0; for (let i = 0; i <= 400; i++) peak = Math.max(peak, lock(i / 400));
const other = ['standard', 'enter', 'exit', 'settle', 'linear'].map(k => { const f = bezier.apply(null, J.motion.easing[k].curve); let p = 0; for (let i = 0; i <= 400; i++) p = Math.max(p, f(i / 400)); return p; });
check('7  only the lock curve overshoots, by 5% or less', peak > 1 && peak <= 1.05 && other.every(p => p <= 1.0001), 'lock peak ' + peak.toFixed(3));
const tEnd = D.moderate + J.motion.timing.captureHold + D.fast + D.base + D.moderate;
check('7  signature sequence hold is 700 ms and the whole flight ends by 2 s', J.motion.timing.captureHold === 700 && tEnd <= 2000, 'flight ends at ' + tEnd + ' ms');
const W = J.brand.wordmark;
check('8  wordmark is "Doxora", not localised, left to right', W.text === 'Doxora' && W.localized === false && W.direction === 'ltr');
const ARABIC_NAME = ['دوكسورا', 'اروسكود'];
/* the verifier and its report necessarily contain the forbidden strings, so they are excluded from the scan */
const hits = grepFiles.filter(f => !/verification-report\.txt$|verify-tokens\.js$/.test(f) && ARABIC_NAME.some(a => fs.readFileSync(f, 'utf8').includes(a)));
check('8  no Arabic (or other localised) brand name anywhere in the sources', hits.length === 0, hits.map(f => path.relative(root, f)).join(', '));
const lockups = fs.readdirSync(path.join(root, 'brand', 'svg')).filter(f => /lockup/.test(f));
check('8  every active lockup SVG spells the name "Doxora"', lockups.length > 0 && lockups.every(f => fs.readFileSync(path.join(root, 'brand', 'svg', f), 'utf8').includes('>Doxora<')), lockups.join(', '));
const fams = Object.keys(P).sort().join(',');
check('   no extra accent hue: primitives are exactly green, marker, neutral, night, orange, petrol, red', fams === 'green,marker,neutral,night,orange,petrol,red', fams);

/* ---------------- 2. generated files in sync ---------------- */
log('\n2. GENERATED FILES MATCH THE SOURCE');
const ctx = {}; vm.createContext(ctx);
vm.runInContext(fs.readFileSync(path.join(__dirname, 'tokens.js'), 'utf8') + '\n;this.T=DOXORA_TOKENS;', ctx);
const css = fs.readFileSync(path.join(__dirname, 'tokens.css'), 'utf8');
const kebab = s => s.replace(/\./g, '-').replace(/([a-z0-9])([A-Z])/g, '$1-$2').toLowerCase();
check('tokens.js colours equal the source, light and dark', Object.keys(C.light).every(n => same(ctx.T.color.light[n].value, C.light[n]) && same(ctx.T.color.dark[n].value, C.dark[n])));
check('tokens.css carries every colour token in both themes', Object.keys(C.light).every(n => css.includes('--c-' + kebab(n) + ': ' + C.light[n]) && css.includes('--c-' + kebab(n) + ': ' + C.dark[n])));
check('tokens.js brand section equals the source (logo, wordmark, Android icon)', JSON.stringify(ctx.T.brand.logo) === JSON.stringify(J.brand.logo) && ctx.T.brand.wordmark.text === 'Doxora' && same(ctx.T.brand.androidIcon.background, P.petrol['700']));
check('motion, radius and spacing tokens match', JSON.stringify(ctx.T.motion) === JSON.stringify(J.motion) && JSON.stringify(ctx.T.radius) === JSON.stringify(J.radius) && JSON.stringify(ctx.T.spacing) === JSON.stringify(J.spacing));

/* ---------------- 3. contrast ---------------- */
log('\n3. CONTRAST, LIGHT AND DARK   (text and container pairs need 4.5:1; controls, outlines and icons need 3:1)');
const T45 = 4.5, G3 = 3;
const pairs = [];
['bg.canvas', 'bg.surface', 'bg.surfaceAlt'].forEach(b => ['text.primary', 'text.secondary'].forEach(f => pairs.push([f, b, T45])));
['bg.canvas', 'bg.surface'].forEach(b => pairs.push(['text.tertiary', b, T45]));
['bg.canvas', 'bg.surface'].forEach(b => pairs.push(['brand.primary', b, T45]));
pairs.push(['brand.onPrimary', 'brand.primary', T45], ['brand.onPrimaryContainer', 'brand.primaryContainer', T45], ['brand.onHero', 'brand.hero', T45], ['accent.onMarker', 'accent.marker', T45], ['accent.onMarkerContainer', 'accent.markerContainer', T45], ['scanner.onChrome', 'scanner.chrome', T45]);
['success', 'warning', 'error', 'info'].forEach(k => { pairs.push([k + '.onSolid', k + '.solid', T45], [k + '.onContainer', k + '.container', T45], [k + '.solid', 'bg.canvas', T45], [k + '.solid', 'bg.surface', T45]); });
['bg.canvas', 'bg.surface', 'bg.surfaceAlt'].forEach(b => pairs.push(['border.strong', b, G3]));
pairs.push(['brand.primary', 'bg.canvas', G3], ['accent.markerInk', 'bg.canvas', G3], ['accent.markerInk', 'bg.surface', G3], ['text.tertiary', 'bg.surfaceStrong', G3], ['scanner.frame', 'scanner.chrome', G3]);
let lowest = { r: 99 };
['light', 'dark'].forEach(m => {
  log('\n  ' + m.toUpperCase());
  pairs.forEach(p => { const r = cr(C[m][p[0]], C[m][p[1]]); if (r - p[2] < lowest.r - lowest.need || !lowest.label) lowest = { r: r, need: p[2], label: m + ' ' + p[0] + ' on ' + p[1] }; check(p[0] + ' on ' + p[1] + '  ' + r.toFixed(2) + ':1  (needs ' + p[2] + ')', r >= p[2]); });
});
log('\n  Decorative lines are intentionally below 3:1 and must not identify a control: border.default ' + cr(C.light['border.default'], C.light['bg.canvas']).toFixed(2) + ':1 light, ' + cr(C.dark['border.default'], C.dark['bg.canvas']).toFixed(2) + ':1 dark; border.subtle is a divider only.');
const scrim = /rgba\((\d+),(\d+),(\d+),([\d.]+)\)/.exec(C.light['scanner.scrim']);
const blend = '#' + [1, 2, 3].map(i => Math.round(+scrim[4] * +scrim[i] + (1 - +scrim[4]) * 255).toString(16).padStart(2, '0')).join('');
const rs = cr('#FFFFFF', blend);
check('camera hint pill: white text over the scrim on a pure white page, worst case  ' + rs.toFixed(2) + ':1', rs >= T45, 'blended background ' + blend);
log('\n  Tightest pair: ' + lowest.label + ' at ' + lowest.r.toFixed(2) + ':1 (needs ' + lowest.need + ')');

/* ---------------- 4. reduced motion ---------------- */
log('\n4. REDUCED MOTION');
const mjs = fs.readFileSync(path.join(root, 'assets', 'motion.js'), 'utf8'), mhtml = fs.readFileSync(path.join(root, 'motion.html'), 'utf8');
check('tokens define the reduced-motion rule and its Android source', /disableAnimations/.test(J.motion.reducedMotion.source) && /durations collapse to 0/i.test(J.motion.reducedMotion.rule));
check('engine honours prefers-reduced-motion and jumps demos to their end state', /prefers-reduced-motion/.test(mjs) && /MO\.reduced/.test(mjs));
check('motion board has the reduced-motion control and a per-animation reduced behaviour table', /id="reduceBtn"/.test(mhtml) && /<th>Reduced<\/th>/.test(mhtml));

log('\nRESULT: ' + (fails === 0 ? 'ALL CHECKS PASSED' : fails + ' CHECK(S) FAILED'));
fs.writeFileSync(path.join(__dirname, 'verification-report.txt'), out.join('\n') + '\n\nGenerated ' + new Date().toISOString().slice(0, 10) + ' by tokens/verify-tokens.js\n');
process.exit(fails === 0 ? 0 : 1);
