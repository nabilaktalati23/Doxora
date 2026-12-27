// Straightening a page (core/image/dart/warp.dart), tested against pictures made
// from a known flat page and a known perspective.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/core/image/dart/perspective.dart';
import 'package:document_app/core/image/dart/warp.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_exception.dart';
import 'package:document_app/core/image/image_frame.dart';
import 'package:flutter_test/flutter_test.dart';

/// The flat page: large squares in three colours, so the right answer at any
/// point of the output is known.
(int, int, int) _flat(double u, double v) {
  final cell = ((u / 50).floor() + (v / 50).floor()) % 3;
  return switch (cell) {
    0 => (230, 40, 40),
    1 => (40, 200, 60),
    _ => (50, 60, 220),
  };
}

/// A photo of the flat page [pageW] x [pageH] (units) lying in [quad] (pixels of
/// a [w] x [h] photo); everything else is mid grey.
ImageFrame _photoOfPage(
  int w,
  int h,
  List<Pt> quad,
  double pageW,
  double pageH,
) {
  final inverse = solveHomography(quad, [
    (0, 0),
    (pageW, 0),
    (pageW, pageH),
    (0, pageH),
  ]);
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final (u, v) = applyHomography(inverse, x + 0.5, y + 0.5);
      final i = (y * w + x) * 4;
      final (r, g, b) = (u >= 0 && u < pageW && v >= 0 && v < pageH)
          ? _flat(u, v)
          : (128, 128, 128);
      px[i] = r;
      px[i + 1] = g;
      px[i + 2] = b;
      px[i + 3] = 255;
    }
  }
  return ImageFrame(w, h, px);
}

double _meanError(Uint8List out, int ow, int oh, double pageW, double pageH) {
  var sum = 0, n = 0;
  // Skip a margin around the colour edges, where the right answer is a blend.
  for (var y = 0; y < oh; y++) {
    for (var x = 0; x < ow; x++) {
      final u = (x + 0.5) / ow * pageW, v = (y + 0.5) / oh * pageH;
      final du = (u % 50), dv = (v % 50);
      if (du < 4 || du > 46 || dv < 4 || dv > 46) continue;
      final (r, g, b) = _flat(u, v);
      final i = (y * ow + x) * 3;
      sum +=
          (out[i] - r).abs() + (out[i + 1] - g).abs() + (out[i + 2] - b).abs();
      n += 3;
    }
  }
  return sum / n;
}

