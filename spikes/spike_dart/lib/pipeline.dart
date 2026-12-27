// What runs off the main isolate: finding the page, straightening it, the
// filters and the JPEG encoding. Every call goes through [offload] with ONE
// argument object, so a closure never drags other variables of the calling
// method into the message. That is what broke the first version: a closure
// sent to an isolate carries every variable of its scope, and one of them was a
// TransferableTypedData that an earlier call had already consumed ("has been
// transferred already"); in a State method it would also carry `this`.
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'imaging.dart';

Future<R> offload<A, R>(R Function(A) fn, A arg) => Isolate.run(() => fn(arg));

/// The same for a function that is itself asynchronous.
Future<R> offloadAsync<A, R>(Future<R> Function(A) fn, A arg) => Isolate.run(() => fn(arg));

double mbf(int bytes) => bytes / 1048576;
String mb(int bytes) => mbf(bytes).toStringAsFixed(0);

List<double> flatten(List<Pt> q) => [for (final p in q) ...[p.$1, p.$2]];
List<Pt> unflatten(List<double> v) => [for (var i = 0; i < v.length; i += 2) (v[i], v[i + 1])];

// ---------------------------------------------------------------- detection

class DetectArgs {
  DetectArgs(this.rgba, this.w, this.h);
  final TransferableTypedData rgba;
  final int w, h;
}

class DetectOut {
  DetectOut(this.corners, this.support, this.minSide, this.method, this.confident, this.stageUs, this.totalUs);
  final List<double>? corners; // null when nothing page-like was found
  final double support, minSide;
  final String method;
  final bool confident;
  final Map<String, int> stageUs;
  final int totalUs;
}

DetectOut detectEntry(DetectArgs a) {
  final rgba = a.rgba.materialize().asUint8List();
  final sw = Stopwatch()..start();
  final d = detectPage(rgba, a.w, a.h);
  sw.stop();
  if (d == null) return DetectOut(null, 0, 0, '-', false, const {}, sw.elapsedMicroseconds);
  return DetectOut(flatten(d.quad), d.support, d.minSide, d.method, d.confident, d.ms, sw.elapsedMicroseconds);
}

// ------------------------------------------------------------------- a page

Uint8List encodeRgb(Uint8List rgb, int w, int h, int quality) {
  final im = img.Image.fromBytes(width: w, height: h, bytes: rgb.buffer, numChannels: 3);
  return img.encodeJpg(im, quality: quality);
}

Uint8List encodeGray(Uint8List g, int w, int h, int quality) {
  final im = img.Image.fromBytes(width: w, height: h, bytes: g.buffer, numChannels: 1);
  return img.encodeJpg(im, quality: quality);
}

class PageArgs {
  PageArgs({
    required this.rgba,
    required this.w,
    required this.h,
    required this.quad,
    required this.longSide,
    required this.keepFiles,
    this.truth,
    this.flat,
    this.flatW = 0,
    this.flatH = 0,
  });
  final TransferableTypedData rgba;
  final int w, h;
  final List<double> quad; // in the pixels of [rgba]
  final int longSide;
  final bool keepFiles;
  final List<double>? truth; // true corners, same pixels, for the flatness check
  final Uint8List? flat; // the flat page (gray) at flatW x flatH
  final int flatW, flatH;
}

class PageOut {
  PageOut(this.ms, this.files, this.outW, this.outH, this.sizes, this.rssBefore, this.rssAfter, this.mae, this.maeTruth);
  final Map<String, int> ms;
  final Map<String, Uint8List> files;
  final int outW, outH;
  final Map<String, int> sizes; // JPEG bytes per filter
  final int rssBefore, rssAfter;
  final double mae; // flatness error using the found corners
  final double maeTruth; // ... and using the true corners
}

double _flatMae(Uint8List rgba, int w, int h, List<Pt> q, Uint8List flat, int fw, int fh) {
  final rgb = warpRgb(rgba, w, h, q, fw, fh);
  final g = rgbToGray(rgb, fw, fh);
  var s = 0;
  for (var i = 0; i < g.length; i++) {
    s += (g[i] - flat[i]).abs();
  }
  return s / g.length;
}

