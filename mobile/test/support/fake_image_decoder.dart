import 'dart:typed_data';

import 'package:document_app/core/image/image_decoder.dart';
import 'package:document_app/core/image/image_exception.dart';
import 'package:document_app/core/image/image_frame.dart';

/// An [ImageDecoder] over frames held in memory, so the processor can be tested
/// without files or the engine's codecs. Asking for a smaller size samples the
/// stored frame (nearest pixel).
class FakeImageDecoder implements ImageDecoder {
  FakeImageDecoder(this.photos);

  final Map<String, ImageFrame> photos;

  /// The sizes asked for, in order (null for a full decode).
  final List<(int, int)?> requests = [];

  ImageFrame _photo(String path) {
    final f = photos[path];
    if (f == null) {
      throw ImageProcessingException(
        ImageErrorCode.unreadable,
        'no photo at $path',
      );
    }
    return f;
  }

  @override
  Future<(int, int)> sizeOf(String path) async {
    final f = _photo(path);
    return (f.width, f.height);
  }

  @override
  Future<ImageFrame> decode(String path, {int? width, int? height}) async {
    final f = _photo(path);
    if (width == null || height == null) {
      requests.add(null);
      return f;
    }
    requests.add((width, height));
    if (width == f.width && height == f.height) return f;
    final out = Uint8List(width * height * 4);
    for (var y = 0; y < height; y++) {
      final sy = (y * f.height / height).floor().clamp(0, f.height - 1);
      for (var x = 0; x < width; x++) {
        final sx = (x * f.width / width).floor().clamp(0, f.width - 1);
        final i = (sy * f.width + sx) * 4;
        final o = (y * width + x) * 4;
        out[o] = f.rgba[i];
        out[o + 1] = f.rgba[i + 1];
        out[o + 2] = f.rgba[i + 2];
        out[o + 3] = 255;
      }
    }
    return ImageFrame(width, height, out);
  }
}
