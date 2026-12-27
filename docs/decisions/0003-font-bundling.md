# 0003 Fonts: static Readex Pro weights, bundled in the app

| Field | Value |
|---|---|
| Status | accepted |
| Date | 2026-12-04 |
| Register ID | D-10 |
| Phase | 2 (task P2-T4) |
| Approval | Your message of 2026-12-04 approving P2-T4: add the Readex Pro files to Flutter in an organised way, declare the font in `pubspec.yaml`, prepare the basic typography settings for Arabic, Turkish and English, with the Arabic size and line spacing of the approved identity |

## Context

The identity uses Readex Pro for Arabic, Turkish and English. The roadmap asks for the font to be bundled in the app and never downloaded at run time, so the app works offline and does not send a request to a font server.

Facts checked on 2026-12-04:

- **The project had no font files.** The design previews load Readex Pro from Google Fonts over the web (`fonts.googleapis.com`). So the files had to come from the font's own source.
- The designer's repository, `ThomasJockin/readexpro`, is the upstream of the Google Fonts entry. Its newest commit, `563dfbb36ae45e52ec50829b016ce724ac2fca70`, is the commit that `METADATA.pb` in `google/fonts` points to. It holds ready-made static files for six weights and the variable file.
- The variable file in the upstream repository and the one in `google/fonts` are the same file (the same Git blob). The `OFL.txt` in both places is the same text (4,444 bytes).
- Every file was downloaded into an empty folder outside the project, and its Git blob hash was compared with the one GitHub lists for that path. All matched. The copies in the project are identical byte for byte to those downloads.
- The variable font has a weight axis (160 to 700) and an expansion axis `HEXP` (0 to 100), 278,544 bytes. The four static weights are 127,348 to 134,412 bytes each.

| File in the project | Size (bytes) | SHA-256 (first 16 digits) | Weight in the file |
|---|---|---|---|
| `ReadexPro-Regular.ttf` | 127,348 | `0cd21fac7049bc6e` | 400 |
| `ReadexPro-Medium.ttf` | 129,656 | `e8e5143990d521b6` | 500 |
| `ReadexPro-SemiBold.ttf` | 130,624 | `94db0bf2752c30ea` | 600 |
| `ReadexPro-Bold.ttf` (upstream name `ReadexPro-bold.ttf`) | 134,412 | `4c0a4b10b790d895` | 700 |
| `OFL.txt` | 4,444 | `b41267a3903a4595` | the licence |

Read from inside each of the four files:

- Static (no `fvar` table), embedding allowed (`fsType` 0), 1,061 glyphs, 761 code points, the same set in all four.
- The licence is inside the file: the copyright line "Copyright 2019 The Readex Pro Project Authors" and the description "SIL Open Font License, Version 1.1". (The separate `OFL.txt` says "Copyright 2018"; both are as the upstream ships them.)
- Coverage: Basic Latin; the Turkish letters Ç ç Ğ ğ İ ı Ö ö Ş ş Ü ü; the Arabic letters U+0621 to U+063A and U+0641 to U+064A; the Arabic marks U+064B to U+0652 and the tatweel; the Arabic comma, semicolon and question mark; the Arabic-Indic digits; typographic quotes, dashes and the ellipsis.
- Layout tables: Arabic joining forms (`init`, `medi`, `fina`) and the `rlig` ligatures in `GSUB`; mark placement (`mark`, `mkmk`) in `GPOS`; the `locl` feature for Latin, which carries the Turkish i.
- **Not covered:** the extra letters used by Persian and Urdu (پ چ ژ گ ک). The app's languages do not need them.
- The `name` table of the Medium and SemiBold files gives the family as "Readex Pro Medium" and "Readex Pro SemiBold". Flutter uses the family and weight written in `pubspec.yaml`, so this has no effect.

## Options considered

| Option | Evidence or measurement | Verdict |
|---|---|---|
| **A.** The four upstream static files, as they are, one family `Readex Pro` with weights 400, 500, 600, 700 | 4 files, 522,040 bytes in the project, 285,143 bytes compressed in the APK; no tool, no change to the font, so the reserved font name does not come into play | **Chosen** |
| B. The variable file with `FontVariation('wght', ...)` | One file (278,544 bytes) but behaviour depends on variable-font support and on the `HEXP` axis; the roadmap names this as a risk | Rejected; can be revisited if more weights are needed |
| C. Generate static files from the variable font with a font tool | Needs a tool installed and produces files that are not the designer's own | Rejected: ready-made static files exist |
| D. The `google_fonts` package | Downloads at run time and adds a dependency, against the offline-first rule | Rejected |

