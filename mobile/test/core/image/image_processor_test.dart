// Turning a photo into a page (core/image/dart/dart_image_processor.dart), with
// the decoder replaced by frames held in memory: the geometry, the filters, the
// files written and what is refused.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_exception.dart';
import 'package:document_app/core/image/image_frame.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../../support/fake_image_decoder.dart';
import '../../support/synthetic_scene.dart';

const _path = '/photos/page.jpg';

Matcher _failsWith(ImageErrorCode code) => throwsA(
  isA<ImageProcessingException>().having((e) => e.code, 'code', code),
);

double _mean(Uint8List px) => px.fold<int>(0, (s, v) => s + v) / px.length;

void main() {
  late Scene scene;
  late FakeImageDecoder decoder;
  late DartImageProcessor processor;
  late Directory dir;

  setUpAll(() {
    scene = makeScene(scenes['easy']!, w: 480, h: 640, seed: 5);
  });

  setUp(() {
    decoder = FakeImageDecoder({_path: scene.frame});
    processor = DartImageProcessor(decoder: decoder);
    dir = Directory.systemTemp.createTempSync('doxora_image_test_');
  });

  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  RenderParameters params({
    RenderFilter filter = RenderFilter.original,
    int turns = 0,
    double brightness = 0,
    double contrast = 0,
    Quad? corners,
  }) => RenderParameters(
    corners: corners ?? scene.truth,
    filter: filter,
    quarterTurns: turns,
    brightness: brightness,
    contrast: contrast,
  );

  group('renderPage', () {
    test('writes a JPEG of the reported size, whatever the filter', () async {
      for (final filter in RenderFilter.values) {
        final out = '${dir.path}/${filter.name}.jpg';
        final page = await processor.renderPage(
          sourcePath: _path,
          parameters: params(filter: filter),
          outputPath: out,
          longSide: 400,
        );
        expect(File(out).existsSync(), isTrue, reason: filter.name);
        expect(page.path, out);
        expect(page.bytes, File(out).lengthSync());
        final decoded = img.decodeJpg(File(out).readAsBytesSync())!;
        expect(
          (decoded.width, decoded.height),
          (page.width, page.height),
          reason: filter.name,
        );
        expect(math.max(page.width, page.height), 400, reason: filter.name);
      }
    });

    test('the page has the proportions of a sheet, not of the photo', () async {
      final page = await processor.renderPage(
        sourcePath: _path,
        parameters: params(),
        outputPath: '${dir.path}/a.jpg',
        longSide: 600,
      );
      expect(page.width / page.height, closeTo(1 / 1.414, 0.07));
      expect(page.height, greaterThan(page.width));
    });

    test(
      'a grayscale page has no colour, a black and white page only two values',
      () async {
        final gray = await processor.renderPage(
          sourcePath: _path,
          parameters: params(filter: RenderFilter.grayscale),
          outputPath: '${dir.path}/gray.jpg',
          longSide: 300,
        );
        final decoded = img.decodeJpg(File(gray.path).readAsBytesSync())!;
        var colourful = 0;
        for (final px in decoded) {
          if ((px.r - px.g).abs() > 3 || (px.g - px.b).abs() > 3) colourful++;
        }
        expect(colourful, lessThan(decoded.width * decoded.height ~/ 100));

        final bw = await processor.renderPage(
          sourcePath: _path,
          parameters: params(filter: RenderFilter.blackWhite),
          outputPath: '${dir.path}/bw.jpg',
          longSide: 300,
        );
        final bwImage = img.decodeJpg(File(bw.path).readAsBytesSync())!;
        var nearlyBlackOrWhite = 0;
        for (final px in bwImage) {
          if (px.r < 40 || px.r > 215) nearlyBlackOrWhite++;
        }
        expect(
          nearlyBlackOrWhite / (bwImage.width * bwImage.height),
          greaterThan(0.97),
        );
      },
    );

    test('decodes the photo only as large as the page needs', () async {
      await processor.renderPage(
        sourcePath: _path,
        parameters: params(),
        outputPath: '${dir.path}/small.jpg',
        longSide: 200,
      );
      final asked = decoder.requests.last!;
      expect(asked.$1, lessThan(scene.frame.width));
      expect(asked.$2, lessThan(scene.frame.height));
      // And not at its full size when the page is asked at a size the photo holds.
      await processor.renderPage(
        sourcePath: _path,
        parameters: params(),
        outputPath: '${dir.path}/full.jpg',
        longSide: 4000,
      );
      final full = decoder.requests.last!;
      expect(full.$1, scene.frame.width);
    });

    test('never makes a page larger than the photo holds', () async {
      final page = await processor.renderPage(
        sourcePath: _path,
        parameters: params(),
        outputPath: '${dir.path}/max.jpg',
        longSide: 4000,
      );
      expect(math.max(page.width, page.height), lessThan(700));
    });

    test('makes the folder of the output if it is missing', () async {
      final out = '${dir.path}/pages/deep/page.jpg';
      await processor.renderPage(
        sourcePath: _path,
        parameters: params(),
        outputPath: out,
        longSide: 200,
      );
      expect(File(out).existsSync(), isTrue);
    });

    test('leaves no temporary file behind', () async {
      await processor.renderPage(
        sourcePath: _path,
        parameters: params(),
        outputPath: '${dir.path}/clean.jpg',
        longSide: 200,
      );
      expect(
        dir.listSync().map((e) => e.path).where((p) => p.endsWith('.tmp')),
        isEmpty,
      );
    });

    test('replaces an earlier page at the same path', () async {
      final out = '${dir.path}/same.jpg';
      File(out).writeAsStringSync('old');
      await processor.renderPage(
        sourcePath: _path,
        parameters: params(),
        outputPath: out,
        longSide: 200,
      );
      expect(File(out).lengthSync(), greaterThan(100));
    });

    test('reports where the time went', () async {
      final page = await processor.renderPage(
        sourcePath: _path,
        parameters: params(filter: RenderFilter.blackWhite),
        outputPath: '${dir.path}/t.jpg',
        longSide: 300,
      );
      for (final d in [page.decode, page.warp, page.filter, page.encode]) {
        expect(d.isNegative, isFalse);
      }
      expect(page.total, page.decode + page.warp + page.filter + page.encode);
      expect(page.encode, greaterThan(Duration.zero));
    });

    test(
      'brightness lightens the page and contrast changes its spread',
      () async {
        final base = await processor.renderPreview(
          await processor.openProxy(_path),
          params(),
          longSide: 300,
        );
        final proxy = await processor.openProxy(_path);
        final bright = await processor.renderPreview(
          proxy,
          params(brightness: 0.5),
          longSide: 300,
        );
        final flat = await processor.renderPreview(
          proxy,
          params(contrast: -1),
          longSide: 300,
        );
        expect(_mean(bright.rgba), greaterThan(_mean(base.rgba)));
        int range(Uint8List px) {
          var lo = 255, hi = 0;
          for (var i = 0; i < px.length; i += 4) {
            lo = math.min(lo, px[i]);
            hi = math.max(hi, px[i]);
          }
          return hi - lo;
        }

        expect(range(flat.rgba), lessThan(range(base.rgba) ~/ 3));
      },
    );
  });

  group('turning the page', () {
    test('a quarter turn swaps the page\'s width and height', () async {
      final a = await processor.renderPage(
        sourcePath: _path,
        parameters: params(),
        outputPath: '${dir.path}/k0.jpg',
        longSide: 400,
      );
      final b = await processor.renderPage(
        sourcePath: _path,
        parameters: params(turns: 1),
        outputPath: '${dir.path}/k1.jpg',
        longSide: 400,
      );
      expect((b.width - a.height).abs(), lessThanOrEqualTo(2));
      expect((b.height - a.width).abs(), lessThanOrEqualTo(2));
    });

    test('the turned page is the straight page turned', () async {
      final proxy = await processor.openProxy(_path);
      final straight = await processor.renderPreview(
        proxy,
        params(),
        longSide: 300,
      );
      final reference = ImageFrame(
        straight.width,
        straight.height,
        straight.rgba,
      );
      for (final k in [1, 2, 3]) {
        final turned = await processor.renderPreview(
          proxy,
          params(turns: k),
          longSide: 300,
        );
        final expected = reference.rotated(k);
        expect(
          (turned.width - expected.width).abs(),
          lessThanOrEqualTo(2),
          reason: 'turns $k',
        );
        expect(
          (turned.height - expected.height).abs(),
          lessThanOrEqualTo(2),
          reason: 'turns $k',
        );
        // Compare on the common area, pixel by pixel.
        final w = math.min(turned.width, expected.width);
        final h = math.min(turned.height, expected.height);
        var sum = 0, n = 0;
        for (var y = 0; y < h; y++) {
          for (var x = 0; x < w; x++) {
            final a = (y * turned.width + x) * 4;
            final b = (y * expected.width + x) * 4;
            sum += (turned.rgba[a] - expected.rgba[b]).abs();
            n++;
          }
        }
        expect(sum / n, lessThan(10), reason: 'turns $k');
      }
    });

    test('four turns are no turn', () async {
      final proxy = await processor.openProxy(_path);
      final a = await processor.renderPreview(proxy, params(), longSide: 300);
      // quarterTurns itself is 0 to 3; turning by 3 and then 1 more is expressed
      // by the corners rotating a whole circle.
      final q = scene.truth!.rotated(1).rotated(1).rotated(1).rotated(1);
      final b = await processor.renderPreview(
        proxy,
        params(corners: q),
        longSide: 300,
      );
      expect((a.width, a.height), (b.width, b.height));
      expect(a.rgba, b.rgba);
    });
  });

  group('renderPreview and openProxy', () {
    test(
      'a proxy is at most the size asked and remembers the photo\'s size',
      () async {
        final proxy = await processor.openProxy(_path, longSide: 320);
        expect(
          math.max(proxy.frame.width, proxy.frame.height),
          lessThanOrEqualTo(320),
        );
        expect((proxy.sourceWidth, proxy.sourceHeight), (480, 640));
        expect(proxy.path, _path);
      },
    );

    test('a preview is raw opaque pixels of the size it says', () async {
      final proxy = await processor.openProxy(_path);
      final p = await processor.renderPreview(proxy, params(), longSide: 250);
      expect(p.rgba.length, p.width * p.height * 4);
      expect(math.max(p.width, p.height), lessThanOrEqualTo(250));
      for (var i = 3; i < p.rgba.length; i += 4) {
        expect(p.rgba[i], 255);
      }
    });

    test('the grayscale preview has equal channels, black and white only 0 and 255', () async {
      final proxy = await processor.openProxy(_path);
      final gray = await processor.renderPreview(
        proxy,
        params(filter: RenderFilter.grayscale),
        longSide: 200,
      );
      for (var i = 0; i < gray.rgba.length; i += 4) {
        expect(gray.rgba[i], gray.rgba[i + 1]);
        expect(gray.rgba[i], gray.rgba[i + 2]);
      }
      final bw = await processor.renderPreview(
        proxy,
        params(filter: RenderFilter.blackWhite),
        longSide: 200,
      );
      for (var i = 0; i < bw.rgba.length; i += 4) {
        expect(bw.rgba[i] == 0 || bw.rgba[i] == 255, isTrue);
      }
    });

    test('the same recipe on the same proxy gives the same pixels', () async {
      final proxy = await processor.openProxy(_path);
      final a = await processor.renderPreview(
        proxy,
        params(filter: RenderFilter.color),
        longSide: 200,
      );
      final b = await processor.renderPreview(
        proxy,
        params(filter: RenderFilter.color),
        longSide: 200,
      );
      expect(a.rgba, b.rgba);
    });

    test('the proxy is not changed by a preview', () async {
      final proxy = await processor.openProxy(_path);
      final before = Uint8List.fromList(proxy.frame.rgba);
      await processor.renderPreview(
        proxy,
        params(filter: RenderFilter.magicColor),
        longSide: 200,
      );
      expect(proxy.frame.rgba, before);
    });
  });

  group('detectInPhoto', () {
    test(
      'finds the page in the photo, asking the decoder for a small copy',
      () async {
        final d = await processor.detectInPhoto(_path);
        expect(d, isNotNull);
        expect(d!.isConfident, isTrue);
        expect(cornerError(d.corners, scene.truth!, 480, 640), lessThan(0.015));
        expect(decoder.requests.last!.$1, lessThanOrEqualTo(640));
      },
    );
  });

  group('invalid input', () {
    test(
      'corners that are not a page are refused, and nothing is written',
      () async {
        final crossed = Quad((1, 0), (0, 0), (1, 1), (0, 1));
        final tiny = Quad((0.4, 0.4), (0.45, 0.4), (0.45, 0.45), (0.4, 0.45));
        for (final bad in [crossed, tiny]) {
          final out = '${dir.path}/bad.jpg';
          await expectLater(
            processor.renderPage(
              sourcePath: _path,
              parameters: params(corners: bad),
              outputPath: out,
            ),
            _failsWith(ImageErrorCode.invalidCorners),
          );
          expect(File(out).existsSync(), isFalse);
          await expectLater(
            processor.renderPreview(
              await processor.openProxy(_path),
              params(corners: bad),
            ),
            _failsWith(ImageErrorCode.invalidCorners),
          );
        }
      },
    );

    test('a photo that is missing is unreadable', () async {
      await expectLater(
        processor.renderPage(
          sourcePath: '/nowhere.jpg',
          parameters: params(),
          outputPath: '${dir.path}/x.jpg',
        ),
        _failsWith(ImageErrorCode.unreadable),
      );
      await expectLater(
        processor.openProxy('/nowhere.jpg'),
        _failsWith(ImageErrorCode.unreadable),
      );
      await expectLater(
        processor.detectInPhoto('/nowhere.jpg'),
        _failsWith(ImageErrorCode.unreadable),
      );
    });

    test('sizes and quality outside what is accepted are refused', () {
      final p = params();
      Future<void> page({int longSide = 500, int quality = 85}) =>
          processor.renderPage(
            sourcePath: _path,
            parameters: p,
            outputPath: '${dir.path}/z.jpg',
            longSide: longSide,
            quality: quality,
          );
      expect(page(longSide: 10), throwsArgumentError);
      expect(page(longSide: 5000), throwsArgumentError);
      expect(page(quality: 0), throwsArgumentError);
      expect(page(quality: 101), throwsArgumentError);
      expect(processor.openProxy(_path, longSide: 10), throwsArgumentError);
    });

    test('an output that cannot be written is reported, not lost', () async {
      // The parent of the output is a file, so the folder cannot be made.
      final blocker = File('${dir.path}/blocker')..writeAsStringSync('x');
      await expectLater(
        processor.renderPage(
          sourcePath: _path,
          parameters: params(),
          outputPath: '${blocker.path}/page.jpg',
          longSide: 200,
        ),
        _failsWith(ImageErrorCode.outputFailed),
      );
    });

    test('recipes with numbers outside their range cannot be made', () {
      expect(() => RenderParameters(quarterTurns: 4), throwsArgumentError);
      expect(() => RenderParameters(quarterTurns: -1), throwsArgumentError);
      expect(() => RenderParameters(brightness: 1.5), throwsArgumentError);
      expect(() => RenderParameters(contrast: -2), throwsArgumentError);
      expect(
        () => RenderParameters(brightness: double.nan),
        throwsArgumentError,
      );
    });

    test('a recipe with no corners means the whole photo', () {
      expect(RenderParameters().corners, Quad.full());
    });
  });
}
