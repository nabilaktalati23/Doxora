// Spike S1 (roadmap Phase 4): page detection, perspective correction and JPEG
// encoding with OpenCV (opencv_dart), measured on synthetic pages whose four
// corners are known. Throwaway code: it decides a library, it ships nothing.
import 'dart:math';
import 'dart:typed_data';

import 'package:opencv_dart/opencv_dart.dart' as cv;

/// Four corners, ordered top-left, top-right, bottom-right, bottom-left.
typedef Quad = List<(double, double)>;

List<(double, double)> orderCorners(List<(double, double)> p) {
  // Top-left has the smallest x+y, bottom-right the largest; top-right has the
  // smallest y-x, bottom-left the largest.
  final bySum = [...p]..sort((a, b) => (a.$1 + a.$2).compareTo(b.$1 + b.$2));
  final byDiff = [...p]..sort((a, b) => (a.$2 - a.$1).compareTo(b.$2 - b.$1));
  return [bySum.first, byDiff.first, bySum.last, byDiff.last];
}

class Detection {
  Detection(this.quad, this.method, this.areaRatio);
  final Quad quad; // in the coordinates of the image that was given
  final String method;
  final double areaRatio;
}

/// Finds the page: the biggest convex four-sided outline. Two cues are tried,
/// edges (Canny) and brightness (Otsu); the larger believable quadrilateral
/// wins. [work] is the longest side of the picture that is analysed.
Detection? detectPage(cv.Mat bgr, {int work = 640}) {
  final scale = work / max(bgr.cols, bgr.rows);
  final w = (bgr.cols * scale).round();
  final h = (bgr.rows * scale).round();
  final small = cv.resize(bgr, (w, h), interpolation: cv.INTER_AREA);
  final gray = cv.cvtColor(small, cv.COLOR_BGR2GRAY);
  final blur = cv.gaussianBlur(gray, (5, 5), 0);
  final imageArea = (w * h).toDouble();

  Detection? best;
  void consider(cv.Mat mask, String method) {
    final (contours, _) = cv.findContours(
      mask,
      cv.RETR_LIST,
      cv.CHAIN_APPROX_SIMPLE,
    );
    for (var i = 0; i < contours.length; i++) {
      final c = contours[i];
      final area = cv.contourArea(c);
      if (area < imageArea * 0.12) continue;
      final peri = cv.arcLength(c, true);
      Quad? quad;
      var tag = method;
      for (final eps in const [0.02, 0.03, 0.04]) {
        final approx = cv.approxPolyDP(c, eps * peri, true);
        if (approx.length == 4) {
          final pts = approx.toList();
          quad = [for (final p in pts) (p.x.toDouble(), p.y.toDouble())];
          break;
        }
      }
      if (quad == null) {
        // No clean four corners: take the tightest turned rectangle around it.
        final rect = cv.minAreaRect(c);
        final box = cv.boxPoints(rect).toList();
        quad = [for (final p in box) (p.x.toDouble(), p.y.toDouble())];
        tag = '$method+rect';
      }
      final ordered = orderCorners(quad);
      final qArea = _polyArea(ordered);
      if (qArea < imageArea * 0.12) continue;
      // Prefer a clean quadrilateral over a fallback rectangle of similar size.
      final score = qArea * (tag.endsWith('+rect') ? 0.9 : 1.0);
      if (best == null || score > best!.areaRatio * imageArea) {
        best = Detection(ordered, tag, qArea / imageArea);
      }
    }
  }

  // Cue 1: edges.
  final mean = cv.mean(blur).val1;
  final edges = cv.canny(blur, 0.66 * mean, 1.33 * mean);
  final k3 = cv.getStructuringElement(cv.MORPH_RECT, (3, 3));
  final dil = cv.dilate(edges, k3);
  consider(dil, 'canny');

  // Cue 2: the page is lighter than what is under it.
  final (_, otsu) = cv.threshold(
    blur,
    0,
    255,
    cv.THRESH_BINARY | cv.THRESH_OTSU,
  );
  final k9 = cv.getStructuringElement(cv.MORPH_RECT, (9, 9));
  final closed = cv.morphologyEx(otsu, cv.MORPH_CLOSE, k9);
  consider(closed, 'otsu');

  for (final m in [small, gray, blur, edges, k3, dil, otsu, k9, closed]) {
    m.dispose();
  }
  final b = best;
  if (b == null) return null;
  final inv = 1 / scale;
  return Detection([for (final p in b.quad) (p.$1 * inv, p.$2 * inv)], b.method, b.areaRatio);
}

double _polyArea(Quad q) {
  var s = 0.0;
  for (var i = 0; i < q.length; i++) {
    final a = q[i];
    final b = q[(i + 1) % q.length];
    s += a.$1 * b.$2 - b.$1 * a.$2;
  }
  return s.abs() / 2;
}

double _dist((double, double) a, (double, double) b) =>
    sqrt(pow(a.$1 - b.$1, 2) + pow(a.$2 - b.$2, 2));

