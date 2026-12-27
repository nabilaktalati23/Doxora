import 'dart:typed_data';

import 'package:document_app/features/pdf_tools/domain/compress_level.dart';
import 'package:image/image.dart' as img;

/// What is known about an image drawn on a page before it is touched (read
/// from PDFium's metadata of the image object).
class CompressImageInfo {
  const CompressImageInfo({
    required this.width,
    required this.height,
    required this.dpi,
    required this.dataBytes,
    required this.bitsPerPixel,
    required this.colorspace,
    required this.filter,
  });

  final int width;
  final int height;

  /// Dots per inch on the page, 0 if unknown.
  final double dpi;

  /// The bytes of the image as stored (compressed).
  final int dataBytes;
  final int bitsPerPixel;

  /// PDFium's `FPDF_COLORSPACE_*` number.
  final int colorspace;

  /// The last filter of the image's data (`DCTDecode`, `FlateDecode`, ...), empty
  /// if it has none.
  final String filter;
}

/// Why an image is left alone.
enum ImageSkip {
  /// Too small to be worth it.
  small,

  /// So many pixels that decoding it would take too much memory.
  tooBig,

  /// Of a kind JPEG makes worse (one bit per pixel, indexed colours, the
  /// formats made for black and white scans) or that is not understood.
  kind,
}

/// The rules of which images are touched and how far they are brought down.
abstract final class CompressPolicy {
  /// PDFium's `FPDF_COLORSPACE_*` numbers that are taken: DeviceGray, DeviceRGB,
  /// DeviceCMYK, CalGray, CalRGB, ICCBased. The others (Lab, Separation, DeviceN,
  /// Indexed, Pattern, unknown) are left alone.
  static const Set<int> colorspaces = {1, 2, 3, 4, 5, 7};

  /// The filters taken. Black and white scan formats (CCITT, JBIG2) and JPEG
  /// 2000 are left alone.
  static const Set<String> filters = {
    '',
    'DCTDecode',
    'FlateDecode',
    'LZWDecode',
    'RunLengthDecode',
  };

  /// Null if the image is to be written again; else why not.
  static ImageSkip? skipReason(CompressImageInfo image) {
    if (image.dataBytes < CompressLimits.minImageBytes ||
        image.width < CompressLimits.minImageSide ||
        image.height < CompressLimits.minImageSide) {
      return ImageSkip.small;
    }
    if (image.width * image.height > CompressLimits.maxImagePixels) {
      return ImageSkip.tooBig;
    }
    if (image.bitsPerPixel < 8 ||
        !colorspaces.contains(image.colorspace) ||
        !filters.contains(image.filter)) {
      return ImageSkip.kind;
    }
    return null;
  }

  /// The width in pixels the image is brought down to: the same if it is not
  /// more than 10 % above what [level] allows (or its dpi is not known).
  static int targetWidth(CompressImageInfo image, CompressLevel level) {
    if (image.dpi <= 0 || image.dpi <= level.maxDpi * 1.1) return image.width;
    final scaled = (image.width * level.maxDpi / image.dpi).round();
    return scaled.clamp(32, image.width);
  }
}

/// One image to be written again: its decoded bitmap as PDFium hands it over.
class ReencodeJob {
  const ReencodeJob({
    required this.bytes,
    required this.width,
    required this.height,
    required this.stride,
    required this.channels,
    required this.targetWidth,
    required this.quality,
    this.checkAlpha = true,
  });

  /// The bitmap: [stride] bytes a row, [channels] bytes a pixel in the order
  /// PDFium uses (grey, or blue green red, or blue green red and alpha).
  final Uint8List bytes;
  final int width;
  final int height;
  final int stride;
  final int channels;
  final int targetWidth;
  final int quality;

  /// For a four-channel bitmap: whether the fourth byte is an alpha channel
  /// (blue green red alpha, which an image with a mask has) or is not used (blue
  /// green red and a spare byte, which PDFium also hands over).
  final bool checkAlpha;
}

/// Brings one image down: the pixels are made smaller if [ReencodeJob.targetWidth]
/// is less than its width, and written as a JPEG of [ReencodeJob.quality]. Null
/// if the image has transparent parts (the page would show it wrong), which is
/// then left alone. It touches no PDF and uses only the bytes it is given, so it
/// can run in another isolate.
Uint8List? reencodeImage(ReencodeJob job) {
  final channels = job.channels;
  if (channels != 1 && channels != 3 && channels != 4) return null;
  if (channels == 4 && job.checkAlpha) {
    // A mask becomes the fourth channel of the bitmap: any alpha but full means
    // the image has transparency.
    for (var y = 0; y < job.height; y++) {
      final row = y * job.stride;
      for (var x = 0; x < job.width; x++) {
        if (job.bytes[row + x * 4 + 3] != 255) return null;
      }
    }
  }
  img.Image image;
  if (channels == 1) {
    // The encoder reads three channels from a colour image; a grey one is made
    // grey in all three (a one-channel image would come out red).
    image = img.Image(width: job.width, height: job.height, numChannels: 3);
    for (var y = 0; y < job.height; y++) {
      final row = y * job.stride;
      for (var x = 0; x < job.width; x++) {
        final v = job.bytes[row + x];
        image.setPixelRgb(x, y, v, v, v);
      }
    }
  } else {
    image = img.Image.fromBytes(
      width: job.width,
      height: job.height,
      bytes: job.bytes.buffer,
      bytesOffset: job.bytes.offsetInBytes,
      rowStride: job.stride,
      numChannels: channels,
      order: channels == 3 ? img.ChannelOrder.bgr : img.ChannelOrder.bgra,
    );
    if (channels == 4) image = image.convert(numChannels: 3);
  }
  if (job.targetWidth < job.width) {
    image = img.copyResize(
      image,
      width: job.targetWidth,
      interpolation: img.Interpolation.average,
    );
  }
  return img.encodeJpg(image, quality: job.quality);
}
