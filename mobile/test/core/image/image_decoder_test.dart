// Reading real files through the engine's codecs (core/image/image_decoder.dart):
// sizes, orientation, refusal of what is not a picture, and the whole path from
// a JPEG file to a page file, leaving the original untouched.
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/image_decoder.dart';
import 'package:document_app/core/image/image_exception.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/core/image/jpeg_info.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../../support/synthetic_scene.dart';

/// A 40 x 20 picture, red on the left half and blue on the right half.
Uint8List _redBlueJpeg() {
  final image = img.Image(width: 40, height: 20);
  for (var y = 0; y < 20; y++) {
    for (var x = 0; x < 40; x++) {
      image.setPixelRgb(x, y, x < 20 ? 230 : 20, 20, x < 20 ? 20 : 230);
    }
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 95));
}

bool _isRed(img.Pixel p) => p.r > 150 && p.b < 100;
bool _isBlue(img.Pixel p) => p.b > 150 && p.r < 100;

Future<(int, int, String)> _look(
  ImageDecoder decoder,
  String path, {
  int? width,
  int? height,
}) async {
  final f = await decoder.decode(path, width: width, height: height);
  // Describe the picture by its size and where red is.
  String at(int x, int y) {
    final i = (y * f.width + x) * 4;
    final r = f.rgba[i], b = f.rgba[i + 2];
    return r > 150 && b < 100 ? 'R' : (b > 150 && r < 100 ? 'B' : '?');
  }

  final layout =
      '${at(2, 2)}${at(f.width - 3, 2)}${at(2, f.height - 3)}${at(f.width - 3, f.height - 3)}';
  return (
    f.width,
    f.height,
    layout,
  ); // top left, top right, bottom left, bottom right
}

