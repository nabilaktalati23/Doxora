// GENERATED CODE - DO NOT EDIT.
//
// Source: design-preview/tokens/doxora.tokens.json (version 1.0.0).
// Generator: tool/gen_tokens.dart. To regenerate, run this from mobile/:
//   dart run tool/gen_tokens.dart
//
// The formatter leaves this file alone so the output stays byte for byte the same.
// dart format off
// ignore_for_file: type=lint

import 'dart:ui' show Color, FontWeight, Offset;

import 'package:flutter/animation.dart' show Cubic;
import 'package:flutter/painting.dart' show BoxShadow;

/// The raw brand palette. Screens use [DoxoraColors], which maps these to roles.
abstract final class DoxoraPalette {
  static const Color petrol950 = Color(0xFF00282C);
  static const Color petrol900 = Color(0xFF12383D);
  static const Color petrol800 = Color(0xFF0A4C52);
  static const Color petrol700 = Color(0xFF0E6B73);
  static const Color petrol300 = Color(0xFF5BC4CC);
  static const Color petrol200 = Color(0xFFBDEBEE);
  static const Color petrol100 = Color(0xFFD6EAEB);
  static const Color marker950 = Color(0xFF2A1D00);
  static const Color marker900 = Color(0xFF4A3300);
  static const Color marker800 = Color(0xFF4A3A10);
  static const Color marker700 = Color(0xFFA86F00);
  static const Color marker500 = Color(0xFFF7BD2F);
  static const Color marker100 = Color(0xFFFCEAB8);
  static const Color green950 = Color(0xFF05250F);
  static const Color green900 = Color(0xFF0F4A22);
  static const Color green800 = Color(0xFF163D24);
  static const Color green700 = Color(0xFF1E7B3A);
  static const Color green300 = Color(0xFF5FD083);
  static const Color green200 = Color(0xFFC9F2D6);
  static const Color green100 = Color(0xFFD9F1E0);
  static const Color orange950 = Color(0xFF3A1500);
  static const Color orange900 = Color(0xFF5B2400);
  static const Color orange800 = Color(0xFF4A2410);
  static const Color orange700 = Color(0xFFB54A00);
  static const Color orange300 = Color(0xFFFF9B5E);
  static const Color orange200 = Color(0xFFFFD9BF);
  static const Color orange100 = Color(0xFFFDE3CC);
  static const Color red950 = Color(0xFF3B0A07);
  static const Color red900 = Color(0xFF5C1510);
  static const Color red800 = Color(0xFF4A1F1B);
  static const Color red700 = Color(0xFFC0392F);
  static const Color red300 = Color(0xFFFF8A80);
  static const Color red200 = Color(0xFFFFD6D2);
  static const Color red100 = Color(0xFFF8DDD9);
  static const Color neutral0 = Color(0xFFFFFFFF);
  static const Color neutral50 = Color(0xFFF2F5F4);
  static const Color neutral100 = Color(0xFFE8EEED);
  static const Color neutral150 = Color(0xFFE1E8E7);
  static const Color neutral200 = Color(0xFFD9E2E1);
  static const Color neutral250 = Color(0xFFD0DBD9);
  static const Color neutral400 = Color(0xFF738789);
  static const Color neutral500 = Color(0xFF5F7274);
  static const Color neutral600 = Color(0xFF4A5E60);
  static const Color neutral900 = Color(0xFF0F1C1E);
  static const Color night950 = Color(0xFF0A1214);
  static const Color night900 = Color(0xFF111C1F);
  static const Color night850 = Color(0xFF172528);
  static const Color night800 = Color(0xFF1B2B2E);
  static const Color night750 = Color(0xFF1F3236);
  static const Color night700 = Color(0xFF27393C);
  static const Color night600 = Color(0xFF5F797C);
  static const Color night400 = Color(0xFF8AA0A2);
  static const Color night300 = Color(0xFFA3B7B8);
  static const Color night100 = Color(0xFFE7F0EF);
}

/// The semantic colours of one theme mode.
final class DoxoraColorSet {
  const DoxoraColorSet({
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgSurfaceAlt,
    required this.bgSurfaceStrong,
    required this.borderStrong,
    required this.borderDefault,
    required this.borderSubtle,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.brandPrimary,
    required this.brandOnPrimary,
    required this.brandPrimaryContainer,
    required this.brandOnPrimaryContainer,
    required this.brandHero,
    required this.brandOnHero,
    required this.accentMarker,
    required this.accentOnMarker,
    required this.accentMarkerContainer,
    required this.accentOnMarkerContainer,
    required this.accentMarkerInk,
    required this.successSolid,
    required this.successOnSolid,
    required this.successContainer,
    required this.successOnContainer,
    required this.warningSolid,
    required this.warningOnSolid,
    required this.warningContainer,
    required this.warningOnContainer,
    required this.errorSolid,
    required this.errorOnSolid,
    required this.errorContainer,
    required this.errorOnContainer,
    required this.infoSolid,
    required this.infoOnSolid,
    required this.infoContainer,
    required this.infoOnContainer,
    required this.scannerChrome,
    required this.scannerOnChrome,
    required this.scannerFrame,
    required this.scannerFrameLocked,
    required this.scannerScrim,
    required this.overlayScrim,
  });

