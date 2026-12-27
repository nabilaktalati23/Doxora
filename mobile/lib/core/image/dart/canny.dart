import 'dart:typed_data';

import 'package:document_app/core/image/image_frame.dart';

/// The edges of a picture, with the slope of the brightness at every pixel.
class EdgeMap {
  EdgeMap(this.width, this.height, this.mask, this.gx, this.gy, this.low);

  final int width;
  final int height;

  /// 255 on an edge pixel, 0 elsewhere.
  final Uint8List mask;

  /// Horizontal and vertical slope (Sobel) at every pixel.
  final Int16List gx;
  final Int16List gy;

  /// The slope (|gx| + |gy|) that still counts as an edge.
  final int low;
}

/// Canny edges: the Sobel slope, thinned along its direction, with two
/// thresholds taken from the picture itself (the strongest 7% of slopes start an
/// edge, half that keeps it going).
EdgeMap cannyEdges(GrayFrame g) {
  final w = g.width, h = g.height, p = g.pixels;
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
  final low = high ~/ 2 < 24 ? 24 : high ~/ 2;

  // Thin along the direction of the slope; remember strong and weak pixels.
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
  // Keep the weak pixels that touch a strong one.
  final mask = Uint8List(w * h);
  while (stack.isNotEmpty) {
    final i = stack.removeLast();
    if (mask[i] != 0) continue;
    mask[i] = 255;
    for (final n in [
      i - 1,
      i + 1,
      i - w,
      i + w,
      i - w - 1,
      i - w + 1,
      i + w - 1,
      i + w + 1,
    ]) {
      if (n >= 0 && n < w * h && thin[n] != 0 && mask[n] == 0) stack.add(n);
    }
  }
  return EdgeMap(w, h, mask, gx, gy, low);
}
