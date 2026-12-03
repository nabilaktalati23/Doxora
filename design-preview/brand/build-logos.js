/* Generates the editable logo SVG sources in brand/svg/ from the single geometry in tokens/doxora.tokens.json (brand.logo).
   Run:  node brand/build-logos.js     (from design-preview/). Requires only Node.
   The wordmark is "Doxora" in every interface language (brand.wordmark): there is no Arabic or other localised lockup. */
const fs = require('fs');
const path = require('path');
const J = JSON.parse(fs.readFileSync(path.join(__dirname, '..', 'tokens', 'doxora.tokens.json'), 'utf8'));
const T = J.primitive, B = J.brand;
const LOGO = { std: B.logo.optical.standard, small: B.logo.optical.small, micro: B.logo.optical.micro };
const A = B.androidIcon;

const PETROL = T.petrol['700'], MARKER = T.marker['500'], WHITE = T.neutral['0'], INK = T.neutral['900'], NIGHT = T.night['950'], PETROL_LT = T.petrol['300'], SURFACE_D = T.night['900'];
const out = path.join(__dirname, 'svg');
fs.mkdirSync(out, { recursive: true });
const write = (name, svg) => fs.writeFileSync(path.join(out, name), svg.replace(/^\s+/gm, '') + '\n');

const glyph = (spec, fg, bar) =>
  `<g fill="none" stroke="${fg}" stroke-width="${spec.stroke}" stroke-linecap="round" stroke-linejoin="round">${spec.paths.map(p => `<path d="${p}"/>`).join('')}</g>` +
  `<rect x="${spec.bar[0]}" y="${spec.bar[1]}" width="${spec.bar[2]}" height="${spec.bar[3]}" rx="${spec.bar[3] / 2}" fill="${bar}"/>`;
const svg = (w, h, vb, body, title) => `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="${vb}" role="img" aria-label="${title}"><title>${title}</title>${body}</svg>`;
const R = B.logo.containerRadius;

/* 1. Marks on a container */
write('doxora-mark.svg', svg(512, 512, '0 0 48 48', `<rect width="48" height="48" rx="${R}" fill="${PETROL}"/>` + glyph(LOGO.std, WHITE, MARKER), 'Doxora mark'));
write('doxora-mark-dark.svg', svg(512, 512, '0 0 48 48', `<rect width="48" height="48" rx="${R}" fill="${SURFACE_D}"/>` + glyph(LOGO.std, PETROL_LT, MARKER), 'Doxora mark, dark background'));
/* 2. Glyph alone */
write('doxora-glyph-on-light.svg', svg(512, 512, '0 0 48 48', glyph(LOGO.std, PETROL, MARKER), 'Doxora glyph for light backgrounds'));
write('doxora-glyph-on-petrol.svg', svg(512, 512, '0 0 48 48', `<rect width="48" height="48" fill="${PETROL}"/>` + glyph(LOGO.std, WHITE, MARKER), 'Doxora glyph on petrol'));
write('doxora-glyph-mono-black.svg', svg(512, 512, '0 0 48 48', glyph(LOGO.std, INK, INK), 'Doxora glyph, one colour, black'));
write('doxora-glyph-mono-white.svg', svg(512, 512, '0 0 48 48', `<rect width="48" height="48" fill="${NIGHT}"/>` + glyph(LOGO.std, WHITE, WHITE), 'Doxora glyph, one colour, white'));

/* 3. Android. Adaptive icon canvas is canvasDp; the system shows windowDp; keep artwork inside safeCircleDp. */
const scale = (A.foregroundGlyphDp / 27.8).toFixed(2);   /* glyph is about 27.8 grid units wide including stroke */
const half = A.canvasDp / 2;
const place = (spec, fg, bar) => `<g transform="translate(${half} ${half}) scale(${scale}) translate(-24 -24)">${glyph(spec, fg, bar)}</g>`;
const VB = `0 0 ${A.canvasDp} ${A.canvasDp}`;
write('android-adaptive-background.svg', svg(A.canvasDp, A.canvasDp, VB, `<rect width="${A.canvasDp}" height="${A.canvasDp}" fill="${PETROL}"/>`, 'Adaptive icon background'));
write('android-adaptive-foreground.svg', svg(A.canvasDp, A.canvasDp, VB, place(LOGO.std, WHITE, MARKER), 'Adaptive icon foreground'));
write('android-adaptive-monochrome.svg', svg(A.canvasDp, A.canvasDp, VB, place(LOGO.std, '#000000', '#000000'), 'Adaptive icon monochrome layer (system tints it)'));
write('android-play-store-512.svg', svg(512, 512, VB, `<rect width="${A.canvasDp}" height="${A.canvasDp}" fill="${PETROL}"/>` + place(LOGO.std, WHITE, MARKER), 'Play Store icon, full bleed, no rounding'));
write('android-notification-24.svg', svg(24, 24, '0 0 48 48', glyph(LOGO.micro, '#FFFFFF', '#FFFFFF'), 'Notification icon, white on transparent'));
write('android-splash-icon.svg', svg(A.splashArtworkDp, A.splashArtworkDp, `0 0 ${A.splashArtworkDp} ${A.splashArtworkDp}`, `<circle cx="${A.splashArtworkDp / 2}" cy="${A.splashArtworkDp / 2}" r="${A.splashCircleDp / 2}" fill="${PETROL}"/><g transform="translate(${A.splashArtworkDp / 2} ${A.splashArtworkDp / 2}) scale(2.6) translate(-24 -24)">${glyph(LOGO.std, WHITE, MARKER)}</g>`, 'Android 12 splash icon: 288 dp artwork, 192 dp circle'));

/* 4. Lockups. The wordmark text is "Doxora" (brand.wordmark.text). Text uses Readex Pro; convert to outlines in a vector editor before print production. */
const WM = B.wordmark;
const word = (x, y, size, fill, extra) => `<text x="${x}" y="${y}" font-family="Readex Pro, Segoe UI, sans-serif" font-weight="${WM.weight}" font-size="${size}" letter-spacing="${(WM.tracking * size).toFixed(2)}" fill="${fill}" ${extra || ''}>${WM.text}</text>`;
write('doxora-lockup-horizontal-light.svg', svg(330, 80, '0 0 330 80', `<g transform="scale(1.6667)"><rect width="48" height="48" rx="${R}" fill="${PETROL}"/>${glyph(LOGO.std, WHITE, MARKER)}</g>` + word(100, 57, 56, INK), 'Doxora logo, horizontal, for light backgrounds'));
write('doxora-lockup-horizontal-dark.svg', svg(330, 80, '0 0 330 80', `<rect width="330" height="80" fill="${NIGHT}"/><g transform="scale(1.6667)"><rect width="48" height="48" rx="${R}" fill="${SURFACE_D}"/>${glyph(LOGO.std, PETROL_LT, MARKER)}</g>` + word(100, 57, 56, T.night['100']), 'Doxora logo, horizontal, for dark backgrounds'));
write('doxora-lockup-stacked.svg', svg(240, 220, '0 0 240 220', `<g transform="translate(60 0) scale(2.5)"><rect width="48" height="48" rx="${R}" fill="${PETROL}"/>${glyph(LOGO.std, WHITE, MARKER)}</g>` + word(120, 190, 52, INK, 'text-anchor="middle"'), 'Doxora logo, stacked'));

console.log('wrote ' + fs.readdirSync(out).filter(f => f.endsWith('.svg')).length + ' SVG files to brand/svg/ from tokens/doxora.tokens.json');