  /// Screen background behind everything.
  final Color bgCanvas;
  /// Lists, fields, bars, sheets, dialogs.
  final Color bgSurface;
  /// Segmented tracks, skeletons, quiet fills.
  final Color bgSurfaceAlt;
  /// Slider and progress tracks, switch off-state.
  final Color bgSurfaceStrong;
  /// Outlines that identify a control: fields, search, outlined chips, dashed add-tiles. At least 3:1 on every surface it touches.
  final Color borderStrong;
  /// Decorative outlines on thumbnails and panels. Too light to identify a control on its own.
  final Color borderDefault;
  /// Dividers, hairlines, grouped-list outlines.
  final Color borderSubtle;
  /// Titles, body text, input text.
  final Color textPrimary;
  /// Metadata, helper text, inactive labels.
  final Color textSecondary;
  /// Placeholders and the quietest text. Still passes 4.5:1.
  final Color textTertiary;
  /// Primary actions, links, selection, active tab.
  final Color brandPrimary;
  /// Text and icons on a primary fill.
  final Color brandOnPrimary;
  /// Tonal buttons, selected chips, active nav pill.
  final Color brandPrimaryContainer;
  /// Text and icons on a primary container.
  final Color brandOnPrimaryContainer;
  /// Large brand panels such as the Home scan card. Identical in both themes.
  final Color brandHero;
  /// Text on a hero panel.
  final Color brandOnHero;
  /// The single accent. Means 'found': page edges, search matches, the scan trigger.
  final Color accentMarker;
  /// Text and icons on a marker fill.
  final Color accentOnMarker;
  /// Search-match highlight background.
  final Color accentMarkerContainer;
  /// Text on a marker container.
  final Color accentOnMarkerContainer;
  /// Graphic use only: small icons, underlines. Never body text on light (3.9:1).
  final Color accentMarkerInk;
  /// Success icons, check marks, positive figures.
  final Color successSolid;
  /// Text on a success fill.
  final Color successOnSolid;
  /// Success banners and chips.
  final Color successContainer;
  /// Text on a success container.
  final Color successOnContainer;
  /// Warning icons and figures. Always paired with the triangle icon.
  final Color warningSolid;
  /// Text on a warning fill.
  final Color warningOnSolid;
  /// Warning banners and chips.
  final Color warningContainer;
  /// Text on a warning container.
  final Color warningOnContainer;
  /// Errors, destructive actions, invalid fields.
  final Color errorSolid;
  /// Text on an error fill.
  final Color errorOnSolid;
  /// Error banners and chips.
  final Color errorContainer;
  /// Text on an error container.
  final Color errorOnContainer;
  /// Information reuses the brand petrol on purpose: no extra hue. It is told apart by its icon and wording.
  final Color infoSolid;
  /// Text on an info fill.
  final Color infoOnSolid;
  /// Info banners and chips.
  final Color infoContainer;
  /// Text on an info container.
  final Color infoOnContainer;
  /// Camera bars and panels. Dark in both themes so the camera image is judged against a neutral frame.
  final Color scannerChrome;
  /// Labels and icons on the camera chrome.
  final Color scannerOnChrome;
  /// Detected page frame while searching and holding.
  final Color scannerFrame;
  /// Frame colour once the page is captured.
  final Color scannerFrameLocked;
  /// Hint pill and round buttons over the live image.
  final Color scannerScrim;
  /// Behind sheets and dialogs.
  final Color overlayScrim;
}

/// The light and dark colour sets.
abstract final class DoxoraColors {
  static const DoxoraColorSet light = DoxoraColorSet(
    bgCanvas: DoxoraPalette.neutral50,
    bgSurface: DoxoraPalette.neutral0,
    bgSurfaceAlt: DoxoraPalette.neutral100,
    bgSurfaceStrong: DoxoraPalette.neutral200,
    borderStrong: DoxoraPalette.neutral400,
    borderDefault: DoxoraPalette.neutral250,
    borderSubtle: DoxoraPalette.neutral150,
    textPrimary: DoxoraPalette.neutral900,
    textSecondary: DoxoraPalette.neutral600,
    textTertiary: DoxoraPalette.neutral500,
    brandPrimary: DoxoraPalette.petrol700,
    brandOnPrimary: DoxoraPalette.neutral0,
    brandPrimaryContainer: DoxoraPalette.petrol100,
    brandOnPrimaryContainer: DoxoraPalette.petrol800,
    brandHero: DoxoraPalette.petrol700,
    brandOnHero: DoxoraPalette.neutral0,
    accentMarker: DoxoraPalette.marker500,
    accentOnMarker: DoxoraPalette.marker950,
    accentMarkerContainer: DoxoraPalette.marker100,
    accentOnMarkerContainer: DoxoraPalette.marker900,
    accentMarkerInk: DoxoraPalette.marker700,
    successSolid: DoxoraPalette.green700,
    successOnSolid: DoxoraPalette.neutral0,
    successContainer: DoxoraPalette.green100,
    successOnContainer: DoxoraPalette.green900,
    warningSolid: DoxoraPalette.orange700,
    warningOnSolid: DoxoraPalette.neutral0,
    warningContainer: DoxoraPalette.orange100,
    warningOnContainer: DoxoraPalette.orange900,
    errorSolid: DoxoraPalette.red700,
    errorOnSolid: DoxoraPalette.neutral0,
    errorContainer: DoxoraPalette.red100,
    errorOnContainer: DoxoraPalette.red900,
    infoSolid: DoxoraPalette.petrol700,
    infoOnSolid: DoxoraPalette.neutral0,
    infoContainer: DoxoraPalette.petrol100,
    infoOnContainer: DoxoraPalette.petrol800,
    scannerChrome: DoxoraPalette.night950,
    scannerOnChrome: DoxoraPalette.night100,
    scannerFrame: DoxoraPalette.marker500,
    scannerFrameLocked: DoxoraPalette.green300,
    scannerScrim: Color(0xC70A1214),
    overlayScrim: Color(0x7A0A1214),
  );

  static const DoxoraColorSet dark = DoxoraColorSet(
    bgCanvas: DoxoraPalette.night950,
    bgSurface: DoxoraPalette.night900,
    bgSurfaceAlt: DoxoraPalette.night850,
    bgSurfaceStrong: DoxoraPalette.night750,
    borderStrong: DoxoraPalette.night600,
    borderDefault: DoxoraPalette.night700,
    borderSubtle: DoxoraPalette.night800,
    textPrimary: DoxoraPalette.night100,
    textSecondary: DoxoraPalette.night300,
    textTertiary: DoxoraPalette.night400,
    brandPrimary: DoxoraPalette.petrol300,
    brandOnPrimary: DoxoraPalette.petrol950,
    brandPrimaryContainer: DoxoraPalette.petrol900,
    brandOnPrimaryContainer: DoxoraPalette.petrol200,
    brandHero: DoxoraPalette.petrol700,
    brandOnHero: DoxoraPalette.neutral0,
    accentMarker: DoxoraPalette.marker500,
    accentOnMarker: DoxoraPalette.marker950,
    accentMarkerContainer: DoxoraPalette.marker800,
    accentOnMarkerContainer: DoxoraPalette.marker100,
    accentMarkerInk: DoxoraPalette.marker500,
    successSolid: DoxoraPalette.green300,
    successOnSolid: DoxoraPalette.green950,
    successContainer: DoxoraPalette.green800,
    successOnContainer: DoxoraPalette.green200,
    warningSolid: DoxoraPalette.orange300,
    warningOnSolid: DoxoraPalette.orange950,
    warningContainer: DoxoraPalette.orange800,
    warningOnContainer: DoxoraPalette.orange200,
    errorSolid: DoxoraPalette.red300,
    errorOnSolid: DoxoraPalette.red950,
    errorContainer: DoxoraPalette.red800,
    errorOnContainer: DoxoraPalette.red200,
    infoSolid: DoxoraPalette.petrol300,
    infoOnSolid: DoxoraPalette.petrol950,
    infoContainer: DoxoraPalette.petrol900,
    infoOnContainer: DoxoraPalette.petrol200,
    scannerChrome: DoxoraPalette.night950,
    scannerOnChrome: DoxoraPalette.night100,
    scannerFrame: DoxoraPalette.marker500,
    scannerFrameLocked: DoxoraPalette.green300,
    scannerScrim: Color(0xC70A1214),
    overlayScrim: Color(0x9E000000),
  );
}

