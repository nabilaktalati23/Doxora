// The perspective transform and the estimate of a page's proportions
// (core/image/dart/perspective.dart): tested against known geometry.
import 'dart:math' as math;

import 'package:document_app/core/image/dart/perspective.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('solveHomography', () {
    test('carries each of the four points to its target exactly', () {
      final from = <Pt>[(0, 0), (100, 0), (100, 150), (0, 150)];
      final to = <Pt>[(12.5, 8), (210, 30), (190, 260), (-5, 220)];
      final h = solveHomography(from, to);
      for (var i = 0; i < 4; i++) {
        final p = applyHomography(h, from[i].$1, from[i].$2);
        expect(p.$1, closeTo(to[i].$1, 1e-6));
        expect(p.$2, closeTo(to[i].$2, 1e-6));
      }
    });

    test('is the identity when both quads are the same', () {
      final q = <Pt>[(0, 0), (10, 0), (10, 20), (0, 20)];
      final h = solveHomography(q, q);
      final p = applyHomography(h, 4, 7);
      expect(p.$1, closeTo(4, 1e-9));
      expect(p.$2, closeTo(7, 1e-9));
    });

    test('keeps straight lines straight in the middle too', () {
      final from = <Pt>[(0, 0), (1, 0), (1, 1), (0, 1)];
      final to = <Pt>[(0.1, 0.1), (0.9, 0.2), (0.8, 0.95), (0.05, 0.8)];
      final h = solveHomography(from, to);
      // The centre of the square lies on both diagonals of the image quad.
      final c = applyHomography(h, 0.5, 0.5);
      // Intersection of the quad's diagonals, computed independently.
      final (x1, y1, x2, y2) = (0.1, 0.1, 0.8, 0.95);
      final (x3, y3, x4, y4) = (0.9, 0.2, 0.05, 0.8);
      final d = (x1 - x2) * (y3 - y4) - (y1 - y2) * (x3 - x4);
      final ix =
          ((x1 * y2 - y1 * x2) * (x3 - x4) - (x1 - x2) * (x3 * y4 - y3 * x4)) /
          d;
      final iy =
          ((x1 * y2 - y1 * x2) * (y3 - y4) - (y1 - y2) * (x3 * y4 - y3 * x4)) /
          d;
      expect(c.$1, closeTo(ix, 1e-9));
      expect(c.$2, closeTo(iy, 1e-9));
    });

    test('refuses points that define no perspective', () {
      final good = <Pt>[(0, 0), (1, 0), (1, 1), (0, 1)];
      final collinear = <Pt>[(0, 0), (1, 0), (2, 0), (3, 0)];
      final repeated = <Pt>[(0, 0), (0, 0), (1, 1), (0, 1)];
      for (final bad in [collinear, repeated]) {
        expect(
          () => solveHomography(bad, good),
          throwsA(
            isA<ImageProcessingException>().having(
              (e) => e.code,
              'code',
              ImageErrorCode.invalidCorners,
            ),
          ),
        );
        expect(
          () => solveHomography(good, bad),
          throwsA(
            isA<ImageProcessingException>().having(
              (e) => e.code,
              'code',
              ImageErrorCode.invalidCorners,
            ),
          ),
        );
      }
    });

    test('refuses a list that is not four points', () {
      expect(() => solveHomography([(0, 0)], [(0, 0)]), throwsArgumentError);
    });
  });

  group('estimatePageAspect', () {
    /// A page of [width] x [height] (any unit) seen by a camera with focal
    /// length [focal] px and its centre at the middle of a 1200 x 1600 photo,
    /// turned by [yaw], [pitch] and [roll] radians, at the distance that makes
    /// it fill about 70% of the photo. Returns the corners as they appear.
    List<Pt> project(
      double width,
      double height,
      double yaw,
      double pitch,
      double roll, {
      double focal = 1200,
    }) {
      final corners = [
        (-width / 2, -height / 2),
        (width / 2, -height / 2),
        (width / 2, height / 2),
        (-width / 2, height / 2),
      ];
      final cy = math.cos(yaw), sy = math.sin(yaw);
      final cp = math.cos(pitch), sp = math.sin(pitch);
      final cr = math.cos(roll), sr = math.sin(roll);
      final distanceToPage = math.max(width, height) * focal / (0.7 * 1600);
      return [
        for (final (x, y) in corners)
          () {
            // Rotate about y (yaw), then x (pitch), then z (roll).
            var px = x, py = y, pz = 0.0;
            var t = px * cy + pz * sy;
            pz = -px * sy + pz * cy;
            px = t;
            t = py * cp - pz * sp;
            pz = py * sp + pz * cp;
            py = t;
            t = px * cr - py * sr;
            py = px * sr + py * cr;
            px = t;
            final z = pz + distanceToPage;
            return (600 + focal * px / z, 800 + focal * py / z);
          }(),
      ];
    }

    test('is right within 2% over 30 angled views of pages of many shapes', () {
      final shapes = <double>[1.0, 0.7071, 1.414, 0.4, 2.5, 0.85];
      final rng = math.Random(7);
      var worst = 0.0;
      for (var i = 0; i < 30; i++) {
        final aspect = shapes[i % shapes.length]; // width over height
        final yaw = (rng.nextDouble() - 0.5) * 2 * 0.65; // up to 37 degrees
        final pitch = (rng.nextDouble() - 0.5) * 2 * 0.6;
        final roll = (rng.nextDouble() - 0.5) * 2 * 0.5;
        final q = project(aspect, 1, yaw, pitch, roll);
        final estimate = estimatePageAspect(q, 600, 800);
        final error = (estimate - aspect).abs() / aspect;
        worst = math.max(worst, error);
        expect(
          error,
          lessThanOrEqualTo(0.02),
          reason:
              'case $i: aspect $aspect, yaw $yaw, pitch $pitch, roll $roll '
              'gave $estimate',
        );
      }
      expect(worst, lessThan(0.02));
    });

    test(
      'the plain side-length ratio is wrong where the estimate is right',
      () {
        // A strong angle: the near side looks longer than the far one.
        final q = project(1.0, 1.0 * 1.414, 0.85, 0.55, 0.1);
        final truth = 1 / 1.414;
        final naive =
            (distance(q[0], q[1]) + distance(q[3], q[2])) /
            (distance(q[0], q[3]) + distance(q[1], q[2]));
        final estimate = estimatePageAspect(q, 600, 800);
        expect((estimate - truth).abs() / truth, lessThan(0.02));
        expect((naive - truth).abs() / truth, greaterThan(0.04));
      },
    );

    test('a page seen head on falls back to the side lengths', () {
      // No perspective: the focal length cannot be found, ratios are exact.
      final q = <Pt>[(300, 300), (900, 300), (900, 1000), (300, 1000)];
      expect(estimatePageAspect(q, 600, 800), closeTo(600 / 700, 1e-9));
    });

    test('a page turned in the picture plane only is still right', () {
      final q = project(1.0, 1.414, 0, 0, 0.5);
      expect(estimatePageAspect(q, 600, 800), closeTo(1 / 1.414, 0.01));
    });

    test('never returns a nonsense number for odd corners', () {
      final odd = <Pt>[(0, 0), (1, 0), (1, 1), (0, 1)]; // a tiny square
      final a = estimatePageAspect(odd, 600, 800);
      expect(a.isFinite, isTrue);
      expect(a, greaterThan(0));
    });
  });

  group('pageOutputSize', () {
    final head = <Pt>[(100, 100), (700, 100), (700, 940), (100, 940)];

    test('keeps the proportions and the longer side at most longSide', () {
      final (w, h) = pageOutputSize(head, 800, 1000, 500);
      expect(math.max(w, h), 500);
      expect(w / h, closeTo(600 / 840, 0.01));
    });

    test('never makes the page larger than the photo holds', () {
      final (w, h) = pageOutputSize(head, 800, 1000, 4000);
      expect(math.max(w, h), 840); // the longest edge of the page in the photo
      expect(w, lessThan(h));
    });

    test('a wide page is wider than tall', () {
      final wide = <Pt>[(50, 100), (750, 100), (750, 500), (50, 500)];
      final (w, h) = pageOutputSize(wide, 800, 1000, 600);
      expect(w, 600);
      expect(h, lessThan(w));
    });

    test('is at least one pixel on each side, even for a sliver', () {
      final sliver = <Pt>[(0, 0), (800, 0), (800, 1), (0, 1)];
      final (w, h) = pageOutputSize(sliver, 800, 1000, 400);
      expect(w, greaterThanOrEqualTo(1));
      expect(h, greaterThanOrEqualTo(1));
    });
  });
}
