// Spike S1 without OpenCV: page detection, perspective correction and the page
// filters in plain Dart (typed lists only, no dependency). Throwaway code that
// answers one question: is a light solution good enough for the scanner?
import 'dart:math';
import 'dart:typed_data';

typedef Pt = (double, double);

/// A one-channel picture.
class Gray {
  Gray(this.w, this.h, [Uint8List? pixels]) : p = pixels ?? Uint8List(w * h);
  final int w;
  final int h;
  final Uint8List p;
}

/// Four corners, ordered top-left, top-right, bottom-right, bottom-left.
List<Pt> orderCorners(List<Pt> pts) {
  final bySum = [...pts]..sort((a, b) => (a.$1 + a.$2).compareTo(b.$1 + b.$2));
  final byDiff = [...pts]..sort((a, b) => (a.$2 - a.$1).compareTo(b.$2 - b.$1));
  return [bySum.first, byDiff.first, bySum.last, byDiff.last];
}

double dist(Pt a, Pt b) => sqrt((a.$1 - b.$1) * (a.$1 - b.$1) + (a.$2 - b.$2) * (a.$2 - b.$2));

double polygonArea(List<Pt> q) {
  var s = 0.0;
  for (var i = 0; i < q.length; i++) {
    final a = q[i];
    final b = q[(i + 1) % q.length];
    s += a.$1 * b.$2 - b.$1 * a.$2;
  }
  return s.abs() / 2;
}

// ------------------------------------------------------------------ basics

Gray rgbaToGray(Uint8List rgba, int w, int h) {
  final g = Gray(w, h);
  final o = g.p;
  for (var i = 0, j = 0; i < w * h; i++, j += 4) {
    o[i] = (rgba[j] * 77 + rgba[j + 1] * 150 + rgba[j + 2] * 29) >> 8;
  }
  return g;
}

/// 5x5 Gaussian, separable.
Gray gaussian5(Gray g) {
  final w = g.w, h = g.h;
  final src = g.p;
  final tmp = Uint8List(w * h);
  final out = Gray(w, h);
  for (var y = 0; y < h; y++) {
    final r = y * w;
    for (var x = 0; x < w; x++) {
      final x0 = x < 2 ? 0 : x - 2, x1 = x < 1 ? 0 : x - 1;
      final x3 = x > w - 2 ? w - 1 : x + 1, x4 = x > w - 3 ? w - 1 : x + 2;
      tmp[r + x] = (src[r + x0] + 4 * src[r + x1] + 6 * src[r + x] + 4 * src[r + x3] + src[r + x4]) >> 4;
    }
  }
  final o = out.p;
  for (var y = 0; y < h; y++) {
    final y0 = (y < 2 ? 0 : y - 2) * w, y1 = (y < 1 ? 0 : y - 1) * w;
    final y3 = (y > h - 2 ? h - 1 : y + 1) * w, y4 = (y > h - 3 ? h - 1 : y + 2) * w;
    final r = y * w;
    for (var x = 0; x < w; x++) {
      o[r + x] = (tmp[y0 + x] + 4 * tmp[y1 + x] + 6 * tmp[r + x] + 4 * tmp[y3 + x] + tmp[y4 + x]) >> 4;
    }
  }
  return out;
}

/// Averages [factor] x [factor] blocks (a cheap, clean downscale).
Gray shrinkGray(Gray g, int factor) {
  final w = g.w ~/ factor, h = g.h ~/ factor;
  final out = Gray(w, h);
  final n = factor * factor;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var s = 0;
      for (var dy = 0; dy < factor; dy++) {
        final r = (y * factor + dy) * g.w + x * factor;
        for (var dx = 0; dx < factor; dx++) {
          s += g.p[r + dx];
        }
      }
      out.p[y * w + x] = s ~/ n;
    }
  }
  return out;
}

// ------------------------------------------------------------------- edges

