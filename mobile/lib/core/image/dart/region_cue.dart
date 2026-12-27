import 'dart:typed_data';

import 'package:document_app/core/image/dart/canny.dart';
import 'package:document_app/core/image/dart/outline_score.dart';
import 'package:document_app/core/image/dart/quad_search.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_frame.dart';

/// The brightness that best splits a picture into dark and light (Otsu's method).
int otsuThreshold(GrayFrame g) {
  final hist = Int32List(256);
  for (final v in g.pixels) {
    hist[v]++;
  }
  final total = g.pixels.length;
  var sumAll = 0.0;
  for (var i = 0; i < 256; i++) {
    sumAll += i * hist[i];
  }
  var below = 0, best = 0;
  var sumBelow = 0.0, maxVariance = -1.0;
  for (var t = 0; t < 256; t++) {
    below += hist[t];
    if (below == 0) continue;
    final above = total - below;
    if (above == 0) break;
    sumBelow += t * hist[t];
    final meanBelow = sumBelow / below;
    final meanAbove = (sumAll - sumBelow) / above;
    final variance =
        below.toDouble() *
        above *
        (meanBelow - meanAbove) *
        (meanBelow - meanAbove);
    if (variance > maxVariance) {
      maxVariance = variance;
      best = t;
    }
  }
  return best;
}

/// The largest connected region of [mask] (4 neighbours) as the indexes of its
/// boundary pixels, or null if it is smaller than [minShare] or bigger than
/// [maxShare] of the picture.
List<int>? _largestRegionBoundary(
  Uint8List mask,
  int w,
  int h,
  double minShare,
  double maxShare,
) {
  final label = Int32List(w * h);
  final stack = Int32List(w * h);
  var bestLabel = 0, bestSize = 0, next = 0;
  for (var s = 0; s < w * h; s++) {
    if (mask[s] == 0 || label[s] != 0) continue;
    next++;
    var sp = 0, size = 0;
    stack[sp++] = s;
    label[s] = next;
    while (sp > 0) {
      final i = stack[--sp];
      size++;
      final x = i % w;
      if (x > 0 && mask[i - 1] != 0 && label[i - 1] == 0) {
        label[i - 1] = next;
        stack[sp++] = i - 1;
      }
      if (x < w - 1 && mask[i + 1] != 0 && label[i + 1] == 0) {
        label[i + 1] = next;
        stack[sp++] = i + 1;
      }
      if (i >= w && mask[i - w] != 0 && label[i - w] == 0) {
        label[i - w] = next;
        stack[sp++] = i - w;
      }
      if (i < w * h - w && mask[i + w] != 0 && label[i + w] == 0) {
        label[i + w] = next;
        stack[sp++] = i + w;
      }
    }
    if (size > bestSize) {
      bestSize = size;
      bestLabel = next;
    }
  }
  if (bestLabel == 0 ||
      bestSize < w * h * minShare ||
      bestSize > w * h * maxShare) {
    return null;
  }
  final boundary = <int>[];
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      if (label[i] != bestLabel) continue;
      if (x == 0 ||
          y == 0 ||
          x == w - 1 ||
          y == h - 1 ||
          label[i - 1] != bestLabel ||
          label[i + 1] != bestLabel ||
          label[i - w] != bestLabel ||
          label[i + w] != bestLabel) {
        boundary.add(i);
      }
    }
  }
  return boundary;
}

List<Pt> _convexHull(List<Pt> pts) {
  final p = [
    ...pts,
  ]..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
  double cross(Pt o, Pt a, Pt b) =>
      (a.$1 - o.$1) * (b.$2 - o.$2) - (a.$2 - o.$2) * (b.$1 - o.$1);
  final lower = <Pt>[];
  for (final q in p) {
    while (lower.length >= 2 &&
        cross(lower[lower.length - 2], lower.last, q) <= 0) {
      lower.removeLast();
    }
    lower.add(q);
  }
  final upper = <Pt>[];
  for (final q in p.reversed) {
    while (upper.length >= 2 &&
        cross(upper[upper.length - 2], upper.last, q) <= 0) {
      upper.removeLast();
    }
    upper.add(q);
  }
  lower.removeLast();
  upper.removeLast();
  return [...lower, ...upper];
}

/// Keeps the [limit] vertices that matter most: repeatedly drops the one whose
/// removal loses the least area.
List<Pt> _simplify(List<Pt> polygon, int limit) {
  final pts = [...polygon];
  while (pts.length > limit) {
    var bestIdx = 0;
    var bestLoss = double.infinity;
    for (var i = 0; i < pts.length; i++) {
      final a = pts[(i + pts.length - 1) % pts.length];
      final b = pts[i];
      final c = pts[(i + 1) % pts.length];
      final loss =
          ((b.$1 - a.$1) * (c.$2 - a.$2) - (c.$1 - a.$1) * (b.$2 - a.$2)).abs();
      if (loss < bestLoss) {
        bestLoss = loss;
        bestIdx = i;
      }
    }
    pts.removeAt(bestIdx);
  }
  return pts;
}

/// The biggest four-cornered shape that fits the vertices of a convex outline.
List<Pt> _bestFourOfHull(List<Pt> hull) {
  final h = _simplify(hull, 22);
  var best = 0.0;
  List<Pt> out = h.length >= 4 ? h.sublist(0, 4) : h;
  final n = h.length;
  for (var a = 0; a < n; a++) {
    for (var b = a + 1; b < n; b++) {
      for (var c = b + 1; c < n; c++) {
        for (var d = c + 1; d < n; d++) {
          final q = [h[a], h[b], h[c], h[d]];
          final area = polygonArea(q);
          if (area > best) {
            best = area;
            out = q;
          }
        }
      }
    }
  }
  return out;
}

/// The page as the largest light (or dark) region of the picture, for when the
/// edges are too soft for lines: brightness split in two, the biggest region,
/// its convex outline, the best four corners of it.
QuadCandidate? regionQuad(GrayFrame blurred, EdgeMap edges) {
  final t = otsuThreshold(blurred);
  final w = blurred.width, h = blurred.height;
  final imageArea = (w * h).toDouble();
  QuadCandidate? best;
  for (final light in const [true, false]) {
    final mask = Uint8List(w * h);
    for (var i = 0; i < mask.length; i++) {
      mask[i] = (light ? blurred.pixels[i] > t : blurred.pixels[i] <= t)
          ? 1
          : 0;
    }
    final boundary = _largestRegionBoundary(mask, w, h, 0.12, 0.96);
    if (boundary == null) continue;
    final points = [
      for (final i in boundary) ((i % w).toDouble(), (i ~/ w).toDouble()),
    ];
    final hull = _convexHull(points);
    if (hull.length < 4) continue;
    final quad = orderCorners(_bestFourOfHull(hull));
    final area = polygonArea(quad);
    if (area < imageArea * 0.12) continue;
    if (area / polygonArea(hull) < 0.88) continue;
    final score = scoreOutline(edges, blurred, quad);
    final value = rankOutline(score, quad, w, h);
    if (best == null || value > best.value) {
      best = QuadCandidate(quad, score, value);
    }
  }
  return best;
}
