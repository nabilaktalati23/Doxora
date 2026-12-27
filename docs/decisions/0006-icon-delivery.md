# 0006 Icons: the Doxora set as generated Dart paths

| Field | Value |
|---|---|
| Status | accepted |
| Date | 2026-12-05 (approved after review on the phone 2026-12-06) |
| Register ID | D-11 |
| Phase | 2 (task P2-T7) |
| Approval | Your message of 2026-12-05 approving D-11 (custom Dart icons, no dependencies), with the instructions to use the original assets of `design-preview/assets/icons.js`, keep the 48 icons identical to the approved designs, create `DoxoraIcon`, the generator and the tests, test right to left, sizes, colours and `semanticLabel`, and change no `ThemeData`, Android or `pubspec.yaml`. The options the plan called recommended were applied for the points you did not answer (below) |

## Context

The app draws its few icons (settings, language, a check mark, the theme) from Flutter's Material icon font. The identity has its own icon set, approved with the previews: 48 icons on a 24 grid, a 1.75 stroke with round ends and joins, and the corner bracket of the scan frame as its signature.

Facts checked on 2026-12-05:

- **The source** is `design-preview/assets/icons.js`: 48 icons made of 57 paths, 34 circles and 11 rectangles (with rounded corners), in 102 shapes. 20 icons use arcs. Four (`home`, `tools`, `folder`, `lock`) have a shape of class `f` that is filled with the icon colour at 22% when the icon is active. Four (`more`, `list`, `adjust`, `drag`) have solid shapes. One (`gear`) has a ring with a 3-wide stroke, flat ends and a dash pattern.
- **The style** (stroke 1.75, round ends and joins, the 22% fill, mirroring) is not in the token file; it is in the `.ic` rules of `design-preview/assets/doxora.css`, and the grid and the stroke are also in the header of `icons.js`.
- **Which icons mirror in right to left:** the screens call `dI(...)` for `back` and `chev` only; the stylesheet mirrors `.ic.dir`.
- Of the 48, the six preview screens use 26; the other 22 are for later features.
- The app today uses four Material icons; the Material icon font is about 593 KB compressed in the APK.
- `flutter_svg` 2.5.1 would bring `vector_graphics`, `vector_graphics_codec`, `vector_graphics_compiler` and `http`, none of which is in the project.
- Flutter has no reader of SVG path data, and a path made of strokes cannot become a font glyph without turning the stroke into a fixed outline.

## Options considered

| Option | Verdict |
|---|---|
| **A.** Dart paths generated from the design files, one small widget | **Chosen**: no dependency, no font, the stroke and the active fill stay live, colour and size come from the theme |
| B. An icon font | Rejected: needs font tools that are not installed, and a font fixes the stroke weight and cannot fill only when active |
| C. `flutter_svg` and an SVG file per icon | Not chosen: five new packages for a set that is small and fixed |

## Decision

- **Generator.** `mobile/tool/gen_icons.dart` (only the Dart SDK) reads the three design files as they are and writes `lib/core/design/icons/icons.g.dart`. It converts path data (`M L H V C S Q T A Z`, absolute and relative, with packed numbers and flags) into `Path` calls, circles and rounded rectangles into paths that start and turn as SVG does, and applies the style: fill, stroke, tonal fill, dashes. It reads the stroke width and the tonal opacity from `doxora.css`, checks the grid and the stroke against the header and the `viewBox` of `icons.js`, and takes the mirrored icons from `screens.js`. It refuses any element, attribute, class, colour keyword, cap, path command or CSS rule it does not know. `--check` tells whether the file is out of date.
- **Output.** `DoxoraIcons` (the 48 icons, by their names in the design file, and `values`) and `DoxoraIconStyle` (`grid`, `strokeWidth`, `tonalOpacity`, read from the design). Nothing about the icons is written by hand in Dart; a test reads the sources and fails if the grid, the stroke or the opacity appears there.
- **Widget.** `DoxoraIcon(DoxoraIcons.scan)` draws the shapes on the grid scaled to its size, with the stroke scaled too. Size and colour default to the `IconTheme` (24 dp and the text colour from the theme); `active` fills the tonal shapes; `mirrorInRtl` defaults to the icon's own setting and only acts in right-to-left text; `semanticLabel` makes it one image for a screen reader, and without it the icon is decoration.
- **The dashed ring of the gear** is cut from the path on a larger copy and scaled back, because path metrics are coarse at the size of the grid.
- **Scope.** The set and the widget only. No screen uses them yet; replacing the four Material icons belongs with the components (P2-T8) or the screens of Phase 3. `uses-material-design` and the Material icon font stay until then. The logo mark and the scan frame come from `brand` in the token file and are for P2-T8.
- **Dependencies:** none. `ThemeData`, Android and `pubspec.yaml` are not changed.

## Consequences

- Easier: any icon is `DoxoraIcon(DoxoraIcons.name)`; a changed or added icon in the design files shows up as a failing test until the file is regenerated; the same size, colour, mirroring and accessibility rules apply to all 48.
- Harder: the generated file is large (about 1,300 lines) and committed; it must be regenerated after an edit of `icons.js` or the `.ic` rules.
- Not covered: rotation and flipping beyond the right-to-left mirror (`flip` and `up` in the previews are used for two special cases) and animation of an icon. They can be added when a component needs them.
- To watch: if `icons.js` changes its format, the generator stops with a message rather than guessing.

## Execution results (2026-12-05)

- Added: the generator, the generated file (1,305 lines), the widget and its data classes, a developer sheet (`tool/icon_check.dart`), 50 tests and a reference file of measurements. Nothing existing was changed: all 73 recorded fingerprints (every screen, the controllers, the theme, `pubspec.yaml`, Android, the token file and the three design files) are identical.
- `dart format` (check only): 0 changes. `flutter analyze`: no issues. `flutter test`: **215 of 215** (the 165 earlier tests and 50 new ones). `tools/check.ps1`: 5 passed, 0 failed, 3 skipped (the backend has no code), RESULT: OK. `flutter build apk --debug`: exit 0.
- **Shapes against the original.** Chrome measured the tight bounds of every icon from the original SVG; an independent Python reader computed the exact length of each of the 102 shapes (Chrome's own `getTotalLength` was found to measure curves coarsely at the size of the grid, up to 9.97% short, so it was not used for lengths). The generated paths differ from the exact lengths by at most 0.206% and from the measured edges by at most 0.065 grid units (the edge difference is Chrome sampling the start of a second subpath).
- **Pixels against Chrome, once.** The 48 icons drawn by Flutter and by Chrome at 96 pixels, from the original markup and the `.ic` rule: in the worst icon (`gear`, the dashed ring) 25 of 9,216 pixels differ by more than a quarter of the range (0.27%); the largest mean difference in any icon is 0.92 of 255; the total ink differs by +0.012%. The images are not kept in the project.
- Ten deliberate faults, each run on a throwaway copy outside the repository, were all caught: arcs drawn the other way, the mirror list forgotten, the active state ignored, a stroke width written by hand, no mirroring, the dashes dropped, the semantic label dropped, one arc of `scan` resized, a default size written by hand, and an icon added to the design file without regenerating.
- Installed on the TECNO CM5 with `adb install -r`; the stored language and appearance and the old app were kept. What was and was not seen on the phone is in the P2-T7 verification record in the Phase 2 section of [the roadmap](../DOXORA_DEVELOPMENT_ROADMAP.md#phase-2-brand-identity-and-design-system-implementation).

## Follow-up in the roadmap

- D-11 in section 13 is marked DECIDED with a link to this file.
- Dependencies: none added or removed.