class Edges {
  Edges(this.w, this.h, this.mask, this.gx, this.gy, this.low);
  final int w;
  final int h;
  final Uint8List mask; // 255 on an edge
  final Int16List gx;
  final Int16List gy;
  final int low; // gradient (|gx|+|gy|) that still counts as an edge
}

/// Canny: Sobel, thinning, two thresholds taken from the picture itself.
Edges canny(Gray g) {
  final w = g.w, h = g.h, p = g.p;
  final gx = Int16List(w * h), gy = Int16List(w * h);
  final mag = Int16List(w * h);
  final hist = Int32List(2048);
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      final a = p[i - w - 1], b = p[i - w], c = p[i - w + 1];
      final d = p[i - 1], f = p[i + 1];
      final gg = p[i + w - 1], hh = p[i + w], ii = p[i + w + 1];
      final sx = (c + 2 * f + ii) - (a + 2 * d + gg);
      final sy = (gg + 2 * hh + ii) - (a + 2 * b + c);
      gx[i] = sx;
      gy[i] = sy;
      final m = sx.abs() + sy.abs();
      mag[i] = m;
      hist[m > 2047 ? 2047 : m]++;
    }
  }
  // High threshold: the gradient that only the strongest 7% of pixels exceed.
  final total = (w - 2) * (h - 2);
  var acc = 0, high = 2047;
  for (var v = 2047; v >= 0; v--) {
    acc += hist[v];
    if (acc >= total * 0.07) {
      high = v;
      break;
    }
  }
  if (high < 60) high = 60;
  final low = max(24, high ~/ 2);

  // Thinning along the gradient direction.
  final thin = Uint8List(w * h); // 0 none, 1 weak, 2 strong
  final stack = <int>[];
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      final m = mag[i];
      if (m < low) continue;
      final ax = gx[i].abs(), ay = gy[i].abs();
      int n1, n2;
      if (ay * 5 < ax * 2) {
        n1 = i - 1;
        n2 = i + 1;
      } else if (ax * 5 < ay * 2) {
        n1 = i - w;
        n2 = i + w;
      } else if ((gx[i] > 0) == (gy[i] > 0)) {
        n1 = i - w - 1;
        n2 = i + w + 1;
      } else {
        n1 = i - w + 1;
        n2 = i + w - 1;
      }
      if (m >= mag[n1] && m > mag[n2]) {
        if (m >= high) {
          thin[i] = 2;
          stack.add(i);
        } else {
          thin[i] = 1;
        }
      }
    }
  }
  // Keep weak edges that touch strong ones.
  final mask = Uint8List(w * h);
  while (stack.isNotEmpty) {
    final i = stack.removeLast();
    if (mask[i] != 0) continue;
    mask[i] = 255;
    for (final n in [i - 1, i + 1, i - w, i + w, i - w - 1, i - w + 1, i + w - 1, i + w + 1]) {
      if (n >= 0 && n < w * h && thin[n] != 0 && mask[n] == 0) stack.add(n);
    }
  }
  return Edges(w, h, mask, gx, gy, low);
}

// -------------------------------------------------------------------- lines

class Line {
  Line(this.theta, this.rho, this.votes);
  final double theta; // direction of the normal, radians in [0, pi)
  final double rho; // x*cos + y*sin = rho
  final int votes;
  double get nx => cos(theta);
  double get ny => sin(theta);
}

