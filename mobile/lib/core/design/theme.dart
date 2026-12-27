import 'package:document_app/core/design/component_themes.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_elevation.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_radius.dart';
import 'package:document_app/core/design/extensions/doxora_spacing.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/motion/doxora_page_transitions.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/design/typography.dart';
import 'package:material_ui/material_ui.dart';

/// The light and dark themes of Doxora.
///
/// Every colour comes from the generated tokens (`DoxoraColors`), every text
/// style from the type scale (`DoxoraTextStyles`, in Readex Pro), and every
/// size, radius, shadow and motion value is exposed as a theme extension. The
/// mapping from the tokens to Material's roles is written in
/// docs/decisions/0004-theme-mapping.md.
///
/// A theme is built per mode and per script: Arabic takes its own text scale,
/// English and Turkish share one. That makes four themes, each built once.
abstract final class DoxoraTheme {
  static final Map<(Brightness, bool), ThemeData> _cache = {};

  /// The light theme for [locale].
  static ThemeData light(Locale locale) => _theme(Brightness.light, locale);

  /// The dark theme for [locale].
  static ThemeData dark(Locale locale) => _theme(Brightness.dark, locale);

  static ThemeData _theme(Brightness brightness, Locale locale) {
    final arabic = usesArabicScale(locale);
    return _cache.putIfAbsent((brightness, arabic), () {
      return _build(brightness, arabic);
    });
  }

