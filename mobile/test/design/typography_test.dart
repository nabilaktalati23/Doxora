// Tests for the Doxora text styles (P2-T4): the Arabic adjustments of the
// identity, the unit conversions, and that the bundled font is what lays out
// the text.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Locale, FontWeight;

import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/design/typography.dart';
import 'package:flutter/painting.dart'
    show FontStyle, TextDirection, TextPainter, TextSpan, TextStyle;
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';

/// The nine steps of the scale, by name, with the token each one comes from.
Map<String, DoxoraTypeSpec> get _scale => {
  'display': DoxoraTypography.display,
  'title': DoxoraTypography.title,
  'headline': DoxoraTypography.headline,
  'body': DoxoraTypography.body,
  'reading': DoxoraTypography.reading,
  'bodySmall': DoxoraTypography.bodySmall,
  'labelLarge': DoxoraTypography.labelLarge,
  'label': DoxoraTypography.label,
  'caption': DoxoraTypography.caption,
};

Map<String, TextStyle> _stylesByName(DoxoraTextStyles s) => {
  'display': s.display,
  'title': s.title,
  'headline': s.headline,
  'body': s.body,
  'reading': s.reading,
  'bodySmall': s.bodySmall,
  'labelLarge': s.labelLarge,
  'label': s.label,
  'caption': s.caption,
};

void main() {
  group('the scale', () {
    test('has a text style for every step in the token file', () {
      final inTokens = DoxoraTokens.registry.keys
          .where((k) => k.startsWith('typography.scale.'))
          .map((k) => k.substring('typography.scale.'.length))
          .toSet();
      expect(_scale.keys.toSet(), inTokens);
      expect(
        _stylesByName(DoxoraTextStyles(arabic: false)).keys.toSet(),
        inTokens,
      );
    });

    test('English and Turkish use the scale as written', () {
      for (final locale in const [Locale('en'), Locale('tr')]) {
        final styles = _stylesByName(DoxoraTextStyles.forLocale(locale));
        _scale.forEach((name, spec) {
          final style = styles[name]!;
          final reason = '$name in ${locale.languageCode}';
          expect(style.fontFamily, 'Readex Pro', reason: reason);
          expect(style.fontSize, spec.size, reason: reason);
          expect(style.fontWeight, spec.weight, reason: reason);
          expect(style.fontStyle, FontStyle.normal, reason: reason);
          // Flutter's height is a multiple of the size.
          expect(
            style.height! * style.fontSize!,
            closeTo(spec.lineHeight, 1e-9),
          );
          // Flutter's letter spacing is in pixels; the token is in em.
          expect(
            style.letterSpacing,
            closeTo(spec.letterSpacing * spec.size, 1e-9),
            reason: reason,
          );
        });
      }
    });

    test('Arabic runs one size step up, with more leading and no tracking', () {
      final styles = _stylesByName(
        DoxoraTextStyles.forLocale(const Locale('ar')),
      );
      _scale.forEach((name, spec) {
        final style = styles[name]!;
        final size = spec.size + 1;
        expect(style.fontFamily, 'Readex Pro', reason: name);
        expect(style.fontSize, size, reason: name);
        expect(style.fontWeight, spec.weight, reason: name);
        expect(style.fontStyle, FontStyle.normal, reason: name);
        expect(
          style.height! * style.fontSize!,
          closeTo(spec.lineHeight * 1.15, 1e-9),
          reason: name,
        );
        expect(style.letterSpacing, 0, reason: name);
      });
    });

    test('known values, typed by hand from the approved identity', () {
      final latin = DoxoraTextStyles(arabic: false);
      final arabic = DoxoraTextStyles(arabic: true);
      // Body is 15 / 22 in Latin script; Arabic is 16 / 25.3 (22 x 1.15).
      expect(latin.body.fontSize, 15);
      expect(latin.body.height, closeTo(22 / 15, 1e-12));
      expect(arabic.body.fontSize, 16);
      expect(arabic.body.height, closeTo(25.3 / 16, 1e-12));
      // Display is 28 / 34 at -0.02 em; Arabic is 29 / 39.1 with no tracking.
      expect(latin.display.letterSpacing, closeTo(-0.56, 1e-12));
      expect(arabic.display.fontSize, 29);
      expect(arabic.display.height, closeTo(39.1 / 29, 1e-12));
      expect(arabic.display.letterSpacing, 0);
      expect(latin.display.fontWeight, FontWeight.w600);
      expect(latin.body.fontWeight, FontWeight.w400);
    });

    test('only Arabic takes the Arabic scale', () {
      expect(usesArabicScale(const Locale('ar')), isTrue);
      expect(usesArabicScale(const Locale('ar', 'EG')), isTrue);
      expect(usesArabicScale(const Locale('tr')), isFalse);
      expect(usesArabicScale(const Locale('en')), isFalse);
      expect(usesArabicScale(const Locale('en', 'US')), isFalse);
    });
  });

  group('the bundled font lays out the text', () {
    // `flutter test` does not load the fonts of pubspec.yaml: every family
    // falls back to a square test font. So the same files are loaded by hand
    // here. That the app really declares them is checked in font_assets_test
    // and on the phone.
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final loader = FontLoader(DoxoraTypography.familyPrimary);
      for (final name in const ['Regular', 'Medium', 'SemiBold', 'Bold']) {
        final bytes = File('assets/fonts/ReadexPro-$name.ttf')
            .readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    });

    double widthOf(String text, FontWeight weight, {String? family}) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: family ?? DoxoraTypography.familyPrimary,
            fontSize: 20,
            fontWeight: weight,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      return painter.width;
    }

    testWidgets(
      'Readex Pro replaces the test font, at four different weights',
      (tester) async {
        const sample = 'Doxora scans documents 0123456789';
        final fallback = widthOf(sample, FontWeight.w400, family: 'NoSuchFont');
        final widths = [
          for (final w in [
            DoxoraFontWeights.regular,
            DoxoraFontWeights.medium,
            DoxoraFontWeights.semibold,
            DoxoraFontWeights.bold,
          ])
            widthOf(sample, w),
        ];
        for (final w in widths) {
          expect(
            w,
            isNot(closeTo(fallback, 0.01)),
            reason: 'still the fallback',
          );
        }
        // Heavier weights are wider in Readex Pro, so four distinct files are in use.
        for (var i = 1; i < widths.length; i++) {
          expect(widths[i], greaterThan(widths[i - 1]));
        }
      },
    );

    testWidgets('Arabic and Turkish text lay out with the font', (
      tester,
    ) async {
      for (final sample in const [
        'مستنداتك تبقى على هذا الهاتف',
        'İstanbul çalışma ığüş',
      ]) {
        final fallback = widthOf(sample, FontWeight.w400, family: 'NoSuchFont');
        final readex = widthOf(sample, FontWeight.w400);
        expect(readex, greaterThan(0));
        expect(readex, isNot(closeTo(fallback, 0.01)), reason: sample);
      }
    });
  });
}