/// Hough transform where each edge pixel votes only for lines whose normal is
/// within 12 degrees of its own gradient: far fewer votes, far sharper peaks.
List<Line> houghLines(Edges e, {int keep = 14}) {
  final w = e.w, h = e.h;
  final diag = sqrt(w * w + h * h).ceil();
  final rhoBins = 2 * diag + 1;
  final cosT = Float64List(180), sinT = Float64List(180);
  for (var t = 0; t < 180; t++) {
    cosT[t] = cos(t * pi / 180);
    sinT[t] = sin(t * pi / 180);
  }
  final acc = Int32List(180 * rhoBins);
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      if (e.mask[i] == 0) continue;
      var phi = atan2(e.gy[i].toDouble(), e.gx[i].toDouble()) * 180 / pi; // -180..180
      if (phi < 0) phi += 180;
      final centre = phi.round() % 180;
      for (var d = -12; d <= 12; d++) {
        final t = (centre + d + 180) % 180;
        final rho = (x * cosT[t] + y * sinT[t]).round() + diag;
        acc[t * rhoBins + rho]++;
      }
    }
  }
  final minVotes = (0.16 * min(w, h)).round();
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
  final lines = <Line>[];
  for (final c in candidates) {
    final cand = Line(c.$2 * pi / 180, (c.$3 - diag).toDouble(), c.$1);
    var near = false;
    for (final l in lines) {
      var dTheta = (cand.theta - l.theta).abs();
      var rhoB = l.rho;
      if (dTheta > pi / 2) {
        dTheta = pi - dTheta;
        rhoB = -rhoB;
      }
      if (dTheta < 6 * pi / 180 && (cand.rho - rhoB).abs() < 14) {
        near = true;
        break;
      }
    }
    if (!near) lines.add(cand);
    if (lines.length >= keep) break;
  }
  return lines;
}

Pt? intersect(Line a, Line b) {
  final det = a.nx * b.ny - a.ny * b.nx;
  if (det.abs() < 1e-6) return null;
  return ((a.rho * b.ny - a.ny * b.rho) / det, (a.nx * b.rho - a.rho * b.nx) / det);
}

double _angleBetween(Line a, Line b) {
  var d = (a.theta - b.theta).abs();
  if (d > pi / 2) d = pi - d;
  return d;
}

bool _convex(List<Pt> q) {
  var sign = 0;
  for (var i = 0; i < 4; i++) {
    final a = q[i], b = q[(i + 1) % 4], c = q[(i + 2) % 4];
    final cross = (b.$1 - a.$1) * (c.$2 - b.$2) - (b.$2 - a.$2) * (c.$1 - b.$1);
    final s = cross > 0 ? 1 : -1;
    if (sign == 0) {
      sign = s;
    } else if (s != sign) {
      return false;
    }
  }
  return true;
}

class PageQuad {
  PageQuad(this.corners, this.score, this.support, this.minSide);
  final List<Pt> corners; // tl, tr, br, bl
  final double score;
  final double support;
  final double minSide;
}

/// How well an edge runs along each side of [q]: the share of sample points
/// with a gradient that is strong and perpendicular to the side. Points outside
/// the picture do not count either way.
(double, double) _support(Edges e, List<Pt> q) {
  var sum = 0.0, minSide = 1.0, sides = 0;
  for (var s = 0; s < 4; s++) {
    final a = q[s], b = q[(s + 1) % 4];
    final len = dist(a, b);
    final dx = (b.$1 - a.$1) / len, dy = (b.$2 - a.$2) / len;
    final nx = -dy, ny = dx;
    final steps = max(1, (len / 3).floor());
    var ok = 0, seen = 0;
    for (var k = 0; k <= steps; k++) {
      final x = a.$1 + dx * len * k / steps, y = a.$2 + dy * len * k / steps;
      if (x < 2 || y < 2 || x > e.w - 3 || y > e.h - 3) continue;
      seen++;
      var good = false;
      for (var off = -2; off <= 2 && !good; off++) {
        final px = (x + nx * off).round(), py = (y + ny * off).round();
        final i = py * e.w + px;
        final gxv = e.gx[i], gyv = e.gy[i];
        final m = gxv.abs() + gyv.abs();
        if (m < e.low) continue;
        final norm = sqrt((gxv * gxv + gyv * gyv).toDouble());
        final align = (gxv * nx + gyv * ny).abs() / norm;
        if (align > 0.85) good = true;
      }
      if (good) ok++;
    }
    if (seen < 8) continue; // a side outside the picture says nothing
    final frac = ok / seen;
    sum += frac;
    sides++;
    if (frac < minSide) minSide = frac;
  }
  if (sides == 0) return (0, 0);
  return (sum / sides, minSide);
}