## Decision

- The four static files and `OFL.txt` are in `mobile/assets/fonts/`, unchanged. Only `ReadexPro-bold.ttf` was renamed, to `ReadexPro-Bold.ttf`, for consistent names.
- `pubspec.yaml` declares one family, `Readex Pro` (the name in `typography.family.primary` of the token file), with the four weights, and lists `OFL.txt` as an asset so the licence ships with the app.
- No `google_fonts` package, no new dependency, no font download.
- `lib/core/design/typography.dart` turns the type scale of the generated tokens into text styles: `doxoraTextStyle` for one step and `DoxoraTextStyles` for the whole scale, for one language. English and Turkish use the scale as written. Arabic takes the identity's adjustments (`typography.arabic`): one size step up (+1 dp), 15% more line height, no letter spacing, no italic. Flutter's `height` (a multiple of the size) and `letterSpacing` (pixels, while the token is in em) are converted there. Upper-casing, which the identity also rules out for Arabic, is a text operation, not part of a style.
- Nothing else uses these styles yet. `ThemeData` is not touched: putting the font and these styles into the themes is P2-T5.
- `tool/font_check.dart` is a developer tool, not part of the app: it shows the font in the three languages, at every weight and scale step, next to the system font, on a real phone (`flutter run -t tool/font_check.dart`).

## Consequences

- Easier: the font is in the app and is the same on every phone; the type styles of the identity exist in code and are tested; a changed or wrong font file, an undeclared or duplicated file, or a missing glyph set fails a test.
- Harder: four files (about 0.27 MiB compressed in the APK) are carried for the life of the app. A fifth weight needs a new file and a new declaration.
- The licence text is bundled as an asset. Showing it in the app's licence list is for the Settings screen (Phase 3).
- `flutter test` does not load the fonts of `pubspec.yaml` (text falls back to a square test font), so the test that measures text loads the same files by hand. That the app really declares them is checked by reading `pubspec.yaml` and, on the phone, by the font manifest in the APK and by what the screen shows.
- To watch: Persian and Urdu text would fall back to the phone's own font. The `brand` geometry and the Turkish casing rule are not part of this task.

## Execution results (2026-12-04)

- Added: the four fonts and `OFL.txt` (5 files), `lib/core/design/typography.dart`, `tool/font_check.dart`, and four test files (`font_assets_test.dart`, `font_file.dart` as test support, `typography_test.dart`, `font_check_test.dart`). Changed: `pubspec.yaml` (the `fonts:` and `assets:` entries only). No Android file, screen, `ThemeData` or dependency changed.
- `dart format` (check only): 0 changes. `flutter analyze`: no issues. `flutter test`: **61 of 61** (the 41 earlier tests and 20 new ones). `tools/check.ps1`: 5 passed, 0 failed, 3 skipped (the backend has no code), RESULT: OK. `flutter build apk --debug`: exit 0.
- Four deliberate faults, each run on a throwaway copy of the project outside the repository, were all caught: a declared file deleted (Flutter itself refuses to build the asset bundle), SemiBold replaced by a copy of Regular (the duplicate, weight and measuring tests fail), an undeclared extra font file (the folder and stray-file tests fail), and the variable font in place of Bold (the weight and static-file tests fail).
- The APK holds the four fonts and `OFL.txt` (526,484 bytes, 287,231 bytes compressed, 0.27 MiB) and its font manifest lists `Readex Pro` with weights 400, 500, 600 and 700.
- Installed on the TECNO CM5 with `adb install -r`: the stored language was kept and the old app was not touched. The specimen was run on the phone and five screens were captured and read, and a later capture showed the comparison with the system font after a second fix; details are in the P2-T4 verification record in the Phase 2 section of [the roadmap](../DOXORA_DEVELOPMENT_ROADMAP.md#phase-2-brand-identity-and-design-system-implementation).

## Follow-up in the roadmap

- D-10 in section 13 is marked DECIDED with a link to this file.
- Dependencies: none added or removed.
