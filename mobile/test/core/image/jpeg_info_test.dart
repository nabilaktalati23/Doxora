// Reading a JPEG's header: size and EXIF orientation, and refusing what is not a
// JPEG (core/image/jpeg_info.dart).
import 'dart:typed_data';

import 'package:document_app/core/image/image_exception.dart';
import 'package:document_app/core/image/jpeg_info.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List _jpeg(int w, int h) => Uint8List.fromList(
  img.encodeJpg(img.Image(width: w, height: h), quality: 80),
);

void main() {
  group('JpegInfo.parse', () {
    test('reads the stored size, and orientation 1 when there is no tag', () {
      final info = JpegInfo.parse(_jpeg(40, 30));
      expect((info.width, info.height), (40, 30));
      expect(info.orientation, 1);
      expect(info.swapsAxes, isFalse);
      expect(info.orientedSize, (40, 30));
    });

    test('reads every orientation that was written', () {
      for (var o = 1; o <= 8; o++) {
        final tagged = jpegWithExifOrientation(_jpeg(40, 30), o);
        final info = JpegInfo.parse(tagged);
        expect(info.orientation, o);
        expect((info.width, info.height), (40, 30));
        expect(info.orientedSize, o >= 5 ? (30, 40) : (40, 30));
      }
    });

    test('a neutral tag placed first wins over a later real one', () {
      final tagged = jpegWithExifOrientation(_jpeg(40, 30), 6);
      final neutralised = jpegWithExifOrientation(tagged, 1);
      expect(JpegInfo.parse(neutralised).orientation, 1);
    });

    test('rejects bytes that are not a JPEG', () {
      expect(
        () => JpegInfo.parse(Uint8List.fromList([1, 2, 3, 4, 5, 6])),
        throwsA(
          isA<ImageProcessingException>().having(
            (e) => e.code,
            'code',
            ImageErrorCode.unsupportedImage,
          ),
        ),
      );
    });

    test('rejects an empty or one-byte input', () {
      expect(
        () => JpegInfo.parse(Uint8List(0)),
        throwsA(isA<ImageProcessingException>()),
      );
      expect(
        () => JpegInfo.parse(Uint8List.fromList([0xFF])),
        throwsA(isA<ImageProcessingException>()),
      );
    });

    test('rejects a header cut off before the frame', () {
      final whole = _jpeg(40, 30);
      // Keep the start marker and a few bytes only.
      expect(
        () => JpegInfo.parse(Uint8List.sublistView(whole, 0, 12)),
        throwsA(
          isA<ImageProcessingException>().having(
            (e) => e.code,
            'code',
            ImageErrorCode.unsupportedImage,
          ),
        ),
      );
    });

    test('a PNG is not a JPEG', () {
      final png = Uint8List.fromList(
        img.encodePng(img.Image(width: 4, height: 4)),
      );
      expect(
        () => JpegInfo.parse(png),
        throwsA(isA<ImageProcessingException>()),
      );
    });
  });

  group('jpegWithExifOrientation', () {
    test(
      'refuses an orientation outside 1 to 8 and bytes that are not a JPEG',
      () {
        expect(
          () => jpegWithExifOrientation(_jpeg(8, 8), 0),
          throwsArgumentError,
        );
        expect(
          () => jpegWithExifOrientation(_jpeg(8, 8), 9),
          throwsArgumentError,
        );
        expect(
          () => jpegWithExifOrientation(Uint8List.fromList([1, 2, 3]), 3),
          throwsArgumentError,
        );
      },
    );

    test('leaves the pixels decodable', () {
      final tagged = jpegWithExifOrientation(_jpeg(16, 12), 6);
      final decoded = img.decodeJpg(tagged);
      expect(decoded, isNotNull);
    });

    test('does not change the original bytes it was given', () {
      final original = _jpeg(16, 12);
      final copy = Uint8List.fromList(original);
      jpegWithExifOrientation(original, 3);
      expect(original, copy);
    });
  });

  group('what a PDF needs to know', () {
    Uint8List patch(void Function(Uint8List b, int sof) f) {
      final b = _jpeg(40, 30);
      var i = 0;
      while (!(b[i] == 0xFF && b[i + 1] == 0xC0 && b[i + 2] == 0)) {
        i++;
      }
      f(b, i);
      return b;
    }

    test('a baseline colour JPEG: frame, precision and components are read and it can be embedded', () {
      final info = JpegInfo.parse(_jpeg(40, 30));
      expect(info.frameMarker, 0xC0);
      expect(info.precision, 8);
      expect(info.components, 3);
      expect(info.isPdfEmbeddable, isTrue);
    });

    test('only baseline and progressive, 8 bits, one or three components can be embedded', () {
      bool ok(Uint8List b) => JpegInfo.parse(b).isPdfEmbeddable;
      expect(ok(patch((b, i) => b[i + 1] = 0xC2)), isTrue); // progressive
      expect(ok(patch((b, i) => b[i + 9] = 1)), isTrue); // grey
      expect(ok(patch((b, i) => b[i + 1] = 0xC1)), isFalse); // extended
      expect(ok(patch((b, i) => b[i + 1] = 0xC9)), isFalse); // arithmetic
      expect(ok(patch((b, i) => b[i + 4] = 12)), isFalse); // 12 bits
      expect(ok(patch((b, i) => b[i + 9] = 4)), isFalse); // CMYK
      expect(ok(patch((b, i) => b[i + 9] = 2)), isFalse);
    });

    test('the end marker: at the end, with zero padding, but not cut or followed by data', () {
      final b = _jpeg(40, 30);
      expect(JpegInfo.endsWithEndMarker(b), isTrue);
      expect(
        JpegInfo.endsWithEndMarker(Uint8List.fromList([...b, 0, 0, 0])),
        isTrue,
      );
      expect(
        JpegInfo.endsWithEndMarker(Uint8List.sublistView(b, 0, b.length - 1)),
        isFalse,
      );
      expect(
        JpegInfo.endsWithEndMarker(Uint8List.fromList([...b, 1, 2])),
        isFalse,
      );
      expect(JpegInfo.endsWithEndMarker(Uint8List(0)), isFalse);
      expect(JpegInfo.endsWithEndMarker(Uint8List(10)), isFalse);
    });
  });
}