/// Output size that keeps the paper's own proportions.
(int, int) outputSize(Quad q, {int longSide = 3508}) {
  final w = max(_dist(q[0], q[1]), _dist(q[3], q[2]));
  final h = max(_dist(q[0], q[3]), _dist(q[1], q[2]));
  final s = longSide / max(w, h);
  return ((w * s).round(), (h * s).round());
}

/// Straightens the page (the perspective correction).
cv.Mat rectify(cv.Mat src, Quad q, (int, int) size) {
  final from = cv.VecPoint2f.fromList([
    for (final p in q) cv.Point2f(p.$1, p.$2),
  ]);
  final to = cv.VecPoint2f.fromList([
    cv.Point2f(0, 0),
    cv.Point2f(size.$1 - 1.0, 0),
    cv.Point2f(size.$1 - 1.0, size.$2 - 1.0),
    cv.Point2f(0, size.$2 - 1.0),
  ]);
  final m = cv.getPerspectiveTransform2f(from, to);
  final out = cv.warpPerspective(
    src,
    m,
    size,
    flags: cv.INTER_LINEAR,
    borderMode: cv.BORDER_REPLICATE,
  );
  m.dispose();
  return out;
}

Uint8List encodeJpeg(cv.Mat m, {int quality = 90}) {
  final (_, bytes) = cv.imencode(
    '.jpg',
    m,
    params: cv.VecI32.fromList([cv.IMWRITE_JPEG_QUALITY, quality]),
  );
  return bytes;
}

// ---------------------------------------------------------------- the scenes

enum Level { easy, medium, hard, clutter }

class Scene {
  Scene(this.image, this.truth, this.paper);
  final cv.Mat image;
  final Quad truth;
  final cv.Mat paper; // the flat page, to judge the straightening against
}

cv.Mat makePaper(Random r, {int w = 840, int h = 1188, int tone = 240}) {
  final p = cv.Mat.fromScalar(
    h,
    w,
    cv.MatType.CV_8UC3,
    cv.Scalar(tone.toDouble(), tone.toDouble(), tone.toDouble() - 3, 0),
  );
  final ink = cv.Scalar(40, 40, 40, 0);
  cv.putText(p, 'INVOICE 2026-1207', cv.Point(60, 110), cv.FONT_HERSHEY_SIMPLEX, 1.6, ink, thickness: 3);
  for (var y = 190; y < h - 160; y += 34) {
    final len = 380 + r.nextInt(360);
    cv.line(p, cv.Point(60, y), cv.Point(60 + len, y), ink, thickness: 2);
    if (r.nextInt(5) == 0) {
      cv.rectangle(p, cv.Rect(60, y + 6, 150, 70), cv.Scalar(150, 120, 90, 0), thickness: -1);
      y += 70;
    }
  }
  cv.rectangle(p, cv.Rect(0, 0, w, h), cv.Scalar(200, 200, 200, 0), thickness: 3);
  return p;
}

