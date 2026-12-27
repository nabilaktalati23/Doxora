// Pictures of pages with known corners, drawn in plain Dart: no assets and no
// graphics engine, so every test sees the same pixels. The page is a sheet with
// printed lines, laid on a table, optionally turned, in perspective, in shadow,
// in low light, next to a second page, or not there at all.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/core/image/dart/perspective.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_frame.dart';

class SceneSpec {
  const SceneSpec({
    this.bg = 60,
    this.paper = 244,
    this.aspect = 1.414,
    this.turn = 0.25,
    this.skew = 0.03,
    this.shadow = false,
    this.clutter = false,
    this.light = 0.0,
    this.dark = 0.0,
    this.noise = 5,
    this.tight = false,
    this.second = false,
    this.noPage = false,
    this.objects = false,
    this.grain = 25,
    this.fill = 0.78,
  });

  final int bg;
  final int paper;
  final double aspect; // page height over width
  final double turn; // largest rotation, radians
  final double skew; // corner jitter as a share of the short side
  final bool shadow;
  final bool clutter;
  final double light;
  final double dark;
  final double noise;
  final bool tight;
  final bool second;
  final bool noPage;
  final bool objects;
  final int grain;
  final double fill;
}

class Scene {
  Scene(this.frame, this.truth);
  final ImageFrame frame;

  /// The page's corners as fractions of the frame; null when there is no page.
  final Quad? truth;
}

const _paperW = 840.0;

int _hash(int a, int b) {
  var h = (a * 73856093) ^ (b * 19349663);
  h = (h ^ (h >> 13)) * 0x5bd1e995;
  return (h ^ (h >> 15)) & 0x7fffffff;
}

/// Where the printed bars of a page are, in its own flat coordinates: rows of
/// words, a header, two picture blocks.
bool _isInk(double u, double v, double pw, double ph, int seed) {
  final top = pw * 0.2;
  if (v < pw * 0.14 && v > pw * 0.07 && u > pw * 0.07 && u < pw * 0.6) {
    return (u * 0.2).floor() % 3 != 2; // a heading made of blocks
  }
  if (v < top || v > ph - pw * 0.18) return false;
  final pitch = pw * 0.04;
  final row = ((v - top) / pitch).floor();
  final inRow = (v - top) - row * pitch;
  if (inRow > pw * 0.011) return false;
  if (u < pw * 0.07) return false;
  final end = pw * (0.62 + (_hash(row, seed) % 100) / 100 * 0.28);
  if (u > end) return false;
  // Words and gaps, from a hash of the row.
  var x = pw * 0.07;
  var i = 0;
  while (x < end) {
    final w = pw * (0.03 + (_hash(row * 31 + i, seed) % 100) / 100 * 0.085);
    if (u >= x && u < x + w) return true;
    x += w + pw * 0.017;
    i++;
  }
  return false;
}

Quad _place(
  math.Random r,
  SceneSpec s, {
  double scale = 1,
  double dx = 0,
  double dy = 0,
  double? aspect,
  required int w,
  required int h,
}) {
  final asp = aspect ?? s.aspect;
  var ph = h * s.fill * scale;
  var pw = ph / asp;
  if (pw > w * 0.92 * scale) {
    pw = w * 0.92 * scale;
    ph = pw * asp;
  }
  final cx = w / 2 + dx + (r.nextDouble() - 0.5) * w * 0.06;
  final cy = h / 2 + dy + (r.nextDouble() - 0.5) * h * 0.05;
  final turn = (r.nextDouble() - 0.5) * 2 * s.turn;
  final base = <Pt>[
    (-pw / 2, -ph / 2),
    (pw / 2, -ph / 2),
    (pw / 2, ph / 2),
    (-pw / 2, ph / 2),
  ];
  final skew = math.min(w, h) * s.skew;
  return Quad.fromPoints([
    for (final p in base)
      (
        (cx +
                p.$1 * math.cos(turn) -
                p.$2 * math.sin(turn) +
                (r.nextDouble() - 0.5) * 2 * skew) /
            w,
        (cy +
                p.$1 * math.sin(turn) +
                p.$2 * math.cos(turn) +
                (r.nextDouble() - 0.5) * 2 * skew) /
            h,
      ),
  ]);
}

/// A table's grain: stripes of slightly different brightness.
int _table(int y, int bg, int seed, int grain, int h) {
  var v = bg;
  for (var i = 0; i < grain; i++) {
    final yy = _hash(i, seed) % h;
    final half = 1 + _hash(i, seed + 1) % math.max(2, h ~/ 70);
    if ((y - yy).abs() <= half) {
      v = bg + (_hash(i, seed + 2) % 46) - 23;
    }
  }
  return v.clamp(0, 255);
}

