import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_exception.dart';

/// The 3 x 3 matrix (row by row, with the last number 1) that carries each point
/// of [from] to the point of [to] at the same index.
///
/// Throws [ImageErrorCode.invalidCorners] if the four points do not define one
/// (three on a line, or two the same).
Float64List solveHomography(List<Pt> from, List<Pt> to) {
  if (from.length != 4 || to.length != 4) {
    throw ArgumentError('a homography needs four points on each side');
  }
  for (final quad in [from, to]) {
    if (!_hasNoStraightCorner(quad)) {
      throw const ImageProcessingException(
        ImageErrorCode.invalidCorners,
        'the corners do not define a perspective (collinear or repeated points)',
      );
    }
  }
  final a = List.generate(8, (_) => List<double>.filled(9, 0));
  for (var i = 0; i < 4; i++) {
    final x = from[i].$1, y = from[i].$2, u = to[i].$1, v = to[i].$2;
    a[2 * i] = [x, y, 1, 0, 0, 0, -u * x, -u * y, u];
    a[2 * i + 1] = [0, 0, 0, x, y, 1, -v * x, -v * y, v];
  }
  for (var c = 0; c < 8; c++) {
    var pivot = c;
    for (var r = c + 1; r < 8; r++) {
      if (a[r][c].abs() > a[pivot][c].abs()) pivot = r;
    }
    if (a[pivot][c].abs() < 1e-10) {
      throw const ImageProcessingException(
        ImageErrorCode.invalidCorners,
        'the corners do not define a perspective (collinear or repeated points)',
      );
    }
    final t = a[c];
    a[c] = a[pivot];
    a[pivot] = t;
    for (var r = 0; r < 8; r++) {
      if (r == c) continue;
      final f = a[r][c] / a[c][c];
      for (var k = c; k < 9; k++) {
        a[r][k] -= f * a[c][k];
      }
    }
  }
  final h = Float64List(9);
  for (var i = 0; i < 8; i++) {
    h[i] = a[i][8] / a[i][i];
  }
  h[8] = 1;
  return h;
}

/// Whether no three neighbouring corners of the quad are on one line (which also
/// rules out two corners being the same point).
bool _hasNoStraightCorner(List<Pt> q) {
  for (var i = 0; i < 4; i++) {
    final a = q[i], b = q[(i + 1) % 4], c = q[(i + 2) % 4];
    final cross = (b.$1 - a.$1) * (c.$2 - b.$2) - (b.$2 - a.$2) * (c.$1 - b.$1);
    final scale = distance(a, b) * distance(b, c);
    if (scale == 0 || cross.abs() < 1e-9 * scale) return false;
  }
  return true;
}

/// Where the homography [h] carries the point ([x], [y]).
Pt applyHomography(Float64List h, double x, double y) {
  final w = h[6] * x + h[7] * y + 1;
  return ((h[0] * x + h[1] * y + h[2]) / w, (h[3] * x + h[4] * y + h[5]) / w);
}

/// The proportions (width over height) of the real page whose corners appear as
/// [q] (top left, top right, bottom right, bottom left, in pixels) in a photo
/// whose centre is ([u0], [v0]).
///
/// Taking the longer side of each pair is wrong for a page photographed at an
/// angle (it was off by 13% in a measured case). This is the method of Zhang and
/// He (2007): the four corners of a rectangle in a camera with square pixels
/// and its optical centre in the middle of the photo give the focal length and
/// then the proportions. When the photo is nearly head-on the focal length
/// cannot be found and the average side lengths are used instead.
double estimatePageAspect(List<Pt> q, double u0, double v0) {
  final fallback = _sideRatio(q);
  // m1 top left, m2 top right, m3 bottom left, m4 bottom right, as (x, y, 1).
  final m1 = [q[0].$1, q[0].$2, 1.0];
  final m2 = [q[1].$1, q[1].$2, 1.0];
  final m3 = [q[3].$1, q[3].$2, 1.0];
  final m4 = [q[2].$1, q[2].$2, 1.0];

  List<double> cross(List<double> a, List<double> b) => [
    a[1] * b[2] - a[2] * b[1],
    a[2] * b[0] - a[0] * b[2],
    a[0] * b[1] - a[1] * b[0],
  ];
  double dot(List<double> a, List<double> b) =>
      a[0] * b[0] + a[1] * b[1] + a[2] * b[2];

  final d2 = dot(cross(m2, m4), m3);
  final d3 = dot(cross(m3, m4), m2);
  if (d2.abs() < 1e-9 || d3.abs() < 1e-9) return fallback;
  final k2 = dot(cross(m1, m4), m3) / d2;
  final k3 = dot(cross(m1, m4), m2) / d3;
  final n2 = [k2 * m2[0] - m1[0], k2 * m2[1] - m1[1], k2 * m2[2] - m1[2]];
  final n3 = [k3 * m3[0] - m1[0], k3 * m3[1] - m1[1], k3 * m3[2] - m1[2]];

  final denom = n2[2] * n3[2];
  if (denom.abs() < 1e-9) return fallback;
  final f2 =
      -1 /
      denom *
      ((n2[0] * n3[0] -
              (n2[0] * n3[2] + n2[2] * n3[0]) * u0 +
              n2[2] * n3[2] * u0 * u0) +
          (n2[1] * n3[1] -
              (n2[1] * n3[2] + n2[2] * n3[1]) * v0 +
              n2[2] * n3[2] * v0 * v0));
  if (!f2.isFinite || f2 <= 0) return fallback;

  double norm2(List<double> n) {
    final a = n[0] - u0 * n[2];
    final b = n[1] - v0 * n[2];
    return a * a + b * b + f2 * n[2] * n[2];
  }

  final top = norm2(n2), bottom = norm2(n3);
  if (bottom <= 0 || !top.isFinite) return fallback;
  final ratio = math.sqrt(top / bottom);
  if (!ratio.isFinite || ratio < 0.1 || ratio > 10) return fallback;
  return ratio;
}

double _sideRatio(List<Pt> q) {
  final w = (distance(q[0], q[1]) + distance(q[3], q[2])) / 2;
  final h = (distance(q[0], q[3]) + distance(q[1], q[2])) / 2;
  return h <= 0 ? 1 : w / h;
}

/// The size of the straightened page: its real proportions, its longer side
/// [longSide] pixels but never more than the longest edge the photo actually
/// holds (no invented detail).
(int, int) pageOutputSize(
  List<Pt> q,
  int photoWidth,
  int photoHeight,
  int longSide,
) {
  final aspect = estimatePageAspect(q, photoWidth / 2, photoHeight / 2);
  final held = [
    distance(q[0], q[1]),
    distance(q[3], q[2]),
    distance(q[0], q[3]),
    distance(q[1], q[2]),
  ].reduce(math.max);
  final target = math.max(16.0, math.min(longSide.toDouble(), held));
  final int w, h;
  if (aspect >= 1) {
    w = target.round();
    h = math.max(1, (target / aspect).round());
  } else {
    h = target.round();
    w = math.max(1, (target * aspect).round());
  }
  return (w, h);
}