/// State-layer opacities, painted in the content colour over the container.
abstract final class DoxoraStateLayer {
  static const double hover = 0.08;
  static const double focus = 0.12;
  static const double pressed = 0.12;
  static const double dragged = 0.16;
  static const double disabledContent = 0.38;
  static const double disabledContainer = 0.12;
  static const double paperDimDark = 0.07;
  static const double scanFillSearching = 0.06;
  static const double scanFillFound = 0.14;
  static const double heroBracketAlpha = 0.3;
  static const double skeletonPulseMin = 0.55;
}

/// Font weights, as named in the token file.
abstract final class DoxoraFontWeights {
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semibold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
}

/// One step of the type scale.
///
/// [size] and [lineHeight] are in dp. [letterSpacing] is in em, as in the token
/// file and the previews: multiply it by [size] for Flutter's `TextStyle.letterSpacing`.
final class DoxoraTypeSpec {
  const DoxoraTypeSpec({
    required this.size,
    required this.lineHeight,
    required this.weight,
    required this.letterSpacing,
  });

  final double size;
  final double lineHeight;
  final FontWeight weight;
  final double letterSpacing;
}

/// The font family and the type scale.
abstract final class DoxoraTypography {
  static const String familyPrimary = 'Readex Pro';
  static const String familyFallback = 'Segoe UI, Tahoma, sans-serif';

  /// Large screen titles and the greeting.
  static const DoxoraTypeSpec display = DoxoraTypeSpec(
    size: 28.0,
    lineHeight: 34.0,
    weight: FontWeight.w600,
    letterSpacing: -0.02,
  );
  /// App bar titles, dialog titles.
  static const DoxoraTypeSpec title = DoxoraTypeSpec(
    size: 20.0,
    lineHeight: 26.0,
    weight: FontWeight.w600,
    letterSpacing: -0.01,
  );
  /// Section headers.
  static const DoxoraTypeSpec headline = DoxoraTypeSpec(
    size: 16.0,
    lineHeight: 22.0,
    weight: FontWeight.w600,
    letterSpacing: 0.0,
  );
  /// Paragraphs. Document names use weight 500.
  static const DoxoraTypeSpec body = DoxoraTypeSpec(
    size: 15.0,
    lineHeight: 22.0,
    weight: FontWeight.w400,
    letterSpacing: 0.0,
  );
  /// Recognised text in the OCR workspace.
  static const DoxoraTypeSpec reading = DoxoraTypeSpec(
    size: 16.0,
    lineHeight: 26.0,
    weight: FontWeight.w400,
    letterSpacing: 0.0,
  );
  /// Metadata and helper text.
  static const DoxoraTypeSpec bodySmall = DoxoraTypeSpec(
    size: 13.5,
    lineHeight: 20.0,
    weight: FontWeight.w400,
    letterSpacing: 0.0,
  );
  /// Buttons.
  static const DoxoraTypeSpec labelLarge = DoxoraTypeSpec(
    size: 15.0,
    lineHeight: 20.0,
    weight: FontWeight.w500,
    letterSpacing: 0.0,
  );
  /// Chips, tabs, segmented controls.
  static const DoxoraTypeSpec label = DoxoraTypeSpec(
    size: 13.5,
    lineHeight: 18.0,
    weight: FontWeight.w500,
    letterSpacing: 0.0,
  );
  /// Navigation labels, hints, counters.
  static const DoxoraTypeSpec caption = DoxoraTypeSpec(
    size: 12.0,
    lineHeight: 16.0,
    weight: FontWeight.w400,
    letterSpacing: 0.0,
  );
}

/// How Arabic text differs from Latin text.
abstract final class DoxoraArabic {
  static const double sizeDelta = 1.0;
  static const double lineHeightMultiplier = 1.15;
  static const double letterSpacing = 0.0;
  static const bool uppercase = false;
  static const bool italic = false;
}

/// Spacing on a 4 dp grid. The name is `s` plus the step in the token file.
abstract final class DoxoraSpacing {
  static const double s0 = 0.0;
  static const double s1 = 4.0;
  static const double s2 = 8.0;
  static const double s3 = 12.0;
  static const double s4 = 16.0;
  static const double s5 = 20.0;
  static const double s6 = 24.0;
  static const double s8 = 32.0;
  static const double s10 = 40.0;
  static const double s12 = 48.0;
  static const double s16 = 64.0;
}

/// Corner radii in dp.
abstract final class DoxoraRadius {
  /// Document thumbnails, small marks
  static const double xs = 6.0;
  /// Chips, previews, icon tiles
  static const double sm = 12.0;
  /// Buttons, fields, segmented controls, list tiles
  static const double md = 16.0;
  /// Grouped lists, panels, FAB
  static const double lg = 20.0;
  /// Hero panels, top corners of sheets
  static const double xl = 28.0;
  /// Pills, switches, avatars, the shutter
  static const double full = 999.0;
}

/// The shadows of one theme mode, one list per level.
final class DoxoraElevationSet {
  const DoxoraElevationSet({
    required this.flat,
    required this.raised,
    required this.floating,
    required this.modal,
    required this.sheetUp,
  });

