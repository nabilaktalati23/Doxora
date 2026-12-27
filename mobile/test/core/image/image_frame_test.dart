// Frames and their turning: validation, quarter turns, EXIF orientations
// (core/image/image_frame.dart).
import 'dart:typed_data';

import 'package:document_app/core/image/image_frame.dart';
import 'package:flutter_test/flutter_test.dart';

/// A 3 x 2 frame whose six pixels are numbered 0 to 5 in the red channel:
///
///     0 1 2
///     3 4 5
ImageFrame _numbered() {
  final px = Uint8List(3 * 2 * 4);
  for (var i = 0; i < 6; i++) {
    px[i * 4] = i;
    px[i * 4 + 3] = 255;
  }
  return ImageFrame(3, 2, px);
}

/// The red channel row by row, for comparing with a picture drawn in a test.
List<List<int>> _rows(ImageFrame f) => [
  for (var y = 0; y < f.height; y++)
    [for (var x = 0; x < f.width; x++) f.rgba[(y * f.width + x) * 4]],
];

void main() {
  group('validation', () {
    test('refuses a size of zero or less', () {
      expect(() => ImageFrame(0, 4, Uint8List(0)), throwsArgumentError);
      expect(() => ImageFrame(4, -1, Uint8List(0)), throwsArgumentError);
      expect(() => GrayFrame(0, 4), throwsArgumentError);
    });

    test('refuses bytes that do not match the size', () {
      expect(() => ImageFrame(2, 2, Uint8List(15)), throwsArgumentError);
      expect(() => ImageFrame(2, 2, Uint8List(17)), throwsArgumentError);
      expect(() => GrayFrame(2, 2, Uint8List(5)), throwsArgumentError);
    });

    test('accepts exact sizes', () {
      expect(ImageFrame(2, 2, Uint8List(16)).width, 2);
      expect(GrayFrame(3, 3).pixels.length, 9);
    });
  });

  group('rotated', () {
    test('a quarter turn clockwise', () {
      // 0 1 2      3 0
      // 3 4 5  ->  4 1
      //            5 2
      expect(_rows(_numbered().rotated(1)), [
        [3, 0],
        [4, 1],
        [5, 2],
      ]);
    });

    test('a half turn', () {
      expect(_rows(_numbered().rotated(2)), [
        [5, 4, 3],
        [2, 1, 0],
      ]);
    });

    test('three quarter turns clockwise (one anticlockwise)', () {
      expect(_rows(_numbered().rotated(3)), [
        [2, 5],
        [1, 4],
        [0, 3],
      ]);
    });

    test('zero and four turns give the same picture', () {
      final f = _numbered();
      expect(identical(f.rotated(0), f), isTrue);
      expect(_rows(f.rotated(4)), _rows(f));
    });

    test('four quarter turns one after another come back', () {
      final f = _numbered();
      final back = f.rotated(1).rotated(1).rotated(1).rotated(1);
      expect(_rows(back), _rows(f));
    });

    test('a turn swaps width and height', () {
      final r = _numbered().rotated(1);
      expect((r.width, r.height), (2, 3));
    });

    test('negative turns count the other way', () {
      expect(_rows(_numbered().rotated(-1)), _rows(_numbered().rotated(3)));
    });
  });

  group('withExifOrientation', () {
    // What EXIF says each value means: where the stored top-left pixel appears.
    // 1 upright, 2 mirrored, 3 half turn, 4 mirrored vertically, 5 transposed,
    // 6 turned clockwise, 7 transverse, 8 turned anticlockwise.
    final expected = <int, List<List<int>>>{
      1: [
        [0, 1, 2],
        [3, 4, 5],
      ],
      2: [
        [2, 1, 0],
        [5, 4, 3],
      ],
      3: [
        [5, 4, 3],
        [2, 1, 0],
      ],
      4: [
        [3, 4, 5],
        [0, 1, 2],
      ],
      5: [
        [0, 3],
        [1, 4],
        [2, 5],
      ],
      6: [
        [3, 0],
        [4, 1],
        [5, 2],
      ],
      7: [
        [5, 2],
        [4, 1],
        [3, 0],
      ],
      8: [
        [2, 5],
        [1, 4],
        [0, 3],
      ],
    };
    for (final entry in expected.entries) {
      test('orientation ${entry.key}', () {
        expect(_rows(_numbered().withExifOrientation(entry.key)), entry.value);
      });
    }

    test('refuses a value outside 1 to 8', () {
      expect(() => _numbered().withExifOrientation(0), throwsArgumentError);
      expect(() => _numbered().withExifOrientation(9), throwsArgumentError);
    });

    test('keeps every pixel (nothing lost or duplicated)', () {
      for (var o = 1; o <= 8; o++) {
        final out = _numbered().withExifOrientation(o);
        final seen = _rows(out).expand((r) => r).toList()..sort();
        expect(seen, [0, 1, 2, 3, 4, 5], reason: 'orientation $o');
      }
    });
  });
}
