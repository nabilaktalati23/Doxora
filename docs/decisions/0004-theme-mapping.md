# 0004 Themes: how the design tokens map to Material

| Field | Value |
|---|---|
| Status | accepted |
| Date | 2026-12-04 |
| Register ID | none (part of P2-T5; no new open question) |
| Phase | 2 (task P2-T5) |
| Approval | Your message of 2026-12-04 approving P2-T5 "according to the plan", with five conditions: the approved colours linked straight to the token file with no change of value; `LocaleController` fully independent of `ThemeModeController`; light, dark and system with the user's choice kept after a restart; Readex Pro in every text style of `ThemeData`, with Arabic and right to left; no Home or Settings screens and nothing outside P2-T5 |

## Context

The app had no theme: every screen used Material's default colours and Roboto. P2-T3 produced the design tokens in Dart and P2-T4 bundled Readex Pro and built the text styles. This task puts both into `ThemeData` so that every screen inherits them.

Facts checked on 2026-12-04, in the installed `material_ui` 1.12.0:

- `ColorScheme` has nine required roles and about thirty optional ones. Anything left out is computed by Material, so a role not set from a token would be a colour the identity never approved.
- Material's text theme has fifteen slots; Doxora has nine steps. The default Android text styles name `Roboto` in every slot. In the font specimen, a text style that named no family drew in Readex Pro once the fonts were bundled, so every slot must name the family itself.
- Flutter merges a script-specific geometry (for Arabic, the "tall" one) under the theme's text theme. Values the theme sets win, so a style that sets size, height and letter spacing is not changed by it.
- `ListTile` paints its title and its subtitle with the same colour when `ListTileThemeData.textColor` is set, which would turn the secondary subtitle into primary text. Leaving `textColor` unset keeps the colour of each style.
- In Doxora the page background (the canvas) is darker than the surface in both modes, unlike Material where the surface is the page.

## Options considered

| Option | Evidence | Verdict |
|---|---|---|
| **A.** Set every Material role from a token, written out in one place, with the remaining roles taken from the opposite mode | Every colour in a theme is one of the token file's | **Chosen** |
| B. `ColorScheme.fromSeed(Petrol)` | Material would compute a tonal palette that is not the approved colours | Rejected |
| C. Map `secondary` to the Amber accent | Material components would turn Amber by themselves; the identity makes Amber the exclusive "document found" accent | Rejected |
| D. The appearance setting: controller only, no screen | The user could not choose, so there would be nothing to remember | Rejected; a single row in the temporary Settings screen (condition 3) |

## Decision

**Colours.** Written in `lib/core/design/theme.dart`, and listed again, apart from it, in `test/design/theme_test.dart`, which reads the token file itself.

| Material role | Token |
|---|---|
| `primary`, `onPrimary`, `primaryContainer`, `onPrimaryContainer` | `brand.primary`, `brand.onPrimary`, `brand.primaryContainer`, `brand.onPrimaryContainer` |
| `secondary` and its three companions | the same four brand tokens (Petrol, never Amber) |
| `tertiary`, `onTertiary`, `tertiaryContainer`, `onTertiaryContainer` | `info.solid`, `info.onSolid`, `info.container`, `info.onContainer` (Information is Petrol too) |
| `error`, `onError`, `errorContainer`, `onErrorContainer` | `error.solid`, `error.onSolid`, `error.container`, `error.onContainer` |
| `surface`, `surfaceBright`, `surfaceContainerLow`, `surfaceContainer` | `bg.surface` |
| `surfaceDim`, `surfaceContainerLowest`, and `scaffoldBackgroundColor` | `bg.canvas` |
| `surfaceContainerHigh`, `surfaceContainerHighest` | `bg.surfaceAlt`, `bg.surfaceStrong` |
| `onSurface`, `onSurfaceVariant` | `text.primary`, `text.secondary` |
| `outline`, `outlineVariant` | `border.strong`, `border.subtle` |
| `scrim` | `overlay.scrim` |
| `inverseSurface`, `onInverseSurface`, `inversePrimary` | `bg.surface`, `text.primary`, `brand.primary` of the **opposite** mode |
| `shadow` | `neutral.900` (light), `night.950` (dark) |
| `surfaceTint` | `bg.surface` made fully transparent: no tonal tint |

Everything Material has no role for (the Amber accent, the status colours, the camera chrome, the border levels) is read from the colour extension: `DoxoraColorsTheme.of(context)`. The hover, focus and pressed overlays of `ThemeData` use the state opacities of the token file (0.08, 0.12, 0.12) in the primary text colour.

