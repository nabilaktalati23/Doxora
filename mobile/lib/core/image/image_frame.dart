import 'dart:typed_data';

/// A picture in memory: [width] x [height] pixels, four bytes each (red, green,
/// blue, alpha), row by row. The one shape in which pixels cross between the
/// decoder, the page finder and the processor.
class ImageFrame {
  ImageFrame(this.width, this.height, this.rgba) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError(
        'a frame must be at least 1 x 1, got $width x $height',
      );
    }
    if (rgba.length != width * height * 4) {
      throw ArgumentError(
        'a $width x $height frame needs ${width * height * 4} bytes, '
        'got ${rgba.length}',
      );
    }
  }

  final int width;
  final int height;
  final Uint8List rgba;

  /// The frame turned [quarterTurns] quarter turns clockwise.
  ImageFrame rotated(int quarterTurns) {
    final k = quarterTurns % 4;
    if (k == 0) return this;
    return switch (k) {
      1 => _remap(height, width, (dx, dy) => (dy, height - 1 - dx)),
      2 => _remap(width, height, (dx, dy) => (width - 1 - dx, height - 1 - dy)),
      _ => _remap(height, width, (dx, dy) => (width - 1 - dy, dx)),
    };
  }

  /// The frame as it should be seen, given the EXIF orientation (1 to 8) its
  /// camera recorded. 1 is upright; 6 is the common portrait photo, to be
  /// turned a quarter turn clockwise.
  ImageFrame withExifOrientation(int orientation) {
    return switch (orientation) {
      1 => this,
      2 => _remap(width, height, (dx, dy) => (width - 1 - dx, dy)),
      3 => rotated(2),
      4 => _remap(width, height, (dx, dy) => (dx, height - 1 - dy)),
      5 => _remap(height, width, (dx, dy) => (dy, dx)),
      6 => rotated(1),
      7 => _remap(height, width, (dx, dy) => (width - 1 - dy, height - 1 - dx)),
      8 => rotated(3),
      _ => throw ArgumentError.value(
        orientation,
        'orientation',
        'EXIF orientation is 1 to 8',
      ),
    };
  }

  /// Makes a new frame of [outWidth] x [outHeight] where each pixel is copied
  /// from the source position the function names.
  ImageFrame _remap(
    int outWidth,
    int outHeight,
    (int, int) Function(int dx, int dy) source,
  ) {
    final out = Uint8List(outWidth * outHeight * 4);
    var o = 0;
    for (var dy = 0; dy < outHeight; dy++) {
      for (var dx = 0; dx < outWidth; dx++) {
        final (sx, sy) = source(dx, dy);
        final i = (sy * width + sx) * 4;
        out[o++] = rgba[i];
        out[o++] = rgba[i + 1];
        out[o++] = rgba[i + 2];
        out[o++] = rgba[i + 3];
      }
    }
    return ImageFrame(outWidth, outHeight, out);
  }
}

/// A one-channel picture (brightness), used inside the page finder.
class GrayFrame {
  GrayFrame(this.width, this.height, [Uint8List? pixels])
    : pixels = pixels ?? Uint8List(width * height) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError(
        'a frame must be at least 1 x 1, got $width x $height',
      );
    }
    if (this.pixels.length != width * height) {
      throw ArgumentError(
        'a $width x $height gray frame needs ${width * height} bytes, '
        'got ${this.pixels.length}',
      );
    }
  }

  final int width;
  final int height;
  final Uint8List pixels;

  /// The frame turned [quarterTurns] quarter turns clockwise.
  GrayFrame rotated(int quarterTurns) {
    final k = quarterTurns % 4;
    if (k == 0) return this;
    final int ow = k == 2 ? width : height;
    final int oh = k == 2 ? height : width;
    final out = Uint8List(ow * oh);
    for (var dy = 0; dy < oh; dy++) {
      for (var dx = 0; dx < ow; dx++) {
        final int sx, sy;
        switch (k) {
          case 1:
            sx = dy;
            sy = height - 1 - dx;
          case 2:
            sx = width - 1 - dx;
            sy = height - 1 - dy;
          default:
            sx = width - 1 - dy;
            sy = dx;
        }
        out[dy * ow + dx] = pixels[sy * width + sx];
      }
    }
    return GrayFrame(ow, oh, out);
  }
}
