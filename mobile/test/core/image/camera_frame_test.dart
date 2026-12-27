// What the live preview adds to the engine: reading a camera's luminance plane
// (core/image/dart/camera_frame.dart), searching brightness alone, and the
// worker that does both off the main isolate (core/image/live_page_finder.dart).
import 'dart:typed_data';

import 'package:document_app/core/image/dart/camera_frame.dart';
import 'package:document_app/core/image/dart/dart_page_detector.dart';
import 'package:document_app/core/image/dart/gray_ops.dart';
import 'package:document_app/core/image/image_frame.dart';
import 'package:document_app/core/image/live_page_finder.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/synthetic_scene.dart';

/// A plane of [w] x [h] whose pixel (x, y) is `(x + 3 * y) % 251`, rows [stride]
/// bytes apart, the padding filled with 7.
Uint8List _plane(int w, int h, int stride) {
  final p = Uint8List(stride * h)..fillRange(0, stride * h, 7);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      p[y * stride + x] = (x + 3 * y) % 251;
    }
  }
  return p;
}

void main() {
  group('GrayFrame.rotated', () {
    final g = GrayFrame(3, 2, Uint8List.fromList([0, 1, 2, 3, 4, 5]));

    test('turns clockwise like the colour frame', () {
      expect(g.rotated(1).pixels, [3, 0, 4, 1, 5, 2]);
      expect((g.rotated(1).width, g.rotated(1).height), (2, 3));
      expect(g.rotated(2).pixels, [5, 4, 3, 2, 1, 0]);
      expect(g.rotated(3).pixels, [2, 5, 1, 4, 0, 3]);
    });

    test('zero and four turns are the same frame', () {
      expect(identical(g.rotated(0), g), isTrue);
      expect(g.rotated(4).pixels, g.pixels);
    });

    test('agrees with the colour frame for every turn', () {
      final rgba = Uint8List(3 * 2 * 4);
      for (var i = 0; i < 6; i++) {
        rgba[i * 4] = i;
        rgba[i * 4 + 3] = 255;
      }
      final color = ImageFrame(3, 2, rgba);
      for (var k = 0; k < 4; k++) {
        final c = color.rotated(k);
        final expected = [
          for (var i = 0; i < c.width * c.height; i++) c.rgba[i * 4],
        ];
        expect(g.rotated(k).pixels, expected, reason: 'turns $k');
      }
    });
  });

  group('grayFromYPlane', () {
    test(
      'averages samples of each block and ignores the padding of the rows',
      () {
        // 16 x 8 with rows 24 apart, reduced by 4: a 4 x 2 picture.
        final plane = _plane(16, 8, 24);
        final g = grayFromYPlane(y: plane, width: 16, height: 8, rowStride: 24);
        expect((g.width, g.height), (4, 2));
        // Block (0, 0) samples x in {1, 2}, y in {1, 2}.
        int at(int x, int y) => (x + 3 * y) % 251;
        expect(g.pixels[0], (at(1, 1) + at(2, 1) + at(1, 2) + at(2, 2)) >> 2);
        // No pixel can come from the padding (7) unless the picture says 7.
        final fromPadding = Uint8List.fromList(g.pixels)
            .where((v) => v == 7)
            .length;
        expect(fromPadding, lessThanOrEqualTo(1));
      },
    );

    test('a padded plane gives the same picture as a tight one', () {
      final tight = grayFromYPlane(
        y: _plane(32, 16, 32),
        width: 32,
        height: 16,
        rowStride: 32,
      );
      final padded = grayFromYPlane(
        y: _plane(32, 16, 64),
        width: 32,
        height: 16,
        rowStride: 64,
      );
      expect(padded.pixels, tight.pixels);
    });

    test('turns the picture upright', () {
      final plane = _plane(32, 16, 32);
      final flat = grayFromYPlane(
        y: plane,
        width: 32,
        height: 16,
        rowStride: 32,
      );
      final turned = grayFromYPlane(
        y: plane,
        width: 32,
        height: 16,
        rowStride: 32,
        quarterTurns: 1,
      );
      expect((turned.width, turned.height), (flat.height, flat.width));
      expect(turned.pixels, flat.rotated(1).pixels);
    });

    test('a factor of one keeps every pixel', () {
      final g = grayFromYPlane(
        y: _plane(8, 6, 8),
        width: 8,
        height: 6,
        rowStride: 8,
        factor: 1,
      );
      expect((g.width, g.height), (8, 6));
    });

    test('refuses planes and numbers that cannot be right', () {
      final plane = _plane(16, 8, 16);
      expect(
        () => grayFromYPlane(y: plane, width: 0, height: 8, rowStride: 16),
        throwsArgumentError,
      );
      expect(
        () => grayFromYPlane(y: plane, width: 16, height: 8, rowStride: 8),
        throwsArgumentError,
      );
      expect(
        () => grayFromYPlane(
          y: plane.sublist(0, 50),
          width: 16,
          height: 8,
          rowStride: 16,
        ),
        throwsArgumentError,
      );
      expect(
        () => grayFromYPlane(
          y: plane,
          width: 16,
          height: 8,
          rowStride: 16,
          factor: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => grayFromYPlane(
          y: plane,
          width: 16,
          height: 8,
          rowStride: 16,
          quarterTurns: 4,
        ),
        throwsArgumentError,
      );
      expect(
        () => grayFromYPlane(
          y: plane,
          width: 16,
          height: 8,
          rowStride: 16,
          factor: 32,
        ),
        throwsArgumentError,
      );
    });
  });

  group('findPageInGray', () {
    test('finds what the colour search finds', () {
      final scene = makeScene(scenes['easy']!, w: 480, h: 640, seed: 5);
      final a = findPage(scene.frame)!;
      final b = findPageInGray(toGray(scene.frame))!;
      expect(b.corners, a.corners);
      expect(b.isConfident, a.isConfident);
    });

    test('refuses a picture under 32 px', () {
      expect(() => findPageInGray(GrayFrame(20, 200)), throwsArgumentError);
    });
  });

  group('LivePageFinder (the worker isolate)', () {
    /// The scene as a sensor would hand it over: turned a quarter anticlockwise
    /// (so one clockwise turn makes it upright), padded rows.
    LumaFrame sensorFrame(Scene scene, {int pad = 16}) {
      final upright = toGray(scene.frame);
      final sideways = upright.rotated(3);
      final stride = sideways.width + pad;
      final y = Uint8List(stride * sideways.height);
      for (var row = 0; row < sideways.height; row++) {
        y.setRange(
          row * stride,
          row * stride + sideways.width,
          sideways.pixels,
          row * sideways.width,
        );
      }
      return LumaFrame(
        y: y,
        width: sideways.width,
        height: sideways.height,
        rowStride: stride,
        quarterTurns: 1,
      );
    }

    test('finds the page in a sideways, padded camera frame', () async {
      final scene = makeScene(scenes['easy']!, w: 960, h: 1280, seed: 5);
      final finder = await LivePageFinder.start();
      addTearDown(finder.close);
      final result = await finder.analyse(sensorFrame(scene));
      expect(result.detection, isNotNull);
      expect(result.detection!.isConfident, isTrue);
      expect(
        cornerError(result.detection!.corners, scene.truth!, 960, 1280),
        lessThan(0.02),
      );
      expect(result.prepare, greaterThan(Duration.zero));
      expect(result.search, greaterThan(Duration.zero));
    });

    test('says nothing was found in a blank frame', () async {
      final finder = await LivePageFinder.start();
      addTearDown(finder.close);
      final blank = LumaFrame(
        y: Uint8List.fromList(List.filled(640 * 480, 120)),
        width: 640,
        height: 480,
        rowStride: 640,
        quarterTurns: 1,
      );
      final result = await finder.analyse(blank);
      expect(
        result.detection == null || !result.detection!.isConfident,
        isTrue,
      );
    });

    test('is busy while it works and takes one frame at a time', () async {
      final scene = makeScene(scenes['easy']!, w: 480, h: 640, seed: 5);
      final finder = await LivePageFinder.start();
      addTearDown(finder.close);
      expect(finder.busy, isFalse);
      final first = finder.analyse(sensorFrame(scene));
      expect(finder.busy, isTrue);
      expect(() => finder.analyse(sensorFrame(scene)), throwsStateError);
      await first;
      expect(finder.busy, isFalse);
      // And it can go again.
      await finder.analyse(sensorFrame(scene));
    });

    test(
      'a bad frame is an error for that frame, and the worker carries on',
      () async {
        final finder = await LivePageFinder.start();
        addTearDown(finder.close);
        final bad = LumaFrame(
          y: Uint8List(10),
          width: 640,
          height: 480,
          rowStride: 640,
          quarterTurns: 1,
        );
        await expectLater(finder.analyse(bad), throwsStateError);
        final scene = makeScene(scenes['easy']!, w: 480, h: 640, seed: 5);
        final ok = await finder.analyse(sensorFrame(scene));
        expect(ok.detection, isNotNull);
      },
    );

    test('closing stops it and refuses more work', () async {
      final finder = await LivePageFinder.start();
      await finder.close();
      await finder.close(); // twice is fine
      final scene = makeScene(scenes['easy']!, w: 480, h: 640, seed: 5);
      expect(() => finder.analyse(sensorFrame(scene)), throwsStateError);
    });

    test(
      'closing while a frame is being analysed ends that frame with an error',
      () async {
        final scene = makeScene(scenes['easy']!, w: 480, h: 640, seed: 5);
        final finder = await LivePageFinder.start();
        final pending = finder.analyse(sensorFrame(scene));
        final outcome = expectLater(pending, throwsStateError);
        await finder.close();
        await outcome;
      },
    );
  });
}