**Text.** Every one of the fifteen slots, in `textTheme` and `primaryTextTheme`, is a Doxora style in Readex Pro, coloured with `text.primary`, and `ThemeData.fontFamily` names the family as well. Display and headline-large and -medium take `display`; headline-small and title-large take `title`; title-medium takes `headline`; title-small and label-large take `labelLarge`; body-large and body-medium take `body`; body-small takes `bodySmall`; label-medium takes `label`; label-small takes `caption`. `reading`, which Material has no slot for, is in the text extension. Arabic takes its own scale (one size step up, 15% more line height, no tracking). English and Turkish share one. A theme is built once for each mode and script: four in all.

**Components.** Only what the current screens use, and the base: the screen background, `AppBarTheme` (surface, no elevation, title style, 56 dp), `ListTileThemeData` (secondary icons, primary-colour title, secondary subtitle, Petrol when selected), the divider, the icon size, the state overlays. Buttons, fields, chips, sheets, dialogs and the rest are P2-T8.

**Extensions.** Six, through `Theme.of(context)`: colours, text, spacing and sizes, radii, shadows, and motion. The colour and shadow extensions blend between light and dark; the others hold values that do not change. The motion extension returns the token durations, or zero for the six animation durations when the system asks for animations to be disabled; curves and the waits that are not animations (a snackbar's time) are not changed.

**Appearance.** `ThemeModeController` keeps the choice (system, light or dark) under `app_theme_mode`, as the words `system`, `light`, `dark`. Nothing stored, or something not understood, means the system. It knows nothing of `LocaleController` and the two share no storage key; only `DoxoraApp` puts them together. `ThemeModeScope` lets any screen read the controller without changing a constructor, so `HomeScreen` is untouched. The only interface change is one row, "Theme", in the temporary Settings screen, with a selection screen like the language one and four messages in English, Turkish and Arabic.

## Consequences

- Easier: every new screen inherits Readex Pro, the approved colours and the Arabic scale; a colour, a text slot or an independence rule that drifts fails a test.
- The Material components not themed here (buttons, fields, chips, dialogs, sheets) get Doxora's colours and fonts through the scheme and the text theme, but keep Material's own shapes and state-layer strengths until P2-T8 sets them.
- The system's light or dark setting is followed live. Choosing light or dark in Settings overrides it until the user chooses the system again.
- Language rows in the language screen are written in their own script (Arabic in an English interface) and take the text scale of the current interface language; that is how the language screen was built in Phase 1 and is not changed here.
- To watch: when the real Settings screen arrives (Phase 3), the single "Theme" row moves into it; the controller and the scope stay.

## Execution results (2026-12-04)

- Added: `theme.dart`, six theme extensions, `ThemeModeController`, `ThemeModeScope`, `theme_screen.dart`, and five test files with a small support file. Changed: `app.dart`, `main.dart`, `settings_screen.dart` (one row), the three translation files (four messages each), and the one place `widget_test.dart` builds the app. `HomeScreen`, `LanguageScreen`, `LocaleController`, `pubspec.yaml`, Android, the fonts and the token files are byte for byte unchanged.
- `dart format` (check only): 0 changes. `flutter analyze`: no issues. `flutter test`: **123 of 123** (the 61 earlier tests and 62 new ones). `tools/check.ps1`: 5 passed, 0 failed, 3 skipped (the backend has no code), RESULT: OK. `flutter build apk --debug`: exit 0.
- Contrast (P2-AC2): the 40 pairs of `verify-tokens.js` pass in light and in dark. The tightest are `text.tertiary` on the canvas in light (4.62:1, needs 4.5) and `border.strong` on `bg.surfaceAlt` in dark (3.39:1, needs 3.0). The pairs the theme actually puts together pass as well.
- Six deliberate faults, each run on a throwaway copy of the project outside the repository, were all caught: an edited token file (the colour mapping and "no colour outside the token file" tests fail), a text colour made pale (the contrast tests fail), Amber given to `secondary` (the mapping and the Amber tests fail), one text slot left on the default font (six tests fail), the appearance controller importing the language controller (the independence test fails), and reduced motion no longer collapsing the durations (two tests fail).
- Installed on the TECNO CM5 with `adb install -r`: the stored language was kept and the old app was not touched. What was and was not seen on the phone is in the P2-T5 verification record in the Phase 2 section of [the roadmap](../DOXORA_DEVELOPMENT_ROADMAP.md#phase-2-brand-identity-and-design-system-implementation).

## Follow-up in the roadmap

- P2-AC2 (contrast) and P2-AC5 (reduced motion) are evidenced.
- Dependencies: none added or removed.
