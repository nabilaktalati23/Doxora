import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:document_app/core/image/image_exception.dart';
import 'package:document_app/core/image/image_frame.dart';
import 'package:document_app/core/image/jpeg_info.dart';
import 'package:image/image.dart' as img;

/// Reads pictures from files into frames, upright.
///
/// Decoding needs the engine's codecs, which exist only on the main isolate
/// (measured: a worker isolate cannot reach them), so this is the one part of
/// the image engine that is not pure Dart. It runs on native threads and does
/// not block the interface; its output is then moved to a worker.
abstract interface class ImageDecoder {
  /// The size of the picture at [path] as it should be seen (orientation
  /// applied), without decoding it.
  Future<(int, int)> sizeOf(String path);

  /// The picture at [path], upright. If [width] and [height] are given (as the
  /// picture should be seen) it is decoded directly at that size, which for a
  /// JPEG is cheaper than decoding it whole and shrinking it.
  Future<ImageFrame> decode(String path, {int? width, int? height});
}

/// The decoder of the app, over `dart:ui`.
///
/// **Orientation is applied here, once, and never by the engine.** A camera
/// records how it was held in an EXIF tag. Whether the engine applies that tag
/// differs between versions, so a file that has one is handed to the engine with
/// a neutral tag placed first (the original bytes on disk are never touched) and
/// the rotation is done by [ImageFrame.withExifOrientation]. If a probe shows
/// the engine ignores the neutral tag, the engine's own handling is trusted
/// instead.
class DartUiImageDecoder implements ImageDecoder {
  const DartUiImageDecoder();

  static Future<bool>? _neutralTagWorks;

  /// Whether placing a neutral orientation tag first makes the engine decode the
  /// stored pixels as they are. Checked once, on a tiny picture.
  static Future<bool> _canNeutralise() => _neutralTagWorks ??= () async {
    try {
      final tiny = img.encodeJpg(img.Image(width: 4, height: 2), quality: 80);
      final tagged = jpegWithExifOrientation(tiny, 6);
      final neutral = jpegWithExifOrientation(tagged, 1);
      final frame = await _decodeBytes(neutral, null, null);
      return frame.width == 4 && frame.height == 2;
    } catch (_) {
      return false;
    }
  }();

  @override
  Future<(int, int)> sizeOf(String path) async {
    final head = await _readHead(path);
    try {
      return JpegInfo.parse(head).orientedSize;
    } on ImageProcessingException {
      // Not a JPEG (a PNG from the gallery, say): ask the engine.
      final bytes = await _readAll(path);
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      try {
        final descriptor = await _describe(buffer);
        final size = (descriptor.width, descriptor.height);
        descriptor.dispose();
        return size;
      } finally {
        buffer.dispose();
      }
    }
  }

  @override
  Future<ImageFrame> decode(String path, {int? width, int? height}) async {
    if ((width == null) != (height == null)) {
      throw ArgumentError('give both width and height, or neither');
    }
    if (width != null && (width < 1 || height! < 1)) {
      throw ArgumentError('a target size must be at least 1 x 1');
    }
    var bytes = await _readAll(path);
    var orientation = 1;
    try {
      final info = JpegInfo.parse(
        bytes.length > 524288 ? bytes.sublist(0, 524288) : bytes,
      );
      orientation = info.orientation;
    } on ImageProcessingException {
      // Not a JPEG: no tag to deal with.
    }
    var rotateHere = false;
    var targetWidth = width, targetHeight = height;
    if (orientation != 1 && await _canNeutralise()) {
      bytes = jpegWithExifOrientation(bytes, 1);
      rotateHere = true;
      if (orientation >= 5 && width != null) {
        // The target was given as the picture is seen; the engine now decodes it
        // as it is stored, with the axes the other way round.
        targetWidth = height;
        targetHeight = width;
      }
    }
    final frame = await _decodeBytes(bytes, targetWidth, targetHeight);
    return rotateHere ? frame.withExifOrientation(orientation) : frame;
  }

  static Future<ImageFrame> _decodeBytes(
    Uint8List bytes,
    int? width,
    int? height,
  ) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    try {
      descriptor = await _describe(buffer);
      codec = await descriptor.instantiateCodec(
        targetWidth: width,
        targetHeight: height,
      );
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final w = frame.image.width, h = frame.image.height;
      frame.image.dispose();
      if (data == null) {
        throw const ImageProcessingException(
          ImageErrorCode.unsupportedImage,
          'the picture could not be turned into pixels',
        );
      }
      return ImageFrame(
        w,
        h,
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } on ImageProcessingException {
      rethrow;
    } catch (e) {
      throw ImageProcessingException(
        ImageErrorCode.unsupportedImage,
        'the picture could not be decoded: $e',
      );
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  static Future<ui.ImageDescriptor> _describe(ui.ImmutableBuffer buffer) async {
    try {
      return await ui.ImageDescriptor.encoded(buffer);
    } catch (e) {
      throw ImageProcessingException(
        ImageErrorCode.unsupportedImage,
        'not a picture this device can decode: $e',
      );
    }
  }

  static Future<Uint8List> _readAll(String path) async {
    try {
      return await File(path).readAsBytes();
    } on FileSystemException catch (e) {
      throw ImageProcessingException(
        ImageErrorCode.unreadable,
        'cannot read $path: ${e.message}',
      );
    }
  }

  static Future<Uint8List> _readHead(String path) async {
    RandomAccessFile? file;
    try {
      file = await File(path).open();
      final length = await file.length();
      return await file.read(math.min(length, 524288));
    } on FileSystemException catch (e) {
      throw ImageProcessingException(
        ImageErrorCode.unreadable,
        'cannot read $path: ${e.message}',
      );
    } finally {
      await file?.close();
    }
  }
}
