// The final render of a scan (P7-T4, features/editor/data/storage_final_renderer.dart):
// each page made as the editor's saved settings say, the original JPEG reused
// where that is safe, pictures kept under a fingerprint so that nothing is made
// twice, one page at a time with progress and cancellation, and the originals
// never touched.
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/core/image/jpeg_info.dart';
import 'package:document_app/core/image/page_detector.dart';
import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/editor/data/storage_final_renderer.dart';
import 'package:document_app/features/editor/domain/final_pages_pdf.dart';
import 'package:document_app/features/editor/domain/final_renderer.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/document_test_kit.dart';
import '../support/fake_image_decoder.dart';
import '../support/pdf_reader.dart';
import '../support/scan_kit.dart';
import '../support/sha256.dart';
import '../support/synthetic_scene.dart';

/// The real processor, counting what it is asked and able to fail on a page.
class _Processor implements ImageProcessor {
  _Processor(this.inner);

  final DartImageProcessor inner;
  final List<RenderParameters> rendered = [];
  final List<int> longSides = [];
  int? failOnCall;
  void Function(int call)? onRender;

  @override
  Future<RenderedPage> renderPage({
    required String sourcePath,
    required RenderParameters parameters,
    required String outputPath,
    int longSide = 2339,
    int quality = 85,
  }) async {
    final call = rendered.length;
    rendered.add(parameters);
    longSides.add(longSide);
    onRender?.call(call);
    if (failOnCall == call) throw StateError('the disk is full');
    return inner.renderPage(
      sourcePath: sourcePath,
      parameters: parameters,
      outputPath: outputPath,
      longSide: longSide,
      quality: quality,
    );
  }

  @override
  Future<PhotoProxy> openProxy(String path, {int longSide = 1600}) =>
      inner.openProxy(path, longSide: longSide);

  @override
  Future<PreviewImage> renderPreview(
    PhotoProxy proxy,
    RenderParameters parameters, {
    int longSide = 1300,
  }) => inner.renderPreview(proxy, parameters, longSide: longSide);

  @override
  Future<WarpedPage> warpPreview(
    PhotoProxy proxy,
    RenderParameters parameters, {
    int longSide = 1200,
  }) => inner.warpPreview(proxy, parameters, longSide: longSide);

  @override
  Future<PreviewImage> lookPreview(
    WarpedPage page,
    RenderParameters parameters,
  ) => inner.lookPreview(page, parameters);

  @override
  Future<PageDetection?> detectInPhoto(String path) =>
      inner.detectInPhoto(path);
}

Quad _crop() => Quad((0.1, 0.12), (0.9, 0.1), (0.88, 0.9), (0.12, 0.92));

