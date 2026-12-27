import 'dart:math' as math;

/// A point, in pixels or as a fraction of a picture. A record, so the hot loops
/// of the page finder allocate nothing.
typedef Pt = (double, double);

double distance(Pt a, Pt b) =>
    math.sqrt((a.$1 - b.$1) * (a.$1 - b.$1) + (a.$2 - b.$2) * (a.$2 - b.$2));

/// The area of a polygon given in order (the shoelace formula), always positive.
double polygonArea(List<Pt> polygon) {
  var twice = 0.0;
  for (var i = 0; i < polygon.length; i++) {
    final a = polygon[i];
    final b = polygon[(i + 1) % polygon.length];
    twice += a.$1 * b.$2 - b.$1 * a.$2;
  }
  return twice.abs() / 2;
}

/// Four corners put in the order top left, top right, bottom right, bottom left,
/// whatever order they came in: clockwise around their centre, starting from
/// the corner nearest the top left (the smallest x + y, the higher one if two
/// tie, as for a page turned exactly 45 degrees).
List<Pt> orderCorners(List<Pt> corners) {
  if (corners.length != 4) {
    throw ArgumentError.value(corners.length, 'corners', 'must be 4 points');
  }
  final cx = corners.fold<double>(0, (s, p) => s + p.$1) / 4;
  final cy = corners.fold<double>(0, (s, p) => s + p.$2) / 4;
  // With y pointing down, a growing angle runs clockwise on the screen.
  final around = [...corners]
    ..sort(
      (a, b) => math
          .atan2(a.$2 - cy, a.$1 - cx)
          .compareTo(math.atan2(b.$2 - cy, b.$1 - cx)),
    );
  var start = 0;
  for (var i = 1; i < 4; i++) {
    final sum = around[i].$1 + around[i].$2;
    final best = around[start].$1 + around[start].$2;
    if (sum < best - 1e-12 ||
        ((sum - best).abs() <= 1e-12 && around[i].$2 < around[start].$2)) {
      start = i;
    }
  }
  return [for (var k = 0; k < 4; k++) around[(start + k) % 4]];
}

/// Whether four points in order make a convex shape that does not cross itself.
bool isConvexQuad(List<Pt> q) {
  if (q.length != 4) return false;
  var sign = 0;
  for (var i = 0; i < 4; i++) {
    final a = q[i];
    final b = q[(i + 1) % 4];
    final c = q[(i + 2) % 4];
    final cross = (b.$1 - a.$1) * (c.$2 - b.$2) - (b.$2 - a.$2) * (c.$1 - b.$1);
    if (cross == 0) return false;
    final s = cross > 0 ? 1 : -1;
    if (sign == 0) {
      sign = s;
    } else if (s != sign) {
      return false;
    }
  }
  return true;
}

/// The four corners of a page in a picture, as fractions of its width and
/// height (0 to 1), clockwise from the top left. It is the same shape as the
/// `corners` of a page record (eight numbers), so a stored crop and a found
/// page are interchangeable.
///
/// A [Quad] only has to be made of finite numbers; whether it is a usable page
/// is [isUsable].
class Quad {
  Quad(this.topLeft, this.topRight, this.bottomRight, this.bottomLeft) {
    for (final p in points) {
      if (!p.$1.isFinite || !p.$2.isFinite) {
        throw ArgumentError.value(p, 'corner', 'must be finite');
      }
    }
  }

  /// From eight numbers: x and y of each corner, clockwise from the top left.
  factory Quad.fromList(List<double> eight) {
    if (eight.length != 8) {
      throw ArgumentError.value(eight.length, 'corners', 'must be 8 numbers');
    }
    return Quad(
      (eight[0], eight[1]),
      (eight[2], eight[3]),
      (eight[4], eight[5]),
      (eight[6], eight[7]),
    );
  }

  /// From four points in any order; they are put in clockwise order.
  factory Quad.fromPoints(List<Pt> four) {
    final o = orderCorners(four);
    return Quad(o[0], o[1], o[2], o[3]);
  }

  /// The whole picture.
  factory Quad.full() => Quad((0, 0), (1, 0), (1, 1), (0, 1));

  final Pt topLeft;
  final Pt topRight;
  final Pt bottomRight;
  final Pt bottomLeft;

  List<Pt> get points => [topLeft, topRight, bottomRight, bottomLeft];

  List<double> toList() => [
    topLeft.$1,
    topLeft.$2,
    topRight.$1,
    topRight.$2,
    bottomRight.$1,
    bottomRight.$2,
    bottomLeft.$1,
    bottomLeft.$2,
  ];

  double get area => polygonArea(points);

  bool get isConvex => isConvexQuad(points);

  /// Convex, not tiny (at least 1% of the picture) and no further than 5%
  /// outside it: what a page can be.
  bool get isUsable {
    if (!isConvex || area < 0.01) return false;
    for (final p in points) {
      if (p.$1 < -0.05 || p.$1 > 1.05 || p.$2 < -0.05 || p.$2 > 1.05) {
        return false;
      }
    }
    return true;
  }

  /// The same corners in pixels of a picture [width] by [height].
  List<Pt> inPixels(int width, int height) => [
    for (final p in points) (p.$1 * width, p.$2 * height),
  ];

  /// The quad turned with the page by [quarterTurns] quarter turns clockwise:
  /// the corner that was at the bottom left is now at the top left (for one
  /// turn), and so on. The straightened page of the turned quad is the
  /// straightened page, turned, at no cost in pixels.
  Quad rotated(int quarterTurns) {
    final k = quarterTurns % 4;
    final p = points;
    return Quad(p[(0 - k) % 4], p[(1 - k) % 4], p[(2 - k) % 4], p[(3 - k) % 4]);
  }

  @override
  bool operator ==(Object other) =>
      other is Quad &&
      topLeft == other.topLeft &&
      topRight == other.topRight &&
      bottomRight == other.bottomRight &&
      bottomLeft == other.bottomLeft;

  @override
  int get hashCode => Object.hash(topLeft, topRight, bottomRight, bottomLeft);

  @override
  String toString() => 'Quad($topLeft, $topRight, $bottomRight, $bottomLeft)';
}
