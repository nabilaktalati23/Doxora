# Doxora design preview

Design artifacts for the Doxora Android app: screen previews, the brand identity, the motion system and the design tokens. Nothing here is production code, and nothing in `mobile/` or `backend/` depends on it.

Status: identity and motion decisions **approved 3 December 2026**. The eight approved decisions are listed in `tokens/doxora.tokens.json` under `$meta.decisions` and shown on `tokens.html`.

## Open

Open any `.html` file in a browser. Start with `index.html`; every page links to the others.

| File | What it shows |
|---|---|
| `brand.html` | **Brand identity board.** Concept and personality, palette verdict, logo system, Android app icon, colour system with computed contrast, typography, iconography, shape, spacing and elevation |
| `motion.html` | **Motion design board.** Durations, easing, the signature corner-frame animation, screen transitions, button feedback, loading, success and error, thumbnails, theme change, reduced motion, performance rules. Live demos run on click; nothing plays by itself |
| `tokens.html` | Token reference: approved decisions, brand, colour, type, spacing, radius, elevation, size, motion |
| `index.html` | Overview of the six screens and the design direction |
| `home.html` `scanner.html` `editor.html` `tools.html` `library.html` `ocr.html` | Screen previews, each in light and dark and in English, Türkçe and العربية (RTL) |

Add `?part=N` to `brand.html` (1 to 6) or `motion.html` (1 to 4) to show one section. Add `?i=0`, `?i=1` or `?i=2` to a screen page to show a single phone. Add `?selftest` to `motion.html` to press every demo with a deterministic clock and report the end states in `data-selftest` on the `<html>` element.

## Source of truth

`tokens/doxora.tokens.json` holds every colour, type, spacing, radius, elevation, size, motion, logo and wordmark value. Everything else is generated from it or checked against it:

```
node tokens/build-tokens.js     -> tokens/tokens.css, tokens/tokens.js
node brand/build-logos.js       -> brand/svg/*.svg
node tokens/verify-tokens.js    -> checks the decisions and all contrast; writes tokens/verification-report.txt
```

Never edit `tokens.css` or `tokens.js` by hand. Only Node is needed; nothing is installed. `verify-tokens.js` exits non-zero if any approved decision is contradicted, if a generated file is out of date, or if any text, container or control pair misses its contrast target in light or dark.

## Editable sources

| Path | Contents |
|---|---|
| `tokens/doxora.tokens.json` | The tokens, including the logo geometry and its optical sizes |
| `brand/svg/` | 15 logo SVGs: mark, dark mark, glyphs, one-colour versions, Android adaptive background, foreground and monochrome layers, Play Store icon, notification icon, splash icon, horizontal and stacked lockups |
| `brand/svg/_withdrawn/` | The earlier Arabic lockup proposal, archived and not to be used (decision 8) |
| `assets/icons.js` | The icon set and `mark()`, which draws the logo from the token geometry |
| `assets/motion.js` | The motion engine: every animation is a function of time, read from the tokens |
| `assets/doxora.css`, `assets/board.css` | Component styles and board layout |

The wordmark is **Doxora** in every interface language. It is never translated or transliterated. Lockup SVGs use the Readex Pro font as live text; convert them to outlines in a vector editor before print production.

## PNG exports (`png/`)

| File | Source |
|---|---|
| `brand-1-concept-and-palette.png` to `brand-6-shape-space-elevation.png` | `brand.html?part=1..6`, 2x |
| `motion-1-foundations.png` to `motion-4-thumbnails-theme-reduced.png` | `motion.html?part=1..4`, 2x |
| `tokens.png` | `tokens.html`, 2x (2800 x 19110 px) |
| `home.png` `scanner.png` `editor.png` `tools.png` `library.png` `ocr.png` `index.png` | The screen pages and overview, 2x |
| `screens/<page>-<1..3>.png` | Each individual screen, 752 x 1592 px |

The motion board is interactive, so its PNGs show frames: each filmstrip picture is drawn by the same function as the live demo, at the millisecond printed under it.

## Notes

- Readex Pro loads from Google Fonts, so the pages need a network connection to show the intended typeface. Licence verified: SIL Open Font License 1.1. The app must bundle the font files locally, with the OFL text, and never download them at runtime.
- All documents, names, amounts and addresses are synthetic demonstration content.
- Validate colour on a physical device in both themes, and have a native speaker review the Turkish and Arabic interface copy before release.

## Re-export a PNG

```powershell
& "C:\Program Files\Google\Chrome\Application\chrome.exe" --headless=new --disable-gpu --hide-scrollbars `
  --force-device-scale-factor=2 --window-size=1400,3058 --virtual-time-budget=14000 `
  --screenshot="brand-2-logo-system.png" "file:///C:/Projects/Doxora/design-preview/brand.html?part=2"
```

Set `--window-size` height to the page height (each page writes it to `data-h` on the `<html>` element).