void main() {
  group('warpRgb', () {
    test('a page photographed at an angle comes out flat and true', () {
      const pageW = 300.0, pageH = 420.0;
      final quad = <Pt>[(90, 60), (430, 100), (400, 540), (60, 470)];
      final photo = _photoOfPage(500, 600, quad, pageW, pageH);
      // Straighten it back at the page's own size.
      final out = warpRgb(photo, quad, 300, 420);
      expect(out.length, 300 * 420 * 3);
      expect(_meanError(out, 300, 420, pageW, pageH), lessThan(6));
    });

    test('works at a different output size too (scaled down)', () {
      const pageW = 300.0, pageH = 420.0;
      final quad = <Pt>[(90, 60), (430, 100), (400, 540), (60, 470)];
      final photo = _photoOfPage(500, 600, quad, pageW, pageH);
      final out = warpRgb(photo, quad, 150, 210);
      expect(_meanError(out, 150, 210, pageW, pageH), lessThan(8));
    });

    test(
      'the identity quad returns the photo, including its last row and column',
      () {
        final photo = _photoOfPage(
          60,
          40,
          [(0, 0), (60, 0), (60, 40), (0, 40)],
          60,
          40,
        );
        final out = warpRgb(
          photo,
          [(0, 0), (59, 0), (59, 39), (0, 39)],
          60,
          40,
        );
        var worst = 0;
        for (var p = 0; p < 60 * 40; p++) {
          for (var c = 0; c < 3; c++) {
            worst = math.max(
              worst,
              (out[p * 3 + c] - photo.rgba[p * 4 + c]).abs(),
            );
          }
        }
        expect(worst, 0);
      },
    );

    test('a quad that reaches the very edge of the photo is not white at that edge', () {
      final photo = ImageFrame(
        20,
        20,
        Uint8List.fromList(List.filled(20 * 20 * 4, 90)),
      );
      final out = warpRgb(photo, [(0, 0), (19, 0), (19, 19), (0, 19)], 20, 20);
      expect(out.every((v) => v == 90), isTrue);
    });

    test('what lies outside the photo comes out white', () {
      final photo = ImageFrame(
        20,
        20,
        Uint8List.fromList(List.filled(20 * 20 * 4, 0)),
      );
      final out = warpRgb(
        photo,
        [(-10, -10), (10, -10), (10, 10), (-10, 10)],
        20,
        20,
      );
      // The top left quarter of the output is outside the photo.
      expect(out[0], 255);
      // The bottom right is inside, and black.
      expect(out[(19 * 20 + 19) * 3], 0);
    });

    test('refuses corners that define no perspective', () {
      final photo = ImageFrame(20, 20, Uint8List(20 * 20 * 4));
      expect(
        () => warpRgb(photo, [(0, 0), (5, 0), (10, 0), (15, 0)], 10, 10),
        throwsA(
          isA<ImageProcessingException>().having(
            (e) => e.code,
            'code',
            ImageErrorCode.invalidCorners,
          ),
        ),
      );
    });

    test('refuses a photo smaller than 2 x 2', () {
      final photo = ImageFrame(1, 1, Uint8List(4));
      expect(
        () => warpRgb(photo, [(0, 0), (1, 0), (1, 1), (0, 1)], 4, 4),
        throwsArgumentError,
      );
    });
  });

  group('warpGray', () {
    test('equals the brightness of the colour page, within rounding', () {
      const pageW = 300.0, pageH = 420.0;
      final quad = <Pt>[(90, 60), (430, 100), (400, 540), (60, 470)];
      final photo = _photoOfPage(500, 600, quad, pageW, pageH);
      final rgb = warpRgb(photo, quad, 200, 280);
      final gray = warpGray(luminance(photo), 500, 600, quad, 200, 280);
      expect(gray.length, 200 * 280);
      var worst = 0;
      for (var p = 0; p < 200 * 280; p++) {
        final expected =
            (rgb[p * 3] * 77 + rgb[p * 3 + 1] * 150 + rgb[p * 3 + 2] * 29) >> 8;
        worst = math.max(worst, (gray[p] - expected).abs());
      }
      // Interpolating brightness and brightness of the interpolation differ only
      // where colours meet; the bulk agrees.
      var close = 0;
      for (var p = 0; p < 200 * 280; p++) {
        final expected =
            (rgb[p * 3] * 77 + rgb[p * 3 + 1] * 150 + rgb[p * 3 + 2] * 29) >> 8;
        if ((gray[p] - expected).abs() <= 2) close++;
      }
      expect(close / (200 * 280), greaterThan(0.97));
      expect(worst, lessThan(80));
    });

    test('refuses a photo smaller than 2 x 2', () {
      expect(
        () => warpGray(
          Uint8List(1),
          1,
          1,
          [(0, 0), (1, 0), (1, 1), (0, 1)],
          4,
          4,
        ),
        throwsArgumentError,
      );
    });
  });

  group('luminance', () {
    test('weights green most and keeps white white and black black', () {
      final px = Uint8List.fromList([
        255,
        255,
        255,
        255,
        0,
        0,
        0,
        255,
        0,
        255,
        0,
        255,
        255,
        0,
        0,
        255,
      ]);
      final y = luminance(ImageFrame(4, 1, px));
      expect(y[0], greaterThanOrEqualTo(254));
      expect(y[1], 0);
      expect(y[2], greaterThan(y[3]));
    });
  });
}