void main() {
  late Directory dir;
  const decoder = DartUiImageDecoder();

  setUp(() {
    dir = Directory.systemTemp.createTempSync('doxora_decoder_test_');
  });

  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  String write(String name, Uint8List bytes) {
    final f = File('${dir.path}/$name')..writeAsBytesSync(bytes);
    return f.path;
  }

  group('size and orientation', () {
    testWidgets('an upright JPEG', (tester) async {
      await tester.runAsync(() async {
        final path = write('a.jpg', _redBlueJpeg());
        expect(await decoder.sizeOf(path), (40, 20));
        expect(await _look(decoder, path), (40, 20, 'RBRB'));
      });
    });

    testWidgets(
      'orientation 6 is turned a quarter clockwise: 20 x 40, red on top',
      (tester) async {
        await tester.runAsync(() async {
          final path = write(
            'o6.jpg',
            jpegWithExifOrientation(_redBlueJpeg(), 6),
          );
          expect(await decoder.sizeOf(path), (20, 40));
          expect(await _look(decoder, path), (20, 40, 'RRBB'));
        });
      },
    );

    testWidgets(
      'orientation 8 is turned a quarter anticlockwise: red at the bottom',
      (tester) async {
        await tester.runAsync(() async {
          final path = write(
            'o8.jpg',
            jpegWithExifOrientation(_redBlueJpeg(), 8),
          );
          expect(await decoder.sizeOf(path), (20, 40));
          expect(await _look(decoder, path), (20, 40, 'BBRR'));
        });
      },
    );

    testWidgets('orientation 3 is a half turn: red on the right', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final path = write(
          'o3.jpg',
          jpegWithExifOrientation(_redBlueJpeg(), 3),
        );
        expect(await decoder.sizeOf(path), (40, 20));
        expect(await _look(decoder, path), (40, 20, 'BRBR'));
      });
    });

    testWidgets('a smaller size is asked for as the picture is seen', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final path = write(
          'o6.jpg',
          jpegWithExifOrientation(_redBlueJpeg(), 6),
        );
        final (w, h, layout) = await _look(
          decoder,
          path,
          width: 10,
          height: 20,
        );
        expect((w, h), (10, 20));
        expect(layout, 'RRBB');
      });
    });

    testWidgets('a PNG has no orientation to apply', (tester) async {
      await tester.runAsync(() async {
        final image = img.Image(width: 30, height: 12);
        final path = write('a.png', Uint8List.fromList(img.encodePng(image)));
        expect(await decoder.sizeOf(path), (30, 12));
        final f = await decoder.decode(path);
        expect((f.width, f.height), (30, 12));
      });
    });

    testWidgets('does not change the file it reads', (tester) async {
      await tester.runAsync(() async {
        final bytes = jpegWithExifOrientation(_redBlueJpeg(), 6);
        final path = write('keep.jpg', bytes);
        await decoder.decode(path);
        await decoder.decode(path, width: 10, height: 20);
        expect(File(path).readAsBytesSync(), bytes);
      });
    });
  });

  group('invalid input', () {
    testWidgets('a missing file is unreadable', (tester) async {
      await tester.runAsync(() async {
        for (final call in [
          () => decoder.sizeOf('${dir.path}/missing.jpg'),
          () => decoder.decode('${dir.path}/missing.jpg'),
        ]) {
          await expectLater(
            call(),
            throwsA(
              isA<ImageProcessingException>().having(
                (e) => e.code,
                'code',
                ImageErrorCode.unreadable,
              ),
            ),
          );
        }
      });
    });

    testWidgets('bytes that are not a picture are not supported', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final path = write(
          'junk.jpg',
          Uint8List.fromList(List.generate(500, (i) => i % 251)),
        );
        await expectLater(
          decoder.decode(path),
          throwsA(
            isA<ImageProcessingException>().having(
              (e) => e.code,
              'code',
              ImageErrorCode.unsupportedImage,
            ),
          ),
        );
      });
    });

    testWidgets('an empty file is not supported', (tester) async {
      await tester.runAsync(() async {
        final path = write('empty.jpg', Uint8List(0));
        await expectLater(
          decoder.decode(path),
          throwsA(isA<ImageProcessingException>()),
        );
      });
    });

    testWidgets('only one of width and height is a mistake', (tester) async {
      await tester.runAsync(() async {
        final path = write('a.jpg', _redBlueJpeg());
        expect(() => decoder.decode(path, width: 10), throwsArgumentError);
        expect(
          () => decoder.decode(path, width: 0, height: 5),
          throwsArgumentError,
        );
      });
    });
  });

  group('from a file to a page', () {
    testWidgets(
      'makes a page from a real JPEG and leaves the photo as it was',
      (tester) async {
        await tester.runAsync(() async {
          final scene = makeScene(scenes['easy']!, w: 480, h: 640, seed: 5);
          final image = img.Image.fromBytes(
            width: 480,
            height: 640,
            bytes: scene.frame.rgba.buffer,
            numChannels: 4,
          );
          final photo = jpegWithExifOrientation(
            Uint8List.fromList(img.encodeJpg(image, quality: 92)),
            1,
          );
          final source = write('photo.jpg', photo);
          final before = File(source).readAsBytesSync();
          final stamp = File(source).lastModifiedSync();

          const processor = DartImageProcessor();
          final detection = await processor.detectInPhoto(source);
          expect(detection, isNotNull);
          expect(detection!.isConfident, isTrue);
          expect(
            cornerError(detection.corners, scene.truth!, 480, 640),
            lessThan(0.02),
          );

          final out = '${dir.path}/page.jpg';
          final page = await processor.renderPage(
            sourcePath: source,
            parameters: RenderParameters(
              corners: detection.corners,
              filter: RenderFilter.color,
            ),
            outputPath: out,
            longSide: 500,
          );
          final decoded = img.decodeJpg(File(out).readAsBytesSync())!;
          expect((decoded.width, decoded.height), (page.width, page.height));
          expect(page.width, lessThan(page.height));

          // D-35: the original is exactly as it was.
          expect(File(source).readAsBytesSync(), before);
          expect(File(source).lastModifiedSync(), stamp);
        });
      },
    );

    testWidgets(
      'a photo taken sideways (orientation 6) gives an upright page',
      (tester) async {
        await tester.runAsync(() async {
          // The scene turned onto its side, as a camera held in landscape stores it,
          // with the tag that says how to turn it back.
          final scene = makeScene(scenes['easy']!, w: 480, h: 640, seed: 5);
          final upright = img.Image.fromBytes(
            width: 480,
            height: 640,
            bytes: scene.frame.rgba.buffer,
            numChannels: 4,
          );
          final sideways = img.copyRotate(
            upright,
            angle: -90,
          ); // stored 640 x 480
          final photo = jpegWithExifOrientation(
            Uint8List.fromList(img.encodeJpg(sideways, quality: 92)),
            6,
          );
          final source = write('sideways.jpg', photo);

          const processor = DartImageProcessor();
          expect(await decoder.sizeOf(source), (480, 640)); // as it is seen
          final detection = await processor.detectInPhoto(source);
          expect(detection, isNotNull);
          expect(
            cornerError(detection!.corners, scene.truth!, 480, 640),
            lessThan(0.02),
          );
        });
      },
    );
  });

  // Colour helpers are only used above; keep them referenced for readability.
  test('colour helpers classify clear cases', () {
    final red = img.Image(width: 1, height: 1)..setPixelRgb(0, 0, 230, 20, 20);
    final blue = img.Image(width: 1, height: 1)..setPixelRgb(0, 0, 20, 20, 230);
    expect(_isRed(red.getPixel(0, 0)), isTrue);
    expect(_isBlue(blue.getPixel(0, 0)), isTrue);
    expect(_isRed(blue.getPixel(0, 0)), isFalse);
  });
}
