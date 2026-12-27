import 'package:document_app/core/design/components/doxora_slider.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/design/typography.dart';
import 'package:material_ui/material_ui.dart';

/// The Material component themes of Doxora: buttons, icon buttons, switches,
/// sliders and text fields, written from the generated tokens.
///
/// Material's own widgets get the shapes, sizes and colours of the identity, so
/// a plain `FilledButton` already looks right. The components of
/// `core/design/components/` build on these themes; where Material has nothing
/// that matches the design they draw their own.
abstract final class DoxoraComponentThemes {
  static final _buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(DoxoraRadius.md),
  );

  /// Filled and tonal buttons share this theme: Material takes the colours of
  /// the two from `primary` and `secondaryContainer`, which the colour scheme
  /// maps to Petrol. Only the disabled colours are set here.
  static FilledButtonThemeData filledButton(
    DoxoraColorSet c,
    DoxoraTextStyles s,
  ) {
    return FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, DoxoraSizes.button),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: DoxoraSizes.buttonPadding,
        ),
        shape: _buttonShape,
        textStyle: s.labelLarge,
        iconSize: DoxoraSizes.iconSmall,
        elevation: 0,
        disabledBackgroundColor: c.bgSurfaceAlt,
        disabledForegroundColor: c.textTertiary,
      ),
    );
  }

  static TextButtonThemeData textButton(DoxoraColorSet c, DoxoraTextStyles s) {
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, DoxoraSizes.button),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: DoxoraSizes.buttonTextPadding,
        ),
        shape: _buttonShape,
        textStyle: s.labelLarge,
        iconSize: DoxoraSizes.iconSmall,
        foregroundColor: c.brandPrimary,
        disabledForegroundColor: c.textTertiary,
      ),
    );
  }

  static IconButtonThemeData iconButton(DoxoraColorSet c) {
    return IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: c.textPrimary,
        disabledForegroundColor: c.textTertiary,
        iconSize: DoxoraSizes.icon,
        minimumSize: const Size.square(DoxoraSizes.touchTarget),
      ),
    );
  }

  /// The colours of Material's own `Switch`. Its size is Material's; the
  /// design's 46 by 28 switch is `DoxoraSwitch`.
  static SwitchThemeData switchTheme(DoxoraColorSet c) {
    return SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? c.brandPrimary
            : c.bgSurfaceStrong,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? c.brandOnPrimary
            : c.textTertiary,
      ),
      trackOutlineColor: WidgetStatePropertyAll(
        c.bgSurface.withValues(alpha: 0),
      ),
    );
  }

  static SliderThemeData slider(DoxoraColorSet c, DoxoraElevationSet e) {
    return SliderThemeData(
      trackHeight: DoxoraSizes.sliderTrack,
      activeTrackColor: c.brandPrimary,
      inactiveTrackColor: c.bgSurfaceStrong,
      thumbColor: c.brandPrimary,
      overlayColor: c.brandPrimary.withValues(alpha: DoxoraStateLayer.pressed),
      disabledActiveTrackColor: c.textTertiary,
      disabledInactiveTrackColor: c.bgSurfaceAlt,
      disabledThumbColor: c.textTertiary,
      trackShape: const DoxoraSliderTrackShape(),
      thumbShape: DoxoraSliderThumbShape(
        ringColor: c.bgCanvas,
        shadows: e.raised,
      ),
      overlayShape: const RoundSliderOverlayShape(
        overlayRadius: DoxoraSizes.touchTarget / 2,
      ),
      showValueIndicator: ShowValueIndicator.never,
    );
  }

  /// Plain Material text fields: a surface with a 1 dp outline that becomes a
  /// 2 dp Petrol ring on focus. The design's field with its small label above
  /// is `DoxoraTextField`.
  static InputDecorationTheme inputDecoration(
    DoxoraColorSet c,
    DoxoraTextStyles s,
  ) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(DoxoraRadius.md),
      borderSide: BorderSide(color: color, width: width),
    );
    return InputDecorationTheme(
      filled: true,
      fillColor: c.bgSurface,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: DoxoraSpacing.s4,
        vertical: DoxoraSpacing.s3,
      ),
      hintStyle: s.body.copyWith(color: c.textTertiary),
      labelStyle: s.bodySmall.copyWith(color: c.textSecondary),
      helperStyle: s.caption.copyWith(color: c.textSecondary),
      errorStyle: s.caption.copyWith(color: c.errorSolid),
      border: border(c.borderStrong, DoxoraSizes.outlineWidth),
      enabledBorder: border(c.borderStrong, DoxoraSizes.outlineWidth),
      focusedBorder: border(c.brandPrimary, DoxoraSizes.focusRing),
      errorBorder: border(c.errorSolid, DoxoraSizes.outlineWidth),
      focusedErrorBorder: border(c.errorSolid, DoxoraSizes.focusRing),
      disabledBorder: border(c.borderSubtle, DoxoraSizes.outlineWidth),
    );
  }

  /// A floating bar in deep Petrol (the same in both themes) with white text and
  /// the amber marker for the action. The identity's preview has no snackbar, so
  /// the colours are chosen from the tokens: white on `petrol900` is 13:1 and
  /// the amber action 7.4:1.
  static SnackBarThemeData snackBar(DoxoraColorSet c, DoxoraTextStyles s) {
    return SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: DoxoraPalette.petrol900,
      contentTextStyle: s.body.copyWith(color: c.brandOnHero),
      actionTextColor: c.accentMarker,
      disabledActionTextColor: c.textTertiary,
      elevation: 0,
      insetPadding: const EdgeInsets.all(DoxoraSizes.gutter),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DoxoraRadius.md),
      ),
    );
  }

  /// A dialog on the surface colour, 20 dp corners, over the overlay scrim.
  static DialogThemeData dialog(DoxoraColorSet c, DoxoraTextStyles s) {
    return DialogThemeData(
      backgroundColor: c.bgSurface,
      surfaceTintColor: c.bgSurface.withValues(alpha: 0),
      elevation: 0,
      barrierColor: c.overlayScrim,
      insetPadding: const EdgeInsets.all(DoxoraSizes.gutter),
      constraints: const BoxConstraints(maxWidth: DoxoraSizes.overlayMaxWidth),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DoxoraRadius.lg),
      ),
      titleTextStyle: s.title.copyWith(color: c.textPrimary),
      contentTextStyle: s.body.copyWith(color: c.textSecondary),
    );
  }

  /// A bottom sheet on the surface colour with 28 dp top corners, over the
  /// overlay scrim.
  static BottomSheetThemeData bottomSheet(DoxoraColorSet c) {
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(DoxoraRadius.xl),
      ),
    );
    return BottomSheetThemeData(
      backgroundColor: c.bgSurface,
      modalBackgroundColor: c.bgSurface,
      surfaceTintColor: c.bgSurface.withValues(alpha: 0),
      elevation: 0,
      modalElevation: 0,
      modalBarrierColor: c.overlayScrim,
      shape: shape,
      showDragHandle: false,
      clipBehavior: Clip.antiAlias,
    );
  }

  /// A rounded Petrol bar on the strong surface track.
  static ProgressIndicatorThemeData progress(DoxoraColorSet c) {
    return ProgressIndicatorThemeData(
      color: c.brandPrimary,
      linearTrackColor: c.bgSurfaceStrong,
      circularTrackColor: c.bgSurfaceStrong,
      linearMinHeight: DoxoraSizes.progressTrack,
      borderRadius: BorderRadius.circular(DoxoraRadius.full),
    );
  }
}
