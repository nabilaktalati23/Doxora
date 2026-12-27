// Page detection (core/image/dart): the kinds of picture that matter, judged
// against the true corners, plus the pictures with no page and invalid input.
import 'dart:typed_data';

import 'package:document_app/core/image/dart/dart_page_detector.dart';
import 'package:document_app/core/image/image_frame.dart';
import 'package:document_app/core/image/page_detector.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/synthetic_scene.dart';

const _w = 480, _h = 640;

void main() {
  group('finds the page and its corners', () {
    // Every kind of picture where a page is there to be found. The finder must
    // be confident and within 1.5% of the diagonal, overlapping the true page by
    // at least 95%.
    const found = [
      'easy',
      'rotated',
      'shadow',
      'low contrast',
      'perspective',
      'low light',
      'page fills the frame',
      'two pages',
      'receipt',
    ];
    for (final name in found) {
      test(name, () {
        final scene = makeScene(scenes[name]!, w: _w, h: _h, seed: 3);
        final d = findPage(scene.frame);
        expect(d, isNotNull, reason: 'no page found');
        expect(d!.isConfident, isTrue, reason: 'confidence ${d.confidence}');
        final error = cornerError(d.corners, scene.truth!, _w, _h);
        expect(error, lessThanOrEqualTo(0.015), reason: 'corner error $error');
        expect(quadIou(d.corners, scene.truth!), greaterThanOrEqualTo(0.95));
        expect(d.corners.isUsable, isTrue);
      });
    }
  });

  group('a picture with no page', () {
    for (final name in ['wood, no page', 'objects, no page']) {
      test('$name is not accepted', () {
        final scene = makeScene(scenes[name]!, w: _w, h: _h, seed: 3);
        final d = findPage(scene.frame);
        // Either nothing was found, or the finder does not believe what it found.
        expect(d == null || !d.isConfident, isTrue);
      });
    }

    test('a blank white frame', () {
      final frame = ImageFrame(
        _w,
        _h,
        Uint8List.fromList(List.filled(_w * _h * 4, 255)),
      );
      final d = findPage(frame);
      expect(d == null || !d.isConfident, isTrue);
    });

    test('a black frame', () {
      final px = Uint8List(_w * _h * 4);
      for (var i = 3; i < px.length; i += 4) {
        px[i] = 255;
      }
      final d = findPage(ImageFrame(_w, _h, px));
      expect(d == null || !d.isConfident, isTrue);
    });

    test('a smooth gradient', () {
      final px = Uint8List(_w * _h * 4);
      for (var y = 0; y < _h; y++) {
        for (var x = 0; x < _w; x++) {
          final v = (x * 255 / _w).round();
          final i = (y * _w + x) * 4;
          px[i] = v;
          px[i + 1] = v;
          px[i + 2] = v;
          px[i + 3] = 255;
        }
      }
      final d = findPage(ImageFrame(_w, _h, px));
      expect(d == null || !d.isConfident, isTrue);
    });
  });

  group('what it returns', () {
    test('corners are fractions of the frame, in clockwise order from the top left', () {
      final scene = makeScene(scenes['easy']!, w: _w, h: _h, seed: 5);
      final d = findPage(scene.frame)!;
      final q = d.corners;
      expect(q.topLeft.$1, lessThan(q.topRight.$1));
      expect(q.topLeft.$2, lessThan(q.bottomLeft.$2));
      expect(q.bottomRight.$1, greaterThan(q.bottomLeft.$1));
      expect(q.bottomRight.$2, greaterThan(q.topRight.$2));
      expect(q.isConvex, isTrue);
      expect(d.confidence, inInclusiveRange(0.0, 1.0));
      expect(d.elapsed, greaterThan(Duration.zero));
    });

    test('says which cue found the page', () {
      final scene = makeScene(scenes['easy']!, w: _w, h: _h, seed: 5);
      expect(DetectionMethod.values, contains(findPage(scene.frame)!.method));
    });

    test('a frame four times larger gives the same corners', () {
      final small = makeScene(scenes['rotated']!, w: _w, h: _h, seed: 4);
      final large = makeScene(
        scenes['rotated']!,
        w: _w * 2,
        h: _h * 2,
        seed: 4,
      );
      final a = findPage(small.frame)!;
      final b = findPage(large.frame)!;
      // Same scene at two scales: the corners as fractions agree closely.
      expect(cornerError(a.corners, b.corners, _w, _h), lessThan(0.012));
    });

    test('is deterministic: the same frame gives the same corners', () {
      final scene = makeScene(scenes['perspective']!, w: _w, h: _h, seed: 6);
      final a = findPage(scene.frame)!;
      final b = findPage(scene.frame)!;
      expect(a.corners, b.corners);
    });

    test('does not change the frame it is given', () {
      final scene = makeScene(scenes['shadow']!, w: _w, h: _h, seed: 7);
      final before = Uint8List.fromList(scene.frame.rgba);
      findPage(scene.frame);
      expect(scene.frame.rgba, before);
    });
  });

  group('the asynchronous detector (runs in an isolate)', () {
    test('gives the same answer as the synchronous search', () async {
      final scene = makeScene(scenes['easy']!, w: _w, h: _h, seed: 8);
      final sync = findPage(scene.frame)!;
      final async = await const DartPageDetector().detect(scene.frame);
      expect(async, isNotNull);
      expect(async!.corners, sync.corners);
      expect(async.isConfident, sync.isConfident);
      expect(async.method, sync.method);
    });

    test('returns null when there is nothing to find', () async {
      final px = Uint8List.fromList(List.filled(_w * _h * 4, 128));
      final d = await const DartPageDetector().detect(ImageFrame(_w, _h, px));
      expect(d == null || !d.isConfident, isTrue);
    });

    test('keeps the caller\'s pixels (they are copied, not taken)', () async {
      final scene = makeScene(scenes['easy']!, w: _w, h: _h, seed: 8);
      final before = Uint8List.fromList(scene.frame.rgba);
      await const DartPageDetector().detect(scene.frame);
      expect(scene.frame.rgba, before);
    });
  });

  group('invalid input', () {
    test('a frame under 32 px on a side is refused, before any work', () {
      final tiny = ImageFrame(16, 16, Uint8List(16 * 16 * 4));
      expect(() => findPage(tiny), throwsArgumentError);
      expect(() => const DartPageDetector().detect(tiny), throwsArgumentError);
      final thin = ImageFrame(640, 20, Uint8List(640 * 20 * 4));
      expect(() => findPage(thin), throwsArgumentError);
    });

    test('a frame whose bytes do not match its size cannot be made', () {
      expect(() => ImageFrame(100, 100, Uint8List(10)), throwsArgumentError);
    });

    test('a frame of exactly the smallest size is searched', () {
      final px = Uint8List.fromList(List.filled(32 * 32 * 4, 200));
      expect(() => findPage(ImageFrame(32, 32, px)), returnsNormally);
    });
  });
}
