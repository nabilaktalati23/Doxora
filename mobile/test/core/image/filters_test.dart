// The page filters (core/image/dart/filters.dart): black and white, even light,
// colour stretch, brightness and contrast.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/core/image/dart/filters.dart';
import 'package:flutter_test/flutter_test.dart';

/// A page 240 x 320 with printed bars, lit unevenly: the paper goes from
/// [dark] on the left to [light] on the right.
({Uint8List gray, List<int> ink, List<int> paper}) _unevenPage(
  int dark,
  int light,
) {
  const w = 240, h = 320;
  final gray = Uint8List(w * h);
  final ink = <int>[];
  final paper = <int>[];
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final lit = dark + (light - dark) * x / (w - 1);
      final isInk = y % 32 < 6 && y > 20 && y < h - 20 && x > 20 && x < w - 20;
      gray[y * w + x] = (isInk ? lit * 0.4 : lit).round();
      (isInk ? ink : paper).add(y * w + x);
    }
  }
  return (gray: gray, ink: ink, paper: paper);
}

void main() {
  group('blackAndWhite', () {
    test('makes only black and white', () {
      final page = _unevenPage(110, 235);
      final out = blackAndWhite(page.gray, 240, 320);
      expect(out.length, 240 * 320);
      expect(out.every((v) => v == 0 || v == 255), isTrue);
    });

    test(
      'keeps the ink and clears the paper, in shadow and in light alike',
      () {
        final page = _unevenPage(110, 235);
        final out = blackAndWhite(page.gray, 240, 320);
        var inkBlack = 0;
        for (final i in page.ink) {
          if (out[i] == 0) inkBlack++;
        }
        var paperWhite = 0;
        for (final i in page.paper) {
          if (out[i] == 255) paperWhite++;
        }
        expect(inkBlack / page.ink.length, greaterThan(0.93));
        expect(paperWhite / page.paper.length, greaterThan(0.99));
      },
    );

    test('one threshold for the whole page would have failed here', () {
      final page = _unevenPage(90, 235);
      // The ink at the light end (about 94) is darker than the paper at the dark
      // end (90 to 120)? No: it is lighter than the shadowed paper, so a global
      // threshold cannot separate them while the local one can.
      final shadowedPaper = page.gray[160 * 240 + 5];
      final lightInk = page.gray[(32 * 5 + 2) * 240 + 215];
      expect(lightInk, lessThan(235));
      expect(lightInk, greaterThan(shadowedPaper - 20));
      final out = blackAndWhite(page.gray, 240, 320);
      expect(out[160 * 240 + 5], 255);
      expect(out[(32 * 5 + 2) * 240 + 215], 0);
    });

    test('a blank page stays blank', () {
      final white = Uint8List.fromList(List.filled(100 * 100, 230));
      expect(blackAndWhite(white, 100, 100).every((v) => v == 255), isTrue);
    });

    test('works on a tiny picture', () {
      final out = blackAndWhite(Uint8List.fromList(List.filled(12, 100)), 4, 3);
      expect(out.length, 12);
    });
  });

  group('evenLight', () {
    test('removes a gradient from the paper and keeps the print darker', () {
      const w = 800, h = 800;
      final rgb = Uint8List(w * h * 3);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final lit = 100 + 140 * x / (w - 1);
          final isInk =
              y % 40 < 6 && y > 24 && y < h - 24 && x > 24 && x < w - 24;
          final v = (isInk ? lit * 0.35 : lit).round();
          final i = (y * w + x) * 3;
          rgb[i] = v;
          rgb[i + 1] = v;
          rgb[i + 2] = v;
        }
      }
      final out = evenLight(rgb, w, h);
      expect(out.length, rgb.length);
      double spread(Uint8List px) {
        // Spread of the paper brightness across the page, away from the print.
        final left = <int>[], right = <int>[];
        for (var y = 30; y < h - 30; y++) {
          if (y % 40 < 12) continue;
          left.add(px[(y * w + 40) * 3]);
          right.add(px[(y * w + w - 40) * 3]);
        }
        final a = left.reduce((x, y) => x + y) / left.length;
        final b = right.reduce((x, y) => x + y) / right.length;
        return (b - a).abs();
      }

      expect(spread(rgb), greaterThan(70)); // the light really was uneven
      expect(spread(out), lessThan(12)); // and now it is not
      // The print stays clearly darker than the paper.
      final ink = out[(42 * w + 400) * 3];
      final paper = out[(52 * w + 400) * 3];
      expect(paper - ink, greaterThan(100));
    });

    test('a tiny picture is returned as it is', () {
      final px = Uint8List.fromList(List.filled(4 * 4 * 3, 77));
      expect(evenLight(px, 4, 4), px);
    });
  });

  group('stretchLevels', () {
    test('turns a dull range into the full range', () {
      final px = Uint8List(100 * 100 * 3);
      final rng = math.Random(3);
      for (var i = 0; i < px.length; i++) {
        px[i] = 90 + rng.nextInt(71); // 90 to 160
      }
      final out = stretchLevels(px, 100, 100);
      expect(out.reduce(math.min), lessThanOrEqualTo(10));
      expect(out.reduce(math.max), 255);
    });

    test('leaves a flat picture alone instead of amplifying noise', () {
      final px = Uint8List.fromList(List.filled(50 * 50 * 3, 120));
      expect(stretchLevels(px, 50, 50), px);
    });

    test('returns a new buffer', () {
      final px = Uint8List.fromList(List.filled(50 * 50 * 3, 120));
      expect(identical(stretchLevels(px, 50, 50), px), isFalse);
    });
  });

  group('adjustBrightnessContrast', () {
    test('zero and zero change nothing', () {
      final px = Uint8List.fromList([0, 10, 128, 200, 255]);
      adjustBrightnessContrast(px);
      expect(px, [0, 10, 128, 200, 255]);
    });

    test('positive brightness lightens, negative darkens, within 0 to 255', () {
      final a = Uint8List.fromList([100, 250, 5]);
      adjustBrightnessContrast(a, brightness: 0.5);
      expect(a[0], greaterThan(100));
      expect(a[1], 255);
      final b = Uint8List.fromList([100, 250, 5]);
      adjustBrightnessContrast(b, brightness: -0.5);
      expect(b[0], lessThan(100));
      expect(b[2], 0);
    });

    test(
      'contrast pushes values away from the middle, or squeezes them to it',
      () {
        final more = Uint8List.fromList([100, 128, 160]);
        adjustBrightnessContrast(more, contrast: 0.5);
        expect(more[0], lessThan(100));
        expect(more[1], 128);
        expect(more[2], greaterThan(160));
        final less = Uint8List.fromList([20, 128, 240]);
        adjustBrightnessContrast(less, contrast: -1);
        expect((less[0] - 128).abs(), lessThan(20));
        expect((less[2] - 128).abs(), lessThan(20));
      },
    );

    test('is monotonic: a lighter pixel never comes out darker', () {
      final px = Uint8List.fromList(List.generate(256, (i) => i));
      adjustBrightnessContrast(px, brightness: 0.3, contrast: 0.4);
      for (var i = 1; i < 256; i++) {
        expect(px[i], greaterThanOrEqualTo(px[i - 1]));
      }
    });
  });

  group('conversions to the screen format', () {
    test('rgbToRgba adds an opaque alpha', () {
      expect(rgbToRgba(Uint8List.fromList([1, 2, 3, 4, 5, 6])), [
        1,
        2,
        3,
        255,
        4,
        5,
        6,
        255,
      ]);
    });

    test('grayToRgba repeats the value and adds an opaque alpha', () {
      expect(grayToRgba(Uint8List.fromList([9, 200])), [
        9,
        9,
        9,
        255,
        200,
        200,
        200,
        255,
      ]);
    });
  });
}