Scene makeScene(
  SceneSpec s, {
  int w = 480,
  int h = 640,
  int seed = 1,

  /// Seeds the sensor noise alone, so the same page can be drawn again with
  /// different noise (a camera held still).
  int? noiseSeed,

  /// Moves the picture by a fraction of a pixel (a hand that trembles).
  double offsetX = 0,
  double offsetY = 0,
}) {
  final r = math.Random(seed);
  Quad? truth;
  final pages = <(Quad, int)>[]; // quad, paper brightness
  if (!s.noPage) {
    if (s.second) {
      pages.add((
        _place(
          r,
          s,
          scale: 0.38,
          dx: w * 0.365,
          dy: h * 0.27,
          aspect: 1.414,
          w: w,
          h: h,
        ),
        s.paper,
      ));
      truth = _place(
        r,
        s,
        scale: 0.86,
        dx: -w * 0.13,
        dy: -h * 0.05,
        w: w,
        h: h,
      );
    } else if (s.tight) {
      final mx = 0.012 + r.nextDouble() * 0.02,
          my = 0.01 + r.nextDouble() * 0.015;
      truth = Quad((mx, my), (1 - mx, my), (1 - mx, 1 - my), (mx, 1 - my));
    } else {
      truth = _place(r, s, w: w, h: h);
    }
    pages.add((truth, s.paper));
  }

  // One inverse perspective per page: picture pixel to flat page coordinates.
  final ph = _paperW * s.aspect;
  final flat = <Pt>[(0, 0), (_paperW, 0), (_paperW, ph), (0, ph)];
  final inverse = [
    for (final (q, _) in pages) solveHomography(q.inPixels(w, h), flat),
  ];
  final shadowPath = s.shadow
      ? [
          (w * 0.45, 0.0),
          (w * 1.0, 0.0),
          (w * 1.0, h * 0.55),
          (w * 0.36, h * 0.35),
        ]
      : null;
  final lightDir = r.nextDouble() * 2 * math.pi;
  final noiseRandom = math.Random(noiseSeed ?? seed + 99);

  final out = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    final table = _table(y, s.bg, seed, s.grain, h);
    for (var x = 0; x < w; x++) {
      var v = table.toDouble();
      var onPage = false;
      for (var p = 0; p < pages.length; p++) {
        final (u, vv) = applyHomography(
          inverse[p],
          x + 0.5 - offsetX,
          y + 0.5 - offsetY,
        );
        if (u >= 0 && u < _paperW && vv >= 0 && vv < ph) {
          onPage = true;
          v = pages[p].$2.toDouble();
          final edge = math.min(
            math.min(u, _paperW - u),
            math.min(vv, ph - vv),
          );
          if (edge < _paperW * 0.012) {
            v = pages[p].$2 - 28.0;
          } else if (_isInk(u, vv, _paperW, ph, seed + p)) {
            v = 42;
          }
        }
      }
      if (s.objects && !onPage) {
        // A few dark blobs and boxes, none of them page-like.
        for (var k = 0; k < 7; k++) {
          final cx = (_hash(k, seed + 7) % 1000) / 1000 * w;
          final cy = (_hash(k, seed + 8) % 1000) / 1000 * h;
          final rad = w * (0.04 + (_hash(k, seed + 9) % 100) / 100 * 0.09);
          if (k.isEven) {
            if ((x - cx) * (x - cx) + (y - cy) * (y - cy) < rad * rad) {
              v = 40.0 + (k * 17) % 100;
            }
          } else if ((x - cx).abs() < rad && (y - cy).abs() < rad * 0.6) {
            v = 55.0 + (k * 23) % 90;
          }
        }
      }
      if (s.clutter) {
        final boxLeft = w * 0.86;
        if (x > boxLeft && y > h * 0.2 && y < h * 0.7) v = 50;
        // A pen across the page.
        final d =
            ((x - w * 0.3) * (h * 0.9) - (y - h * 0.05) * (w * 0.4)).abs() /
            math.sqrt(math.pow(h * 0.9, 2) + math.pow(w * 0.4, 2));
        if (d < w * 0.006) v = 90;
      }
      if (shadowPath != null &&
          _insidePolygon(x.toDouble(), y.toDouble(), shadowPath)) {
        v *= 0.62;
      }
      if (s.light > 0) {
        final t =
            ((x - w / 2) * math.cos(lightDir) +
                    (y - h / 2) * math.sin(lightDir)) /
                (w / 2) *
                0.5 +
            0.5;
        v *= 1 - s.light * t.clamp(0.0, 1.0);
      }
      if (s.dark > 0) v *= 1 - s.dark;
      if (s.noise > 0) {
        v +=
            (noiseRandom.nextDouble() +
                noiseRandom.nextDouble() +
                noiseRandom.nextDouble() -
                1.5) *
            2 *
            s.noise;
      }
      final b = v.clamp(0, 255).toInt();
      final o = (y * w + x) * 4;
      out[o] = b;
      out[o + 1] = b;
      out[o + 2] = (b + 3).clamp(0, 255);
      out[o + 3] = 255;
    }
  }
  return Scene(ImageFrame(w, h, out), truth);
}