/// The best page-shaped quadrilateral that four of the lines make.
PageQuad? bestQuad(Edges e, List<Line> lines) {
  final imageArea = (e.w * e.h).toDouble();
  PageQuad? best;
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
            if (_angleBetween(a1, a2) > 38 * pi / 180) continue;
            if (_angleBetween(b1, b2) > 38 * pi / 180) continue;
            // The two directions must differ a lot: sides of a page meet near
            // right angles, even in perspective.
            final da = (a1.theta + a2.theta) / 2, db = (b1.theta + b2.theta) / 2;
            var between = (da - db).abs();
            if (between > pi / 2) between = pi - between;
            if (between < 48 * pi / 180) continue;
            final p00 = intersect(a1, b1), p01 = intersect(a1, b2);
            final p11 = intersect(a2, b2), p10 = intersect(a2, b1);
            if (p00 == null || p01 == null || p11 == null || p10 == null) continue;
            final q = [p00, p01, p11, p10];
            if (!_convex(q)) continue;
            final area = polygonArea(q);
            if (area < imageArea * 0.12 || area > imageArea * 1.25) continue;
            var outside = false;
            for (final p in q) {
              if (p.$1 < -0.12 * e.w || p.$1 > 1.12 * e.w || p.$2 < -0.12 * e.h || p.$2 > 1.12 * e.h) {
                outside = true;
              }
            }
            if (outside) continue;
            final ordered = orderCorners(q);
            final (support, minSide) = _support(e, ordered);
            final score = (0.6 * support + 0.4 * minSide) * pow(area / imageArea, 0.35);
            if (best == null || score > best.score) {
              best = PageQuad(ordered, score, support, minSide);
            }
          }
        }
      }
    }
  }
  return best;
}

// ------------------------------------------------------- the region cue

int _otsu(Gray g) {
  final hist = Int32List(256);
  for (final v in g.p) {
    hist[v]++;
  }
  final total = g.p.length;
  var sumAll = 0.0;
  for (var i = 0; i < 256; i++) {
    sumAll += i * hist[i];
  }
  var wB = 0, best = 0;
  var sumB = 0.0, maxVar = -1.0;
  for (var t = 0; t < 256; t++) {
    wB += hist[t];
    if (wB == 0) continue;
    final wF = total - wB;
    if (wF == 0) break;
    sumB += t * hist[t];
    final mB = sumB / wB, mF = (sumAll - sumB) / wF;
    final v = wB.toDouble() * wF * (mB - mF) * (mB - mF);
    if (v > maxVar) {
      maxVar = v;
      best = t;
    }
  }
  return best;
}

/// The largest connected region of [mask] (4-neighbours), as the pixel indexes
/// of its boundary; null if it is too small or too big to be a page.
List<int>? _largestRegionBoundary(Uint8List mask, int w, int h, double minShare, double maxShare) {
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
  if (bestLabel == 0 || bestSize < w * h * minShare || bestSize > w * h * maxShare) return null;
  final boundary = <int>[];
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = y * w + x;
      if (label[i] != bestLabel) continue;
      if (x == 0 || y == 0 || x == w - 1 || y == h - 1 || label[i - 1] != bestLabel || label[i + 1] != bestLabel || label[i - w] != bestLabel || label[i + w] != bestLabel) {
        boundary.add(i);
      }
    }
  }
  return boundary;
}

List<Pt> _convexHull(List<Pt> pts) {
  final p = [...pts]..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
  double cross(Pt o, Pt a, Pt b) => (a.$1 - o.$1) * (b.$2 - o.$2) - (a.$2 - o.$2) * (b.$1 - o.$1);
  final lower = <Pt>[];
  for (final q in p) {
    while (lower.length >= 2 && cross(lower[lower.length - 2], lower.last, q) <= 0) {
      lower.removeLast();
    }
    lower.add(q);
  }
  final upper = <Pt>[];
  for (final q in p.reversed) {
    while (upper.length >= 2 && cross(upper[upper.length - 2], upper.last, q) <= 0) {
      upper.removeLast();
    }
    upper.add(q);
  }
  lower.removeLast();
  upper.removeLast();
  return [...lower, ...upper];
}

