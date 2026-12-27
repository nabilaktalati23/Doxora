import 'dart:typed_data';

import 'package:document_app/core/image/image_frame.dart';

/// A small, upright brightness picture from the luminance plane of a camera
/// frame: no colour conversion, no full-size copy.
///
/// [y] holds [height] rows of [width] pixels, each row starting [rowStride]
/// bytes after the last (cameras pad their rows). Every output pixel is the
/// average of four samples spread over a [factor] x [factor] block, so the
/// picture is `width ~/ factor` by `height ~/ factor` before turning. A sensor
/// is mounted sideways: [quarterTurns] turns the result clockwise to be upright
/// (1 for the back camera of a phone held upright).
GrayFrame grayFromYPlane({
  required Uint8List y,
  required int width,
  required int height,
  required int rowStride,
  int quarterTurns = 0,
  int factor = 4,
}) {
  if (width < 1 || height < 1) {
    throw ArgumentError('a frame needs a size, got $width x $height');
  }
  if (rowStride < width) {
    throw ArgumentError(
      'a row of $width pixels cannot be $rowStride bytes apart',
    );
  }
  if (y.length < (height - 1) * rowStride + width) {
    throw ArgumentError(
      'a $width x $height plane with rows $rowStride apart needs at least '
      '${(height - 1) * rowStride + width} bytes, got ${y.length}',
    );
  }
  if (factor < 1) {
    throw ArgumentError.value(factor, 'factor', 'must be at least 1');
  }
  if (quarterTurns < 0 || quarterTurns > 3) {
    throw ArgumentError.value(quarterTurns, 'quarterTurns', 'must be 0 to 3');
  }
  final sw = width ~/ factor, sh = height ~/ factor;
  if (sw < 1 || sh < 1) {
    throw ArgumentError('a $width x $height frame cannot shrink by $factor');
  }
  final out = Uint8List(sw * sh);
  // Four samples, a quarter and three quarters across each block.
  final a = factor ~/ 4, b = factor - 1 - factor ~/ 4;
  for (var oy = 0; oy < sh; oy++) {
    final r0 = (oy * factor + a) * rowStride;
    final r1 = (oy * factor + b) * rowStride;
    for (var ox = 0; ox < sw; ox++) {
      final x0 = ox * factor + a, x1 = ox * factor + b;
      out[oy * sw + ox] =
          (y[r0 + x0] + y[r0 + x1] + y[r1 + x0] + y[r1 + x1]) >> 2;
    }
  }
  return GrayFrame(sw, sh, out).rotated(quarterTurns);
}
