import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/core/image/dart/canny.dart';
import 'package:document_app/core/image/geometry.dart';

/// A straight line `x * cos(theta) + y * sin(theta) = rho`.
class HoughLine {
  HoughLine(this.theta, this.rho, this.votes);

  /// Direction of the normal, in radians, in [0, pi).
  final double theta;
  final double rho;
  final int votes;

  double get nx => math.cos(theta);
  double get ny => math.sin(theta);
}

/// The point where two lines cross, or null if they are parallel.
Pt? intersect(HoughLine a, HoughLine b) {
  final det = a.nx * b.ny - a.ny * b.nx;
  if (det.abs() < 1e-6) return null;
  return (
    (a.rho * b.ny - a.ny * b.rho) / det,
    (a.nx * b.rho - a.rho * b.nx) / det,
  );
}

/// The strongest straight lines of an edge map, strongest first (at most
/// [keep]).
///
/// A Hough transform in which each edge pixel votes only for the lines whose
/// normal is within 12 degrees of its own slope: far fewer votes and far sharper
/// peaks than the plain transform.
List<HoughLine> houghLines(EdgeMap e, {int keep = 14}) {
  final w = e.width, h = e.height;
  final diag = math.sqrt(w * w + h * h).ceil();
  final rhoBins = 2 * diag + 1;
  final cosT = Float64List(180), sinT = Float64List(180);
  for (var t = 0; t < 180; t++) {
    cosT[t] = math.cos(t * math.pi / 180);
    sinT[t] = math.sin(t * math.pi / 180);
  }
  final acc = Int32List(180 * rhoBins);
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      if (e.mask[i] == 0) continue;
      var phi =
          math.atan2(e.gy[i].toDouble(), e.gx[i].toDouble()) * 180 / math.pi;
      if (phi < 0) phi += 180;
      final centre = phi.round() % 180;
      for (var d = -12; d <= 12; d++) {
        final t = (centre + d + 180) % 180;
        final rho = (x * cosT[t] + y * sinT[t]).round() + diag;
        acc[t * rhoBins + rho]++;
      }
    }
  }
  final minVotes = (0.16 * math.min(w, h)).round();
  final candidates = <(int, int, int)>[]; // votes, theta, rho
  for (var t = 0; t < 180; t++) {
    for (var r = 0; r < rhoBins; r++) {
      final v = acc[t * rhoBins + r];
      if (v < minVotes) continue;
      var isMax = true;
      for (var dt = -4; dt <= 4 && isMax; dt++) {
        var tt = t + dt;
        var rr = r;
        if (tt < 0) {
          tt += 180;
          rr = 2 * diag - r;
        } else if (tt >= 180) {
          tt -= 180;
          rr = 2 * diag - r;
        }
        for (var dr = -6; dr <= 6; dr++) {
          final r2 = rr + dr;
          if (r2 < 0 || r2 >= rhoBins) continue;
          final o = acc[tt * rhoBins + r2];
          if (o > v || (o == v && (dt < 0 || (dt == 0 && dr < 0)))) {
            isMax = false;
            break;
          }
        }
      }
      if (isMax) candidates.add((v, t, r));
    }
  }
  candidates.sort((a, b) => b.$1.compareTo(a.$1));
  final lines = <HoughLine>[];
  for (final c in candidates) {
    final cand = HoughLine(
      c.$2 * math.pi / 180,
      (c.$3 - diag).toDouble(),
      c.$1,
    );
    var near = false;
    for (final l in lines) {
      var dTheta = (cand.theta - l.theta).abs();
      var rhoB = l.rho;
      if (dTheta > math.pi / 2) {
        dTheta = math.pi - dTheta;
        rhoB = -rhoB;
      }
      if (dTheta < 6 * math.pi / 180 && (cand.rho - rhoB).abs() < 14) {
        near = true;
        break;
      }
    }
    if (!near) lines.add(cand);
    if (lines.length >= keep) break;
  }
  return lines;
}