/// Keeps the [limit] hull vertices that matter most: repeatedly drops the vertex
/// whose removal loses the least area.
List<Pt> _simplify(List<Pt> poly, int limit) {
  final pts = [...poly];
  while (pts.length > limit) {
    var bestIdx = 0;
    var bestLoss = double.infinity;
    for (var i = 0; i < pts.length; i++) {
      final a = pts[(i + pts.length - 1) % pts.length], b = pts[i], c = pts[(i + 1) % pts.length];
      final loss = ((b.$1 - a.$1) * (c.$2 - a.$2) - (c.$1 - a.$1) * (b.$2 - a.$2)).abs();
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

/// The page as the largest bright (or dark) region of the picture.
PageQuad? regionQuad(Gray blur, Edges e) {
  final t = _otsu(blur);
  final imageArea = (blur.w * blur.h).toDouble();
  PageQuad? best;
  for (final bright in const [true, false]) {
    final mask = Uint8List(blur.w * blur.h);
    for (var i = 0; i < mask.length; i++) {
      mask[i] = (bright ? blur.p[i] > t : blur.p[i] <= t) ? 1 : 0;
    }
    final boundary = _largestRegionBoundary(mask, blur.w, blur.h, 0.12, 0.96);
    if (boundary == null) continue;
    final pts = [for (final i in boundary) ((i % blur.w).toDouble(), (i ~/ blur.w).toDouble())];
    final hull = _convexHull(pts);
    if (hull.length < 4) continue;
    final quad = orderCorners(_bestFourOfHull(hull));
    final area = polygonArea(quad);
    if (area < imageArea * 0.12) continue;
    if (area / polygonArea(hull) < 0.88) continue;
    final (support, minSide) = _support(e, quad);
    final score = (0.6 * support + 0.4 * minSide) * pow(area / imageArea, 0.35);
    if (best == null || score > best.score) best = PageQuad(quad, score, support, minSide);
  }
  return best;
}

// ---------------------------------------------------------- the whole finder

class Detection {
  Detection(this.quad, this.support, this.minSide, this.method, this.ms);
  final List<Pt> quad; // in the coordinates of the picture that was given
  final double support;
  final double minSide;
  final String method;
  final Map<String, int> ms;

  /// The rule that decides whether the finder believes what it found. Fixed
  /// before the comparison, not tuned to it.
  bool get confident => support >= 0.55 && minSide >= 0.30;
}

/// Finds the page in a small picture (longest side about 640 px).
Detection? detectPage(Uint8List rgba, int w, int h) {
  final sw = Stopwatch()..start();
  final ms = <String, int>{};
  final gray = rgbaToGray(rgba, w, h);
  final blur = gaussian5(gray);
  ms['gray+blur'] = sw.elapsedMicroseconds;
  sw.reset();
  final edges = canny(blur);
  ms['canny'] = sw.elapsedMicroseconds;
  sw.reset();
  final lines = houghLines(edges);
  ms['hough'] = sw.elapsedMicroseconds;
  sw.reset();
  final hq = bestQuad(edges, lines);
  ms['quad'] = sw.elapsedMicroseconds;
  sw.reset();
  final rq = regionQuad(blur, edges);
  ms['region'] = sw.elapsedMicroseconds;
  PageQuad? q = hq;
  var method = 'hough';
  if (rq != null && (q == null || rq.score > q.score)) {
    q = rq;
    method = 'region';
  }
  if (q == null) return null;
  return Detection(q.corners, q.support, q.minSide, method, ms);
}

// ------------------------------------------------------- perspective warping

/// Homography H (3x3, row-major) with H * from[i] = to[i].
Float64List homography(List<Pt> from, List<Pt> to) {
  final a = List.generate(8, (_) => List<double>.filled(9, 0));
  for (var i = 0; i < 4; i++) {
    final x = from[i].$1, y = from[i].$2, u = to[i].$1, v = to[i].$2;
    a[2 * i] = [x, y, 1, 0, 0, 0, -u * x, -u * y, u];
    a[2 * i + 1] = [0, 0, 0, x, y, 1, -v * x, -v * y, v];
  }
  for (var c = 0; c < 8; c++) {
    var p = c;
    for (var r = c + 1; r < 8; r++) {
      if (a[r][c].abs() > a[p][c].abs()) p = r;
    }
    final t = a[c];
    a[c] = a[p];
    a[p] = t;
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

/// The size a straightened page should have: the page's own proportions, with
/// its longest side [longSide] pixels but never more than the photo holds.
(int, int) outputSize(List<Pt> q, {int longSide = 3508}) {
  final w = max(dist(q[0], q[1]), dist(q[3], q[2]));
  final h = max(dist(q[0], q[3]), dist(q[1], q[2]));
  final s = min(longSide / max(w, h), 1.0);
  return ((w * s).round(), (h * s).round());
}

/// Straightens the page: for each pixel of the output, looks up the photo.
/// [rgba] is the photo; the result is RGB, 3 bytes a pixel.
Uint8List warpRgb(Uint8List rgba, int sw, int sh, List<Pt> quad, int ow, int oh) {
  final hm = homography([(0, 0), (ow - 1.0, 0), (ow - 1.0, oh - 1.0), (0, oh - 1.0)], quad);
  final out = Uint8List(ow * oh * 3);
  var o = 0;
  final h0 = hm[0], h1 = hm[1], h2 = hm[2], h3 = hm[3], h4 = hm[4], h5 = hm[5], h6 = hm[6], h7 = hm[7];
  for (var y = 0; y < oh; y++) {
    var xn = h1 * y + h2, yn = h4 * y + h5, wn = h7 * y + 1;
    for (var x = 0; x < ow; x++) {
      final inv = 1 / wn;
      final fx = xn * inv, fy = yn * inv;
      if (fx < 0 || fy < 0 || fx >= sw - 1 || fy >= sh - 1) {
        out[o++] = 255;
        out[o++] = 255;
        out[o++] = 255;
      } else {
        final x0 = fx.toInt(), y0 = fy.toInt();
        final ax = fx - x0, ay = fy - y0;
        final i = (y0 * sw + x0) * 4;
        final j = i + sw * 4;
        final w00 = (1 - ax) * (1 - ay), w10 = ax * (1 - ay), w01 = (1 - ax) * ay, w11 = ax * ay;
        out[o++] = (rgba[i] * w00 + rgba[i + 4] * w10 + rgba[j] * w01 + rgba[j + 4] * w11 + 0.5).toInt();
        out[o++] = (rgba[i + 1] * w00 + rgba[i + 5] * w10 + rgba[j + 1] * w01 + rgba[j + 5] * w11 + 0.5).toInt();
        out[o++] = (rgba[i + 2] * w00 + rgba[i + 6] * w10 + rgba[j + 2] * w01 + rgba[j + 6] * w11 + 0.5).toInt();
      }
      xn += h0;
      yn += h3;
      wn += h6;
    }
  }
  return out;
}

// ------------------------------------------------------------------ filters

Uint8List rgbToGray(Uint8List rgb, int w, int h) {
  final g = Uint8List(w * h);
  for (var i = 0, j = 0; i < w * h; i++, j += 3) {
    g[i] = (rgb[j] * 77 + rgb[j + 1] * 150 + rgb[j + 2] * 29) >> 8;
  }
  return g;
}

/// Black and white: a pixel is ink if it is clearly darker than the average of
/// its surroundings (a window of 2*[radius]+1), which survives shadows and
/// uneven light where one global threshold does not.
Uint8List blackAndWhite(Uint8List gray, int w, int h, {int radius = 40, double ratio = 0.88}) {
  final iw = w + 1;
  final integral = Int32List(iw * (h + 1));
  for (var y = 0; y < h; y++) {
    var row = 0;
    for (var x = 0; x < w; x++) {
      row += gray[y * w + x];
      integral[(y + 1) * iw + x + 1] = integral[y * iw + x + 1] + row;
    }
  }
  final out = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    final y0 = max(0, y - radius), y1 = min(h, y + radius + 1);
    for (var x = 0; x < w; x++) {
      final x0 = max(0, x - radius), x1 = min(w, x + radius + 1);
      final sum = integral[y1 * iw + x1] - integral[y0 * iw + x1] - integral[y1 * iw + x0] + integral[y0 * iw + x0];
      final mean = sum / ((x1 - x0) * (y1 - y0));
      out[y * w + x] = gray[y * w + x] < mean * ratio ? 0 : 255;
    }
  }
  return out;
}

/// "Magic colour" candidate: divides out the light (a blurred, shrunken copy of
/// the picture) so the paper comes out white and the shadows go.
Uint8List evenLight(Uint8List rgb, int w, int h) {
  const f = 8;
  final sw = w ~/ f, sh = h ~/ f;
  final small = Gray(sw, sh);
  for (var y = 0; y < sh; y++) {
    for (var x = 0; x < sw; x++) {
      var s = 0;
      for (var dy = 0; dy < f; dy++) {
        for (var dx = 0; dx < f; dx++) {
          final i = ((y * f + dy) * w + x * f + dx) * 3;
          s += (rgb[i] * 77 + rgb[i + 1] * 150 + rgb[i + 2] * 29) >> 8;
        }
      }
      small.p[y * sw + x] = s ~/ (f * f);
    }
  }
  // The paper is the light part: a local maximum over the window, then smoothed.
  final bg = Gray(sw, sh);
  const r = 5;
  for (var y = 0; y < sh; y++) {
    for (var x = 0; x < sw; x++) {
      var m = 0;
      for (var dy = -r; dy <= r; dy++) {
        final yy = y + dy;
        if (yy < 0 || yy >= sh) continue;
        for (var dx = -r; dx <= r; dx++) {
          final xx = x + dx;
          if (xx < 0 || xx >= sw) continue;
          final v = small.p[yy * sw + xx];
          if (v > m) m = v;
        }
      }
      bg.p[y * sw + x] = m;
    }
  }
  final smooth = gaussian5(gaussian5(bg));
  final out = Uint8List(w * h * 3);
  for (var y = 0; y < h; y++) {
    final fy = min(sh - 1.001, max(0.0, (y + 0.5) / f - 0.5));
    final y0 = fy.toInt();
    final ay = fy - y0;
    for (var x = 0; x < w; x++) {
      final fx = min(sw - 1.001, max(0.0, (x + 0.5) / f - 0.5));
      final x0 = fx.toInt();
      final ax = fx - x0;
      final b = smooth.p[y0 * sw + x0] * (1 - ax) * (1 - ay) +
          smooth.p[y0 * sw + x0 + 1] * ax * (1 - ay) +
          smooth.p[(y0 + 1) * sw + x0] * (1 - ax) * ay +
          smooth.p[(y0 + 1) * sw + x0 + 1] * ax * ay;
      final gain = 255 / (b < 40 ? 40 : b);
      final i = (y * w + x) * 3;
      final r0 = rgb[i] * gain, g0 = rgb[i + 1] * gain, b0 = rgb[i + 2] * gain;
      out[i] = r0 > 255 ? 255 : r0.toInt();
      out[i + 1] = g0 > 255 ? 255 : g0.toInt();
      out[i + 2] = b0 > 255 ? 255 : b0.toInt();
    }
  }
  return out;
}
