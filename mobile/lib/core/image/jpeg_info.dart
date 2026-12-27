import 'dart:typed_data';

import 'package:document_app/core/image/image_exception.dart';

/// What the header of a JPEG says, read without decoding a pixel: the size as
/// stored and the EXIF orientation the camera recorded.
class JpegInfo {
  const JpegInfo({
    required this.width,
    required this.height,
    required this.orientation,
    this.frameMarker = 0xC0,
    this.precision = 8,
    this.components = 3,
  });

  /// Pixels as stored in the file (before the orientation is applied).
  final int width;
  final int height;

  /// 1 to 8; 1 when the file says nothing.
  final int orientation;

  /// The marker of the frame header: 0xC0 baseline, 0xC1 extended sequential,
  /// 0xC2 progressive, and so on.
  final int frameMarker;

  /// Bits per sample.
  final int precision;

  /// 1 (grey), 3 (colour) or 4 (CMYK).
  final int components;

  /// Whether a PDF can carry the file as it is (`DCTDecode`): baseline or
  /// progressive, 8 bits, one or three components. Anything else (arithmetic
  /// coding, 12 bits, CMYK) is made into a compatible JPEG instead.
  bool get isPdfEmbeddable =>
      (frameMarker == 0xC0 || frameMarker == 0xC2) &&
      precision == 8 &&
      (components == 1 || components == 3);

  /// Whether the last bytes of a file (its last few KB) end the picture: the
  /// end marker, then at most zero padding. A file with something appended after
  /// it (a motion photo's video) or cut short is not.
  static bool endsWithEndMarker(Uint8List tail) {
    var i = tail.length;
    while (i > 0 && tail[i - 1] == 0) {
      i--;
    }
    return i >= 2 && tail[i - 2] == 0xFF && tail[i - 1] == 0xD9;
  }

  /// Whether the orientation swaps width and height (5 to 8).
  bool get swapsAxes => orientation >= 5;

  /// The size as it should be seen.
  (int, int) get orientedSize => swapsAxes ? (height, width) : (width, height);

  /// Reads the header from the first bytes of a file (a few hundred KB are
  /// enough even with a large thumbnail). Throws
  /// [ImageErrorCode.unsupportedImage] if the bytes are not a JPEG or end before
  /// the size is known.
  static JpegInfo parse(Uint8List bytes) {
    if (bytes.length < 4 || bytes[0] != 0xFF || bytes[1] != 0xD8) {
      throw const ImageProcessingException(
        ImageErrorCode.unsupportedImage,
        'not a JPEG (no start marker)',
      );
    }
    var orientation = 1;
    var tagFound = false;
    var i = 2;
    while (i + 4 <= bytes.length) {
      if (bytes[i] != 0xFF) break;
      while (i < bytes.length && bytes[i] == 0xFF) {
        i++;
      }
      if (i >= bytes.length) break;
      final marker = bytes[i++];
      if (marker == 0xD8 ||
          marker == 0x01 ||
          (marker >= 0xD0 && marker <= 0xD7)) {
        continue; // markers with no length
      }
      if (i + 2 > bytes.length) break;
      final length = (bytes[i] << 8) | bytes[i + 1];
      if (length < 2) break;
      final isFrame =
          marker >= 0xC0 &&
          marker <= 0xCF &&
          marker != 0xC4 &&
          marker != 0xC8 &&
          marker != 0xCC;
      if (isFrame) {
        if (i + 8 > bytes.length) break;
        final height = (bytes[i + 3] << 8) | bytes[i + 4];
        final width = (bytes[i + 5] << 8) | bytes[i + 6];
        if (width <= 0 || height <= 0) break;
        return JpegInfo(
          width: width,
          height: height,
          orientation: orientation,
          frameMarker: marker,
          precision: bytes[i + 2],
          components: bytes[i + 7],
        );
      }
      if (marker == 0xE1 && !tagFound && i + length <= bytes.length) {
        // The first tag wins, as in every EXIF reader.
        final found = _exifOrientation(bytes, i + 2, i + length);
        if (found != null) {
          orientation = found;
          tagFound = true;
        }
      }
      if (marker == 0xDA) break; // the pixels start; no size was found
      i += length;
    }
    throw const ImageProcessingException(
      ImageErrorCode.unsupportedImage,
      'JPEG header is truncated or has no frame',
    );
  }

  /// The orientation in an EXIF block, or null.
  static int? _exifOrientation(Uint8List b, int start, int end) {
    // "Exif\0\0" then a TIFF header.
    if (end - start < 14 ||
        b[start] != 0x45 ||
        b[start + 1] != 0x78 ||
        b[start + 2] != 0x69 ||
        b[start + 3] != 0x66) {
      return null;
    }
    final t = start + 6;
    final little = b[t] == 0x49 && b[t + 1] == 0x49;
    final big = b[t] == 0x4D && b[t + 1] == 0x4D;
    if (!little && !big) return null;
    int u16(int o) => little ? b[o] | (b[o + 1] << 8) : (b[o] << 8) | b[o + 1];
    int u32(int o) => little
        ? b[o] | (b[o + 1] << 8) | (b[o + 2] << 16) | (b[o + 3] << 24)
        : (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];
    if (t + 8 > end || u16(t + 2) != 42) return null;
    final ifd = t + u32(t + 4);
    if (ifd + 2 > end) return null;
    final count = u16(ifd);
    for (var n = 0; n < count; n++) {
      final e = ifd + 2 + n * 12;
      if (e + 12 > end) return null;
      if (u16(e) == 0x0112 && u16(e + 2) == 3) {
        final v = u16(e + 8);
        return v >= 1 && v <= 8 ? v : null;
      }
    }
    return null;
  }
}

/// A copy of a JPEG with the EXIF orientation set to [orientation] (1 to 8), as
/// a camera would record it. Used to test how a decoder treats the tag.
Uint8List jpegWithExifOrientation(Uint8List jpeg, int orientation) {
  if (orientation < 1 || orientation > 8) {
    throw ArgumentError.value(
      orientation,
      'orientation',
      'EXIF orientation is 1 to 8',
    );
  }
  if (jpeg.length < 2 || jpeg[0] != 0xFF || jpeg[1] != 0xD8) {
    throw ArgumentError('not a JPEG');
  }
  final segment = <int>[
    0xFF, 0xE1, 0x00, 0x22, // APP1, length 34
    0x45, 0x78, 0x69, 0x66, 0x00, 0x00, // "Exif\0\0"
    0x49,
    0x49,
    0x2A,
    0x00,
    0x08,
    0x00,
    0x00,
    0x00, // little endian TIFF, IFD at 8
    0x01, 0x00, // one entry
    0x12,
    0x01,
    0x03,
    0x00,
    0x01,
    0x00,
    0x00,
    0x00,
    orientation,
    0x00,
    0x00,
    0x00,
    0x00, 0x00, 0x00, 0x00, // no next IFD
  ];
  return Uint8List.fromList([0xFF, 0xD8, ...segment, ...jpeg.sublist(2)]);
}
