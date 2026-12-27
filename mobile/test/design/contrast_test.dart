// Contrast tests (P2-AC2): a Dart port of the contrast section of
// design-preview/tokens/verify-tokens.js, with the same pairs and the same
// thresholds, in light and dark. Then the same check on the pairs the theme
// actually puts together.
import 'dart:math' as math;

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG 2 relative luminance, as in verify-tokens.js (the 0.03928 threshold).
double _luminance(Color c) {
  double linear(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * linear(c.r) + 0.7152 * linear(c.g) + 0.0722 * linear(c.b);
}

double _ratio(Color a, Color b) {
  final x = _luminance(a);
  final y = _luminance(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

const double _text = 4.5; // text and container pairs
const double _control = 3.0; // controls, outlines and icons

/// The pairs of verify-tokens.js: (foreground, background, needed ratio).
List<(String, String, double)> _pairs() {
  final pairs = <(String, String, double)>[];
  for (final b in ['bg.canvas', 'bg.surface', 'bg.surfaceAlt']) {
    for (final f in ['text.primary', 'text.secondary']) {
      pairs.add((f, b, _text));
    }
  }
  for (final b in ['bg.canvas', 'bg.surface']) {
    pairs.add(('text.tertiary', b, _text));
  }
  for (final b in ['bg.canvas', 'bg.surface']) {
    pairs.add(('brand.primary', b, _text));
  }
  pairs.addAll([
    ('brand.onPrimary', 'brand.primary', _text),
    ('brand.onPrimaryContainer', 'brand.primaryContainer', _text),
    ('brand.onHero', 'brand.hero', _text),
    ('accent.onMarker', 'accent.marker', _text),
    ('accent.onMarkerContainer', 'accent.markerContainer', _text),
    ('scanner.onChrome', 'scanner.chrome', _text),
  ]);
  for (final k in ['success', 'warning', 'error', 'info']) {
    pairs.addAll([
      ('$k.onSolid', '$k.solid', _text),
      ('$k.onContainer', '$k.container', _text),
      ('$k.solid', 'bg.canvas', _text),
      ('$k.solid', 'bg.surface', _text),
    ]);
  }
  for (final b in ['bg.canvas', 'bg.surface', 'bg.surfaceAlt']) {
    pairs.add(('border.strong', b, _control));
  }
  pairs.addAll([
    ('brand.primary', 'bg.canvas', _control),
    ('accent.markerInk', 'bg.canvas', _control),
    ('accent.markerInk', 'bg.surface', _control),
    ('text.tertiary', 'bg.surfaceStrong', _control),
    ('scanner.frame', 'scanner.chrome', _control),
  ]);
  return pairs;
}

Color _token(String name, String mode) {
  final value = DoxoraTokens.registry['color.$name.$mode'];
  if (value is! Color) fail('No colour token "$name" for $mode.');
  return value;
}

void main() {
  group('the token pairs of verify-tokens.js', () {
    test('there are 40 pairs, checked in both modes', () {
      expect(_pairs().length, 40);
    });

    for (final mode in const ['light', 'dark']) {
      test('every pair passes in $mode', () {
        var lowest = double.infinity;
        var lowestLabel = '';
        for (final (foreground, background, needed) in _pairs()) {
          final ratio = _ratio(
            _token(foreground, mode),
            _token(background, mode),
          );
          expect(
            ratio,
            greaterThanOrEqualTo(needed),
            reason:
                '$mode: $foreground on $background is ${ratio.toStringAsFixed(2)}:1, needs $needed',
          );
          if (ratio - needed < lowest) {
            lowest = ratio - needed;
            lowestLabel =
                '$foreground on $background ${ratio.toStringAsFixed(2)}:1 (needs $needed)';
          }
        }
        // ignore: avoid_print
        print(
          'Contrast, $mode: ${_pairs().length} pairs pass; tightest $lowestLabel.',
        );
      });
    }

    test('the camera hint pill: white text over the scrim on a white page', () {
      final scrim = DoxoraColors.light.scannerScrim;
      // The scrim laid over pure white, as in verify-tokens.js.
      final background = Color.from(
        alpha: 1,
        red: scrim.a * scrim.r + (1 - scrim.a),
        green: scrim.a * scrim.g + (1 - scrim.a),
        blue: scrim.a * scrim.b + (1 - scrim.a),
      );
      expect(
        _ratio(const Color(0xFFFFFFFF), background),
        greaterThanOrEqualTo(_text),
      );
    });

    test(
      'decorative lines stay decorative: the default border is below 3:1',
      () {
        // Documented in the token file: border.default must not identify a control.
        for (final mode in const ['light', 'dark']) {
          expect(
            _ratio(_token('border.default', mode), _token('bg.canvas', mode)),
            lessThan(_control),
            reason: mode,
          );
        }
      },
    );
  });

  group('the pairs the theme puts together', () {
    for (final mode in const ['light', 'dark']) {
      test('text, icons and outlines in the $mode theme are legible', () {
        final theme = mode == 'light'
            ? DoxoraTheme.light(const Locale('en'))
            : DoxoraTheme.dark(const Locale('en'));
        final s = theme.colorScheme;
        final texts = <String, (Color, Color)>{
          'onPrimary on primary': (s.onPrimary, s.primary),
          'onPrimaryContainer on primaryContainer': (
            s.onPrimaryContainer,
            s.primaryContainer,
          ),
          'onSecondary on secondary': (s.onSecondary, s.secondary),
          'onSecondaryContainer on secondaryContainer': (
            s.onSecondaryContainer,
            s.secondaryContainer,
          ),
          'onTertiary on tertiary': (s.onTertiary, s.tertiary),
          'onTertiaryContainer on tertiaryContainer': (
            s.onTertiaryContainer,
            s.tertiaryContainer,
          ),
          'onError on error': (s.onError, s.error),
          'onErrorContainer on errorContainer': (
            s.onErrorContainer,
            s.errorContainer,
          ),
          'onSurface on surface': (s.onSurface, s.surface),
          'onSurface on the screen background': (
            s.onSurface,
            theme.scaffoldBackgroundColor,
          ),
          'onSurfaceVariant on surface': (s.onSurfaceVariant, s.surface),
          'primary on surface': (s.primary, s.surface),
          'primary on the screen background': (
            s.primary,
            theme.scaffoldBackgroundColor,
          ),
          'onInverseSurface on inverseSurface': (
            s.onInverseSurface,
            s.inverseSurface,
          ),
          'app bar text on app bar': (
            theme.appBarTheme.foregroundColor!,
            theme.appBarTheme.backgroundColor!,
          ),
          'list title on surface': (
            theme.listTileTheme.titleTextStyle!.color!,
            s.surface,
          ),
          'list subtitle on surface': (
            theme.listTileTheme.subtitleTextStyle!.color!,
            s.surface,
          ),
          'selected list row on surface': (
            theme.listTileTheme.selectedColor!,
            s.surface,
          ),
          'body text on surface': (
            theme.textTheme.bodyMedium!.color!,
            s.surface,
          ),
        };
        texts.forEach((label, pair) {
          final ratio = _ratio(pair.$1, pair.$2);
          expect(
            ratio,
            greaterThanOrEqualTo(_text),
            reason: '$mode $label is ${ratio.toStringAsFixed(2)}:1',
          );
        });
        // Outlines that identify a control need 3:1 on the surfaces they touch.
        for (final surface in [
          s.surface,
          theme.scaffoldBackgroundColor,
          s.surfaceContainerHigh,
        ]) {
          expect(
            _ratio(s.outline, surface),
            greaterThanOrEqualTo(_control),
            reason: '$mode outline',
          );
        }
      });
    }
  });
}
