import 'dart:typed_data';

import 'package:document_app/core/image/image_frame.dart';

/// Brightness of every pixel (the usual weights, in integers).
GrayFrame toGray(ImageFrame frame) {
  final n = frame.width * frame.height;
  final out = Uint8List(n);
  final src = frame.rgba;
  for (var i = 0, j = 0; i < n; i++, j += 4) {
    out[i] = (src[j] * 77 + src[j + 1] * 150 + src[j + 2] * 29) >> 8;
  }
  return GrayFrame(frame.width, frame.height, out);
}

/// A 5 x 5 Gaussian blur, done as two passes of five taps.
GrayFrame gaussian5(GrayFrame g) {
  final w = g.width, h = g.height;
  final src = g.pixels;
  final tmp = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    final r = y * w;
    for (var x = 0; x < w; x++) {
      final x0 = x < 2 ? 0 : x - 2;
      final x1 = x < 1 ? 0 : x - 1;
      final x3 = x > w - 2 ? w - 1 : x + 1;
      final x4 = x > w - 3 ? w - 1 : x + 2;
      tmp[r + x] =
          (src[r + x0] +
              4 * src[r + x1] +
              6 * src[r + x] +
              4 * src[r + x3] +
              src[r + x4]) >>
          4;
    }
  }
  final out = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    final y0 = (y < 2 ? 0 : y - 2) * w;
    final y1 = (y < 1 ? 0 : y - 1) * w;
    final y3 = (y > h - 2 ? h - 1 : y + 1) * w;
    final y4 = (y > h - 3 ? h - 1 : y + 2) * w;
    final r = y * w;
    for (var x = 0; x < w; x++) {
      out[r + x] =
          (tmp[y0 + x] +
              4 * tmp[y1 + x] +
              6 * tmp[r + x] +
              4 * tmp[y3 + x] +
              tmp[y4 + x]) >>
          4;
    }
  }
  return GrayFrame(w, h, out);
}

/// Averages blocks of [factor] x [factor] pixels: a clean, cheap shrink.
GrayFrame shrinkGray(GrayFrame g, int factor) {
  if (factor <= 1) return g;
  final w = g.width ~/ factor, h = g.height ~/ factor;
  if (w < 1 || h < 1) {
    throw ArgumentError(
      'a ${g.width} x ${g.height} picture cannot shrink by $factor',
    );
  }
  final out = Uint8List(w * h);
  final n = factor * factor;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var s = 0;
      for (var dy = 0; dy < factor; dy++) {
        final r = (y * factor + dy) * g.width + x * factor;
        for (var dx = 0; dx < factor; dx++) {
          s += g.pixels[r + dx];
        }
      }
      out[y * w + x] = s ~/ n;
    }
  }
  return GrayFrame(w, h, out);
}

/// A grayscale closing with a square window of [2 * radius + 1]: the lightest
/// value in the window, then the darkest of those. It fills in dark marks
/// thinner than the window (printed text, pen strokes) and leaves the larger
/// shapes and their outlines in place, so the edge of a page stands out from the
/// lines of text on it.
GrayFrame closeGray(GrayFrame g, int radius) {
  if (radius < 1) return g;
  final w = g.width, h = g.height;
  Uint8List pass(Uint8List src, bool lightest, bool horizontal) {
    final out = Uint8List(w * h);
    final length = horizontal ? w : h;
    final lines = horizontal ? h : w;
    final stride = horizontal ? 1 : w;
    final lineStride = horizontal ? w : 1;
    for (var l = 0; l < lines; l++) {
      final base = l * lineStride;
      for (var i = 0; i < length; i++) {
        final from = i < radius ? 0 : i - radius;
        final to = i + radius >= length ? length - 1 : i + radius;
        var best = src[base + from * stride];
        for (var k = from + 1; k <= to; k++) {
          final v = src[base + k * stride];
          if (lightest ? v > best : v < best) best = v;
        }
        out[base + i * stride] = best;
      }
    }
    return out;
  }

  var px = pass(g.pixels, true, true);
  px = pass(px, true, false);
  px = pass(px, false, true);
  px = pass(px, false, false);
  return GrayFrame(w, h, px);
}
