// The rules of the compression that need no PDF (P8-T8): which images are left
// alone, how far an image is brought down at each level, the limits of file
// size, space and memory, and the re-encoding of a bitmap into a smaller JPEG
// (features/pdf_tools/data/image_reencoder.dart). The PDFium side is measured on
// the phone (docs/measurements/p8-t8).
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/features/pdf_tools/data/image_reencoder.dart';
import 'package:document_app/features/pdf_tools/domain/compress_level.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

CompressImageInfo _info({
  int width = 1654,
  int height = 2339,
  double dpi = 200,
  int dataBytes = 2000000,
  int bits = 24,
  int colorspace = 2,
  String filter = 'DCTDecode',
}) => CompressImageInfo(
  width: width,
  height: height,
  dpi: dpi,
  dataBytes: dataBytes,
  bitsPerPixel: bits,
  colorspace: colorspace,
  filter: filter,
);

/// A bitmap in PDFium's order (blue green red [alpha]) with a gradient and some
/// noise, [stride] bytes a row.
Uint8List _bitmap(
  int w,
  int h,
  int channels, {
  int stride = 0,
  int alpha = 255,
}) {
  final rowBytes = stride == 0 ? w * channels : stride;
  final bytes = Uint8List(rowBytes * h);
  final random = math.Random(7);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final o = y * rowBytes + x * channels;
      final v = ((x * 255) ~/ w + random.nextInt(30)).clamp(0, 255);
      for (var c = 0; c < (channels == 4 ? 3 : channels); c++) {
        bytes[o + c] = (v + c * 20).clamp(0, 255);
      }
      if (channels == 4) bytes[o + 3] = alpha;
    }
  }
  return bytes;
}