  /// Default. Separation comes from tone and a 1 dp outline.
  final List<BoxShadow> flat;
  /// Document thumbnails and small raised marks.
  final List<BoxShadow> raised;
  /// FAB, snackbars, lifted rows, drag previews.
  final List<BoxShadow> floating;
  /// Dialogs.
  final List<BoxShadow> modal;
  /// Bottom sheets and bars that float over content.
  final List<BoxShadow> sheetUp;
}

/// The light and dark shadow sets.
abstract final class DoxoraElevation {
  static const DoxoraElevationSet light = DoxoraElevationSet(
    flat: <BoxShadow>[],
    raised: <BoxShadow>[
      BoxShadow(
        color: Color(0x140F1C1E),
        offset: Offset(0.0, 1.0),
        blurRadius: 2.0,
        spreadRadius: 0.0,
      ),
    ],
    floating: <BoxShadow>[
      BoxShadow(
        color: Color(0x330F1C1E),
        offset: Offset(0.0, 10.0),
        blurRadius: 28.0,
        spreadRadius: 0.0,
      ),
      BoxShadow(
        color: Color(0x1A0F1C1E),
        offset: Offset(0.0, 2.0),
        blurRadius: 6.0,
        spreadRadius: 0.0,
      ),
    ],
    modal: <BoxShadow>[
      BoxShadow(
        color: Color(0x470F1C1E),
        offset: Offset(0.0, 16.0),
        blurRadius: 40.0,
        spreadRadius: 0.0,
      ),
      BoxShadow(
        color: Color(0x1F0F1C1E),
        offset: Offset(0.0, 4.0),
        blurRadius: 10.0,
        spreadRadius: 0.0,
      ),
    ],
    sheetUp: <BoxShadow>[
      BoxShadow(
        color: Color(0x1A0F1C1E),
        offset: Offset(0.0, -8.0),
        blurRadius: 28.0,
        spreadRadius: 0.0,
      ),
    ],
  );

  static const DoxoraElevationSet dark = DoxoraElevationSet(
    flat: <BoxShadow>[],
    raised: <BoxShadow>[
      BoxShadow(
        color: Color(0x66000000),
        offset: Offset(0.0, 1.0),
        blurRadius: 2.0,
        spreadRadius: 0.0,
      ),
    ],
    floating: <BoxShadow>[
      BoxShadow(
        color: Color(0x8C000000),
        offset: Offset(0.0, 12.0),
        blurRadius: 30.0,
        spreadRadius: 0.0,
      ),
      BoxShadow(
        color: Color(0x66000000),
        offset: Offset(0.0, 2.0),
        blurRadius: 6.0,
        spreadRadius: 0.0,
      ),
    ],
    modal: <BoxShadow>[
      BoxShadow(
        color: Color(0x9E000000),
        offset: Offset(0.0, 18.0),
        blurRadius: 44.0,
        spreadRadius: 0.0,
      ),
      BoxShadow(
        color: Color(0x73000000),
        offset: Offset(0.0, 4.0),
        blurRadius: 10.0,
        spreadRadius: 0.0,
      ),
    ],
    sheetUp: <BoxShadow>[
      BoxShadow(
        color: Color(0x73000000),
        offset: Offset(0.0, -8.0),
        blurRadius: 28.0,
        spreadRadius: 0.0,
      ),
    ],
  );
}

/// Component and layout sizes in dp.
abstract final class DoxoraSizes {
  static const double touchTarget = 48.0;
  static const double icon = 24.0;
  static const double iconSmall = 20.0;
  static const double iconLarge = 28.0;
  static const double appBar = 56.0;
  static const double appBarLarge = 64.0;
  static const double navBar = 80.0;
  static const double fab = 56.0;
  static const double button = 48.0;
  static const double buttonLarge = 54.0;
  static const double chip = 36.0;
  static const double field = 52.0;
  static const double listRow = 80.0;
  static const double gutter = 16.0;
  static const double gutterWide = 20.0;
  static const double wideBreakpoint = 600.0;
  static const double docThumbW = 48.0;
  static const double docThumbH = 64.0;
  static const double docRatio = 210.0 / 297.0;
  static const double buttonSmall = 40.0;
  static const double buttonPadding = 18.0;
  static const double buttonSmallPadding = 14.0;
  static const double buttonTextPadding = 10.0;
  static const double chipPadding = 14.0;
  static const double chipGap = 6.0;
  static const double chipIcon = 16.0;
  static const double segmentedPadding = 3.0;
  static const double segmentedItem = 38.0;
  static const double fieldPaddingTop = 10.0;
  static const double fieldPaddingBottom = 12.0;
  static const double fieldLabelGap = 3.0;
  static const double outlineWidth = 1.0;
  static const double focusRing = 2.0;
  static const double searchIcon = 22.0;
  static const double searchClear = 28.0;
  static const double switchWidth = 46.0;
  static const double switchHeight = 28.0;
  static const double switchThumb = 20.0;
  static const double switchInset = 4.0;
  static const double sliderTrack = 4.0;
  static const double sliderThumb = 20.0;
  static const double sliderThumbRing = 4.0;
  static const double sliderLabelWidth = 78.0;
  static const double sliderValueWidth = 30.0;
  static const double controlRow = 46.0;
  static const double clearIcon = 16.0;
  static const double listGap = 14.0;
  static const double listPaddingEnd = 6.0;
  static const double listMetaSeparator = 10.0;
  static const double rowIcon = 22.0;
  static const double metaIcon = 16.0;
  static const double groupIconTile = 34.0;
  static const double groupHeaderPaddingTop = 10.0;
  static const double groupHeaderPaddingBottom = 6.0;
  static const double sectionPaddingBottom = 10.0;
  static const double highlightRadius = 4.0;
  static const double highlightPadding = 2.0;
  static const double highlightUnderline = 2.0;
  static const double sheetHandleWidth = 36.0;
  static const double sheetHandleHeight = 4.0;
  static const double sheetPaddingTop = 18.0;
  static const double sheetPaddingBottom = 30.0;
  static const double sheetGap = 12.0;
  static const double overlayMaxWidth = 360.0;
  static const double progressTrack = 6.0;
  static const double scanBracketLength = 24.0;
  static const double scanBracketStroke = 5.0;
  static const double scanEdgeStroke = 2.0;
  static const double scanDash = 7.0;
  static const double scanDashGap = 6.0;
  static const double heroBracketSize = 22.0;
  static const double heroBracketStroke = 2.5;
  static const double heroBracketRadius = 10.0;
  static const double heroBracketInset = 10.0;
  static const double stateIconTile = 72.0;
  static const double skeletonTitleShare = 0.7;
  static const double skeletonMetaShare = 0.45;
}

