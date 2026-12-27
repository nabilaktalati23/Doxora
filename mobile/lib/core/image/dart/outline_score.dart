import 'dart:math' as math;

import 'package:document_app/core/image/dart/canny.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_frame.dart';

/// How well a four-sided outline fits what is in the picture, by two
/// independent measures.
///
/// * **Edge support:** the share of points along the sides where the picture has
///   a clear edge running the same way as the side.
/// * **Contrast:** the share of points along the sides where the inside is
///   consistently lighter (or consistently darker) than the outside, even if the
///   edge is too soft for the first measure. This is what accepts a white page
///   on a light table.
///
/// Points that fall outside the picture count for neither: a page cut by the
/// frame is judged by the sides that are visible.
class OutlineScore {
  const OutlineScore({
    required this.edgeSupport,
    required this.edgeWeakestSide,
    required this.contrast,
    required this.contrastWeakestSide,
    required this.contrastSides,
  });

  final double edgeSupport;
  final double edgeWeakestSide;
  final double contrast;
  final double contrastWeakestSide;

  /// How many of the four sides could be measured for contrast (a side lying on
  /// the frame's edge cannot).
  final int contrastSides;

  double get _edge => 0.6 * edgeSupport + 0.4 * edgeWeakestSide;
  double get _contrast => 0.6 * contrast + 0.4 * contrastWeakestSide;

  /// 0 to 1: how much the finder believes the outline.
  double get composite => math.max(_edge, _contrast);

  /// The rule that decides whether the finder believes its own answer. Fixed
  /// by design, not by the pictures it was tried on.
  bool get isConfident =>
      (edgeSupport >= 0.55 && edgeWeakestSide >= 0.30) ||
      (contrastSides >= 3 && contrast >= 0.80 && contrastWeakestSide >= 0.55);
}

/// A brightness difference (0 to 255) that counts as "lighter" or "darker".
const int _contrastLevels = 6;

OutlineScore scoreOutline(EdgeMap edges, GrayFrame blurred, List<Pt> q) {
  final w = edges.width, h = edges.height;
  final centroid = (
    (q[0].$1 + q[1].$1 + q[2].$1 + q[3].$1) / 4,
    (q[0].$2 + q[1].$2 + q[2].$2 + q[3].$2) / 4,
  );
  final across = math.max(3.0, 0.015 * math.min(w, h));

  var edgeSum = 0.0, edgeWeakest = 1.0, edgeSides = 0;
  // Brightness differences (inside minus outside), per side, for the contrast.
  final diffs = <List<int>>[];
  var diffTotal = 0;
  for (var s = 0; s < 4; s++) {
    final a = q[s], b = q[(s + 1) % 4];
    final len = distance(a, b);
    if (len < 1) {
      diffs.add(const []);
      continue;
    }
    final dx = (b.$1 - a.$1) / len, dy = (b.$2 - a.$2) / len;
    var nx = -dy, ny = dx;
    final mid = ((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2);
    if (nx * (centroid.$1 - mid.$1) + ny * (centroid.$2 - mid.$2) < 0) {
      nx = -nx;
      ny = -ny;
    }
    final steps = math.max(1, (len / 3).floor());
    var ok = 0, seen = 0;
    final sideDiffs = <int>[];
    for (var k = 0; k <= steps; k++) {
      final x = a.$1 + dx * len * k / steps;
      final y = a.$2 + dy * len * k / steps;
      if (x < 2 || y < 2 || x > w - 3 || y > h - 3) continue;
      seen++;
      var good = false;
      for (var off = -2; off <= 2 && !good; off++) {
        final px = (x + nx * off).round(), py = (y + ny * off).round();
        final i = py * w + px;
        final gx = edges.gx[i], gy = edges.gy[i];
        if (gx.abs() + gy.abs() < edges.low) continue;
        final norm = math.sqrt((gx * gx + gy * gy).toDouble());
        if ((gx * nx + gy * ny).abs() / norm > 0.85) good = true;
      }
      if (good) ok++;
      final ix = (x + nx * across).round(), iy = (y + ny * across).round();
      final ox = (x - nx * across).round(), oy = (y - ny * across).round();
      if (ix >= 1 &&
          iy >= 1 &&
          ix < w - 1 &&
          iy < h - 1 &&
          ox >= 1 &&
          oy >= 1 &&
          ox < w - 1 &&
          oy < h - 1) {
        final d = blurred.pixels[iy * w + ix] - blurred.pixels[oy * w + ox];
        sideDiffs.add(d);
        diffTotal += d;
      }
    }
    diffs.add(sideDiffs);
    if (seen >= 8) {
      final frac = ok / seen;
      edgeSum += frac;
      edgeSides++;
      if (frac < edgeWeakest) edgeWeakest = frac;
    }
  }

  // Contrast: the page is lighter than its surroundings on every side, or
  // darker on every side.
  final sign = diffTotal >= 0 ? 1 : -1;
  var contrastSum = 0.0, contrastWeakest = 1.0, contrastSides = 0;
  for (final sideDiffs in diffs) {
    if (sideDiffs.length < 8) continue;
    var good = 0;
    for (final d in sideDiffs) {
      if (d * sign >= _contrastLevels) good++;
    }
    final frac = good / sideDiffs.length;
    contrastSum += frac;
    contrastSides++;
    if (frac < contrastWeakest) contrastWeakest = frac;
  }

  return OutlineScore(
    edgeSupport: edgeSides == 0 ? 0 : edgeSum / edgeSides,
    edgeWeakestSide: edgeSides == 0 ? 0 : edgeWeakest,
    contrast: contrastSides == 0 ? 0 : contrastSum / contrastSides,
    contrastWeakestSide: contrastSides == 0 ? 0 : contrastWeakest,
    contrastSides: contrastSides,
  );
}
