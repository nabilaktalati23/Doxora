# 0007 Core components: Material themes where they match, our own widgets where they do not

| Field | Value |
|---|---|
| Status | accepted (applies to P2-T8a, approved 2026-12-06; P2-T8b to P2-T8d follow the same rules) |
| Date | 2026-12-06 |
| Register ID | none (part of P2-T8; no new open question) |
| Phase | 2 (task P2-T8a) |
| Approval | Your message of 2026-12-06: P2-T8 split into sub-tasks; Material component themes made from the Doxora tokens, keeping the current theme settings and leaving the existing screens as they are; only the missing tokens added to `design-preview/tokens/doxora.tokens.json`, with nothing existing changed or deleted; replacing the Material icons in Home and Settings left for a separate task |

## Context

P2-T5 gave Material's components the colours and the font of Doxora but kept Material's shapes and sizes. The identity's own components are specified in `design-preview/index.html` (section "Components, light and dark") and `assets/doxora.css`. P2-T8a covers the first group: buttons, icon buttons, chips, the segmented control, text and search fields, the switch and the slider.

Facts checked on 2026-12-06:

- The token file had colours, type, spacing, radius, elevation, motion and a few sizes (`button` 48, `chip` 36, `field` 52 and so on), but not the dimensions the components are built from: the switch is 46 by 28 with a 20 dp thumb, a button has 18 dp of padding, a chip 14 dp, and so on. Those numbers lived only in `doxora.css`.
- Where Material has a matching widget (buttons, icon buttons, switch colours, slider, text field), a theme can reproduce the design. Where it does not (a 46 by 28 switch, a field with its small label above, a segmented control that lifts the chosen segment, a search field with a clear button), a theme cannot.
- The existing screens use `ListTile` four times and one `IconButton`. Nothing else from this group.

## Decision

- **Tokens.** 27 sizes were added to the `size` group of the token file, each read from `doxora.css` and nothing else: `buttonSmall`, `buttonPadding`, `buttonSmallPadding`, `buttonTextPadding`, `chipPadding`, `chipGap`, `chipIcon`, `segmentedPadding`, `segmentedItem`, `fieldPaddingTop`, `fieldPaddingBottom`, `fieldLabelGap`, `outlineWidth`, `focusRing`, `searchIcon`, `searchClear`, `switchWidth`, `switchHeight`, `switchThumb`, `switchInset`, `sliderTrack`, `sliderThumb`, `sliderThumbRing`, `sliderLabelWidth`, `sliderValueWidth`, `controlRow`, `clearIcon`. No existing value was changed or removed (the diff of the file is additions, plus a comma on the line before them). `tokens.css`, `tokens.js` and `verification-report.txt` were regenerated with the two Node tools (`verify-tokens.js`: ALL CHECKS PASSED), and `tokens.g.dart` with `tool/gen_tokens.dart`. The Dart tokens went from 239 to 266, and the parity test reads them all.
- **Component themes** (`lib/core/design/component_themes.dart`, called from `theme.dart`): `FilledButton` and `FilledButton.tonal` (48 dp, medium corners, no shadow, the quiet surface with tertiary text when disabled), `TextButton`, `IconButton`, `Switch` (colours only), `Slider` (a 4 dp track, Petrol fill, the design thumb), and the text field (`InputDecorationTheme`: a surface, a 1 dp outline, a 2 dp Petrol ring on focus). The rest of the theme is untouched: the colour scheme, the text theme, the app bar, the list tiles, the extensions and the transitions are as they were.
- **Components** (`lib/core/design/components/`): `DoxoraButton` (primary, tonal, text; regular, small, large; an optional icon; expanded), `DoxoraIconButton` (48 or 40 dp, a required label that is also its tooltip), `DoxoraChip`, `DoxoraSegmentedControl`, `DoxoraTextField`, `DoxoraSearchField`, `DoxoraSwitch` and `DoxoraSwitchRow`, `DoxoraSliderRow` with the thumb and track shapes the slider theme uses. Buttons and chips use the press feedback of P2-T6. Every size comes from `DoxoraSizes`, `DoxoraSpacing` or `DoxoraRadius`, every colour from the theme, every duration and curve from the motion theme.
- **No text inside a component.** Labels, hints, error messages and accessibility names are passed in by the caller, in the language of the app. The sheet in `tool/` has sample words in English and Arabic.
- **Reduced motion.** Durations are zero; the chip does not use `AnimatedSize` then, because an `AnimatedSize` with no duration cannot lay out (found by a test).
- **Not in this task:** the other components of P2-T8 (lists and thumbnails, feedback and layers, states and the scan frame), the gallery and golden files (P2-T9), the guard tests for the whole app (P2-T10), and replacing the Material icons in the screens.

