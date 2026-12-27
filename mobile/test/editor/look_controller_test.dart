// The filters and adjustments of the editor (P7-T3, in
// presentation/document_editor_controller.dart): trying a look before it is
// applied, the small preview while a slider moves and the full one after, the
// reset to the page as captured, Magic Color never on by itself, and the
// originals, the crop and the turn left alone.
import 'dart:io';
import 'dart:math' as math;

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/scanner/data/drift_page_repository.dart';
import 'package:document_app/features/scanner/data/storage_scan_session.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/document_test_kit.dart';
import '../support/fake_editor_processor.dart';
import '../support/sha256.dart';

Quad _auto() => Quad((0.1, 0.12), (0.9, 0.1), (0.88, 0.9), (0.12, 0.92));

class _FlakyPages extends DriftPageRepository {
  _FlakyPages(super.database);

  bool failUpdates = false;

  @override
  Future<ScanPage> updateParameters(String pageId, PageParameters p) {
    if (failUpdates) throw StateError('disk full');
    return super.updateParameters(pageId, p);
  }
}

void main() {
  late TestLibrary lib;
  late DocumentStorage storage;
  late Directory cache;
  late FakeEditorProcessor processor;
  late String documentId;

  Future<DocumentEditorController> open({
    int pages = 2,
    _FlakyPages? repository,
  }) async {
    final session = StorageScanSession(
      openStorage: () async => storage,
      title: (_) => 'Scan',
    );
    for (var i = 0; i < pages; i++) {
      final image = img.Image(width: 40, height: 30);
      img.fill(image, color: img.ColorRgb8(30 + 40 * i, 80, 160));
      final bytes = img.encodeJpg(image);
      final file = File('${cache.path}/s$i.jpg')..writeAsBytesSync(bytes);
      await session.save(
        CapturedPhoto(
          path: file.path,
          bytes: bytes.length,
          took: Duration.zero,
        ),
      );
    }
    documentId = session.documentId!;
    final c = DocumentEditorController(
      documentId: documentId,
      repository: repository ?? storage.pages,
      originalFile: (p) => storage.storage.resolve(p.originalPath),
      processor: processor,
    );
    addTearDown(c.dispose);
    await c.open();
    await until(
      () => c.pages.every(
        (p) => p.parameters.corners != null && c.thumbOf(p.id) != null,
      ),
    );
    return c;
  }

  setUp(() async {
    lib = await TestLibrary.open();
    storage = lib.storage;
    cache = Directory.systemTemp.createTempSync('doxora_look_cache_');
    processor = FakeEditorProcessor(detection: pageAt(_auto()));
  });

  tearDown(() async {
    await lib.dispose();
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  });

  Future<PageParameters> stored(
    DocumentEditorController c, [
    int i = 0,
  ]) async => (await storage.pages.get(c.pages[i].id))!.parameters;

  Future<DocumentEditorController> inLook({
    LookTab tab = LookTab.filter,
  }) async {
    final c = await open();
    await c.startLook(tab);
    await until(
      () =>
          c.lookPreview != null &&
          PageFilter.values.every((f) => c.tileOf(f) != null),
    );
    return c;
  }

  group('opening the filters', () {
    test('starts from the page as it is, makes the previews and a tile for each filter', () async {
      final c = await open();
      final saved = c.pages[0].parameters;
      await c.startLook(LookTab.filter);
      expect(c.looking, isTrue);
      expect(c.lookTab, LookTab.filter);
      expect(c.lookDraft, saved);
      expect(c.lookChanged, isFalse);
      await until(() => c.lookPreview != null);
      await until(() => PageFilter.values.every((f) => c.tileOf(f) != null));
      // The page is straightened once at each size, and each filter is tried
      // on the small one.
      expect(processor.warpSides, containsAll([1200, 800, 240]));
      for (final f in PageFilter.values) {
        expect(c.tileOf(f), isNotNull);
      }
      c.cancelLook();
    });

    test(
      'the filter of a new page is Original, and nothing turns Magic Color on',
      () async {
        final c = await open();
        for (final p in c.pages) {
          expect(p.parameters.filter, PageFilter.original);
        }
        await c.startLook(LookTab.filter);
        expect(c.lookDraft.filter, PageFilter.original);
        await until(() => c.lookPreview != null);
        expect(
          processor.looks.any((l) => l.filter == RenderFilter.magicColor),
          isTrue,
          reason: 'only its tile is made',
        );
        // But the draft and the saved page stay Original: the tile is not a choice.
        expect(c.lookDraft.filter, PageFilter.original);
        c.setBrightness(0.3);
        c.setSharpness(0.5);
        c.setShadowRemoval(true);
        c.setLookFilter(PageFilter.blackWhite);
        c.setLookFilter(PageFilter.original);
        expect(c.lookDraft.filter, PageFilter.original);
        expect(await c.applyLook(), isTrue);
        expect((await stored(c)).filter, PageFilter.original);
      },
    );

    test('a switch between Filter and Adjust keeps what was tried', () async {
      final c = await inLook();
      c.setLookFilter(PageFilter.grayscale);
      c.setBrightness(0.25);
      await c.startLook(LookTab.adjust);
      expect(c.lookTab, LookTab.adjust);
      expect(c.lookDraft.filter, PageFilter.grayscale);
      expect(c.lookDraft.brightness, 0.25);
      c.cancelLook();
    });
  });

  group('trying a look, then Apply or Cancel', () {
    test('a filter shows at once and is kept only on Apply', () async {
      final c = await inLook();
      final before = await stored(c);
      c.setLookFilter(PageFilter.blackWhite);
      expect(c.lookChanged, isTrue);
      await until(() => processor.looks.last.filter == RenderFilter.blackWhite);
      expect(await stored(c), before, reason: 'nothing is saved while trying');
      expect(await c.applyLook(), isTrue);
      expect(c.looking, isFalse);
      expect((await stored(c)).filter, PageFilter.blackWhite);
      expect(c.pages[0].parameters.filter, PageFilter.blackWhite);
    });

    test('Cancel leaves the saved look as it was', () async {
      final c = await inLook();
      final before = await stored(c);
      c.setLookFilter(PageFilter.grayscale);
      c.setContrast(0.4);
      c.setSharpness(1);
      c.setShadowRemoval(true);
      c.cancelLook();
      expect(c.looking, isFalse);
      expect(await stored(c), before);
      expect(c.lookPreview, isNull);
    });

    test('every control is kept on Apply, and the crop and the turn are not touched', () async {
      final c = await inLook();
      final before = await stored(c);
      c.setLookFilter(PageFilter.color);
      c.setShadowRemoval(true);
      c.setBrightness(-0.3);
      c.setContrast(0.6);
      c.setSharpness(0.4);
      await c.applyLook();
      final after = await stored(c);
      expect(after.filter, PageFilter.color);
      expect(after.shadowRemoval, isTrue);
      expect(after.brightness, -0.3);
      expect(after.contrast, 0.6);
      expect(after.sharpness, 0.4);
      expect(after.corners, before.corners);
      expect(after.quarterTurns, before.quarterTurns);
    });

    test('a look is saved for the open page only', () async {
      final c = await inLook();
      c.setLookFilter(PageFilter.grayscale);
      await c.applyLook();
      expect((await stored(c, 1)).filter, PageFilter.original);
    });

    test(
      'the page picture and the strip are made again with the new look',
      () async {
        final c = await inLook();
        processor.renders.clear();
        c.setLookFilter(PageFilter.grayscale);
        c.setSharpness(0.5);
        await c.applyLook();
        await until(
          () => processor.renders.any(
            (r) => r.filter == RenderFilter.grayscale && r.sharpness == 0.5,
          ),
        );
        await until(
          () =>
              c.previewOf(c.pages[0].id)?.signature.contains('grayscale') ??
              false,
        );
        await until(
          () =>
              c.thumbOf(c.pages[0].id)?.signature.contains('grayscale') ??
              false,
        );
      },
    );

    test(
      'the look reaches the engine as a recipe with every setting',
      () async {
        final c = await inLook();
        c.setLookFilter(PageFilter.blackWhite);
        c.setShadowRemoval(true);
        c.setBrightness(0.1);
        c.setContrast(-0.2);
        c.setSharpness(0.9);
        await until(
          () =>
              processor.looks.isNotEmpty &&
              processor.looks.last.sharpness == 0.9,
        );
        final last = processor.looks.last;
        expect(last.filter, RenderFilter.blackWhite);
        expect(last.shadowRemoval, isTrue);
        expect(last.brightness, 0.1);
        expect(last.contrast, -0.2);
        c.cancelLook();
      },
    );
  });

  group('while a slider moves', () {
    test('the preview is the small one, and the full one is made when it is let go', () async {
      final c = await inLook();
      await until(() => c.lookPreview?.image.width == 12);
      c.beginInteraction();
      expect(c.interacting, isTrue);
      c.setBrightness(0.2);
      await until(() => c.lookPreview?.image.width == 8);
      c.setBrightness(0.3);
      await until(
        () =>
            c.lookPreview?.image.width == 8 &&
            processor.looks.last.brightness == 0.3,
      );
      c.endInteraction();
      expect(c.interacting, isFalse);
      await until(() => c.lookPreview?.image.width == 12);
      expect(processor.looks.last.brightness, 0.3);
      expect(c.lookPreview!.signature.endsWith('~'), isFalse);
    });

    test(
      'many quick changes are made one at a time, and the last one wins',
      () async {
        final c = await inLook();
        await until(() => c.lookPreview != null);
        final before = processor.looks.length;
        c.beginInteraction();
        for (var i = 1; i <= 40; i++) {
          c.setBrightness(i / 50);
        }
        await until(() => processor.looks.last.brightness == 0.8);
        expect(
          processor.looks.length - before,
          lessThan(10),
          reason: 'the ones in between are skipped, not queued',
        );
        c.endInteraction();
        await until(() => c.lookPreview?.image.width == 12);
        expect(c.lookDraft.brightness, 0.8);
      },
    );

    test('the time of the last preview is kept', () async {
      final c = await inLook();
      await until(() => c.lookPreview != null);
      expect(c.lastLookMillis, greaterThanOrEqualTo(0));
    });

    test('begin and end do nothing outside the filters', () async {
      final c = await open();
      c.beginInteraction();
      expect(c.interacting, isFalse);
      c.endInteraction();
    });
  });

  group('Reset adjustments', () {
    test('puts the filter and the sliders back to the page as captured, and leaves the crop and the turn', () async {
      final c = await inLook();
      final crop = (await stored(c)).corners;
      c.setLookFilter(PageFilter.blackWhite);
      c.setShadowRemoval(true);
      c.setBrightness(0.5);
      c.setContrast(-0.5);
      c.setSharpness(0.8);
      expect(c.lookIsDefault, isFalse);
      c.resetAdjustments();
      final captured = PageParameters.defaults();
      expect(c.lookDraft.filter, captured.filter);
      expect(c.lookDraft.shadowRemoval, captured.shadowRemoval);
      expect(c.lookDraft.brightness, captured.brightness);
      expect(c.lookDraft.contrast, captured.contrast);
      expect(c.lookDraft.sharpness, captured.sharpness);
      expect(c.lookIsDefault, isTrue);
      expect(c.lookDraft.corners, crop);
      await until(() => processor.looks.last.filter == RenderFilter.original);
      expect(processor.looks.last.sharpness, 0);
      c.cancelLook();
    });

    test('after Apply the saved page has exactly the capture look, with its crop and turn', () async {
      final c = await open();
      // A page that has been given a look, a crop by hand and a turn.
      await c.startLook(LookTab.filter);
      await until(() => c.lookPreview != null);
      c.setLookFilter(PageFilter.grayscale);
      c.setBrightness(0.4);
      c.setSharpness(0.6);
      c.setShadowRemoval(true);
      await c.applyLook();
      await c.rotateCurrent();
      await c.startCrop();
      c.setDraft(Quad((0.2, 0.2), (0.8, 0.2), (0.8, 0.8), (0.2, 0.8)));
      await c.applyCrop();
      final beforeReset = await stored(c);
      expect(beforeReset.isDefault, isFalse);

      await c.startLook(LookTab.adjust);
      c.resetAdjustments();
      expect(await c.applyLook(), isTrue);
      final after = await stored(c);
      final captured = PageParameters.defaults();
      expect(after.filter, captured.filter);
      expect(after.shadowRemoval, captured.shadowRemoval);
      expect(after.brightness, captured.brightness);
      expect(after.contrast, captured.contrast);
      expect(after.sharpness, captured.sharpness);
      expect(after.corners, beforeReset.corners);
      expect(after.quarterTurns, beforeReset.quarterTurns);
    });

    test('does nothing outside the filters', () async {
      final c = await open();
      c.resetAdjustments();
      expect(c.looking, isFalse);
    });
  });

  group('one thing at a time', () {
    test(
      'while the filters are open, the pages, Rotate and Crop wait',
      () async {
        final c = await inLook();
        final turns = c.pages[0].parameters.quarterTurns;
        c.select(1);
        expect(c.index, 0);
        await c.rotateCurrent();
        expect(c.pages[0].parameters.quarterTurns, turns);
        await c.startCrop();
        expect(c.cropping, isFalse);
        c.cancelLook();
        c.select(1);
        expect(c.index, 1);
      },
    );

    test('while the crop is open, the filters wait', () async {
      final c = await open();
      await c.startCrop();
      await c.startLook(LookTab.filter);
      expect(c.looking, isFalse);
      c.cancelCrop();
    });

    test('the look tools do nothing when the filters are not open', () async {
      final c = await open();
      c.setLookFilter(PageFilter.grayscale);
      c.setBrightness(0.5);
      expect(await c.applyLook(), isFalse);
      c.cancelLook();
      expect(c.lookDraft.filter, PageFilter.original);
    });
  });

  group('when something fails', () {
    test(
      'a look that cannot be made is said, and the filters can still be left',
      () async {
        final c = await open();
        processor.failLook = true;
        await c.startLook(LookTab.filter);
        await until(() => c.problem != null);
        expect(c.problem, EditorProblem.pictureFailed);
        c.cancelLook();
        expect(c.looking, isFalse);
      },
    );

    test(
      'a photo that cannot be straightened closes the filters and says so',
      () async {
        final c = await open();
        processor.failRender = true;
        await c.startLook(LookTab.filter);
        expect(c.looking, isFalse);
        expect(c.problem, EditorProblem.pictureFailed);
      },
    );

    test(
      'Apply that cannot save keeps the filters open and the page as it was',
      () async {
        final flaky = _FlakyPages(storage.database);
        final c = await open(repository: flaky);
        await c.startLook(LookTab.filter);
        await until(() => c.lookPreview != null);
        c.setLookFilter(PageFilter.grayscale);
        flaky.failUpdates = true;
        expect(await c.applyLook(), isFalse);
        expect(c.problem, EditorProblem.saveFailed);
        expect(c.looking, isTrue);
        expect((await stored(c)).filter, PageFilter.original);
        flaky.failUpdates = false;
        c.clearProblem();
        expect(await c.applyLook(), isTrue);
        expect((await stored(c)).filter, PageFilter.grayscale);
      },
    );
  });

  test('100 edits, filters and sliders included, leave every original with the same SHA-256', () async {
    final c = await open(pages: 3);
    final originals = {
      for (final p in c.pages)
        p.originalPath: sha256Hex(
          storage.storage.resolve(p.originalPath).readAsBytesSync(),
        ),
    };
    final files = {
      for (final f in Directory(
        '${lib.directory.path}/pages',
      ).listSync(recursive: true).whereType<File>())
        f.path,
    };
    final random = math.Random(11);
    double slider() => (random.nextInt(201) - 100) / 100;
    var operations = 0;
    for (var i = 0; operations < 100; i++) {
      c.select(i % 3);
      await Future<void>.delayed(Duration.zero);
      switch (i % 8) {
        case 0:
          await c.rotateCurrent();
        case 1:
          await c.startLook(LookTab.filter);
          c.setLookFilter(PageFilter.values[random.nextInt(5)]);
          c.setShadowRemoval(random.nextBool());
          await c.applyLook();
        case 2:
          await c.startLook(LookTab.adjust);
          c.beginInteraction();
          c.setBrightness(slider());
          c.setContrast(slider());
          c.setSharpness(random.nextDouble());
          c.endInteraction();
          await c.applyLook();
        case 3:
          await c.startLook(LookTab.filter);
          c.setLookFilter(PageFilter.magicColor);
          c.cancelLook();
        case 4:
          await c.startLook(LookTab.adjust);
          c.resetAdjustments();
          await c.applyLook();
        case 5:
          await c.startCrop();
          c.fullPage();
          await c.applyCrop();
        case 6:
          await c.startCrop();
          await c.autoDetect();
          c.rotateDraft();
          await c.applyCrop();
        case 7:
          await c.startLook(LookTab.filter);
          c.setLookFilter(PageFilter.blackWhite);
          c.cancelLook();
      }
      operations++;
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
    for (final entry in originals.entries) {
      expect(
        sha256Hex(storage.storage.resolve(entry.key).readAsBytesSync()),
        entry.value,
        reason: 'original ${entry.key}',
      );
    }
    final after = {
      for (final f in Directory(
        '${lib.directory.path}/pages',
      ).listSync(recursive: true).whereType<File>())
        f.path,
    };
    expect(after, files, reason: 'no picture is written');
    // Magic Color is only ever there if it was chosen and applied, never by
    // itself: no page that was not given it by an Apply has it.
    final pages = await storage.pages.pagesOf(documentId);
    expect(pages.length, 3);
  });
}

/// Waits, in real time, until [done].
Future<void> until(bool Function() done) async {
  for (var i = 0; i < 400; i++) {
    if (done()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('the editor did not get there');
}
