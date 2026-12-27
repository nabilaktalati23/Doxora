# 0002 Design tokens: where the source lives and how Dart is generated

| Field | Value |
|---|---|
| Status | accepted |
| Date | 2026-12-04 |
| Register ID | D-09 |
| Phase | 2 (task P2-T3) |
| Approval | Your message of 2026-12-04 approving P2-T3 "according to the proposed plan", which named option A below, the skipped `brand` section, contrast tests in P2-T5 and the `colors.xml` check |

## Context

The approved identity is stored once, in `design-preview/tokens/doxora.tokens.json` (colours in light and dark, type scale, spacing, radii, shadows, sizes, motion). The previews read it through a Node script (`build-tokens.js` writes `tokens.css` and `tokens.js`) and `verify-tokens.js` checks the approved decisions against it. The app had no access to it: P2-T2 copied the two launcher colours into `colors.xml` by hand.

Phase 2 needs every later task (themes, motion, components) to read the same values, without a second copy that can drift, and without asking mobile contributors to install Node.

Facts checked on 2026-12-04:

- The file has 405 leaf values. 239 of them are design values that code can use; the rest is metadata, descriptions, licence and bundling notes, prose rules, and the logo and Android icon geometry of the `brand` section.
- Colours are written three ways: `#RRGGBB`, `rgba(r,g,b,a)` and references such as `{petrol.700}` into the `primitive` section.
- `letterSpacing` is in em (the previews write `letter-spacing: -.02em`), while Flutter's `TextStyle.letterSpacing` is in logical pixels.
- The Dart SDK that ships with Flutter can run a script with no package, so a generator needs no new dependency.

## Options considered

| Option | Evidence or measurement | Verdict |
|---|---|---|
| **A.** Keep the token file in `design-preview/tokens/`; a Dart generator in `mobile/tool/` reads it from there | Nothing moves; the previews and `verify-tokens.js` keep working untouched; one path constant to change later | **Chosen** |
| B. Move the file to a top-level `design/tokens/` now | Touches approved assets, `build-tokens.js`, `verify-tokens.js` and preview paths, for no benefit yet | Rejected for now; revisit when `design-preview/` is retired |
| C. Extend the Node script to write Dart | Mobile work would need Node | Rejected |
| D. Hand-written Dart constants checked by a test | A second copy of every value; every change is made twice | Rejected |
| E. A pub package or `build_runner` | Adds a dependency for a job the SDK already does | Rejected |

## Decision

- **Source of truth:** `design-preview/tokens/doxora.tokens.json`, unchanged and read only for the app.
- **Generator:** `mobile/tool/gen_tokens.dart`, using only `dart:io` and `dart:convert`. Run it from `mobile/`: `dart run tool/gen_tokens.dart` writes the file, `dart run tool/gen_tokens.dart --check` exits 1 if the file is out of date. The same input always gives the same bytes.
- **Output:** `mobile/lib/core/design/tokens.g.dart`, committed, with a "GENERATED, do not edit" header and a marker so `dart format` leaves it alone.
- **What is generated (239 values):** the palette; the semantic colours as one set for light and one for dark; state-layer opacities; font weights, the family names, the type scale and the Arabic adjustments; spacing; radii; shadows for light and dark; component sizes; motion durations, easing curves, timings and distances. Colours that are references keep pointing at the palette constant. The alpha of `rgba(...)` is `round(a * 255)`, the same as Flutter's `Color.fromRGBO`.
- **What is skipped, by name:** `$meta`, every description, `brand` (logo, wordmark and Android icon geometry), the font licence, bundling and script notes, the numerals and Turkish casing rules, and the reduced-motion rule. The parity test keeps its own copy of this list.
- **Strict by design:** an unknown section, key, colour form, unresolved reference or unclassified timing value stops the generator with a message. A new token cannot be dropped silently.
- **Registry:** `DoxoraTokens.registry` maps each token's path in the JSON file to its constant. It exists for the parity tests; screens use the typed classes (`DoxoraColors.light.brandPrimary`, `DoxoraSpacing.s4`, `DoxoraDurations.fast`).
- **Dependencies:** none added.

## Consequences

- Easier: one source for the previews and the app; a change to the token file shows up as a failing test until the Dart file is regenerated; later tasks import typed constants instead of copying numbers.
- Harder: the generated file is committed, so it must be regenerated after every edit of the token file (the freshness test fails with the command to run). The tests read a file outside `mobile/`, through one constant, `kTokensJsonPath`.
- Units stay as in the token file: dp for sizes, ms for durations, em for `letterSpacing`. Converting em to pixels belongs to the theme task (P2-T5).
- The `brand` section is not available in Dart yet. P2-T7 (icons) or P2-T8 (the static scan-frame painter) will add what they need, and the skipped lists in the generator and the test change together.
- Contrast tests are not part of this task; they are planned with the themes in P2-T5.
- To watch: if the token file moves (option B), change `kTokensJsonPath` and the preview scripts together. The Android launcher colours in `colors.xml` are still typed by hand; a test now fails if they differ from the tokens.

## Execution results (2026-12-04)

- Added: `mobile/tool/gen_tokens.dart` (867 lines), `mobile/lib/core/design/tokens.g.dart` (898 lines, generated) and `mobile/test/design/token_parity_test.dart` (11 tests). No Android file, screen, `pubspec.yaml`, translation file or dependency changed, and nothing in the app imports the generated file yet.
- **Token parity: 239 of 239 tokens equal** their value in the token file. The coverage test finds no token missing from or invented in the Dart file, and the generated file is byte for byte what the generator writes today.
- Three deliberate failures, each run on an edited copy of the token file kept outside the repository, were all caught: a changed Petrol value (parity and freshness tests fail), a new spacing token (parity, coverage and freshness tests fail, naming `spacing.20`), and a new section (the tests stop with a message). Five more tests prove the generator itself refuses an unknown section, a missing colour reference, an unreadable colour and an unclassified timing value, and writes the same text every time.
- `dart format` (check only): 0 changes. `flutter analyze`: no issues. `flutter test`: **41 of 41** (the 30 earlier tests and the 11 new ones). `flutter build apk --debug`: exit 0. `tools/check.ps1`: 5 passed, 0 failed, 3 skipped (the backend has no code), RESULT: OK.
- Installed on the TECNO CM5 with `adb install -r`: the stored language was kept, the old app was not touched, the app opens on Home in Turkish, and the live session answers a hot reload.
- Details: see the P2-T3 verification record in the Phase 2 section of [the roadmap](../DOXORA_DEVELOPMENT_ROADMAP.md#phase-2-brand-identity-and-design-system-implementation).

## Follow-up in the roadmap

- D-09 in section 13 is marked DECIDED with a link to this file.
- Section 9.3 gains the regeneration command.
- Dependencies: none added or removed.