/// The motion duration scale.
abstract final class DoxoraDurations {
  /// Reduced motion, and state that must never lag
  static const Duration instant = Duration(milliseconds: 0);
  /// Press feedback, ripples, switches, chip toggles
  static const Duration fast = Duration(milliseconds: 120);
  /// Fades, colour changes, small moves, snackbars
  static const Duration base = Duration(milliseconds: 200);
  /// Screen transitions, sheets, dialogs, thumbnail moves
  static const Duration moderate = Duration(milliseconds: 280);
  /// Shared-element expansion, theme change
  static const Duration slow = Duration(milliseconds: 400);
  /// The corner-frame lock. Used nowhere else.
  static const Duration signature = Duration(milliseconds: 520);
}

/// The easing curves, as cubic Beziers.
abstract final class DoxoraEasing {
  /// Default for anything that moves or changes on screen.
  static const Cubic standard = Cubic(0.2, 0.0, 0.0, 1.0);
  /// Elements arriving: sheets, dialogs, incoming screens.
  static const Cubic enter = Cubic(0.0, 0.0, 0.0, 1.0);
  /// Elements leaving. Short, and never slower than the entrance.
  static const Cubic exit = Cubic(0.3, 0.0, 1.0, 1.0);
  /// Soft landings: frame glide, thumbnail flight, hero expansion.
  static const Cubic settle = Cubic(0.22, 1.0, 0.36, 1.0);
  /// The frame lock only. A single, small overshoot.
  static const Cubic lock = Cubic(0.34, 1.3, 0.64, 1.0);
  /// Time-based fills only, such as the capture ring.
  static const Cubic linear = Cubic(0.0, 0.0, 1.0, 1.0);
}

/// Waits and periods that are not animations themselves.
abstract final class DoxoraTiming {
  static const Duration captureHold = Duration(milliseconds: 700);
  static const Duration loaderDelay = Duration(milliseconds: 300);
  static const Duration pulsePeriod = Duration(milliseconds: 1200);
  static const Duration snackbar = Duration(milliseconds: 4000);
  static const Duration stagger = Duration(milliseconds: 30);
  static const int staggerMaxItems = 4;
  static const int skeletonPulses = 3;
}

/// Distances (dp) and scale factors (unitless) used by motion.
abstract final class DoxoraMotionDistance {
  static const double sharedAxisIn = 24.0;
  static const double sharedAxisOut = 12.0;
  static const double pressScale = 0.97;
  static const double liftScale = 1.06;
  static const double dialogScaleFrom = 0.92;
  static const double thumbFlightScale = 0.28;
  static const double lockInset = 4.0;
  static const double bannerSlide = 12.0;
  static const double bannerIconFrom = 0.8;
  static const double shakeAmplitude = 6.0;
  static const int shakeCycles = 2;
}

/// Every generated token, keyed by its path in the token file.
///
/// Screens use the typed classes above. The parity tests use this map to
/// compare each token with the token file.
abstract final class DoxoraTokens {
  static const String sourceVersion = '1.0.0';

