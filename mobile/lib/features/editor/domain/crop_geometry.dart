import 'package:document_app/core/image/geometry.dart';

/// The rules of moving the corners and edges of the crop frame, apart from any
/// screen: what a frame may be, and how a drag is kept inside it.
///
/// All points are fractions of the photo (0 to 1), as the page parameters keep
/// them. A frame is **valid** when it is convex (it does not cross itself or
/// fold), lies inside the photo, is not tiny, and none of its sides is shorter
/// than [minSide] of the photo's width or height. A drag that would make the
/// frame invalid stops where it last was valid, so the frame slides along the
/// limit instead of jumping.
abstract final class CropGeometry {
  /// The shortest side a frame may have, as a fraction of the photo's longer
  /// side measured in the photo's own proportions.
  static const double minSide = 0.04;

  /// The smallest area a frame may have, as a fraction of the photo.
  static const double minArea = 0.01;

  /// Whether [quad] is a frame that can be kept. [aspect] is the photo's width
  /// over its height, so that lengths are compared in pixels and not in
  /// fractions.
  static bool isValid(Quad quad, {double aspect = 1}) {
    for (final p in quad.points) {
      if (p.$1 < -1e-9 || p.$1 > 1 + 1e-9 || p.$2 < -1e-9 || p.$2 > 1 + 1e-9) {
        return false;
      }
    }
    if (!quad.isConvex || quad.area < minArea) return false;
    // Clockwise on the screen: a frame pushed through itself comes out turned
    // round, and is not a frame.
    var twice = 0.0;
    final pts = quad.points;
    for (var i = 0; i < 4; i++) {
      final a = pts[i], b = pts[(i + 1) % 4];
      twice += a.$1 * b.$2 - b.$1 * a.$2;
    }
    if (twice <= 0) return false;
    final p = quad.points;
    for (var i = 0; i < 4; i++) {
      final a = p[i], b = p[(i + 1) % 4];
      final dx = (a.$1 - b.$1) * aspect;
      final dy = a.$2 - b.$2;
      // Lengths in units of the photo's height; the shorter side of the photo
      // is 1 (portrait: its width over its height).
      final scale = aspect < 1 ? aspect : 1.0;
      if ((dx * dx + dy * dy) < (minSide * scale) * (minSide * scale)) {
        return false;
      }
    }
    return true;
  }

  /// Pulls a point into the photo.
  static Pt clampToPhoto(Pt p) => (p.$1.clamp(0.0, 1.0), p.$2.clamp(0.0, 1.0));

  /// [quad] with the corner [index] (0 top left, clockwise) moved to [to]. If
  /// the frame would be invalid there, the corner goes as far along the way from
  /// where it was as it can and stays valid.
  static Quad moveCorner(Quad quad, int index, Pt to, {double aspect = 1}) {
    final from = quad.points[index];
    final target = clampToPhoto(to);
    return _slide(quad, aspect, (t) {
      final p = [...quad.points];
      p[index] = (
        from.$1 + (target.$1 - from.$1) * t,
        from.$2 + (target.$2 - from.$2) * t,
      );
      return Quad(p[0], p[1], p[2], p[3]);
    });
  }

  /// [quad] with the edge [index] (0 the top edge, then clockwise: right, bottom,
  /// left) pushed by [delta], only across the edge: it moves along the normal of
  /// the edge, so that its direction does not change.
  static Quad moveEdge(Quad quad, int index, Pt delta, {double aspect = 1}) {
    final p = quad.points;
    final a = index, b = (index + 1) % 4;
    // The normal of the edge, in pixel proportions.
    final ex = (p[b].$1 - p[a].$1) * aspect;
    final ey = p[b].$2 - p[a].$2;
    final length = ex * ex + ey * ey;
    if (length == 0) return quad;
    // Component of the delta (in pixel proportions) across the edge.
    final dx = delta.$1 * aspect, dy = delta.$2;
    final along = (dx * ex + dy * ey) / length;
    final px = (dx - along * ex) / aspect;
    final py = dy - along * ey;
    return _slide(quad, aspect, (t) {
      final q = [...p];
      for (final i in [a, b]) {
        q[i] = clampToPhoto((p[i].$1 + px * t, p[i].$2 + py * t));
      }
      return Quad(q[0], q[1], q[2], q[3]);
    });
  }

  /// The largest part [t] (0 to 1) of a move that keeps the frame valid, found
  /// by halving; [build] makes the frame for a part of the move.
  static Quad _slide(Quad start, double aspect, Quad Function(double t) build) {
    final full = build(1);
    if (isValid(full, aspect: aspect)) return full;
    if (!isValid(start, aspect: aspect)) {
      // The frame was not valid to begin with (a detection that is a little
      // outside, say): let it move toward validity.
      return isValid(full, aspect: aspect) ? full : start;
    }
    var low = 0.0, high = 1.0;
    for (var i = 0; i < 14; i++) {
      final mid = (low + high) / 2;
      if (isValid(build(mid), aspect: aspect)) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return build(low);
  }

  /// A frame from a detection, made valid: the corners are put inside the photo
  /// and, if it is still not a usable frame, the whole photo is returned.
  static Quad fromDetection(Quad detected, {double aspect = 1}) {
    final clamped = Quad.fromPoints([
      for (final p in detected.points) clampToPhoto(p),
    ]);
    return isValid(clamped, aspect: aspect) ? clamped : Quad.full();
  }

  /// Whether two frames are the same to within [tolerance] (a fraction of the
  /// photo) at every corner.
  static bool same(Quad a, Quad b, {double tolerance = 0.002}) {
    final p = a.points, q = b.points;
    for (var i = 0; i < 4; i++) {
      if (distance(p[i], q[i]) > tolerance) return false;
    }
    return true;
  }

  /// The corner or the edge nearest [at], if one is within [reach] (a fraction
  /// of the photo's width; the caller converts from dp). Corners win over edges.
  /// A corner is `0..3`; an edge is `4..7` (the edge `i - 4`).
  static int? nearestHandle(
    Quad quad,
    Pt at,
    double reach, {
    double aspect = 1,
  }) {
    int? best;
    var bestDistance = reach;
    double d(Pt a, Pt b) =>
        distance((a.$1 * aspect, a.$2), (b.$1 * aspect, b.$2));
    final p = quad.points;
    for (var i = 0; i < 4; i++) {
      final dist = d(p[i], at);
      if (dist <= bestDistance) {
        best = i;
        bestDistance = dist;
      }
    }
    if (best != null) return best;
    for (var i = 0; i < 4; i++) {
      final a = p[i], b = p[(i + 1) % 4];
      final mid = ((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2);
      final dist = d(mid, at);
      if (dist <= bestDistance) {
        best = 4 + i;
        bestDistance = dist;
      }
    }
    return best;
  }

  /// [quad] changed by dragging the handle [handle] (see [nearestHandle]) from
  /// [from] to [to].
  static Quad drag(Quad quad, int handle, Pt from, Pt to, {double aspect = 1}) {
    if (handle < 4) {
      return moveCorner(quad, handle, to, aspect: aspect);
    }
    return moveEdge(quad, handle - 4, (
      to.$1 - from.$1,
      to.$2 - from.$2,
    ), aspect: aspect);
  }
}
