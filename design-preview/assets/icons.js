/* Doxora icon set — 24px grid, 1.75 stroke, round caps/joins.
   The corner-bracket (scan frame) is the signature; every other glyph follows the same stroke logic.
   Class "f" shapes get a tonal fill when the icon is in its active state. */
const ICONS = {
  scan: '<path d="M4 8V6.5A2.5 2.5 0 0 1 6.5 4H8M16 4h1.5A2.5 2.5 0 0 1 20 6.5V8M20 16v1.5a2.5 2.5 0 0 1-2.5 2.5H16M8 20H6.5A2.5 2.5 0 0 1 4 17.5V16"/><path d="M8 12h8"/>',
  ocr: '<path d="M4 8V6.5A2.5 2.5 0 0 1 6.5 4H8M16 4h1.5A2.5 2.5 0 0 1 20 6.5V8M20 16v1.5a2.5 2.5 0 0 1-2.5 2.5H16M8 20H6.5A2.5 2.5 0 0 1 4 17.5V16"/><path d="M8.8 9.2h6.4M12 9.2v6"/>',
  camera: '<path d="M4.5 8H7l1.4-2h7.2L17 8h2.5A1.5 1.5 0 0 1 21 9.5v8a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5v-8A1.5 1.5 0 0 1 4.5 8z"/><circle cx="12" cy="13.2" r="3.3"/>',
  image: '<rect x="3.5" y="4.5" width="17" height="15" rx="3"/><circle cx="9" cy="10" r="1.6"/><path d="M4 17.5l5-4.7 3.6 3.4 2.8-2.6 4.6 4"/>',
  file: '<path d="M6 5a1.5 1.5 0 0 1 1.5-1.5h6L19 9v10a1.5 1.5 0 0 1-1.5 1.5h-10A1.5 1.5 0 0 1 6 19z"/><path d="M13.5 3.5V9H19"/>',
  merge: '<path d="M7 4v2.6c0 2.7 2 4.6 5 5.9M17 4v2.6c0 2.7-2 4.6-5 5.9M12 12.5V20M9 17l3 3 3-3"/>',
  split: '<path d="M12 4v7.5M12 11.5C9 13 7 14.9 7 17.4V20M12 11.5c3 1.5 5 3.4 5 5.9V20M4.5 17.5L7 20l2.5-2.5M14.5 17.5L17 20l2.5-2.5"/>',
  compress: '<path d="M12 3.5v6M9 7l3 3 3-3M12 20.5v-6M9 17l3-3 3 3M4.5 12h15"/>',
  rotate: '<path d="M19.5 12A7.5 7.5 0 1 1 17.3 6.7"/><path d="M19.5 4v4.2h-4.2"/>',
  rotateL: '<path d="M4.5 12A7.5 7.5 0 1 0 6.7 6.7"/><path d="M4.5 4v4.2h4.2"/>',
  reorder: '<path d="M8 4.5v15M5 7.5l3-3 3 3M16 19.5v-15M13 16.5l3 3 3-3"/>',
  extract: '<path d="M18 12v6.5a2 2 0 0 1-2 2H7.5a2 2 0 0 1-2-2v-12a2 2 0 0 1 2-2H12"/><path d="M15.5 3.5h5v5M20.5 3.5l-7 7"/>',
  img2pdf: '<path d="M6 5a1.5 1.5 0 0 1 1.5-1.5h6L19 9v10a1.5 1.5 0 0 1-1.5 1.5h-10A1.5 1.5 0 0 1 6 19z"/><path d="M13.5 3.5V9H19"/><circle cx="10.2" cy="12.8" r="1"/><path d="M8 18.2l2.6-2.6 1.8 1.7 1.4-1.4 2.2 2.3"/>',
  pdf2img: '<rect x="3.5" y="8" width="13" height="12.5" rx="2.5"/><path d="M8 4.5h9.5a3 3 0 0 1 3 3V16"/><circle cx="7.6" cy="12.4" r="1.2"/><path d="M4 19l3.6-3.4 2.4 2 2.2-2L16.5 19"/>',
  searchPdf: '<path d="M11 20.5H7.5A1.5 1.5 0 0 1 6 19V5a1.5 1.5 0 0 1 1.5-1.5h6L19 9v2"/><path d="M13.5 3.5V9H19"/><circle cx="15.2" cy="16" r="3"/><path d="M17.5 18.4l2.6 2.6"/>',
  search: '<circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/>',
  sliders: '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2"/><circle cx="9" cy="17" r="2"/>',
  more: '<g fill="currentColor" stroke="none"><circle cx="12" cy="5.5" r="1.5"/><circle cx="12" cy="12" r="1.5"/><circle cx="12" cy="18.5" r="1.5"/></g>',
  close: '<path d="M6 6l12 12M18 6L6 18"/>',
  back: '<path d="M19 12H5.5M11.5 5.5L5 12l6.5 6.5"/>',
  chev: '<path d="M9.5 6l6 6-6 6"/>',
  chevDown: '<path d="M6 9.5l6 6 6-6"/>',
  check: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
  flash: '<path d="M13 3.5L6 13.5h5.5l-1 7 7-10H12z"/>',
  auto: '<circle cx="12" cy="12" r="8.5"/><path d="M8.6 15.4L12 7.8l3.4 7.6M9.9 12.9h4.2"/>',
  share: '<circle cx="17.5" cy="5.8" r="2.3"/><circle cx="6.5" cy="12" r="2.3"/><circle cx="17.5" cy="18.2" r="2.3"/><path d="M8.5 10.9l7-4M8.5 13.1l7 4"/>',
  copy: '<rect x="9" y="9" width="11" height="11" rx="2.5"/><path d="M15 9V6.5A2.5 2.5 0 0 0 12.5 4h-6A2.5 2.5 0 0 0 4 6.5v6A2.5 2.5 0 0 0 6.5 15H9"/>',
  download: '<path d="M12 4v11M7.5 10.5L12 15l4.5-4.5M5 19.5h14"/>',
  edit: '<path d="M4.5 19.5l.9-3.9L16 5a2.1 2.1 0 0 1 3 3L8.4 18.6z"/><path d="M14.5 6.5l3 3"/>',
  trash: '<path d="M5 7h14M9.5 7V5.2c0-.4.3-.7.7-.7h3.6c.4 0 .7.3.7.7V7M7 7l.8 11.4a1.5 1.5 0 0 0 1.5 1.4h5.4a1.5 1.5 0 0 0 1.5-1.4L17 7M10 11v5M14 11v5"/>',
  home: '<path class="f" d="M4.5 10.6L12 4.5l7.5 6.1V18a1.8 1.8 0 0 1-1.8 1.8H6.3A1.8 1.8 0 0 1 4.5 18z"/><path d="M9.8 19.8v-4.6h4.4v4.6"/>',
  tools: '<rect class="f" x="4" y="4" width="6.5" height="6.5" rx="1.8"/><rect class="f" x="13.5" y="4" width="6.5" height="6.5" rx="1.8"/><rect class="f" x="4" y="13.5" width="6.5" height="6.5" rx="1.8"/><path d="M16.75 13.5v6.5M13.5 16.75H20"/>',
  folder: '<path class="f" d="M3.5 7.5a2 2 0 0 1 2-2H10l2 2.2h6.5a2 2 0 0 1 2 2V17.5a2 2 0 0 1-2 2h-13a2 2 0 0 1-2-2z"/>',
  gear: '<circle cx="12" cy="12" r="2.7"/><circle cx="12" cy="12" r="5.9"/><circle cx="12" cy="12" r="7.7" stroke-width="3" stroke-dasharray="2.35 2.38" stroke-linecap="butt"/>',
  lock: '<rect class="f" x="5.5" y="10.5" width="13" height="9.5" rx="2.5"/><path d="M8.5 10.5V8a3.5 3.5 0 0 1 7 0v2.5"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  sort: '<path d="M4 7h16M7 12h10M10 17h4"/>',
  grid: '<rect x="4" y="4" width="6.5" height="6.5" rx="1.8"/><rect x="13.5" y="4" width="6.5" height="6.5" rx="1.8"/><rect x="4" y="13.5" width="6.5" height="6.5" rx="1.8"/><rect x="13.5" y="13.5" width="6.5" height="6.5" rx="1.8"/>',
  list: '<path d="M9 6.5h11M9 12h11M9 17.5h11"/><g fill="currentColor" stroke="none"><circle cx="4.8" cy="6.5" r="1"/><circle cx="4.8" cy="12" r="1"/><circle cx="4.8" cy="17.5" r="1"/></g>',
  crop: '<path d="M7 3.5V15a2 2 0 0 0 2 2h11.5M3.5 7H15a2 2 0 0 1 2 2v11.5"/>',
  adjust: '<circle cx="12" cy="12" r="8"/><path d="M12 4a8 8 0 0 1 0 16z" fill="currentColor" stroke="none"/>',
  filters: '<circle cx="9" cy="9.5" r="4.8"/><circle cx="15" cy="9.5" r="4.8"/><circle cx="12" cy="15" r="4.8"/>',
  drag: '<g fill="currentColor" stroke="none"><circle cx="9" cy="7" r="1.4"/><circle cx="15" cy="7" r="1.4"/><circle cx="9" cy="12" r="1.4"/><circle cx="15" cy="12" r="1.4"/><circle cx="9" cy="17" r="1.4"/><circle cx="15" cy="17" r="1.4"/></g>',
  globe: '<circle cx="12" cy="12" r="8.5"/><path d="M3.5 12h17M12 3.5c2.5 2.4 3.6 5.3 3.6 8.5s-1.1 6.1-3.6 8.5c-2.5-2.4-3.6-5.3-3.6-8.5S9.5 5.9 12 3.5z"/>',
  alert: '<path d="M12 4.2l8.3 14.3a.9.9 0 0 1-.8 1.3H4.5a.9.9 0 0 1-.8-1.3z"/><path d="M12 10v4.2M12 16.9v.1"/>',
  checkCircle: '<circle cx="12" cy="12" r="8.5"/><path d="M8.2 12.4l2.6 2.6 5-5.4"/>',
  moon: '<path d="M19.5 14.6A7.8 7.8 0 0 1 9.4 4.5a7.8 7.8 0 1 0 10.1 10.1z"/>',
  sun: '<circle cx="12" cy="12" r="3.8"/><path d="M12 3.5v2M12 18.5v2M3.5 12h2M18.5 12h2M6 6l1.4 1.4M16.6 16.6L18 18M6 18l1.4-1.4M16.6 7.4L18 6"/>'
};

