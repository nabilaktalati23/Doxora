import 'dart:typed_data';

import 'package:document_app/core/image/dart/perspective.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_frame.dart';

/// Brightness of every pixel of a frame, as one byte each.
Uint8List luminance(ImageFrame frame) {
  final n = frame.width * frame.height;
  final out = Uint8List(n);
  final src = frame.rgba;
  for (var i = 0, j = 0; i < n; i++, j += 4) {
    out[i] = (src[j] * 77 + src[j + 1] * 150 + src[j + 2] * 29) >> 8;
  }
  return out;
}

/// The corners of the output page, in output pixels.
List<Pt> _outputCorners(int w, int h) => [
  (0.0, 0.0),
  (w - 1.0, 0.0),
  (w - 1.0, h - 1.0),
  (0.0, h - 1.0),
];

/// Straightens the page: for each pixel of the [outWidth] x [outHeight] output
/// it looks up the photo through the perspective that carries the output's
/// corners to [quad] (in photo pixels) and blends the four nearest pixels.
/// Positions outside the photo come out white. The output has three bytes a
/// pixel (red, green, blue).
Uint8List warpRgb(
  ImageFrame photo,
  List<Pt> quad,
  int outWidth,
  int outHeight,
) {
  if (photo.width < 2 || photo.height < 2) {
    throw ArgumentError('a photo to straighten must be at least 2 x 2');
  }
  final hm = solveHomography(_outputCorners(outWidth, outHeight), quad);
  final src = photo.rgba;
  final sw = photo.width, sh = photo.height;
  final out = Uint8List(outWidth * outHeight * 3);
  final h0 = hm[0], h1 = hm[1], h2 = hm[2];
  final h3 = hm[3], h4 = hm[4], h5 = hm[5];
  final h6 = hm[6], h7 = hm[7];
  var o = 0;
  for (var y = 0; y < outHeight; y++) {
    var xn = h1 * y + h2, yn = h4 * y + h5, wn = h7 * y + 1;
    for (var x = 0; x < outWidth; x++) {
      final inv = 1 / wn;
      final fx = xn * inv, fy = yn * inv;
      if (!(fx >= 0 && fy >= 0 && fx <= sw - 1 && fy <= sh - 1)) {
        out[o++] = 255;
        out[o++] = 255;
        out[o++] = 255;
      } else {
        final x0 = fx < sw - 1 ? fx.toInt() : sw - 2;
        final y0 = fy < sh - 1 ? fy.toInt() : sh - 2;
        final ax = fx - x0, ay = fy - y0;
        final i = (y0 * sw + x0) * 4;
        final j = i + sw * 4;
        final w00 = (1 - ax) * (1 - ay);
        final w10 = ax * (1 - ay);
        final w01 = (1 - ax) * ay;
        final w11 = ax * ay;
        out[o++] =
            (src[i] * w00 +
                    src[i + 4] * w10 +
                    src[j] * w01 +
                    src[j + 4] * w11 +
                    0.5)
                .toInt();
        out[o++] =
            (src[i + 1] * w00 +
                    src[i + 5] * w10 +
                    src[j + 1] * w01 +
                    src[j + 5] * w11 +
                    0.5)
                .toInt();
        out[o++] =
            (src[i + 2] * w00 +
                    src[i + 6] * w10 +
                    src[j + 2] * w01 +
                    src[j + 6] * w11 +
                    0.5)
                .toInt();
      }
      xn += h0;
      yn += h3;
      wn += h6;
    }
  }
  return out;
}

/// The same, from the brightness of the photo ([gray], one byte a pixel, from
/// [luminance]) into one byte a pixel: a third of the memory and bytes moved for
/// the grayscale and black and white pages.
Uint8List warpGray(
  Uint8List gray,
  int photoWidth,
  int photoHeight,
  List<Pt> quad,
  int outWidth,
  int outHeight,
) {
  if (photoWidth < 2 || photoHeight < 2) {
    throw ArgumentError('a photo to straighten must be at least 2 x 2');
  }
  final hm = solveHomography(_outputCorners(outWidth, outHeight), quad);
  final out = Uint8List(outWidth * outHeight);
  final h0 = hm[0], h1 = hm[1], h2 = hm[2];
  final h3 = hm[3], h4 = hm[4], h5 = hm[5];
  final h6 = hm[6], h7 = hm[7];
  var o = 0;
  for (var y = 0; y < outHeight; y++) {
    var xn = h1 * y + h2, yn = h4 * y + h5, wn = h7 * y + 1;
    for (var x = 0; x < outWidth; x++) {
      final inv = 1 / wn;
      final fx = xn * inv, fy = yn * inv;
      if (!(fx >= 0 &&
          fy >= 0 &&
          fx <= photoWidth - 1 &&
          fy <= photoHeight - 1)) {
        out[o++] = 255;
      } else {
        final x0 = fx < photoWidth - 1 ? fx.toInt() : photoWidth - 2;
        final y0 = fy < photoHeight - 1 ? fy.toInt() : photoHeight - 2;
        final ax = fx - x0, ay = fy - y0;
        final i = y0 * photoWidth + x0;
        final j = i + photoWidth;
        out[o++] =
            (gray[i] * (1 - ax) * (1 - ay) +
                    gray[i + 1] * ax * (1 - ay) +
                    gray[j] * (1 - ax) * ay +
                    gray[j + 1] * ax * ay +
                    0.5)
                .toInt();
      }
      xn += h0;
      yn += h3;
      wn += h6;
    }
  }
  return out;
}