void main() {
  group('the levels', () {
    test('are the agreed ones', () {
      expect(CompressLevel.light.maxDpi, 220);
      expect(CompressLevel.light.quality, 85);
      expect(CompressLevel.balanced.maxDpi, 150);
      expect(CompressLevel.balanced.quality, 70);
      expect(CompressLevel.strong.maxDpi, 110);
      expect(CompressLevel.strong.quality, 50);
    });

    test('a picture is brought down to the dpi of the level', () {
      final scan = _info(dpi: 300);
      expect(CompressPolicy.targetWidth(scan, CompressLevel.balanced), 827);
      expect(CompressPolicy.targetWidth(scan, CompressLevel.strong), 606);
      expect(CompressPolicy.targetWidth(scan, CompressLevel.light), 1213);
    });

    test(
      'a picture within 10% of the dpi, or of unknown dpi, keeps its size',
      () {
        expect(
          CompressPolicy.targetWidth(_info(dpi: 160), CompressLevel.balanced),
          1654,
        );
        expect(
          CompressPolicy.targetWidth(_info(dpi: 0), CompressLevel.strong),
          1654,
        );
        expect(
          CompressPolicy.targetWidth(_info(dpi: 100), CompressLevel.strong),
          1654,
        );
      },
    );

    test('a picture is never made wider, nor narrower than 32 pixels', () {
      expect(
        CompressPolicy.targetWidth(
          _info(width: 40, dpi: 9000),
          CompressLevel.strong,
        ),
        32,
      );
      expect(
        CompressPolicy.targetWidth(_info(dpi: 1000), CompressLevel.light),
        lessThanOrEqualTo(1654),
      );
    });
  });

  group('which pictures are left alone', () {
    test('an ordinary scan is taken', () {
      expect(CompressPolicy.skipReason(_info()), isNull);
      expect(CompressPolicy.skipReason(_info(filter: 'FlateDecode')), isNull);
      expect(CompressPolicy.skipReason(_info(filter: '')), isNull);
    });

    test('small pictures are not worth it', () {
      expect(
        CompressPolicy.skipReason(_info(dataBytes: 5000)),
        ImageSkip.small,
      );
      expect(
        CompressPolicy.skipReason(_info(width: 64, height: 64)),
        ImageSkip.small,
      );
      expect(CompressPolicy.skipReason(_info(height: 90)), ImageSkip.small);
    });

    test('a picture of too many pixels would take too much memory', () {
      expect(
        CompressPolicy.skipReason(_info(width: 6000, height: 6000)),
        ImageSkip.tooBig,
      );
    });

    test('kinds JPEG makes worse are left alone', () {
      expect(
        CompressPolicy.skipReason(_info(bits: 1, colorspace: 1)),
        ImageSkip.kind,
      );
      expect(
        CompressPolicy.skipReason(_info(colorspace: 10)),
        ImageSkip.kind,
        reason: 'indexed',
      );
      expect(
        CompressPolicy.skipReason(_info(colorspace: 0)),
        ImageSkip.kind,
        reason: 'unknown',
      );
      expect(
        CompressPolicy.skipReason(
          _info(filter: 'CCITTFaxDecode', bits: 8, colorspace: 1),
        ),
        ImageSkip.kind,
      );
      expect(
        CompressPolicy.skipReason(_info(filter: 'JBIG2Decode')),
        ImageSkip.kind,
      );
      expect(
        CompressPolicy.skipReason(_info(filter: 'JPXDecode')),
        ImageSkip.kind,
      );
    });

    test('grey, RGB, CMYK and ICC-based pictures are taken', () {
      for (final cs in [1, 2, 3, 4, 5, 7]) {
        expect(
          CompressPolicy.skipReason(_info(colorspace: cs, bits: 8)),
          isNull,
          reason: '$cs',
        );
      }
    });
  });

  group('the limits', () {
    test('the largest file taken is above the largest measured (218.6 MB)', () {
      expect(CompressLimits.maxSourceBytes, greaterThan(218607636));
      expect(CompressResourceCheck.tooLarge(218607636), isFalse);
      expect(
        CompressResourceCheck.tooLarge(CompressLimits.maxSourceBytes),
        isFalse,
      );
      expect(
        CompressResourceCheck.tooLarge(CompressLimits.maxSourceBytes + 1),
        isTrue,
      );
    });

    test('space and memory are asked for in proportion to the file', () {
      const mb = 1024 * 1024;
      expect(CompressLimits.diskNeeded(100 * mb), 200 * mb + 10 * mb + 50 * mb);
      expect(CompressLimits.memoryNeeded(100 * mb), 200 * mb + 150 * mb);
    });

    ResourceSnapshot snapshot({int free = 1 << 40, int memory = 1 << 40}) =>
        ResourceSnapshot(
          freeBytes: free,
          availableMemoryBytes: memory,
          memoryThresholdBytes: 0,
          lowMemory: false,
        );

    test('the check refuses for space first, then for memory', () {
      const size = 100 * 1024 * 1024;
      expect(CompressResourceCheck.evaluate(size, snapshot()).ok, isTrue);
      final space = CompressResourceCheck.evaluate(size, snapshot(free: 1000));
      expect(space.kind, MergeResourceVerdictKind.notEnoughSpace);
      expect(space.needed, CompressLimits.diskNeeded(size));
      final memory = CompressResourceCheck.evaluate(
        size,
        snapshot(memory: 1000),
      );
      expect(memory.kind, MergeResourceVerdictKind.notEnoughMemory);
      expect(memory.needed, CompressLimits.memoryNeeded(size));
    });

    test('a result must be at least 5% smaller, a picture at least 10%', () {
      expect(CompressLimits.minSaving, 0.05);
      expect(CompressLimits.imageGain, 0.9);
    });
  });

  group('re-encoding a bitmap', () {
    ReencodeJob job(
      Uint8List bytes, {
      int w = 400,
      int h = 300,
      int channels = 3,
      int stride = 0,
      int target = 400,
      int quality = 70,
    }) => ReencodeJob(
      bytes: bytes,
      width: w,
      height: h,
      stride: stride == 0 ? w * channels : stride,
      channels: channels,
      targetWidth: target,
      quality: quality,
    );

    test('a colour bitmap becomes a JPEG of the same size', () {
      final out = reencodeImage(job(_bitmap(400, 300, 3)));
      expect(out, isNotNull);
      final decoded = img.decodeJpg(out!)!;
      expect((decoded.width, decoded.height), (400, 300));
    });

    test('brought down it has the target width and the same proportions', () {
      final out = reencodeImage(job(_bitmap(400, 300, 3), target: 200));
      final decoded = img.decodeJpg(out!)!;
      expect(decoded.width, 200);
      expect(decoded.height, 150);
    });

    test('a lower quality makes a smaller file', () {
      final bytes = _bitmap(400, 300, 3);
      final high = reencodeImage(job(bytes, quality: 85))!.length;
      final low = reencodeImage(job(bytes, quality: 50))!.length;
      expect(low, lessThan(high));
      final small = reencodeImage(job(bytes, quality: 50, target: 200))!.length;
      expect(small, lessThan(low));
    });

    test(
      'colours are kept in the order PDFium gives them (blue green red)',
      () {
        // A solid red bitmap: blue 0, green 0, red 255.
        final bytes = Uint8List(100 * 100 * 3);
        for (var i = 0; i < bytes.length; i += 3) {
          bytes[i + 2] = 255;
        }
        final decoded = img.decodeJpg(
          reencodeImage(job(bytes, w: 100, h: 100, target: 100, quality: 90))!,
        )!;
        final pixel = decoded.getPixel(50, 50);
        expect(pixel.r, greaterThan(220));
        expect(pixel.g, lessThan(40));
        expect(pixel.b, lessThan(40));
      },
    );

    test('a row longer than the pixels (stride) is read right', () {
      final bytes = _bitmap(100, 100, 3, stride: 320);
      final out = reencodeImage(
        job(bytes, w: 100, h: 100, stride: 320, target: 100),
      );
      final decoded = img.decodeJpg(out!)!;
      expect((decoded.width, decoded.height), (100, 100));
    });

    test('a grey bitmap stays grey', () {
      final out = reencodeImage(
        job(_bitmap(200, 200, 1), w: 200, h: 200, channels: 1, target: 200),
      );
      final decoded = img.decodeJpg(out!)!;
      final pixel = decoded.getPixel(100, 100);
      expect((pixel.r - pixel.g).abs(), lessThan(4));
      expect((pixel.g - pixel.b).abs(), lessThan(4));
      expect(
        pixel.r,
        inInclusiveRange(100, 140),
        reason: 'the grey level of the input',
      );
    });

    test('a bitmap with an alpha that is all opaque is taken', () {
      final out = reencodeImage(
        job(_bitmap(200, 200, 4), w: 200, h: 200, channels: 4, target: 200),
      );
      expect(out, isNotNull);
    });

    test('a spare fourth byte (BGRx) is not taken for transparency', () {
      final out = reencodeImage(
        ReencodeJob(
          bytes: _bitmap(200, 200, 4, alpha: 0),
          width: 200,
          height: 200,
          stride: 800,
          channels: 4,
          targetWidth: 200,
          quality: 70,
          checkAlpha: false,
        ),
      );
      expect(out, isNotNull);
    });

    test('a bitmap with transparent parts is left alone', () {
      expect(
        reencodeImage(
          job(
            _bitmap(200, 200, 4, alpha: 128),
            w: 200,
            h: 200,
            channels: 4,
            target: 200,
          ),
        ),
        isNull,
      );
    });

    test('a bitmap of a kind it does not know is left alone', () {
      expect(
        reencodeImage(
          job(Uint8List(100 * 100 * 2), w: 100, h: 100, channels: 2),
        ),
        isNull,
      );
    });
  });
}
