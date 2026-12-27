import 'dart:math' as math;

import 'package:document_app/core/image/dart/canny.dart';
import 'package:document_app/core/image/dart/hough_lines.dart';
import 'package:document_app/core/image/dart/outline_score.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_frame.dart';

/// A four-sided outline the finder proposes, with how well it fits.
class QuadCandidate {
  QuadCandidate(this.corners, this.score, this.value);

  /// In pixels of the picture it was found in, ordered top left, top right,
  /// bottom right, bottom left.
  final List<Pt> corners;
  final OutlineScore score;

  /// What candidates are ranked by: the fit, favouring bigger and more central
  /// outlines (a page is usually what the person aims at).
  final double value;
}

/// The value of an outline: its fit times a gentle preference for size and for
/// being near the middle.
double rankOutline(OutlineScore score, List<Pt> q, int w, int h) {
  final area = polygonArea(q) / (w * h);
  final cx = (q[0].$1 + q[1].$1 + q[2].$1 + q[3].$1) / 4;
  final cy = (q[0].$2 + q[1].$2 + q[2].$2 + q[3].$2) / 4;
  final off = math.sqrt(math.pow(cx - w / 2, 2) + math.pow(cy - h / 2, 2));
  final centrality = 1 - math.min(1.0, off / (math.sqrt(w * w + h * h) / 2));
  return score.composite *
      math.pow(area.clamp(0.0, 1.0), 0.35) *
      (0.85 + 0.15 * centrality);
}

double _angleBetween(HoughLine a, HoughLine b) {
  var d = (a.theta - b.theta).abs();
  if (d > math.pi / 2) d = math.pi - d;
  return d;
}

/// The best page-shaped quadrilateral that four of the [lines] make.
QuadCandidate? bestQuadFromLines(
  EdgeMap edges,
  GrayFrame blurred,
  List<HoughLine> lines,
) {
  final w = edges.width, h = edges.height;
  final imageArea = (w * h).toDouble();
  QuadCandidate? best;
  final n = lines.length;
  for (var i = 0; i < n; i++) {
    for (var j = i + 1; j < n; j++) {
      for (var k = j + 1; k < n; k++) {
        for (var l = k + 1; l < n; l++) {
          final four = [lines[i], lines[j], lines[k], lines[l]];
          for (final split in const [
            [0, 1, 2, 3],
            [0, 2, 1, 3],
            [0, 3, 1, 2],
          ]) {
            final a1 = four[split[0]], a2 = four[split[1]];
            final b1 = four[split[2]], b2 = four[split[3]];
            // Opposite sides are roughly parallel, even in perspective ...
            if (_angleBetween(a1, a2) > 38 * math.pi / 180) continue;
            if (_angleBetween(b1, b2) > 38 * math.pi / 180) continue;
            // ... and the two directions meet near a right angle.
            var between =
                ((a1.theta + a2.theta) / 2 - (b1.theta + b2.theta) / 2).abs();
            if (between > math.pi / 2) between = math.pi - between;
            if (between < 48 * math.pi / 180) continue;
            final p00 = intersect(a1, b1), p01 = intersect(a1, b2);
            final p11 = intersect(a2, b2), p10 = intersect(a2, b1);
            if (p00 == null || p01 == null || p11 == null || p10 == null) {
              continue;
            }
            final q = [p00, p01, p11, p10];
            if (!isConvexQuad(q)) continue;
            final area = polygonArea(q);
            if (area < imageArea * 0.12 || area > imageArea * 1.25) continue;
            var outside = false;
            for (final p in q) {
              if (p.$1 < -0.12 * w ||
                  p.$1 > 1.12 * w ||
                  p.$2 < -0.12 * h ||
                  p.$2 > 1.12 * h) {
                outside = true;
              }
            }
            if (outside) continue;
            final ordered = orderCorners(q);
            final score = scoreOutline(edges, blurred, ordered);
            final value = rankOutline(score, ordered, w, h);
            if (best == null || value > best.value) {
              best = QuadCandidate(ordered, score, value);
            }
          }
        }
      }
    }
  }
  return best;
}