Scene makeScene(int w, int h, Level level, int seed, {double noise = 6}) {
  final r = Random(seed);
  final bgTone = switch (level) {
    Level.easy => 35 + r.nextInt(30),
    Level.medium => 120 + r.nextInt(40),
    Level.hard => 195 + r.nextInt(15),
    Level.clutter => 150 + r.nextInt(40),
  };
  final paperTone = switch (level) {
    Level.easy => 245,
    Level.medium => 238,
    Level.hard => 238,
    Level.clutter => 232,
  };
  final bg = cv.Mat.fromScalar(
    h,
    w,
    cv.MatType.CV_8UC3,
    cv.Scalar(bgTone * 0.8, bgTone * 0.9, bgTone.toDouble(), 0),
  );
  // A wood-like grain, stronger in the busy scenes.
  final grain = level == Level.clutter ? 90 : 25;
  for (var i = 0; i < grain; i++) {
    final y = r.nextInt(h);
    final d = r.nextInt(40) - 20;
    cv.line(
      bg,
      cv.Point(0, y),
      cv.Point(w, y + r.nextInt(30) - 15),
      cv.Scalar(
        (bgTone + d) * 0.8,
        (bgTone + d) * 0.9,
        (bgTone + d).toDouble(),
        0,
      ),
      thickness: 2 + r.nextInt(8),
    );
  }

  // The page: portrait, turned a little, its corners moved to make perspective.
  final ph = h * (0.72 + r.nextDouble() * 0.16);
  final pw = ph / 1.414;
  final cx = w / 2 + (r.nextDouble() - 0.5) * w * 0.10;
  final cy = h / 2 + (r.nextDouble() - 0.5) * h * 0.08;
  final turn = (r.nextDouble() - 0.5) * 2 * 0.40; // about +-23 degrees
  final base = <(double, double)>[
    (-pw / 2, -ph / 2),
    (pw / 2, -ph / 2),
    (pw / 2, ph / 2),
    (-pw / 2, ph / 2),
  ];
  final skew = min(w, h) * 0.045;
  final quad = <(double, double)>[
    for (final p in base)
      (
        cx + p.$1 * cos(turn) - p.$2 * sin(turn) + (r.nextDouble() - 0.5) * 2 * skew,
        cy + p.$1 * sin(turn) + p.$2 * cos(turn) + (r.nextDouble() - 0.5) * 2 * skew,
      ),
  ];

  final paper = makePaper(r, tone: paperTone);
  final pFrom = cv.VecPoint2f.fromList([
    cv.Point2f(0, 0),
    cv.Point2f(paper.cols - 1.0, 0),
    cv.Point2f(paper.cols - 1.0, paper.rows - 1.0),
    cv.Point2f(0, paper.rows - 1.0),
  ]);
  final pTo = cv.VecPoint2f.fromList([
    for (final p in quad) cv.Point2f(p.$1, p.$2),
  ]);
  final m = cv.getPerspectiveTransform2f(pFrom, pTo);
  final warped = cv.warpPerspective(paper, m, (w, h), flags: cv.INTER_LINEAR);
  final whole = cv.Mat.fromScalar(paper.rows, paper.cols, cv.MatType.CV_8UC1, cv.Scalar(255, 0, 0, 0));
  final mask = cv.warpPerspective(whole, m, (w, h), flags: cv.INTER_NEAREST);
  cv.copyTo(warped, bg, mask: mask);

  if (level == Level.clutter) {
    // Something dark and boxy next to the page, and a pen across it.
    final x = r.nextBool() ? 0 : (w * 0.86).round();
    cv.rectangle(bg, cv.Rect(x, (h * 0.2).round(), (w * 0.14).round(), (h * 0.5).round()), cv.Scalar(60, 50, 45, 0), thickness: -1);
    cv.line(bg, cv.Point((w * 0.3).round(), (h * 0.05).round()), cv.Point((w * 0.7).round(), (h * 0.95).round()), cv.Scalar(30, 90, 200, 0), thickness: 9);
  }
  if (level == Level.hard || level == Level.clutter) {
    // A shadow across a corner of the page.
    final over = bg.clone();
    final sx = (w * 0.45).round();
    cv.fillPoly(
      over,
      cv.VecVecPoint.fromList([
        [
          cv.Point(sx, 0),
          cv.Point(w, 0),
          cv.Point(w, (h * 0.55).round()),
          cv.Point((sx * 0.8).round(), (h * 0.35).round()),
        ],
      ]),
      cv.Scalar(0, 0, 0, 0),
    );
    final shaded = cv.addWeighted(bg, 0.72, over, 0.28, 0);
    shaded.copyTo(bg);
    over.dispose();
    shaded.dispose();
  }

  // Sensor noise and a little softness, as a camera gives.
  final n = cv.Mat.fromScalar(h, w, cv.MatType.CV_8UC3, cv.Scalar(128, 128, 128, 0));
  cv.randn(n, cv.Scalar(128, 128, 128, 0), cv.Scalar(noise, noise, noise, 0));
  final noisy = cv.addWeighted(bg, 1, n, 1, -128);
  final soft = cv.gaussianBlur(noisy, (3, 3), 0);

  for (final x in [bg, warped, whole, mask, n, noisy, m, pFrom, pTo]) {
    (x as dynamic).dispose();
  }
  return Scene(soft, orderCorners(quad), paper);
}

/// Overlap of two quads, 0 to 1.
double iou(Quad a, Quad b, int w, int h) {
  cv.Mat draw(Quad q) {
    final m = cv.Mat.zeros(h, w, cv.MatType.CV_8UC1);
    cv.fillPoly(
      m,
      cv.VecVecPoint.fromList([
        [for (final p in q) cv.Point(p.$1.round(), p.$2.round())],
      ]),
      cv.Scalar(255, 0, 0, 0),
    );
    return m;
  }

  final ma = draw(a);
  final mb = draw(b);
  final inter = cv.bitwiseAND(ma, mb);
  final union = cv.bitwiseOR(ma, mb);
  final i = cv.countNonZero(inter);
  final u = cv.countNonZero(union);
  for (final m in [ma, mb, inter, union]) {
    m.dispose();
  }
  return u == 0 ? 0 : i / u;
}

double cornerError(Quad a, Quad b, int w, int h) {
  var s = 0.0;
  for (var i = 0; i < 4; i++) {
    s += _dist(a[i], b[i]);
  }
  return (s / 4) / sqrt(w * w + h * h);
}

/// Mean absolute difference (0 to 255) between the straightened page and the
/// original flat page, both at the page's own size.
double flatnessError(cv.Mat scene, Quad q, cv.Mat paper) {
  final size = (paper.cols, paper.rows);
  final flat = rectify(scene, q, size);
  final diff = cv.absDiff(flat, paper);
  final mean = cv.mean(diff);
  final v = (mean.val1 + mean.val2 + mean.val3) / 3;
  flat.dispose();
  diff.dispose();
  return v;
}
