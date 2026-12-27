// The look of a page (P7-T3): sharpening, shadow removal before a filter, the
// two-step preview (straighten once, then only the look), and that the look
// reaches the saved page too.
import 'dart:io';
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/dart/filters.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../../support/fake_image_decoder.dart';
import '../../support/synthetic_scene.dart';

const _path = '/photos/page.jpg';

double _meanAbsDiff(Uint8List a, Uint8List b) {
  var s = 0;
  for (var i = 0; i < a.length; i++) {
    s += (a[i] - b[i]).abs();
  }
  return s / a.length;
}

double _mean(Uint8List px) => px.fold<int>(0, (s, v) => s + v) / px.length;

/// A grey picture with a soft vertical edge: dark on the left, light on the
/// right, over six columns.
Uint8List _softEdge(int w, int h) {
  final px = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final t = ((x - (w / 2 - 3)) / 6).clamp(0.0, 1.0);
      px[y * w + x] = (60 + 140 * t).round();
    }
  }
  return px;
}

void main() {
  group('sharpen', () {
    test('zero changes nothing', () {
      final px = _softEdge(40, 20);
      final copy = Uint8List.fromList(px);
      sharpen(px, 40, 20, amount: 0, channels: 1);
      expect(px, copy);
    });

    test(
      'steepens an edge: the dark side gets darker, the light side lighter',
      () {
        final px = _softEdge(40, 20);
        final before = Uint8List.fromList(px);
        sharpen(px, 40, 20, amount: 1, channels: 1);
        // Just beside the edge on each side.
        expect(px[10 * 40 + 17], lessThan(before[10 * 40 + 17]));
        expect(px[10 * 40 + 23], greaterThan(before[10 * 40 + 23]));
        // Far from the edge nothing moves.
        expect(px[10 * 40 + 2], before[10 * 40 + 2]);
        expect(px[10 * 40 + 37], before[10 * 40 + 37]);
      },
    );

    test('a stronger setting changes the picture more', () {
      final weak = _softEdge(40, 20), strong = _softEdge(40, 20);
      final base = _softEdge(40, 20);
      sharpen(weak, 40, 20, amount: 0.3, channels: 1);
      sharpen(strong, 40, 20, amount: 1, channels: 1);
      expect(_meanAbsDiff(strong, base), greaterThan(_meanAbsDiff(weak, base)));
    });

    test('stays within 0 to 255 and does not change a flat picture', () {
      final flat = Uint8List.fromList(List.filled(30 * 30, 128));
      sharpen(flat, 30, 30, amount: 1, channels: 1);
      expect(flat.every((v) => v == 128), isTrue);
      final extreme = Uint8List(30 * 30);
      for (var i = 0; i < extreme.length; i++) {
        extreme[i] = (i ~/ 30) % 2 == 0 ? 0 : 255;
      }
      sharpen(extreme, 30, 30, amount: 1, channels: 1);
      expect(extreme.every((v) => v >= 0 && v <= 255), isTrue);
    });

    test('works on colour: each channel on its own', () {
      final rgb = Uint8List(40 * 20 * 3);
      final grey = _softEdge(40, 20);
      for (var i = 0; i < grey.length; i++) {
        rgb[i * 3] = grey[i];
        rgb[i * 3 + 1] = grey[i] ~/ 2;
        rgb[i * 3 + 2] = 255 - grey[i];
      }
      final before = Uint8List.fromList(rgb);
      sharpen(rgb, 40, 20, amount: 1);
      expect(rgb, isNot(before));
      expect(rgb.length, before.length);
    });

    test('a picture too small to sharpen is left alone', () {
      final px = Uint8List.fromList([1, 2, 3, 4]);
      sharpen(px, 2, 2, amount: 1, channels: 1);
      expect(px, [1, 2, 3, 4]);
    });
  });

  test('rgbToGray weighs green most and keeps white and black', () {
    final rgb = Uint8List.fromList([
      255,
      255,
      255,
      0,
      0,
      0,
      0,
      255,
      0,
      255,
      0,
      0,
    ]);
    final gray = rgbToGray(rgb);
    expect(gray[0], 255);
    expect(gray[1], 0);
    expect(gray[2], greaterThan(gray[3]));
  });

  group('in place', () {
    /// The sharpening written the plain way, with a whole copy of the picture,
    /// to check the one that uses three rows.
    Uint8List plainSharpen(
      Uint8List src,
      int w,
      int h,
      double amount,
      int channels,
    ) {
      final k = amount * 1.5;
      final stride = w * channels;
      final across = Uint8List(src.length);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final x0 = x == 0 ? 0 : x - 1, x1 = x == w - 1 ? x : x + 1;
          for (var c = 0; c < channels; c++) {
            across[y * stride + x * channels + c] =
                (src[y * stride + x0 * channels + c] +
                    src[y * stride + x * channels + c] +
                    src[y * stride + x1 * channels + c]) ~/
                3;
          }
        }
      }
      final out = Uint8List.fromList(src);
      for (var y = 0; y < h; y++) {
        final up = (y == 0 ? 0 : y - 1) * stride, mid = y * stride;
        final down = (y == h - 1 ? y : y + 1) * stride;
        for (var i = 0; i < stride; i++) {
          final blur =
              (across[up + i] + across[mid + i] + across[down + i]) ~/ 3;
          final v = src[mid + i];
          final o = v + ((v - blur) * k).round();
          out[mid + i] = o < 0 ? 0 : (o > 255 ? 255 : o);
        }
      }
      return out;
    }

    Uint8List noise(int n, int seed) {
      final r = Random(seed);
      return Uint8List.fromList(List.generate(n, (_) => r.nextInt(256)));
    }

    test(
      'sharpening with three rows of memory is the same as with a whole copy',
      () {
        for (final (w, h, c) in [
          (17, 11, 1),
          (40, 25, 3),
          (3, 3, 1),
          (64, 5, 3),
        ]) {
          final src = noise(w * h * c, w + h);
          final expected = plainSharpen(src, w, h, 0.8, c);
          final got = Uint8List.fromList(src);
          sharpen(got, w, h, amount: 0.8, channels: c);
          expect(got, expected, reason: '${w}x$h, $c channels');
        }
      },
    );

    test('Auto in place gives the pixels the copying version gives, and changes only the buffer it is given', () {
      final src = Uint8List.fromList([
        for (var i = 0; i < 64 * 48; i++) ...[
          60 + (i % 90),
          70 + (i % 80),
          80 + (i % 70),
        ],
      ]);
      final keep = Uint8List.fromList(src);
      final copy = stretchLevels(src, 64, 48);
      expect(src, keep, reason: 'the copying version leaves its input');
      final inPlace = Uint8List.fromList(src);
      stretchLevelsInPlace(inPlace, 64, 48);
      expect(inPlace, copy);
    });

    test('Magic Color in place gives the pixels the copying version gives', () {
      final src = Uint8List.fromList([
        for (var i = 0; i < 128 * 96; i++) ...[
          100 + (i % 120) ~/ 2 + (i ~/ 128),
          110 + (i % 100) ~/ 2,
          90 + (i % 60),
        ],
      ]);
      final keep = Uint8List.fromList(src);
      final copy = evenLight(src, 128, 96);
      expect(src, keep);
      final inPlace = Uint8List.fromList(src);
      evenLightInPlace(inPlace, 128, 96);
      expect(inPlace, copy);
    });

    test('a flat page and a tiny one are left as they are by the in-place versions', () {
      final flat = Uint8List.fromList(List.filled(40 * 30 * 3, 200));
      final before = Uint8List.fromList(flat);
      stretchLevelsInPlace(flat, 40, 30);
      expect(flat, before);
      final tiny = Uint8List.fromList(
        List.generate(10 * 10 * 3, (i) => i % 250),
      );
      final tinyBefore = Uint8List.fromList(tiny);
      evenLightInPlace(tiny, 10, 10);
      expect(tiny, tinyBefore);
    });
  });

  group('on the processor', () {
    late Scene scene;
    late DartImageProcessor processor;
    late Directory dir;

    setUpAll(() {
      // A page lit unevenly: a shadow across it.
      scene = makeScene(scenes['shadow']!, w: 480, h: 640, seed: 5);
    });

    setUp(() {
      processor = DartImageProcessor(
        decoder: FakeImageDecoder({_path: scene.frame}),
      );
      dir = Directory.systemTemp.createTempSync('doxora_look_test_');
    });

    tearDown(() {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });

    RenderParameters params({
      RenderFilter filter = RenderFilter.original,
      double brightness = 0,
      double contrast = 0,
      double sharpness = 0,
      bool shadows = false,
    }) => RenderParameters(
      corners: scene.truth,
      filter: filter,
      brightness: brightness,
      contrast: contrast,
      sharpness: sharpness,
      shadowRemoval: shadows,
    );

    test('sharpness and shadow removal are recipes in range', () {
      expect(() => RenderParameters(sharpness: 1.2), throwsArgumentError);
      expect(() => RenderParameters(sharpness: -0.1), throwsArgumentError);
      expect(RenderParameters().shadowRemoval, isFalse);
      expect(RenderParameters().sharpness, 0);
    });

    group('the two-step preview', () {
      test(
        'warps once and gives the page the size a preview would have',
        () async {
          final proxy = await processor.openProxy(_path);
          final warped = await processor.warpPreview(
            proxy,
            params(),
            longSide: 500,
          );
          final direct = await processor.renderPreview(
            proxy,
            params(),
            longSide: 500,
          );
          expect(warped.width, direct.width);
          expect(warped.height, direct.height);
          expect(warped.rgb.length, warped.width * warped.height * 3);
        },
      );

      for (final filter in RenderFilter.values) {
        test(
          'the look of "${filter.name}" on a warped page matches the one-step preview',
          () async {
            final proxy = await processor.openProxy(_path);
            final p = params(filter: filter, brightness: 0.1, contrast: 0.2);
            final warped = await processor.warpPreview(proxy, p, longSide: 500);
            final two = await processor.lookPreview(warped, p);
            final one = await processor.renderPreview(proxy, p, longSide: 500);
            expect(two.width, one.width);
            expect(two.height, one.height);
            // Grey filters are warped as one channel in the one-step path, so a
            // pixel may differ by a rounding; the pictures are the same page.
            final tolerance = filter == RenderFilter.blackWhite ? 12.0 : 2.0;
            expect(_meanAbsDiff(two.rgba, one.rgba), lessThan(tolerance));
          },
        );
      }

      test('the warped page is not changed by looks', () async {
        final proxy = await processor.openProxy(_path);
        final warped = await processor.warpPreview(
          proxy,
          params(),
          longSide: 400,
        );
        final before = Uint8List.fromList(warped.rgb);
        for (final filter in RenderFilter.values) {
          await processor.lookPreview(
            warped,
            params(filter: filter, sharpness: 1, shadows: true),
          );
        }
        expect(warped.rgb, before);
      });

      test('a smaller warp is a smaller preview of the same page', () async {
        final proxy = await processor.openProxy(_path);
        final big = await processor.warpPreview(proxy, params(), longSide: 600);
        final small = await processor.warpPreview(
          proxy,
          params(),
          longSide: 300,
        );
        expect(small.width, lessThan(big.width));
        final aspectBig = big.width / big.height;
        final aspectSmall = small.width / small.height;
        expect((aspectBig - aspectSmall).abs(), lessThan(0.02));
      });
    });

    group('the look', () {
      Future<Uint8List> look(RenderParameters p) async {
        final proxy = await processor.openProxy(_path);
        final warped = await processor.warpPreview(proxy, p, longSide: 480);
        return (await processor.lookPreview(warped, p)).rgba;
      }

      test('Original with nothing set is the page as photographed', () async {
        final proxy = await processor.openProxy(_path);
        final warped = await processor.warpPreview(
          proxy,
          params(),
          longSide: 480,
        );
        final shown = await processor.lookPreview(warped, params());
        for (var i = 0; i < warped.width * warped.height; i += 97) {
          expect(shown.rgba[i * 4], warped.rgb[i * 3]);
          expect(shown.rgba[i * 4 + 1], warped.rgb[i * 3 + 1]);
          expect(shown.rgba[i * 4 + 2], warped.rgb[i * 3 + 2]);
        }
      });

      test('brightness lightens and contrast spreads', () async {
        final base = await look(params());
        final lighter = await look(params(brightness: 0.4));
        expect(_mean(lighter), greaterThan(_mean(base)));
        final flatter = await look(params(contrast: -0.6));
        // Less contrast: the spread of the values is smaller.
        double spread(Uint8List px) {
          final m = _mean(px);
          return px.fold<double>(0, (s, v) => s + (v - m) * (v - m)) /
              px.length;
        }

        expect(spread(flatter), lessThan(spread(base)));
      });

      test('sharpness changes the page, and only when asked', () async {
        final base = await look(params(filter: RenderFilter.color));
        final sharp = await look(
          params(filter: RenderFilter.color, sharpness: 1),
        );
        expect(_meanAbsDiff(base, sharp), greaterThan(0.2));
        final again = await look(params(filter: RenderFilter.color));
        expect(again, base);
      });

      test('shadow removal evens the light under Color, Grayscale and Black and white', () async {
        for (final filter in [
          RenderFilter.color,
          RenderFilter.grayscale,
          RenderFilter.blackWhite,
        ]) {
          final without = await look(params(filter: filter));
          final withIt = await look(params(filter: filter, shadows: true));
          expect(withIt, isNot(without), reason: filter.name);
        }
        // Under Grayscale the paper comes out lighter with it on: the light that
        // fell unevenly on it is divided out.
        final proxy = await processor.openProxy(_path);
        final warped = await processor.warpPreview(
          proxy,
          params(),
          longSide: 480,
        );
        final a = await processor.lookPreview(
          warped,
          params(filter: RenderFilter.grayscale),
        );
        final b = await processor.lookPreview(
          warped,
          params(filter: RenderFilter.grayscale, shadows: true),
        );
        expect(_mean(b.rgba), greaterThan(_mean(a.rgba)));
      });

      test('shadow removal leaves Original as photographed, and Magic Color needs no switch', () async {
        expect(await look(params(shadows: true)), await look(params()));
        expect(
          await look(params(filter: RenderFilter.magicColor, shadows: true)),
          await look(params(filter: RenderFilter.magicColor)),
        );
      });

      test('grey filters give equal channels, black and white only 0 and 255, with every setting on', () async {
        final grey = await look(
          params(filter: RenderFilter.grayscale, shadows: true, sharpness: 0.7),
        );
        for (var i = 0; i < grey.length; i += 4 * 53) {
          expect(grey[i], grey[i + 1]);
          expect(grey[i], grey[i + 2]);
        }
        final bw = await look(
          params(
            filter: RenderFilter.blackWhite,
            shadows: true,
            sharpness: 0.7,
          ),
        );
        for (var i = 0; i < bw.length; i += 4 * 53) {
          expect(bw[i] == 0 || bw[i] == 255, isTrue);
        }
      });
    });

    test('the saved page carries the same look: sharpness and shadows reach the file', () async {
      Future<Uint8List> saved(RenderParameters p, String name) async {
        final out = '${dir.path}/$name.jpg';
        await processor.renderPage(
          sourcePath: _path,
          parameters: p,
          outputPath: out,
          longSide: 400,
        );
        final decoded = img.decodeJpg(File(out).readAsBytesSync())!;
        return decoded.getBytes(order: img.ChannelOrder.rgb);
      }

      final plain = await saved(params(filter: RenderFilter.color), 'plain');
      final sharp = await saved(
        params(filter: RenderFilter.color, sharpness: 1),
        'sharp',
      );
      final shadowless = await saved(
        params(filter: RenderFilter.color, shadows: true),
        'shadowless',
      );
      expect(_meanAbsDiff(plain, sharp), greaterThan(0.2));
      expect(_meanAbsDiff(plain, shadowless), greaterThan(0.5));
    });
  });
}