bool _insidePolygon(double x, double y, List<Pt> poly) {
  var inside = false;
  for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final a = poly[i], b = poly[j];
    if ((a.$2 > y) != (b.$2 > y) &&
        x < (b.$1 - a.$1) * (y - a.$2) / (b.$2 - a.$2) + a.$1) {
      inside = !inside;
    }
  }
  return inside;
}

/// The scenes of the comparison: the same kinds of picture as the on-device
/// corpus, in miniature.
const Map<String, SceneSpec> scenes = {
  'easy': SceneSpec(bg: 45, paper: 246, turn: 0.12, skew: 0.02),
  'rotated': SceneSpec(
    bg: 130,
    paper: 238,
    turn: 0.62,
    skew: 0.025,
    fill: 0.62,
  ),
  'shadow': SceneSpec(bg: 140, paper: 238, shadow: true, light: 0.2),
  'low contrast': SceneSpec(bg: 214, paper: 236, light: 0.12),
  'perspective': SceneSpec(bg: 100, paper: 240, skew: 0.085, turn: 0.2),
  'low light': SceneSpec(bg: 70, paper: 200, dark: 0.45, noise: 12),
  'page fills the frame': SceneSpec(bg: 90, paper: 240, tight: true),
  'two pages': SceneSpec(
    bg: 110,
    paper: 240,
    second: true,
    fill: 0.74,
    turn: 0.1,
  ),
  'receipt': SceneSpec(bg: 95, paper: 242, aspect: 2.6, fill: 0.84, turn: 0.18),
  'wood, no page': SceneSpec(bg: 150, noPage: true, grain: 160),
  'objects, no page': SceneSpec(
    bg: 175,
    noPage: true,
    objects: true,
    grain: 40,
  ),
};

// ---------------------------------------------------------------- measuring

/// Mean distance between matching corners, as a share of the frame's diagonal,
/// measured in the pixels of a [width] x [height] frame.
double cornerError(Quad a, Quad b, int width, int height) {
  final pa = a.inPixels(width, height), pb = b.inPixels(width, height);
  var s = 0.0;
  for (var i = 0; i < 4; i++) {
    s += distance(pa[i], pb[i]);
  }
  return (s / 4) / math.sqrt(width * width + height * height);
}

/// Overlap of two convex quads: area of the intersection over area of the union.
double quadIou(Quad a, Quad b) {
  final inter = _overlap(a.points, b.points);
  final union = a.area + b.area - inter;
  return union <= 0 ? 0 : inter / union;
}

double _overlap(List<Pt> subject, List<Pt> clip) {
  var out = [...subject];
  var area2 = 0.0;
  for (var i = 0; i < clip.length; i++) {
    final a = clip[i], b = clip[(i + 1) % clip.length];
    area2 += a.$1 * b.$2 - b.$1 * a.$2;
  }
  final c = area2 < 0 ? clip.reversed.toList() : clip;
  for (var i = 0; i < c.length && out.isNotEmpty; i++) {
    final a = c[i], b = c[(i + 1) % c.length];
    final input = out;
    out = [];
    bool inside(Pt p) =>
        (b.$1 - a.$1) * (p.$2 - a.$2) - (b.$2 - a.$2) * (p.$1 - a.$1) >= 0;
    Pt cross(Pt p, Pt q) {
      final dx1 = q.$1 - p.$1,
          dy1 = q.$2 - p.$2,
          dx2 = b.$1 - a.$1,
          dy2 = b.$2 - a.$2;
      final t =
          ((a.$1 - p.$1) * dy2 - (a.$2 - p.$2) * dx2) / (dx1 * dy2 - dy1 * dx2);
      return (p.$1 + t * dx1, p.$2 + t * dy1);
    }

    for (var j = 0; j < input.length; j++) {
      final cur = input[j], prev = input[(j + input.length - 1) % input.length];
      if (inside(cur)) {
        if (!inside(prev)) out.add(cross(prev, cur));
        out.add(cur);
      } else if (inside(prev)) {
        out.add(cross(prev, cur));
      }
    }
  }
  return out.length < 3 ? 0 : polygonArea(out);
}
