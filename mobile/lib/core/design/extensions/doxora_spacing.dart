import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// Spacing on the 4 dp grid and component sizes, in dp, through the theme:
/// `DoxoraSpacingTheme.of(context).s4`, `.touchTarget`.
///
/// The values are the design tokens and do not change with the mode or the
/// language, so each is read straight from the token classes.
@immutable
final class DoxoraSpacingTheme extends ThemeExtension<DoxoraSpacingTheme> {
  const DoxoraSpacingTheme();

  /// The spacing and sizes of the theme above [context].
  static DoxoraSpacingTheme of(BuildContext context) {
    final extension = Theme.of(context).extension<DoxoraSpacingTheme>();
    assert(extension != null, 'The theme has no DoxoraSpacingTheme.');
    return extension!;
  }

  // Spacing steps.
  double get s0 => DoxoraSpacing.s0;
  double get s1 => DoxoraSpacing.s1;
  double get s2 => DoxoraSpacing.s2;
  double get s3 => DoxoraSpacing.s3;
  double get s4 => DoxoraSpacing.s4;
  double get s5 => DoxoraSpacing.s5;
  double get s6 => DoxoraSpacing.s6;
  double get s8 => DoxoraSpacing.s8;
  double get s10 => DoxoraSpacing.s10;
  double get s12 => DoxoraSpacing.s12;
  double get s16 => DoxoraSpacing.s16;

  // Component and layout sizes.
  double get touchTarget => DoxoraSizes.touchTarget;
  double get icon => DoxoraSizes.icon;
  double get iconSmall => DoxoraSizes.iconSmall;
  double get iconLarge => DoxoraSizes.iconLarge;
  double get appBar => DoxoraSizes.appBar;
  double get appBarLarge => DoxoraSizes.appBarLarge;
  double get navBar => DoxoraSizes.navBar;
  double get fab => DoxoraSizes.fab;
  double get button => DoxoraSizes.button;
  double get buttonLarge => DoxoraSizes.buttonLarge;
  double get chip => DoxoraSizes.chip;
  double get field => DoxoraSizes.field;
  double get listRow => DoxoraSizes.listRow;
  double get gutter => DoxoraSizes.gutter;
  double get gutterWide => DoxoraSizes.gutterWide;
  double get wideBreakpoint => DoxoraSizes.wideBreakpoint;
  double get docThumbW => DoxoraSizes.docThumbW;
  double get docThumbH => DoxoraSizes.docThumbH;
  double get docRatio => DoxoraSizes.docRatio;

  // Sizes of the core components (buttons, chips, fields, switches, sliders).
  double get buttonSmall => DoxoraSizes.buttonSmall;
  double get buttonPadding => DoxoraSizes.buttonPadding;
  double get buttonSmallPadding => DoxoraSizes.buttonSmallPadding;
  double get buttonTextPadding => DoxoraSizes.buttonTextPadding;
  double get chipPadding => DoxoraSizes.chipPadding;
  double get chipGap => DoxoraSizes.chipGap;
  double get chipIcon => DoxoraSizes.chipIcon;
  double get segmentedPadding => DoxoraSizes.segmentedPadding;
  double get segmentedItem => DoxoraSizes.segmentedItem;
  double get fieldPaddingTop => DoxoraSizes.fieldPaddingTop;
  double get fieldPaddingBottom => DoxoraSizes.fieldPaddingBottom;
  double get fieldLabelGap => DoxoraSizes.fieldLabelGap;
  double get outlineWidth => DoxoraSizes.outlineWidth;
  double get focusRing => DoxoraSizes.focusRing;
  double get searchIcon => DoxoraSizes.searchIcon;
  double get searchClear => DoxoraSizes.searchClear;
  double get switchWidth => DoxoraSizes.switchWidth;
  double get switchHeight => DoxoraSizes.switchHeight;
  double get switchThumb => DoxoraSizes.switchThumb;
  double get switchInset => DoxoraSizes.switchInset;
  double get sliderTrack => DoxoraSizes.sliderTrack;
  double get sliderThumb => DoxoraSizes.sliderThumb;
  double get sliderThumbRing => DoxoraSizes.sliderThumbRing;
  double get sliderLabelWidth => DoxoraSizes.sliderLabelWidth;
  double get sliderValueWidth => DoxoraSizes.sliderValueWidth;
  double get controlRow => DoxoraSizes.controlRow;
  double get clearIcon => DoxoraSizes.clearIcon;

  // Sizes of the lists (rows, groups, section headers, search highlights).
  double get listGap => DoxoraSizes.listGap;
  double get listPaddingEnd => DoxoraSizes.listPaddingEnd;
  double get listMetaSeparator => DoxoraSizes.listMetaSeparator;
  double get rowIcon => DoxoraSizes.rowIcon;
  double get metaIcon => DoxoraSizes.metaIcon;
  double get groupIconTile => DoxoraSizes.groupIconTile;
  double get groupHeaderPaddingTop => DoxoraSizes.groupHeaderPaddingTop;
  double get groupHeaderPaddingBottom => DoxoraSizes.groupHeaderPaddingBottom;
  double get sectionPaddingBottom => DoxoraSizes.sectionPaddingBottom;
  double get highlightRadius => DoxoraSizes.highlightRadius;
  double get highlightPadding => DoxoraSizes.highlightPadding;
  double get highlightUnderline => DoxoraSizes.highlightUnderline;

  // Sizes of the overlays (bottom sheet, dialog, snackbar) and of progress.
  double get sheetHandleWidth => DoxoraSizes.sheetHandleWidth;
  double get sheetHandleHeight => DoxoraSizes.sheetHandleHeight;
  double get sheetPaddingTop => DoxoraSizes.sheetPaddingTop;
  double get sheetPaddingBottom => DoxoraSizes.sheetPaddingBottom;
  double get sheetGap => DoxoraSizes.sheetGap;
  double get overlayMaxWidth => DoxoraSizes.overlayMaxWidth;
  double get progressTrack => DoxoraSizes.progressTrack;

  // Sizes of the scan frame, the empty and error states and the skeleton.
  double get scanBracketLength => DoxoraSizes.scanBracketLength;
  double get scanBracketStroke => DoxoraSizes.scanBracketStroke;
  double get scanEdgeStroke => DoxoraSizes.scanEdgeStroke;
  double get scanDash => DoxoraSizes.scanDash;
  double get scanDashGap => DoxoraSizes.scanDashGap;
  double get heroBracketSize => DoxoraSizes.heroBracketSize;
  double get heroBracketStroke => DoxoraSizes.heroBracketStroke;
  double get heroBracketRadius => DoxoraSizes.heroBracketRadius;
  double get heroBracketInset => DoxoraSizes.heroBracketInset;
  double get stateIconTile => DoxoraSizes.stateIconTile;
  double get skeletonTitleShare => DoxoraSizes.skeletonTitleShare;
  double get skeletonMetaShare => DoxoraSizes.skeletonMetaShare;

  @override
  DoxoraSpacingTheme copyWith() => this;

  @override
  DoxoraSpacingTheme lerp(DoxoraSpacingTheme? other, double t) => this;
}