## Where the preview and the tokens disagree, and what was done

Where the stylesheet of the preview and the token file differ, the token file wins, as for every task so far. Each case is easy to change.

| Case | Preview | Used |
|---|---|---|
| Button label | 14.5 dp, 600 for the primary button | `labelLarge` of the token file: 15 dp, 500 for all |
| Text in the fields | 14 dp for the idle search, 16 dp when typing, 15 dp in the field | `body` (15 dp) everywhere |
| Search field height | 52 dp idle, 48 dp when it sits in the app bar | 52 dp (`size.field`); the app-bar form is for the screen that needs it |

## What differs from the pixel layout, on purpose

- A chip is 36 dp inside a 48 dp touch target, so a row of chips is 48 dp tall; a flat 36 dp row cannot be 48 dp to touch.
- The small button is 40 dp drawn inside a 48 dp touch target (Material's padded target size).
- The segmented control is 44 dp tall (38 dp segments and a 3 dp track), as designed. It is under 48 dp; each segment is the full height of the control.
- The clear button of the search field is 28 dp drawn inside a 48 dp target, so the gap to the edge is 10 dp instead of 8.
- A chip stays at the start of the reading direction when the width around it is fixed, rather than in the middle.

## Consequences

- Easier: a plain Material button, switch, slider or text field already looks like Doxora; the components add what Material cannot. A size changed in the token file reaches every component, and a test fails until it is regenerated.
- Harder: 27 more sizes in the token file to keep in step with the CSS of the previews, which still has them written by hand.
- One visible effect on an existing screen: the `IconButton` of Home takes the text colour of the theme instead of Material's secondary colour. The `ListTile`s of Settings are not touched.
- To watch: the design files use `1px` and `2px` ring widths as box-shadows; the components paint the ring over the field so it never moves the text.

## P2-T8b: lists (2026-12-06)

Approved by your message of 2026-12-06 (five components only, existing tokens and no hard-coded values in the components, light, dark and right to left in English, Turkish and Arabic, no dependency or Android change, temporary sample data, tests for long text, empty values and errors).

- **Components** (`lib/core/design/components/`): `DoxoraDocumentThumbnail` (48 by 64 dp white paper with a hairline outline and the raised shadow; never mirrored; dimmed 7% in the dark theme; a file icon when there is no picture or the picture cannot be loaded), `DoxoraDocumentRow` (picture, one-line title, line of facts with hairlines, optional searchable mark, optional two-line snippet, and a "more" button; the whole row is one stop for a screen reader and the button is another), `DoxoraHighlightedText` (the marks of a search result: light Amber fill with a 2 dp Amber bar; ranges that cannot be used are ignored), `DoxoraGroupedList` with `DoxoraGroupRow` (a titled rounded group of 48 dp rows with a 34 dp icon tile and an arrow that mirrors), and `DoxoraSectionHeader` (a heading with an optional link whose touch target is 48 dp).
- **Tokens.** The plan listed 13 additions, and you approved the plan: twelve sizes in the `size` group (`listGap`, `listPaddingEnd`, `listMetaSeparator`, `rowIcon`, `metaIcon`, `groupIconTile`, `groupHeaderPaddingTop`, `groupHeaderPaddingBottom`, `sectionPaddingBottom`, `highlightRadius`, `highlightPadding`, `highlightUnderline`) and one opacity in the `state` group (`paperDimDark`, 0.07, which is the same as the preview's brightness of 0.93). Each is read from `doxora.css`; nothing existing was changed or removed (the diff of the token file is additions and one comma). Your second condition ("existing tokens only, no fixed colours or sizes in the components") is read as: the components hold no number or colour of their own. The components use only the token file, and the token file is the one place where a missing number is added.
- **Paper white** is the primitive `neutral0` of the token file, in both themes; the marks on paper (the file icon) use the light palette.
- **Row feedback.** The row shows Material's ink and the state layers of the tokens and does not scale on press: a row as wide as the screen would shrink awkwardly. Buttons and chips still scale.
- **A change to a T8a component:** `DoxoraIconButton` gained an optional `iconSize`, because the design's "more" button holds a 22 dp icon.
- **Differences from the preview, on purpose.** The row's facts use the `caption` style (12 dp) where the preview has 12.5 dp, and the snippet uses `bodySmall` (13.5 dp) where it has 13 dp, as the token file defines. The section header with a link is about 3 dp taller than the preview, to give the link a 48 dp touch target. No sample document art is carried over: the app has no pages to show yet, and the sheet in `tool/component_check.dart` draws a few grey lines on white paper instead.
- **A defect the tests found in my first version:** a text with an ellipsis and no line limit was cut to one line, so the highlighted text uses the ellipsis only when it has a line limit.

### The preview (2026-12-06)

After the first install you asked for a temporary preview to inspect the five components yourself. `tool/component_check.dart` became that preview: a bar with Light/Dark and English/Turkish/Arabic switches over a sheet of the five components in every case (long text, empty values, a failing picture, unusable ranges). It is a developer entry point (`flutter build apk --debug -t tool/component_check.dart`); the app's `main.dart`, screens and theme are untouched, and nothing is saved. The sample picture is a 24-bit bitmap built in the code, so no image file or dependency is added.

It found one defect in a component: a very long link in `DoxoraSectionHeader` had no limit and overflowed the row. The link is now limited to half the line and wraps in at most two lines; the title keeps the rest. A test covers it. The change is to a P2-T8b component only.

### The drawn pages (2026-12-06)

You asked for three or four test pictures of documents, in the assets of the test, shown in the thumbnails. `tool/sample_pages.dart` draws four pages when the sheet opens (an English letter, an invoice, an Arabic contract, a wide receipt), with the typeface of the app, and encodes each as PNG. They are not files in an assets folder, because bundling a file needs an `assets` entry in `pubspec.yaml`, which this work leaves untouched; the thumbnails still decode and crop a PNG like any picture. A page is 420 by 594 px or turned on its side, never 3 by 4, so a thumbnail always has to crop. The tests load the real typeface to measure on which side the text of the English and the Arabic page hangs, and that the crop keeps a circle round.

## P2-T8c: snackbar, dialog, bottom sheet, progress (2026-12-06)

Approved by your message of 2026-12-06 ("exactly within the proposed scope"): the four components and their states, existing tokens, no dependency, no Android or localization change.

- **Components** (`lib/core/design/components/`): `showDoxoraSnackbar` (a message and an optional action, floating 16 dp from the edges for 4 seconds, one at a time, the outcome `undone`, `timedOut` or `dismissed`), `DoxoraDialog` with `showDoxoraDeleteDialog` (the only way to show a dialog: Doxora keeps dialogs for a permanent delete), `DoxoraBottomSheet` with `showDoxoraBottomSheet`, and `DoxoraProgress` (a line of text, an optional Cancel and a 6 dp bar that moves to each value in 200 ms).
- **What the identity does not draw.** The preview has no snackbar or dialog, so their looks come from the tokens: the snackbar is `petrol.900` in both themes (white text 13:1, amber action 7.4:1; the hero Petrol 700 gave the amber 3.6:1), 16 dp corners, the `floating` shadow; the dialog is the surface colour with 20 dp corners (`lg`), the `modal` shadow and the overlay scrim, at most 360 dp wide, growing from 92% (`dialogScaleFrom`) while it fades in, and only fading with reduced motion. The sheet is the design's export sheet: 28 dp top corners, 18 above, 12 between, 30 below, the upward shadow; the 36 by 4 dp handle is mine and can be switched off.
- **Tokens.** Seven sizes were not in the token file and were added by the generator pipeline: `sheetHandleWidth`, `sheetHandleHeight`, `sheetPaddingTop`, `sheetPaddingBottom`, `sheetGap` (the last three from `.xsheet` in `doxora.css`), `overlayMaxWidth` (snackbar and dialog) and `progressTrack`. No existing value changed.
- **Themes.** `snackBarTheme`, `dialogTheme`, `bottomSheetTheme` and `progressIndicatorTheme` are written from the tokens in `component_themes.dart` and wired into `theme.dart`, so a plain Material widget already looks like Doxora. No screen uses them.
- **Changes to T8a.** `DoxoraButton` gained a `danger` kind (error colour, for the confirmation of a delete) and `autofocus` (for Cancel). The other kinds did not change.
- **Time.** Material keeps a snackbar that has an action on screen until it is pressed; the snackbar passes `persist: false` so that it ends after the token 4 seconds, except when the phone's screen reader is on (`accessibleNavigation`), where it stays until it is dismissed or answered, because four seconds is too short to find a button by swiping. A caller deletes with undo by doing the real delete for every outcome except `undone`.
- **Long text.** In the dialog and the sheet the title scrolls with the content, so a very long text never pushes the buttons or the content off the screen. A long snackbar message is cut at three lines and a long action takes at most half the bar.
- **Defects found by the tests** in my first versions: Material's default made the snackbar persist; the sheet clipped its own shadow; a very long title overflowed the dialog and the sheet; a double press on Undo ran the action twice. A corner test could not tell 20 dp from 28 dp until a diagonal point was tested. A `Material` I had added around the snackbar for the ink of Undo was not needed and was removed.
- **Tests.** Real pixels of the whole screen for each overlay (the scrim, the surface, the corners, the shadow, the handle, the state layers), the outcomes and timings, three languages, large text, a screen reader, reduced motion; a faults run on a throwaway copy.

## P2-T8d: states, banner, skeleton, scan frame (2026-12-06)

Approved by your message of 2026-12-06 (the four components and the static scan frame, no dependency, no shimmer, tokens only, no earlier component changed, no camera).

- **Components** (`lib/core/design/components/`): `DoxoraEmptyState` and `DoxoraErrorState` (an icon on a 72 dp disc, a title, a sentence and one action, centred, at most 360 dp wide, scrolling when the room is short; the error state is announced to a screen reader), `DoxoraBanner` (the failed-operation bar of the motion page), `DoxoraSkeleton` with `DoxoraSkeletonBox`, `DoxoraSkeletonRow` and `DoxoraSkeletonList`, `DoxoraScanFrame` with its `DoxoraScanFramePainter`, and `DoxoraCornerBrackets` for the scan card of Home.
- **Looks that the identity's preview does not draw.** The empty and error states, and the action and close button of the banner, are mine, made from the tokens (light Petrol disc or light red disc with the red alert, `headline` and `body`, one primary button). The banner itself, the scan frame and its three states, and the corner brackets are taken from the motion page and from `doxora.css` and `screens.js`.
- **Scan frame.** Four brackets of 24 dp with a 5 dp round stroke, a 2 dp edge and a fill, around any four corners clockwise from the top-left: searching is dashed (7 and 6) with a 6% fill, found is solid Amber with 14%, locked is green. A side shorter than two arms gives each half. The frame does not mirror: the camera image does not, and an asymmetric page must not flip. The corner brackets of the Home card are the text colour at 30%, 22 dp arms, 2.5 dp stroke, a 10 dp radius, 10 dp in from the corners, drawn once and turned into the four. Neither opens a camera or holds an animation; the signature animation and the detection are Phase 6.
- **Skeleton.** One fade of opacity between 55% and 100%, one controller, three pulses of 1.2 s up and 1.2 s down ending at full (6 s), then still. No gradient, shader or sweep. With reduced motion it does not move, and `TickerMode` stops it when the screen is not showing. A screen reader hears one word from the caller instead of the shapes. The row is the shape of a document row: the thumbnail, a title line of 70% of the column and a line of facts of 45%.
- **Banner.** It slides down 12 dp while it fades in over the base duration and its icon settles from 80%; it never leaves by itself. Its title and sentence are one reading, its buttons are their own, and it is announced when it appears.
- **Tokens.** 19 were not in the token file and were added by the generator pipeline: 12 sizes, 4 state values, `skeletonPulses` (a count, so the generator and the parity test learn that it is not a duration) and the distances `bannerSlide` and `bannerIconFrom`. No existing value changed.
- **Defects found by the tests** in my first versions: the empty state and the banner merged their texts with their buttons into one reading, and a `const` constructor could not hold an assertion on a list.