  static ThemeData _build(Brightness brightness, bool arabic) {
    final light = brightness == Brightness.light;
    final colors = light ? DoxoraColors.light : DoxoraColors.dark;
    final opposite = light ? DoxoraColors.dark : DoxoraColors.light;
    final styles = DoxoraTextStyles(arabic: arabic);
    final textTheme = _textTheme(styles, colors);

    return ThemeData(
      useMaterial3: true,
      colorScheme: _colorScheme(brightness, colors, opposite),
      scaffoldBackgroundColor: colors.bgCanvas,
      fontFamily: DoxoraTypography.familyPrimary,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      // One screen transition for every platform: the identity's shared axis.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const DoxoraPageTransitionsBuilder(),
        },
      ),
      iconTheme: IconThemeData(
        color: colors.textPrimary,
        size: DoxoraSizes.icon,
      ),
      dividerColor: colors.borderSubtle,
      dividerTheme: DividerThemeData(
        color: colors.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      // The state layers of the identity, painted in the content colour.
      hoverColor: colors.textPrimary.withValues(alpha: DoxoraStateLayer.hover),
      focusColor: colors.textPrimary.withValues(alpha: DoxoraStateLayer.focus),
      highlightColor: colors.textPrimary.withValues(
        alpha: DoxoraStateLayer.pressed,
      ),
      splashColor: colors.textPrimary.withValues(
        alpha: DoxoraStateLayer.pressed,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.bgSurface,
        foregroundColor: colors.textPrimary,
        surfaceTintColor: colors.bgSurface.withValues(alpha: 0),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: DoxoraSizes.appBar,
        titleTextStyle: styles.title.copyWith(color: colors.textPrimary),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colors.textSecondary,
        // No textColor: ListTile would paint the subtitle with it too. The two
        // styles below carry their own colours.
        selectedColor: colors.brandPrimary,
        titleTextStyle: styles.body.copyWith(color: colors.textPrimary),
        subtitleTextStyle: styles.bodySmall.copyWith(
          color: colors.textSecondary,
        ),
      ),
      filledButtonTheme: DoxoraComponentThemes.filledButton(colors, styles),
      textButtonTheme: DoxoraComponentThemes.textButton(colors, styles),
      iconButtonTheme: DoxoraComponentThemes.iconButton(colors),
      switchTheme: DoxoraComponentThemes.switchTheme(colors),
      sliderTheme: DoxoraComponentThemes.slider(
        colors,
        light ? DoxoraElevation.light : DoxoraElevation.dark,
      ),
      inputDecorationTheme: DoxoraComponentThemes.inputDecoration(
        colors,
        styles,
      ),
      snackBarTheme: DoxoraComponentThemes.snackBar(colors, styles),
      dialogTheme: DoxoraComponentThemes.dialog(colors, styles),
      bottomSheetTheme: DoxoraComponentThemes.bottomSheet(colors),
      progressIndicatorTheme: DoxoraComponentThemes.progress(colors),
      extensions: <ThemeExtension<dynamic>>[
        DoxoraColorsTheme(colors),
        DoxoraTextTheme(styles),
        const DoxoraSpacingTheme(),
        const DoxoraRadiusTheme(),
        DoxoraElevationTheme(
          light ? DoxoraElevation.light : DoxoraElevation.dark,
        ),
        const DoxoraMotionTheme(),
      ],
    );
  }

  /// All fifteen Material text slots, so none is left on Roboto.
  ///
  /// Doxora has nine steps; Material's slots that have no step of their own
  /// take the nearest one. The mapping is in the decision record.
  static TextTheme _textTheme(DoxoraTextStyles s, DoxoraColorSet colors) {
    return TextTheme(
      displayLarge: s.display,
      displayMedium: s.display,
      displaySmall: s.display,
      headlineLarge: s.display,
      headlineMedium: s.display,
      headlineSmall: s.title,
      titleLarge: s.title,
      titleMedium: s.headline,
      titleSmall: s.labelLarge,
      bodyLarge: s.body,
      bodyMedium: s.body,
      bodySmall: s.bodySmall,
      labelLarge: s.labelLarge,
      labelMedium: s.label,
      labelSmall: s.caption,
    ).apply(displayColor: colors.textPrimary, bodyColor: colors.textPrimary);
  }

  /// Material's roles from Doxora's tokens.
  ///
  /// Amber is kept out of Material: `secondary` and `tertiary` follow the
  /// Petrol brand colours, so no Material component turns Amber by itself.
  /// Amber stays the "document found" accent, read from [DoxoraColorsTheme].
  static ColorScheme _colorScheme(
    Brightness brightness,
    DoxoraColorSet c,
    DoxoraColorSet opposite,
  ) {
    final light = brightness == Brightness.light;
    return ColorScheme(
      brightness: brightness,
      primary: c.brandPrimary,
      onPrimary: c.brandOnPrimary,
      primaryContainer: c.brandPrimaryContainer,
      onPrimaryContainer: c.brandOnPrimaryContainer,
      secondary: c.brandPrimary,
      onSecondary: c.brandOnPrimary,
      secondaryContainer: c.brandPrimaryContainer,
      onSecondaryContainer: c.brandOnPrimaryContainer,
      tertiary: c.infoSolid,
      onTertiary: c.infoOnSolid,
      tertiaryContainer: c.infoContainer,
      onTertiaryContainer: c.infoOnContainer,
      error: c.errorSolid,
      onError: c.errorOnSolid,
      errorContainer: c.errorContainer,
      onErrorContainer: c.errorOnContainer,
      // The screen background is the canvas (see scaffoldBackgroundColor);
      // surface is where lists, bars, sheets and dialogs sit.
      surface: c.bgSurface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceDim: c.bgCanvas,
      surfaceBright: c.bgSurface,
      surfaceContainerLowest: c.bgCanvas,
      surfaceContainerLow: c.bgSurface,
      surfaceContainer: c.bgSurface,
      surfaceContainerHigh: c.bgSurfaceAlt,
      surfaceContainerHighest: c.bgSurfaceStrong,
      outline: c.borderStrong,
      outlineVariant: c.borderSubtle,
      shadow: light ? DoxoraPalette.neutral900 : DoxoraPalette.night950,
      scrim: c.overlayScrim,
      inverseSurface: opposite.bgSurface,
      onInverseSurface: opposite.textPrimary,
      inversePrimary: opposite.brandPrimary,
      // No tonal tint on surfaces: separation comes from tone and an outline.
      surfaceTint: c.bgSurface.withValues(alpha: 0),
    );
  }
}