  static final Map<String, Object> registry = <String, Object>{
    'primitive.petrol.950': DoxoraPalette.petrol950,
    'primitive.petrol.900': DoxoraPalette.petrol900,
    'primitive.petrol.800': DoxoraPalette.petrol800,
    'primitive.petrol.700': DoxoraPalette.petrol700,
    'primitive.petrol.300': DoxoraPalette.petrol300,
    'primitive.petrol.200': DoxoraPalette.petrol200,
    'primitive.petrol.100': DoxoraPalette.petrol100,
    'primitive.marker.950': DoxoraPalette.marker950,
    'primitive.marker.900': DoxoraPalette.marker900,
    'primitive.marker.800': DoxoraPalette.marker800,
    'primitive.marker.700': DoxoraPalette.marker700,
    'primitive.marker.500': DoxoraPalette.marker500,
    'primitive.marker.100': DoxoraPalette.marker100,
    'primitive.green.950': DoxoraPalette.green950,
    'primitive.green.900': DoxoraPalette.green900,
    'primitive.green.800': DoxoraPalette.green800,
    'primitive.green.700': DoxoraPalette.green700,
    'primitive.green.300': DoxoraPalette.green300,
    'primitive.green.200': DoxoraPalette.green200,
    'primitive.green.100': DoxoraPalette.green100,
    'primitive.orange.950': DoxoraPalette.orange950,
    'primitive.orange.900': DoxoraPalette.orange900,
    'primitive.orange.800': DoxoraPalette.orange800,
    'primitive.orange.700': DoxoraPalette.orange700,
    'primitive.orange.300': DoxoraPalette.orange300,
    'primitive.orange.200': DoxoraPalette.orange200,
    'primitive.orange.100': DoxoraPalette.orange100,
    'primitive.red.950': DoxoraPalette.red950,
    'primitive.red.900': DoxoraPalette.red900,
    'primitive.red.800': DoxoraPalette.red800,
    'primitive.red.700': DoxoraPalette.red700,
    'primitive.red.300': DoxoraPalette.red300,
    'primitive.red.200': DoxoraPalette.red200,
    'primitive.red.100': DoxoraPalette.red100,
    'primitive.neutral.0': DoxoraPalette.neutral0,
    'primitive.neutral.50': DoxoraPalette.neutral50,
    'primitive.neutral.100': DoxoraPalette.neutral100,
    'primitive.neutral.150': DoxoraPalette.neutral150,
    'primitive.neutral.200': DoxoraPalette.neutral200,
    'primitive.neutral.250': DoxoraPalette.neutral250,
    'primitive.neutral.400': DoxoraPalette.neutral400,
    'primitive.neutral.500': DoxoraPalette.neutral500,
    'primitive.neutral.600': DoxoraPalette.neutral600,
    'primitive.neutral.900': DoxoraPalette.neutral900,
    'primitive.night.950': DoxoraPalette.night950,
    'primitive.night.900': DoxoraPalette.night900,
    'primitive.night.850': DoxoraPalette.night850,
    'primitive.night.800': DoxoraPalette.night800,
    'primitive.night.750': DoxoraPalette.night750,
    'primitive.night.700': DoxoraPalette.night700,
    'primitive.night.600': DoxoraPalette.night600,
    'primitive.night.400': DoxoraPalette.night400,
    'primitive.night.300': DoxoraPalette.night300,
    'primitive.night.100': DoxoraPalette.night100,
    'color.bg.canvas.light': DoxoraColors.light.bgCanvas,
    'color.bg.surface.light': DoxoraColors.light.bgSurface,
    'color.bg.surfaceAlt.light': DoxoraColors.light.bgSurfaceAlt,
    'color.bg.surfaceStrong.light': DoxoraColors.light.bgSurfaceStrong,
    'color.border.strong.light': DoxoraColors.light.borderStrong,
    'color.border.default.light': DoxoraColors.light.borderDefault,
    'color.border.subtle.light': DoxoraColors.light.borderSubtle,
    'color.text.primary.light': DoxoraColors.light.textPrimary,
    'color.text.secondary.light': DoxoraColors.light.textSecondary,
    'color.text.tertiary.light': DoxoraColors.light.textTertiary,
    'color.brand.primary.light': DoxoraColors.light.brandPrimary,
    'color.brand.onPrimary.light': DoxoraColors.light.brandOnPrimary,
    'color.brand.primaryContainer.light': DoxoraColors.light.brandPrimaryContainer,
    'color.brand.onPrimaryContainer.light': DoxoraColors.light.brandOnPrimaryContainer,
    'color.brand.hero.light': DoxoraColors.light.brandHero,
    'color.brand.onHero.light': DoxoraColors.light.brandOnHero,
    'color.accent.marker.light': DoxoraColors.light.accentMarker,
    'color.accent.onMarker.light': DoxoraColors.light.accentOnMarker,
    'color.accent.markerContainer.light': DoxoraColors.light.accentMarkerContainer,
    'color.accent.onMarkerContainer.light': DoxoraColors.light.accentOnMarkerContainer,
    'color.accent.markerInk.light': DoxoraColors.light.accentMarkerInk,
    'color.success.solid.light': DoxoraColors.light.successSolid,
    'color.success.onSolid.light': DoxoraColors.light.successOnSolid,
    'color.success.container.light': DoxoraColors.light.successContainer,
    'color.success.onContainer.light': DoxoraColors.light.successOnContainer,
    'color.warning.solid.light': DoxoraColors.light.warningSolid,
    'color.warning.onSolid.light': DoxoraColors.light.warningOnSolid,
    'color.warning.container.light': DoxoraColors.light.warningContainer,
    'color.warning.onContainer.light': DoxoraColors.light.warningOnContainer,
    'color.error.solid.light': DoxoraColors.light.errorSolid,
    'color.error.onSolid.light': DoxoraColors.light.errorOnSolid,
    'color.error.container.light': DoxoraColors.light.errorContainer,
    'color.error.onContainer.light': DoxoraColors.light.errorOnContainer,
    'color.info.solid.light': DoxoraColors.light.infoSolid,
    'color.info.onSolid.light': DoxoraColors.light.infoOnSolid,
    'color.info.container.light': DoxoraColors.light.infoContainer,
    'color.info.onContainer.light': DoxoraColors.light.infoOnContainer,
    'color.scanner.chrome.light': DoxoraColors.light.scannerChrome,
    'color.scanner.onChrome.light': DoxoraColors.light.scannerOnChrome,
    'color.scanner.frame.light': DoxoraColors.light.scannerFrame,
    'color.scanner.frameLocked.light': DoxoraColors.light.scannerFrameLocked,
    'color.scanner.scrim.light': DoxoraColors.light.scannerScrim,
    'color.overlay.scrim.light': DoxoraColors.light.overlayScrim,
    'color.bg.canvas.dark': DoxoraColors.dark.bgCanvas,
    'color.bg.surface.dark': DoxoraColors.dark.bgSurface,
    'color.bg.surfaceAlt.dark': DoxoraColors.dark.bgSurfaceAlt,
    'color.bg.surfaceStrong.dark': DoxoraColors.dark.bgSurfaceStrong,
    'color.border.strong.dark': DoxoraColors.dark.borderStrong,
    'color.border.default.dark': DoxoraColors.dark.borderDefault,
    'color.border.subtle.dark': DoxoraColors.dark.borderSubtle,
    'color.text.primary.dark': DoxoraColors.dark.textPrimary,
    'color.text.secondary.dark': DoxoraColors.dark.textSecondary,
    'color.text.tertiary.dark': DoxoraColors.dark.textTertiary,
    'color.brand.primary.dark': DoxoraColors.dark.brandPrimary,
    'color.brand.onPrimary.dark': DoxoraColors.dark.brandOnPrimary,
    'color.brand.primaryContainer.dark': DoxoraColors.dark.brandPrimaryContainer,
    'color.brand.onPrimaryContainer.dark': DoxoraColors.dark.brandOnPrimaryContainer,
    'color.brand.hero.dark': DoxoraColors.dark.brandHero,
    'color.brand.onHero.dark': DoxoraColors.dark.brandOnHero,
    'color.accent.marker.dark': DoxoraColors.dark.accentMarker,
    'color.accent.onMarker.dark': DoxoraColors.dark.accentOnMarker,
    'color.accent.markerContainer.dark': DoxoraColors.dark.accentMarkerContainer,
    'color.accent.onMarkerContainer.dark': DoxoraColors.dark.accentOnMarkerContainer,
    'color.accent.markerInk.dark': DoxoraColors.dark.accentMarkerInk,
    'color.success.solid.dark': DoxoraColors.dark.successSolid,
    'color.success.onSolid.dark': DoxoraColors.dark.successOnSolid,
    'color.success.container.dark': DoxoraColors.dark.successContainer,
    'color.success.onContainer.dark': DoxoraColors.dark.successOnContainer,
    'color.warning.solid.dark': DoxoraColors.dark.warningSolid,
    'color.warning.onSolid.dark': DoxoraColors.dark.warningOnSolid,
    'color.warning.container.dark': DoxoraColors.dark.warningContainer,
    'color.warning.onContainer.dark': DoxoraColors.dark.warningOnContainer,
    'color.error.solid.dark': DoxoraColors.dark.errorSolid,
    'color.error.onSolid.dark': DoxoraColors.dark.errorOnSolid,
    'color.error.container.dark': DoxoraColors.dark.errorContainer,
    'color.error.onContainer.dark': DoxoraColors.dark.errorOnContainer,
    'color.info.solid.dark': DoxoraColors.dark.infoSolid,
    'color.info.onSolid.dark': DoxoraColors.dark.infoOnSolid,
    'color.info.container.dark': DoxoraColors.dark.infoContainer,
    'color.info.onContainer.dark': DoxoraColors.dark.infoOnContainer,
    'color.scanner.chrome.dark': DoxoraColors.dark.scannerChrome,
    'color.scanner.onChrome.dark': DoxoraColors.dark.scannerOnChrome,
    'color.scanner.frame.dark': DoxoraColors.dark.scannerFrame,
    'color.scanner.frameLocked.dark': DoxoraColors.dark.scannerFrameLocked,
    'color.scanner.scrim.dark': DoxoraColors.dark.scannerScrim,
    'color.overlay.scrim.dark': DoxoraColors.dark.overlayScrim,
    'state.hover': DoxoraStateLayer.hover,
    'state.focus': DoxoraStateLayer.focus,
    'state.pressed': DoxoraStateLayer.pressed,
    'state.dragged': DoxoraStateLayer.dragged,
    'state.disabledContent': DoxoraStateLayer.disabledContent,
    'state.disabledContainer': DoxoraStateLayer.disabledContainer,
    'state.paperDimDark': DoxoraStateLayer.paperDimDark,
    'state.scanFillSearching': DoxoraStateLayer.scanFillSearching,
    'state.scanFillFound': DoxoraStateLayer.scanFillFound,
    'state.heroBracketAlpha': DoxoraStateLayer.heroBracketAlpha,
    'state.skeletonPulseMin': DoxoraStateLayer.skeletonPulseMin,
    'typography.family.weights.regular': DoxoraFontWeights.regular,
    'typography.family.weights.medium': DoxoraFontWeights.medium,
    'typography.family.weights.semibold': DoxoraFontWeights.semibold,
    'typography.family.weights.bold': DoxoraFontWeights.bold,
    'typography.family.primary': DoxoraTypography.familyPrimary,
    'typography.family.fallback': DoxoraTypography.familyFallback,
    'typography.scale.display': DoxoraTypography.display,
    'typography.scale.title': DoxoraTypography.title,
    'typography.scale.headline': DoxoraTypography.headline,
    'typography.scale.body': DoxoraTypography.body,
    'typography.scale.reading': DoxoraTypography.reading,
    'typography.scale.bodySmall': DoxoraTypography.bodySmall,
    'typography.scale.labelLarge': DoxoraTypography.labelLarge,
    'typography.scale.label': DoxoraTypography.label,
    'typography.scale.caption': DoxoraTypography.caption,
    'typography.arabic.sizeDelta': DoxoraArabic.sizeDelta,
    'typography.arabic.lineHeightMultiplier': DoxoraArabic.lineHeightMultiplier,
    'typography.arabic.letterSpacing': DoxoraArabic.letterSpacing,
    'typography.arabic.uppercase': DoxoraArabic.uppercase,
    'typography.arabic.italic': DoxoraArabic.italic,
    'spacing.0': DoxoraSpacing.s0,
    'spacing.1': DoxoraSpacing.s1,
    'spacing.2': DoxoraSpacing.s2,
    'spacing.3': DoxoraSpacing.s3,
    'spacing.4': DoxoraSpacing.s4,
    'spacing.5': DoxoraSpacing.s5,
    'spacing.6': DoxoraSpacing.s6,
    'spacing.8': DoxoraSpacing.s8,
    'spacing.10': DoxoraSpacing.s10,
    'spacing.12': DoxoraSpacing.s12,
    'spacing.16': DoxoraSpacing.s16,
    'radius.xs': DoxoraRadius.xs,
    'radius.sm': DoxoraRadius.sm,
    'radius.md': DoxoraRadius.md,
    'radius.lg': DoxoraRadius.lg,
    'radius.xl': DoxoraRadius.xl,
    'radius.full': DoxoraRadius.full,
    'elevation.light.flat': DoxoraElevation.light.flat,
    'elevation.light.raised': DoxoraElevation.light.raised,
    'elevation.light.floating': DoxoraElevation.light.floating,
    'elevation.light.modal': DoxoraElevation.light.modal,
    'elevation.light.sheetUp': DoxoraElevation.light.sheetUp,
    'elevation.dark.flat': DoxoraElevation.dark.flat,
    'elevation.dark.raised': DoxoraElevation.dark.raised,
    'elevation.dark.floating': DoxoraElevation.dark.floating,
    'elevation.dark.modal': DoxoraElevation.dark.modal,
    'elevation.dark.sheetUp': DoxoraElevation.dark.sheetUp,
    'size.touchTarget': DoxoraSizes.touchTarget,
    'size.icon': DoxoraSizes.icon,
    'size.iconSmall': DoxoraSizes.iconSmall,
    'size.iconLarge': DoxoraSizes.iconLarge,
    'size.appBar': DoxoraSizes.appBar,
    'size.appBarLarge': DoxoraSizes.appBarLarge,
    'size.navBar': DoxoraSizes.navBar,
    'size.fab': DoxoraSizes.fab,
    'size.button': DoxoraSizes.button,
    'size.buttonLarge': DoxoraSizes.buttonLarge,
    'size.chip': DoxoraSizes.chip,
    'size.field': DoxoraSizes.field,
    'size.listRow': DoxoraSizes.listRow,
    'size.gutter': DoxoraSizes.gutter,
    'size.gutterWide': DoxoraSizes.gutterWide,
    'size.wideBreakpoint': DoxoraSizes.wideBreakpoint,
    'size.docThumb.w': DoxoraSizes.docThumbW,
    'size.docThumb.h': DoxoraSizes.docThumbH,
    'size.docRatio': DoxoraSizes.docRatio,
    'size.buttonSmall': DoxoraSizes.buttonSmall,
    'size.buttonPadding': DoxoraSizes.buttonPadding,
    'size.buttonSmallPadding': DoxoraSizes.buttonSmallPadding,
    'size.buttonTextPadding': DoxoraSizes.buttonTextPadding,
    'size.chipPadding': DoxoraSizes.chipPadding,
    'size.chipGap': DoxoraSizes.chipGap,
    'size.chipIcon': DoxoraSizes.chipIcon,
    'size.segmentedPadding': DoxoraSizes.segmentedPadding,
    'size.segmentedItem': DoxoraSizes.segmentedItem,
    'size.fieldPaddingTop': DoxoraSizes.fieldPaddingTop,
    'size.fieldPaddingBottom': DoxoraSizes.fieldPaddingBottom,
    'size.fieldLabelGap': DoxoraSizes.fieldLabelGap,
    'size.outlineWidth': DoxoraSizes.outlineWidth,
    'size.focusRing': DoxoraSizes.focusRing,
    'size.searchIcon': DoxoraSizes.searchIcon,
    'size.searchClear': DoxoraSizes.searchClear,
    'size.switchWidth': DoxoraSizes.switchWidth,
    'size.switchHeight': DoxoraSizes.switchHeight,
    'size.switchThumb': DoxoraSizes.switchThumb,
    'size.switchInset': DoxoraSizes.switchInset,
    'size.sliderTrack': DoxoraSizes.sliderTrack,
    'size.sliderThumb': DoxoraSizes.sliderThumb,
    'size.sliderThumbRing': DoxoraSizes.sliderThumbRing,
    'size.sliderLabelWidth': DoxoraSizes.sliderLabelWidth,
    'size.sliderValueWidth': DoxoraSizes.sliderValueWidth,
    'size.controlRow': DoxoraSizes.controlRow,
    'size.clearIcon': DoxoraSizes.clearIcon,
    'size.listGap': DoxoraSizes.listGap,
    'size.listPaddingEnd': DoxoraSizes.listPaddingEnd,
    'size.listMetaSeparator': DoxoraSizes.listMetaSeparator,
    'size.rowIcon': DoxoraSizes.rowIcon,
    'size.metaIcon': DoxoraSizes.metaIcon,
    'size.groupIconTile': DoxoraSizes.groupIconTile,
    'size.groupHeaderPaddingTop': DoxoraSizes.groupHeaderPaddingTop,
    'size.groupHeaderPaddingBottom': DoxoraSizes.groupHeaderPaddingBottom,
    'size.sectionPaddingBottom': DoxoraSizes.sectionPaddingBottom,
    'size.highlightRadius': DoxoraSizes.highlightRadius,
    'size.highlightPadding': DoxoraSizes.highlightPadding,
    'size.highlightUnderline': DoxoraSizes.highlightUnderline,
    'size.sheetHandleWidth': DoxoraSizes.sheetHandleWidth,
    'size.sheetHandleHeight': DoxoraSizes.sheetHandleHeight,
    'size.sheetPaddingTop': DoxoraSizes.sheetPaddingTop,
    'size.sheetPaddingBottom': DoxoraSizes.sheetPaddingBottom,
    'size.sheetGap': DoxoraSizes.sheetGap,
    'size.overlayMaxWidth': DoxoraSizes.overlayMaxWidth,
    'size.progressTrack': DoxoraSizes.progressTrack,
    'size.scanBracketLength': DoxoraSizes.scanBracketLength,
    'size.scanBracketStroke': DoxoraSizes.scanBracketStroke,
    'size.scanEdgeStroke': DoxoraSizes.scanEdgeStroke,
    'size.scanDash': DoxoraSizes.scanDash,
    'size.scanDashGap': DoxoraSizes.scanDashGap,
    'size.heroBracketSize': DoxoraSizes.heroBracketSize,
    'size.heroBracketStroke': DoxoraSizes.heroBracketStroke,
    'size.heroBracketRadius': DoxoraSizes.heroBracketRadius,
    'size.heroBracketInset': DoxoraSizes.heroBracketInset,
    'size.stateIconTile': DoxoraSizes.stateIconTile,
    'size.skeletonTitleShare': DoxoraSizes.skeletonTitleShare,
    'size.skeletonMetaShare': DoxoraSizes.skeletonMetaShare,
    'motion.duration.instant': DoxoraDurations.instant,
    'motion.duration.fast': DoxoraDurations.fast,
    'motion.duration.base': DoxoraDurations.base,
    'motion.duration.moderate': DoxoraDurations.moderate,
    'motion.duration.slow': DoxoraDurations.slow,
    'motion.duration.signature': DoxoraDurations.signature,
    'motion.easing.standard': DoxoraEasing.standard,
    'motion.easing.enter': DoxoraEasing.enter,
    'motion.easing.exit': DoxoraEasing.exit,
    'motion.easing.settle': DoxoraEasing.settle,
    'motion.easing.lock': DoxoraEasing.lock,
    'motion.easing.linear': DoxoraEasing.linear,
    'motion.timing.captureHold': DoxoraTiming.captureHold,
    'motion.timing.loaderDelay': DoxoraTiming.loaderDelay,
    'motion.timing.pulsePeriod': DoxoraTiming.pulsePeriod,
    'motion.timing.snackbar': DoxoraTiming.snackbar,
    'motion.timing.stagger': DoxoraTiming.stagger,
    'motion.timing.staggerMaxItems': DoxoraTiming.staggerMaxItems,
    'motion.timing.skeletonPulses': DoxoraTiming.skeletonPulses,
    'motion.distance.sharedAxisIn': DoxoraMotionDistance.sharedAxisIn,
    'motion.distance.sharedAxisOut': DoxoraMotionDistance.sharedAxisOut,
    'motion.distance.pressScale': DoxoraMotionDistance.pressScale,
    'motion.distance.liftScale': DoxoraMotionDistance.liftScale,
    'motion.distance.dialogScaleFrom': DoxoraMotionDistance.dialogScaleFrom,
    'motion.distance.thumbFlightScale': DoxoraMotionDistance.thumbFlightScale,
    'motion.distance.lockInset': DoxoraMotionDistance.lockInset,
    'motion.distance.bannerSlide': DoxoraMotionDistance.bannerSlide,
    'motion.distance.bannerIconFrom': DoxoraMotionDistance.bannerIconFrom,
    'motion.distance.shake.amplitude': DoxoraMotionDistance.shakeAmplitude,
    'motion.distance.shake.cycles': DoxoraMotionDistance.shakeCycles,
  };
}
