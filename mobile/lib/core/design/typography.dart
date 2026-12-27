import 'dart:ui' show Locale;

import 'package:flutter/painting.dart' show FontStyle, TextStyle;

import 'tokens.g.dart';

/// Whether [locale] is written in Arabic script and so takes the Arabic
/// adjustments of the type scale. Turkish and English use the scale as
/// written.
bool usesArabicScale(Locale locale) => locale.languageCode == 'ar';

/// Builds one text style from a step of the type scale.
///
/// Sizes and line heights are in dp in the token file. Flutter's
/// `TextStyle.height` is a multiple of the font size, and its `letterSpacing`
/// is in logical pixels, so both are converted here: height is line height
/// divided by size, and letter spacing is the token's em value times size.
///
/// With [arabic] set, the Arabic adjustments of the identity apply: one size
/// step up, 15% more line height, no tracking and no italic
/// (`typography.arabic` in the token file). Upper-casing, which the identity
/// also rules out for Arabic, is a text operation and is not part of a style.
TextStyle doxoraTextStyle(DoxoraTypeSpec spec, {bool arabic = false}) {
  final size = arabic ? spec.size + DoxoraArabic.sizeDelta : spec.size;
  final lineHeight = arabic
      ? spec.lineHeight * DoxoraArabic.lineHeightMultiplier
      : spec.lineHeight;
  final trackingEm = arabic ? DoxoraArabic.letterSpacing : spec.letterSpacing;
  return TextStyle(
    fontFamily: DoxoraTypography.familyPrimary,
    fontSize: size,
    fontWeight: spec.weight,
    fontStyle: arabic && DoxoraArabic.italic
        ? FontStyle.italic
        : FontStyle.normal,
    height: lineHeight / size,
    letterSpacing: trackingEm * size,
  );
}

/// The whole type scale as text styles, for one language.
///
/// This is the typography the theme task (P2-T5) will put into `ThemeData`.
final class DoxoraTextStyles {
  DoxoraTextStyles({required this.arabic})
    : display = doxoraTextStyle(DoxoraTypography.display, arabic: arabic),
      title = doxoraTextStyle(DoxoraTypography.title, arabic: arabic),
      headline = doxoraTextStyle(DoxoraTypography.headline, arabic: arabic),
      body = doxoraTextStyle(DoxoraTypography.body, arabic: arabic),
      reading = doxoraTextStyle(DoxoraTypography.reading, arabic: arabic),
      bodySmall = doxoraTextStyle(DoxoraTypography.bodySmall, arabic: arabic),
      labelLarge = doxoraTextStyle(DoxoraTypography.labelLarge, arabic: arabic),
      label = doxoraTextStyle(DoxoraTypography.label, arabic: arabic),
      caption = doxoraTextStyle(DoxoraTypography.caption, arabic: arabic);

  /// The styles for the language of [locale].
  factory DoxoraTextStyles.forLocale(Locale locale) =>
      DoxoraTextStyles(arabic: usesArabicScale(locale));

  /// Whether the Arabic adjustments are applied.
  final bool arabic;

  final TextStyle display;
  final TextStyle title;
  final TextStyle headline;
  final TextStyle body;
  final TextStyle reading;
  final TextStyle bodySmall;
  final TextStyle labelLarge;
  final TextStyle label;
  final TextStyle caption;
}
