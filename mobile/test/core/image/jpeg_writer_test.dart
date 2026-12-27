// The JPEG writer (core/image/jpeg_writer.dart). The grayscale test guards a
// real defect found while writing the engine: the image package reads a
// one-channel pixel as red only, so grayscale pages came out red.
import 'dart:typed_data';

import 'package:document_app/core/image/jpeg_writer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  group('encodeJpegGray', () {
    for (final value in [0, 90, 180, 255]) {
      test('a grey of $value comes back grey, not red', () {
        final jpeg = encodeJpegGray(
          Uint8List.fromList(List.filled(64 * 64, value)),
          64,
          64,
          95,
        );
        final p = img.decodeJpg(jpeg)!.getPixel(20, 20);
        expect(p.r, closeTo(value, 4));
        expect(p.g, closeTo(value, 4));
        expect(p.b, closeTo(value, 4));
      });
    }

    test('a gradient keeps its order of brightness', () {
      final px = Uint8List(64 * 64);
      for (var y = 0; y < 64; y++) {
        for (var x = 0; x < 64; x++) {
          px[y * 64 + x] = x * 4;
        }
      }
      final decoded = img.decodeJpg(encodeJpegGray(px, 64, 64, 95))!;
      expect(decoded.getPixel(8, 30).r, lessThan(decoded.getPixel(32, 30).r));
      expect(decoded.getPixel(32, 30).r, lessThan(decoded.getPixel(56, 30).r));
    });

    test('works on a view into a larger buffer', () {
      final big = Uint8List(1000);
      big.fillRange(100, 100 + 16 * 16, 200);
      final view = Uint8List.sublistView(big, 100, 100 + 16 * 16);
      final p = img.decodeJpg(encodeJpegGray(view, 16, 16, 95))!.getPixel(8, 8);
      expect(p.g, closeTo(200, 6));
    });
  });

  group('encodeJpegRgb', () {
    test('keeps the colours', () {
      final px = Uint8List(64 * 64 * 3);
      for (var i = 0; i < 64 * 64; i++) {
        px[i * 3] = 200;
        px[i * 3 + 1] = 60;
        px[i * 3 + 2] = 30;
      }
      final p = img.decodeJpg(encodeJpegRgb(px, 64, 64, 95))!.getPixel(30, 30);
      expect(p.r, closeTo(200, 6));
      expect(p.g, closeTo(60, 6));
      expect(p.b, closeTo(30, 6));
    });

    test('a lower quality makes a smaller file', () {
      final px = Uint8List(128 * 128 * 3);
      for (var i = 0; i < px.length; i++) {
        px[i] = (i * 7 + (i ~/ 3) * 13) & 255;
      }
      expect(
        encodeJpegRgb(px, 128, 128, 40).length,
        lessThan(encodeJpegRgb(px, 128, 128, 95).length),
      );
    });
  });
}