/// Straighten, then the colour page, the grayscale page, the black and white
/// page and the even-light page, each encoded as JPEG (q85).
PageOut pageEntry(PageArgs a) {
  final rss0 = ProcessInfo.currentRss;
  final src = a.rgba.materialize().asUint8List();
  final quad = unflatten(a.quad);
  final ms = <String, int>{};
  final sw = Stopwatch()..start();
  void lap(String name) {
    ms[name] = sw.elapsedMilliseconds;
    sw.reset();
  }

  final (ow, oh) = outputSize(quad, longSide: a.longSide);
  final rgb = warpRgb(src, a.w, a.h, quad, ow, oh);
  lap('warp');
  final gray = rgbToGray(rgb, ow, oh);
  lap('gray');
  final bw = blackAndWhite(gray, ow, oh, radius: max(15, ow ~/ 60));
  lap('bw');
  final magic = evenLight(rgb, ow, oh);
  lap('evenLight');
  final jColor = encodeRgb(rgb, ow, oh, 85);
  lap('encColor');
  final jGray = encodeGray(gray, ow, oh, 85);
  lap('encGray');
  final jBw = encodeGray(bw, ow, oh, 85);
  lap('encBw');
  final jMagic = encodeRgb(magic, ow, oh, 85);
  lap('encMagic');
  var mae = double.nan, maeTruth = double.nan;
  if (a.flat != null) {
    mae = _flatMae(src, a.w, a.h, quad, a.flat!, a.flatW, a.flatH);
    if (a.truth != null) maeTruth = _flatMae(src, a.w, a.h, unflatten(a.truth!), a.flat!, a.flatW, a.flatH);
  }
  final rss1 = ProcessInfo.currentRss;
  return PageOut(
    ms,
    a.keepFiles ? {'color': jColor, 'gray': jGray, 'bw': jBw, 'magic': jMagic} : const {},
    ow,
    oh,
    {'color': jColor.length, 'gray': jGray.length, 'bw': jBw.length, 'magic': jMagic.length},
    rss0,
    rss1,
    mae,
    maeTruth,
  );
}

// ------------------------------------------------------------------ metrics

double cornerError(List<Pt> a, List<Pt> b, int w, int h) {
  var s = 0.0;
  for (var i = 0; i < 4; i++) {
    s += dist(a[i], b[i]);
  }
  return (s / 4) / sqrt(w * w + h * h);
}

/// Area of the overlap of two convex polygons (Sutherland-Hodgman).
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
    bool inside(Pt p) => (b.$1 - a.$1) * (p.$2 - a.$2) - (b.$2 - a.$2) * (p.$1 - a.$1) >= 0;
    Pt cross(Pt p, Pt q) {
      final dx1 = q.$1 - p.$1, dy1 = q.$2 - p.$2, dx2 = b.$1 - a.$1, dy2 = b.$2 - a.$2;
      final t = ((a.$1 - p.$1) * dy2 - (a.$2 - p.$2) * dx2) / (dx1 * dy2 - dy1 * dx2);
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

double iou(List<Pt> a, List<Pt> b) {
  final inter = _overlap(a, b);
  final union = polygonArea(a) + polygonArea(b) - inter;
  return union <= 0 ? 0 : inter / union;
}

/// Draws the found page (red) and, if known, the true page (green).
void drawQuads(Uint8List rgba, int w, int h, List<Pt>? found, List<Pt>? truth) {
  void dot(int x, int y, int r, int cr, int cg, int cb) {
    for (var dy = -r; dy <= r; dy++) {
      for (var dx = -r; dx <= r; dx++) {
        final xx = x + dx, yy = y + dy;
        if (xx < 0 || yy < 0 || xx >= w || yy >= h) continue;
        final i = (yy * w + xx) * 4;
        rgba[i] = cr;
        rgba[i + 1] = cg;
        rgba[i + 2] = cb;
      }
    }
  }

  void draw(List<Pt> q, int r, int g, int b, int thick) {
    for (var s = 0; s < 4; s++) {
      final a = q[s], c = q[(s + 1) % 4];
      final n = max(1, dist(a, c).round());
      for (var k = 0; k <= n; k++) {
        dot((a.$1 + (c.$1 - a.$1) * k / n).round(), (a.$2 + (c.$2 - a.$2) * k / n).round(), thick, r, g, b);
      }
    }
  }

  if (truth != null && truth.length == 4) draw(truth, 40, 200, 60, 1);
  if (found != null) {
    draw(found, 255, 40, 40, 1);
    for (final p in found) {
      dot(p.$1.round(), p.$2.round(), 5, 40, 120, 255);
    }
  }
}

Uint8List rgbaToRgb(Uint8List rgba) {
  final n = rgba.length ~/ 4;
  final out = Uint8List(n * 3);
  for (var i = 0, j = 0, k = 0; i < n; i++, j += 4) {
    out[k++] = rgba[j];
    out[k++] = rgba[j + 1];
    out[k++] = rgba[j + 2];
  }
  return out;
}

class OverlayArgs {
  OverlayArgs(this.rgba, this.w, this.h, this.found, this.truth);
  final TransferableTypedData rgba;
  final int w, h;
  final List<double>? found, truth;
}

Uint8List overlayEntry(OverlayArgs a) {
  final px = a.rgba.materialize().asUint8List();
  drawQuads(px, a.w, a.h, a.found == null ? null : unflatten(a.found!), a.truth == null || a.truth!.isEmpty ? null : unflatten(a.truth!));
  return encodeRgb(rgbaToRgb(px), a.w, a.h, 85);
}

class EncodeArgs {
  EncodeArgs(this.rgba, this.w, this.h, this.quality);
  final TransferableTypedData rgba;
  final int w, h, quality;
}

Uint8List encodeRgbaEntry(EncodeArgs a) => encodeRgb(rgbaToRgb(a.rgba.materialize().asUint8List()), a.w, a.h, a.quality);