void main() {
  late TestLibrary lib;
  late DocumentStorage storage;
  late Directory cache;
  late ScanKit kit;
  late _Processor processor;
  late StorageFinalRenderer renderer;
  late Scene scene;

  setUpAll(() {
    scene = makeScene(scenes['easy']!, w: 480, h: 640, seed: 3);
  });

  setUp(() async {
    lib = await TestLibrary.open();
    storage = lib.storage;
    cache = Directory.systemTemp.createTempSync('doxora_final_');
    kit = ScanKit(storage, cache);
  });

  tearDown(() async {
    await lib.dispose();
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  });

  /// A scan of [count] pages whose originals the fake decoder answers for.
  Future<(String, List<ScanPage>)> scan(int count) async {
    final (id, pages) = await kit.scan(count);
    final photos = {
      for (final p in pages)
        storage.storage.resolve(p.originalPath).path: scene.frame,
    };
    processor = _Processor(
      DartImageProcessor(decoder: FakeImageDecoder(photos)),
    );
    renderer = StorageFinalRenderer(storage: storage, processor: processor);
    return (id, pages);
  }

  Future<ScanPage> edit(
    ScanPage page,
    PageParameters Function(PageParameters) f,
  ) => storage.pages.updateParameters(page.id, f(page.parameters));

  Future<void> setLook(
    ScanPage page, {
    PageFilter? filter,
    List<double>? corners,
    int? turns,
  }) => edit(
    page,
    (p) => p.copyWith(filter: filter, corners: corners, quarterTurns: turns),
  );

  String processedFolder(String documentId) =>
      '${lib.directory.path}/pages/$documentId/processed';

  List<File> processedFiles(String documentId) {
    final dir = Directory(processedFolder(documentId));
    return dir.existsSync() ? dir.listSync().whereType<File>().toList() : [];
  }

  group('what is reused and what is made', () {
    test('a page with the whole photo and the Original look is its own JPEG, not re-encoded', () async {
      final (id, pages) = await scan(2);
      final hash = sha256Hex(
        storage.storage.resolve(pages[0].originalPath).readAsBytesSync(),
      );
      final done = await renderer.renderDocument(id);
      expect(done.length, 2);
      expect(done[0].kind, FinalPageKind.passthrough);
      expect(done[0].path, pages[0].originalPath);
      expect(done[0].rotation, 0);
      expect(processor.rendered, isEmpty);
      expect(processedFiles(id), isEmpty);
      expect(
        done[0].bytes,
        storage.storage.resolve(pages[0].originalPath).lengthSync(),
      );
      expect(
        sha256Hex(storage.storage.resolve(done[0].path).readAsBytesSync()),
        hash,
      );
      expect(done[0].imageWidth, 40);
      expect(done[0].imageHeight, 30);
    });

    test(
      'a crop that is the photo within a hair is still the whole photo',
      () async {
        final (id, pages) = await scan(1);
        await setLook(
          pages[0],
          corners: [0.001, 0, 1, 0.001, 0.999, 1, 0, 0.999],
        );
        final done = await renderer.renderDocument(id);
        expect(done.single.kind, FinalPageKind.passthrough);
      },
    );

    test('the turn of a page is given as a rotation, added to the phone\'s orientation', () async {
      final (id, pages) = await scan(1);
      final original = storage.storage.resolve(pages[0].originalPath);
      for (final (orientation, exif) in [(1, 0), (3, 180), (6, 90), (8, 270)]) {
        original.writeAsBytesSync(
          jpegWithExifOrientation(
            Uint8List.fromList(img.encodeJpg(img.Image(width: 40, height: 30))),
            orientation,
          ),
        );
        for (var turns = 0; turns < 4; turns++) {
          await setLook(pages[0], turns: turns);
          final page = (await storage.pages.get(pages[0].id))!;
          final done = await renderer.renderDocument(id);
          expect(
            done.single.kind,
            FinalPageKind.passthrough,
            reason: 'orientation $orientation',
          );
          expect(
            done.single.rotation,
            (exif + 90 * turns) % 360,
            reason: 'orientation $orientation, $turns turns',
          );
          expect(page.parameters.quarterTurns, turns);
        }
      }
      expect(processor.rendered, isEmpty);
    });

    test('the displayed size swaps with a quarter turn', () async {
      final (id, pages) = await scan(1);
      await setLook(pages[0], turns: 1);
      final page = (await renderer.renderDocument(id)).single;
      expect(page.rotation, 90);
      expect(page.displayWidth, page.imageHeight);
      expect(page.displayHeight, page.imageWidth);
    });

    test('a photo with a mirrored orientation cannot be passed through: it is rendered upright', () async {
      final (id, pages) = await scan(1);
      storage.storage
          .resolve(pages[0].originalPath)
          .writeAsBytesSync(
            jpegWithExifOrientation(
              Uint8List.fromList(
                img.encodeJpg(img.Image(width: 40, height: 30)),
              ),
              2,
            ),
          );
      final done = await renderer.renderDocument(id);
      expect(done.single.kind, FinalPageKind.rendered);
      expect(done.single.rotation, 0);
    });

    test('a file that is not a JPEG is rendered into one', () async {
      final (id, pages) = await scan(1);
      storage.storage.resolve(pages[0].originalPath).writeAsBytesSync([
        1,
        2,
        3,
        4,
        5,
      ]);
      final done = await renderer.renderDocument(id);
      expect(done.single.kind, FinalPageKind.rendered);
    });

    test('any crop, filter or adjustment makes a new picture, written in processed/', () async {
      final (id, pages) = await scan(1);
      await setLook(pages[0], corners: _crop().toList());
      final done = (await renderer.renderDocument(
        id,
        quality: FinalQuality.standard,
      )).single;
      expect(done.kind, FinalPageKind.rendered);
      expect(done.path, startsWith('pages/$id/processed/${pages[0].id}_'));
      expect(done.path, endsWith('.jpg'));
      final file = storage.storage.resolve(done.path);
      expect(file.existsSync(), isTrue);
      final decoded = img.decodeJpg(file.readAsBytesSync())!;
      expect(decoded.width, done.imageWidth);
      expect(decoded.height, done.imageHeight);
      expect(longest(decoded.width, decoded.height), lessThanOrEqualTo(1754));
      expect((await storage.pages.get(pages[0].id))!.processedPath, done.path);
    });

    test(
      'a page that is edited is rendered with exactly the editor\'s recipe',
      () async {
        final (id, pages) = await scan(1);
        await edit(
          pages[0],
          (p) => p.copyWith(
            corners: _crop().toList(),
            quarterTurns: 1,
            filter: PageFilter.blackWhite,
            brightness: 0.2,
            contrast: -0.1,
            sharpness: 0.4,
            shadowRemoval: true,
          ),
        );
        final page = (await storage.pages.get(pages[0].id))!;
        final done = (await renderer.renderDocument(id)).single;
        final asked = processor.rendered.single;
        final expected = renderParametersOf(page.parameters);
        expect(asked.corners, expected.corners);
        expect(asked.quarterTurns, 1);
        expect(asked.filter, RenderFilter.blackWhite);
        expect(asked.brightness, 0.2);
        expect(asked.contrast, -0.1);
        expect(asked.sharpness, 0.4);
        expect(asked.shadowRemoval, isTrue);
        // The same recipe given straight to the engine gives the same file.
        final direct = '${cache.path}/direct.jpg';
        await processor.inner.renderPage(
          sourcePath: storage.storage.resolve(page.originalPath).path,
          parameters: expected,
          outputPath: direct,
        );
        expect(
          sha256Hex(storage.storage.resolve(done.path).readAsBytesSync()),
          sha256Hex(File(direct).readAsBytesSync()),
        );
      },
    );

    test('the final page is the page the preview showed', () async {
      final (id, pages) = await scan(1);
      await edit(
        pages[0],
        (p) => p.copyWith(
          corners: _crop().toList(),
          filter: PageFilter.color,
          brightness: 0.1,
        ),
      );
      final page = (await storage.pages.get(pages[0].id))!;
      final done = (await renderer.renderDocument(
        id,
        quality: const FinalQuality(longSide: 2339, jpegQuality: 98),
      )).single;
      final proxy = await processor.inner.openProxy(
        storage.storage.resolve(page.originalPath).path,
      );
      final recipe = renderParametersOf(page.parameters);
      final warped = await processor.inner.warpPreview(
        proxy,
        recipe,
        longSide: 2339,
      );
      final preview = await processor.inner.lookPreview(warped, recipe);
      final final_ = img.decodeJpg(
        storage.storage.resolve(done.path).readAsBytesSync(),
      )!;
      expect(final_.width, preview.width);
      expect(final_.height, preview.height);
      final rgb = final_.getBytes(order: img.ChannelOrder.rgb);
      var sum = 0;
      for (var i = 0, j = 0; i < rgb.length; i += 3, j += 4) {
        sum +=
            (rgb[i] - preview.rgba[j]).abs() +
            (rgb[i + 1] - preview.rgba[j + 1]).abs() +
            (rgb[i + 2] - preview.rgba[j + 2]).abs();
      }
      expect(
        sum / rgb.length,
        lessThan(3),
        reason: 'only the JPEG\'s rounding differs',
      );
    });
  });

  group('the cache', () {
    test('a second render of an unchanged scan makes nothing', () async {
      final (id, pages) = await scan(3);
      await setLook(pages[0], filter: PageFilter.grayscale);
      await setLook(pages[1], corners: _crop().toList());
      final first = await renderer.renderDocument(id);
      expect(processor.rendered.length, 2);
      expect(
        [for (final f in first) f.kind],
        [
          FinalPageKind.rendered,
          FinalPageKind.rendered,
          FinalPageKind.passthrough,
        ],
      );
      final files = processedFiles(id).map((f) => f.path).toSet();
      final second = await renderer.renderDocument(id);
      expect(
        processor.rendered.length,
        2,
        reason: 'nothing was rendered again',
      );
      expect(
        [for (final f in second) f.kind],
        [FinalPageKind.reused, FinalPageKind.reused, FinalPageKind.passthrough],
      );
      expect(processedFiles(id).map((f) => f.path).toSet(), files);
      for (var i = 0; i < 3; i++) {
        expect(second[i].path, first[i].path);
        expect(second[i].imageWidth, first[i].imageWidth);
        expect(second[i].imageHeight, first[i].imageHeight);
        expect(second[i].bytes, first[i].bytes);
      }
    });

    test('a changed page is the only one made again, and its old picture is removed', () async {
      final (id, pages) = await scan(3);
      for (final p in pages) {
        await setLook(p, filter: PageFilter.color);
      }
      await renderer.renderDocument(id);
      final before = (await storage.pages.get(pages[1].id))!.processedPath!;
      processor.rendered.clear();
      await setLook(pages[1], filter: PageFilter.blackWhite);
      final done = await renderer.renderDocument(id);
      expect(processor.rendered.length, 1);
      expect(processor.rendered.single.filter, RenderFilter.blackWhite);
      expect(
        [for (final f in done) f.kind],
        [FinalPageKind.reused, FinalPageKind.rendered, FinalPageKind.reused],
      );
      expect(storage.storage.exists(before), isFalse);
      expect(processedFiles(id).length, 3);
    });

    test('a different quality is a different picture', () async {
      final (id, pages) = await scan(1);
      await setLook(pages[0], filter: PageFilter.color);
      await renderer.renderDocument(id);
      await renderer.renderDocument(id, quality: FinalQuality.standard);
      expect(processor.rendered.length, 2);
      expect(processor.longSides, [2339, 1754]);
      await renderer.renderDocument(id, quality: FinalQuality.standard);
      expect(processor.rendered.length, 2);
      expect(processedFiles(id).length, 1, reason: 'the old size is replaced');
    });

    test('High and Standard change only the size of the picture: the saved settings, the recipe and the page order are the same', () async {
      final (id, pages) = await scan(3);
      await edit(
        pages[1],
        (p) => p.copyWith(
          corners: _crop().toList(),
          filter: PageFilter.color,
          brightness: 0.1,
          quarterTurns: 1,
        ),
      );
      final saved = [
        for (final p in await storage.pages.pagesOf(id)) p.parameters,
      ];
      final high = await renderer.renderDocument(
        id,
        quality: FinalQuality.high,
      );
      final standard = await renderer.renderDocument(
        id,
        quality: FinalQuality.standard,
      );
      // The settings in the database are exactly what the person saved.
      expect([
        for (final p in await storage.pages.pagesOf(id)) p.parameters,
      ], saved);
      // Both renders ask the engine for the same recipe; only the size differs.
      expect(processor.rendered.length, 2);
      expect(processor.rendered[0].corners, processor.rendered[1].corners);
      expect(
        processor.rendered[0].quarterTurns,
        processor.rendered[1].quarterTurns,
      );
      expect(processor.rendered[0].filter, processor.rendered[1].filter);
      expect(
        processor.rendered[0].brightness,
        processor.rendered[1].brightness,
      );
      expect(processor.longSides, [2339, 1754]);
      // The same pages in the same order, whichever size.
      expect(
        [for (final f in standard) f.page.id],
        [for (final f in high) f.page.id],
      );
      expect(
        [for (final f in standard) f.rotation],
        [for (final f in high) f.rotation],
      );
      // Standard is the smaller picture of the same page (same shape).
      final h = high[1], s = standard[1];
      expect(s.imageWidth, lessThanOrEqualTo(h.imageWidth));
      expect(s.imageHeight, lessThanOrEqualTo(h.imageHeight));
      expect(
        (s.imageWidth / s.imageHeight - h.imageWidth / h.imageHeight).abs(),
        lessThan(0.02),
      );
    });

    test('a render never changes the quality by itself: with none given it is High', () async {
      final (id, pages) = await scan(1);
      await setLook(pages[0], filter: PageFilter.color);
      await renderer.renderDocument(id);
      expect(processor.longSides, [FinalQuality.high.longSide]);
    });

    test('only a JPEG a PDF can carry is used as it is: baseline or progressive, 8 bits, one or three components, ending where it should', () async {
      final (id, pages) = await scan(1);
      final original = storage.storage.resolve(pages[0].originalPath);
      final good = Uint8List.fromList(
        img.encodeJpg(img.Image(width: 40, height: 30)),
      );
      int sof() {
        for (var i = 0; i + 9 < good.length; i++) {
          if (good[i] == 0xFF && good[i + 1] == 0xC0 && good[i + 2] == 0) {
            return i;
          }
        }
        throw StateError('no SOF0');
      }

      Uint8List patched(void Function(Uint8List b, int sof) f) {
        final b = Uint8List.fromList(good);
        f(b, sof());
        return b;
      }

      final cases = <String, (Uint8List, FinalPageKind)>{
        'baseline': (good, FinalPageKind.passthrough),
        'progressive': (
          patched((b, i) => b[i + 1] = 0xC2),
          FinalPageKind.passthrough,
        ),
        'one component': (
          patched((b, i) => b[i + 9] = 1),
          FinalPageKind.passthrough,
        ),
        'arithmetic coded': (
          patched((b, i) => b[i + 1] = 0xC9),
          FinalPageKind.rendered,
        ),
        '12 bits': (patched((b, i) => b[i + 4] = 12), FinalPageKind.rendered),
        'four components (CMYK)': (
          patched((b, i) => b[i + 9] = 4),
          FinalPageKind.rendered,
        ),
        'cut short': (
          Uint8List.sublistView(good, 0, good.length - 40),
          FinalPageKind.rendered,
        ),
        'something after the end (a motion photo)': (
          Uint8List.fromList([...good, ...List.filled(500, 0x41)]),
          FinalPageKind.rendered,
        ),
        'zero padding after the end': (
          Uint8List.fromList([...good, ...List.filled(500, 0)]),
          FinalPageKind.passthrough,
        ),
      };
      for (final entry in cases.entries) {
        original.writeAsBytesSync(entry.value.$1);
        final done = await renderer.renderDocument(id);
        // What is made once is kept, so a later case may find it reused.
        if (entry.value.$2 == FinalPageKind.passthrough) {
          expect(
            done.single.kind,
            FinalPageKind.passthrough,
            reason: entry.key,
          );
        } else {
          expect(
            done.single.kind,
            isNot(FinalPageKind.passthrough),
            reason: entry.key,
          );
          expect(done.single.rotation, 0, reason: entry.key);
        }
      }
    });

    test('chosen pages only, still in the order of the scan', () async {
      final (id, pages) = await scan(5);
      final made = await renderer.renderDocument(
        id,
        pageIds: {pages[3].id, pages[1].id},
      );
      expect([for (final f in made) f.page.id], [pages[1].id, pages[3].id]);
      final progress = <int>[];
      await renderer.renderDocument(
        id,
        pageIds: {pages[0].id},
        onProgress: (p) => progress.add(p.total),
      );
      expect(progress, [1, 1]);
    });

    test('for an image, a page the person turned is rendered with the turn in its pixels; the others stay as they are', () async {
      final (id, pages) = await scan(2);
      await setLook(pages[0], turns: 1);
      final asPdf = await renderer.renderDocument(id);
      expect(asPdf[0].kind, FinalPageKind.passthrough);
      expect(asPdf[0].rotation, 90);
      final asImage = await renderer.renderDocument(id, bakeTurns: true);
      expect(asImage[0].kind, FinalPageKind.rendered);
      expect(asImage[0].rotation, 0);
      expect(asImage[1].kind, FinalPageKind.passthrough);
    });

    test('Standard renders an untouched original that is larger than its size; High keeps it', () async {
      final (id, pages) = await scan(2);
      // Page 0 is large, page 1 small.
      storage.storage
          .resolve(pages[0].originalPath)
          .writeAsBytesSync(img.encodeJpg(img.Image(width: 2000, height: 40)));
      final high = await renderer.renderDocument(id);
      expect(high[0].kind, FinalPageKind.passthrough);
      expect(high[1].kind, FinalPageKind.passthrough);
      final standard = await renderer.renderDocument(
        id,
        quality: FinalQuality.standard,
      );
      expect(standard[0].kind, FinalPageKind.rendered);
      expect(standard[1].kind, FinalPageKind.passthrough);
      expect(processor.longSides, [1754]);
    });

    test('a picture that is gone from the disk, or empty, or damaged, is made again', () async {
      final (id, pages) = await scan(3);
      for (final p in pages) {
        await setLook(p, filter: PageFilter.grayscale);
      }
      final first = await renderer.renderDocument(id);
      processor.rendered.clear();
      storage.storage.resolve(first[0].path).deleteSync();
      storage.storage.resolve(first[1].path).writeAsBytesSync(const []);
      storage.storage.resolve(first[2].path).writeAsBytesSync([9, 9, 9]);
      final again = await renderer.renderDocument(id);
      expect(processor.rendered.length, 3);
      expect([
        for (final f in again) f.kind,
      ], everyElement(FinalPageKind.rendered));
      for (final f in again) {
        expect(
          img.decodeJpg(storage.storage.resolve(f.path).readAsBytesSync()),
          isNotNull,
        );
      }
    });

    test('the name follows the picture: equal settings, equal name', () {
      final base = PageParameters();
      String name(PageParameters p, [FinalQuality q = FinalQuality.high]) =>
          finalFingerprint(p, q);
      expect(
        name(base),
        name(PageParameters(corners: Quad.full().toList())),
        reason: 'no crop is the whole photo',
      );
      expect(
        name(PageParameters(shadowRemoval: true)),
        name(base),
        reason: 'shadows do not matter to Original',
      );
      expect(
        name(
          PageParameters(filter: PageFilter.magicColor, shadowRemoval: true),
        ),
        name(PageParameters(filter: PageFilter.magicColor)),
      );
      expect(
        name(PageParameters(filter: PageFilter.color, shadowRemoval: true)),
        isNot(name(PageParameters(filter: PageFilter.color))),
      );
      final changes = [
        PageParameters(corners: _crop().toList()),
        PageParameters(quarterTurns: 1),
        PageParameters(filter: PageFilter.color),
        PageParameters(brightness: 0.1),
        PageParameters(contrast: 0.1),
        PageParameters(sharpness: 0.1),
      ];
      final names = {name(base), for (final c in changes) name(c)};
      expect(
        names.length,
        changes.length + 1,
        reason: 'every change is another name',
      );
      expect(name(base, FinalQuality.standard), isNot(name(base)));
      expect(name(base).length, 16);
    });
  });

  group('progress and stopping', () {
    test('reports before the first page and after each, with the page that was made', () async {
      final (id, pages) = await scan(3);
      await setLook(pages[1], filter: PageFilter.color);
      final seen = <RenderProgress>[];
      await renderer.renderDocument(id, onProgress: seen.add);
      expect([for (final p in seen) p.done], [0, 1, 2, 3]);
      expect(seen.every((p) => p.total == 3), isTrue);
      expect(seen.first.last, isNull);
      expect(seen[2].last!.page.id, pages[1].id);
      expect(seen[2].last!.kind, FinalPageKind.rendered);
      expect(seen.last.fraction, 1);
    });

    test('Cancel stops after the page being made, keeps the pages made, and the next render goes on from there', () async {
      final (id, pages) = await scan(4);
      for (final p in pages) {
        await setLook(p, filter: PageFilter.color);
      }
      final token = CancelToken();
      processor.onRender = (call) {
        if (call == 1) token.cancel();
      };
      await expectLater(
        renderer.renderDocument(id, cancel: token),
        throwsA(isA<RenderCancelled>()),
      );
      expect(
        processor.rendered.length,
        2,
        reason: 'the second page was finished, no third started',
      );
      expect(processedFiles(id).length, 2);
      expect(
        Directory(processedFolder(id))
            .listSync()
            .every((e) => !e.path.endsWith('.tmp')),
        isTrue,
        reason: 'no half-written file',
      );
      processor.onRender = null;
      processor.rendered.clear();
      final done = await renderer.renderDocument(id);
      expect(processor.rendered.length, 2, reason: 'only what was not made');
      expect(
        [for (final f in done) f.kind],
        [
          FinalPageKind.reused,
          FinalPageKind.reused,
          FinalPageKind.rendered,
          FinalPageKind.rendered,
        ],
      );
    });

    test('a cancel before the start makes nothing', () async {
      final (id, pages) = await scan(2);
      await setLook(pages[0], filter: PageFilter.color);
      final token = CancelToken()..cancel();
      await expectLater(
        renderer.renderDocument(id, cancel: token),
        throwsA(isA<RenderCancelled>()),
      );
      expect(processor.rendered, isEmpty);
    });

    test(
      'a page that cannot be made stops the render and leaves nothing of it',
      () async {
        final (id, pages) = await scan(3);
        for (final p in pages) {
          await setLook(p, filter: PageFilter.color);
        }
        processor.failOnCall = 1;
        await expectLater(
          renderer.renderDocument(id),
          throwsA(isA<StateError>()),
        );
        expect(processedFiles(id).length, 1);
        expect((await storage.pages.get(pages[1].id))!.processedPath, isNull);
        processor.failOnCall = null;
        final done = await renderer.renderDocument(id);
        expect(done.length, 3);
      },
    );

    test('a page edited while it was being made is not kept', () async {
      final (id, pages) = await scan(1);
      await setLook(pages[0], filter: PageFilter.color);
      processor.onRender = (_) {
        storage.pages.updateParameters(
          pages[0].id,
          pages[0].parameters.copyWith(filter: PageFilter.blackWhite),
        );
      };
      await expectLater(
        renderer.renderDocument(id),
        throwsA(isA<PageChangedWhileRendering>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(processedFiles(id), isEmpty);
      expect((await storage.pages.get(pages[0].id))!.processedPath, isNull);
    });
  });

  group('which pages, in which order', () {
    test('deleted pages are left out and the order is the scan\'s', () async {
      final (id, pages) = await scan(4);
      await storage.pages.softDelete(pages[1].id);
      await storage.pages.reorder(id, [pages[3].id, pages[0].id, pages[2].id]);
      final done = await renderer.renderDocument(id);
      expect(
        [for (final f in done) f.page.id],
        [pages[3].id, pages[0].id, pages[2].id],
      );
    });

    test('a scan with no pages gives nothing', () async {
      final (id, pages) = await scan(1);
      await storage.pages.softDelete(pages[0].id);
      expect(await renderer.renderDocument(id), isEmpty);
    });
  });

  group('the originals', () {
    test('are never changed: 100 renders of changing pages leave every SHA-256 as it was', () async {
      final (id, pages) = await scan(5);
      final hashes = {
        for (final p in pages)
          p.originalPath: sha256Hex(
            storage.storage.resolve(p.originalPath).readAsBytesSync(),
          ),
      };
      final filters = PageFilter.values;
      for (var i = 0; i < 100; i++) {
        final p = pages[i % 5];
        await edit(
          p,
          (cur) => cur.copyWith(
            filter: filters[i % filters.length],
            quarterTurns: i % 4,
            brightness: (i % 5) / 10,
            corners: i.isEven ? _crop().toList() : null,
            clearCorners: i.isOdd,
          ),
        );
        await renderer.renderDocument(
          id,
          quality: i.isEven ? FinalQuality.standard : FinalQuality.high,
        );
      }
      for (final e in hashes.entries) {
        expect(
          sha256Hex(storage.storage.resolve(e.key).readAsBytesSync()),
          e.value,
          reason: e.key,
        );
      }
      // The processed folder holds at most one picture per page.
      expect(processedFiles(id).length, lessThanOrEqualTo(5));
      for (final f in processedFiles(id)) {
        expect(f.path.endsWith('.tmp'), isFalse);
      }
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('are all still there after a render of a scan with deleted and replaced pages', () async {
      final (id, pages) = await scan(3);
      await storage.pages.softDelete(pages[0].id);
      final fresh = await kit.replace(id, pages[1].id);
      await renderer.renderDocument(id);
      for (final p in [pages[0], pages[1], fresh]) {
        expect(storage.storage.exists(p.originalPath), isTrue);
      }
    });
  });

  test('a scan of 50 pages, one at a time: progress counts 50, a second render makes nothing', () async {
    final (id, pages) = await scan(50);
    for (var i = 0; i < 50; i++) {
      if (i.isEven) {
        await setLook(pages[i], filter: PageFilter.values[1 + i % 4]);
      }
    }
    var calls = 0;
    processor.onRender = (_) => calls++;
    // Between two reports no more than one page was rendered: one at a time.
    final seen = <int>[];
    final renderedAt = <int>[];
    final first = await renderer.renderDocument(
      id,
      onProgress: (p) {
        seen.add(p.done);
        renderedAt.add(processor.rendered.length);
      },
    );
    expect(first.length, 50);
    expect(seen.length, 51);
    expect(seen.last, 50);
    expect(calls, 25);
    for (var i = 1; i < renderedAt.length; i++) {
      expect(renderedAt[i] - renderedAt[i - 1], lessThanOrEqualTo(1));
    }
    expect([for (final f in first) f.page.id], [for (final p in pages) p.id]);
    final second = await renderer.renderDocument(id);
    expect(calls, 25);
    expect(second.where((f) => f.kind == FinalPageKind.rendered), isEmpty);
  });
  group('the final pages as a PDF (P8-T1)', () {
    test('a scan becomes a PDF in its order: untouched pages carry their original JPEG bytes, edited pages their rendered picture, turns and phone orientation as rotations, and the scan is unchanged', () async {
      final (id, pages) = await scan(4);
      // Page 0 untouched but shot sideways (orientation 6); page 1 untouched and
      // turned by the person; page 2 edited; page 3 untouched.
      final sideways = storage.storage.resolve(pages[0].originalPath);
      sideways.writeAsBytesSync(
        jpegWithExifOrientation(
          Uint8List.fromList(img.encodeJpg(img.Image(width: 40, height: 30))),
          6,
        ),
      );
      await setLook(pages[1], turns: 1);
      await setLook(
        pages[2],
        filter: PageFilter.color,
        corners: _crop().toList(),
      );
      String hashOf(ScanPage p) =>
          sha256Hex(storage.storage.resolve(p.originalPath).readAsBytesSync());
      final originals = {for (final p in pages) p.id: hashOf(p)};
      final settings = [
        for (final p in await storage.pages.pagesOf(id)) p.parameters,
      ];

      final made = await renderer.renderDocument(id);
      final target = '${cache.path}/scan.pdf';
      await const FilePdfEngine().imagesToPdf(
        PdfJob(
          pages: pdfPagesOf(made, storage.storage.resolve),
          outputPath: target,
          title: 'Fatura تقرير',
        ),
      );

      final pdf = readPdf(File(target).readAsBytesSync());
      expect(pdf.pages.length, 4);
      expect(pdf.title, 'Fatura تقرير');
      // Untouched pages: the original's own bytes, never re-encoded.
      for (final i in [0, 1, 3]) {
        expect(made[i].kind, FinalPageKind.passthrough);
        expect(
          sha256Hex(pdf.pages[i].image.bytes),
          originals[pages[i].id],
          reason: 'page $i',
        );
      }
      // The phone's orientation plus the person's turn.
      expect([for (final p in pdf.pages) p.rotate], [90, 90, 0, 0]);
      // The edited page is the picture that was rendered.
      expect(made[2].kind, FinalPageKind.rendered);
      expect(
        sha256Hex(pdf.pages[2].image.bytes),
        sha256Hex(storage.storage.resolve(made[2].path).readAsBytesSync()),
      );
      // Nothing of the scan changed: originals, settings, order.
      for (final p in pages) {
        expect(hashOf(p), originals[p.id]);
      }
      final after = await storage.pages.pagesOf(id);
      expect([for (final p in after) p.id], [for (final p in pages) p.id]);
      expect([for (final p in after) p.parameters], settings);
    });
  });
}

int longest(int a, int b) => a > b ? a : b;