/* I(name, {size, cls, on}) -> inline SVG string. cls "dir" mirrors the glyph in RTL. */
function I(name, o) {
  o = o || {};
  const s = o.size || 24;
  return '<svg class="ic ' + (o.cls || '') + (o.on ? ' on' : '') + '" width="' + s + '" height="' + s +
    '" viewBox="0 0 24 24" aria-hidden="true">' + ICONS[name] + '</svg>';
}

/* ---------- Brand mark: the D-frame ----------
   A scan frame whose right-hand corners are generous arcs and left-hand corners are tight, so the frame itself
   suggests a "D". Four brackets, one amber highlighter bar. Optical sizes: strokes thicken and gaps open as it shrinks. */
/* Geometry is defined once, in tokens/doxora.tokens.json (brand.logo). tokens.js must load before this file. */
const LOGO = { std: DOXORA_TOKENS.brand.logo.optical.standard, small: DOXORA_TOKENS.brand.logo.optical.small, micro: DOXORA_TOKENS.brand.logo.optical.micro };
function logoSpec(px) { const b = DOXORA_TOKENS.brand.logo.opticalBreakpoints; return px <= b.microMaxPx ? LOGO.micro : px <= b.smallMaxPx ? LOGO.small : LOGO.std; }
/* mark(size, {bg, fg, bar, mono, rx, optical, bare}) -> inline SVG. bg 'none' or 'transparent' draws the glyph alone. */
function mark(size, o) {
  o = o || {};
  const k = logoSpec(o.optical || size);
  const bg = o.mono ? null : (o.bg === undefined ? '#0E6B73' : o.bg);
  const fg = o.fg || '#FFFFFF';
  const bar = o.mono ? fg : (o.bar || '#F7BD2F');
  const rx = o.rx === undefined ? 14 : o.rx;
  return '<svg class="mark" width="' + size + '" height="' + size + '" viewBox="0 0 48 48" aria-hidden="true">' +
    (bg && bg !== 'none' && bg !== 'transparent' ? '<rect width="48" height="48" rx="' + rx + '" fill="' + bg + '"/>' : '') +
    '<g stroke="' + fg + '" stroke-width="' + k.stroke + '" stroke-linecap="round" stroke-linejoin="round" fill="none">' +
    k.paths.map(function (p) { return '<path d="' + p + '"/>'; }).join('') + '</g>' +
    '<rect x="' + k.bar[0] + '" y="' + k.bar[1] + '" width="' + k.bar[2] + '" height="' + k.bar[3] + '" rx="' + k.bar[3] / 2 + '" fill="' + bar + '"/></svg>';
}
/* Large line-art of the four brackets, used as watermark / empty-state illustration. */
function brackets(size, stroke, w) {
  return '<svg width="' + size + '" height="' + size + '" viewBox="0 0 120 120" fill="none" stroke="' + stroke +
    '" stroke-width="' + (w || 5) + '" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' +
    '<path d="M14 44V26a12 12 0 0 1 12-12h18M76 14h18a12 12 0 0 1 12 12v18M106 76v18a12 12 0 0 1-12 12H76M44 106H26a12 12 0 0 1-12-12V76"/></svg>';
}


