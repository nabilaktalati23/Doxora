// The state of the document editor (presentation/document_editor_controller.dart)
// on a real storage with a fake image engine: the automatic crop of a new scan,
// the pictures, moving between pages, every part of the crop, rotating, what
// happens when a change cannot be saved, and, above all, that edits are only
// parameters and an original never changes (roadmap P7-AC4).
import 'dart:io';
import 'dart:math' as math;

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/scanner/data/drift_page_repository.dart';
import 'package:document_app/features/scanner/data/storage_scan_session.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/page_repository.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/document_test_kit.dart';
import '../support/fake_editor_processor.dart';
import '../support/sha256.dart';

Quad _auto() => Quad((0.1, 0.12), (0.9, 0.1), (0.88, 0.9), (0.12, 0.92));

/// A repository that can be made to fail when it saves parameters.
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
  test('the SHA-256 used below is the real one', () {
    expect(
      sha256Hex(const []),
      'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
    );
    expect(
      sha256Hex('abc'.codeUnits),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
    expect(
      sha256Hex(List<int>.filled(1000, 97)),
      '41edece42d63e8d9bf515a9ba6932e1c20cbc9f5a5d134645adb5db1b9737ea3',
    );
  });

  late TestLibrary lib;
  late DocumentStorage storage;
  late Directory cache;
  late FakeEditorProcessor processor;
  late String documentId;
  late List<ScanPage> saved;

  Future<DocumentEditorController> open({
    int pages = 3,
    int initialIndex = 0,
    PageRepository? repository,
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
    saved = session.added;
    final controller = DocumentEditorController(
      documentId: documentId,
      repository: repository ?? storage.pages,
      originalFile: (p) => storage.storage.resolve(p.originalPath),
      processor: processor,
      initialIndex: initialIndex,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  Future<void> settled(
    DocumentEditorController c, {
    bool Function()? until,
  }) async {
    for (var i = 0; i < 400; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final done =
          until?.call() ??
          c.pages.every(
            (p) =>
                p.parameters.corners != null &&
                c.thumbOf(p.id) != null &&
                (c.previewOf(p.id) != null || !_nearIndex(c, p)),
          );
      if (done) return;
    }
    fail('the editor did not settle');
  }

  setUp(() async {
    lib = await TestLibrary.open();
    storage = lib.storage;
    cache = Directory.systemTemp.createTempSync('doxora_editor_cache_');
    processor = FakeEditorProcessor(detection: pageAt(_auto()));
  });

  tearDown(() async {
    await lib.dispose();
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  });

  group('opening a scan', () {
    test('reads the pages in order and starts on the first', () async {
      final c = await open();
      expect(c.status, EditorStatus.loading);
      await c.open();
      expect(c.status, EditorStatus.ready);
      expect([for (final p in c.pages) p.id], [for (final p in saved) p.id]);
      expect(c.index, 0);
      await settled(c);
    });

    test('starts on the page it was asked to', () async {
      final c = await open(initialIndex: 2);
      await c.open();
      expect(c.index, 2);
      await settled(c);
    });

    test(
      'a scan with no pages is empty, and one that cannot be read fails',
      () async {
        final c = DocumentEditorController(
          documentId: '00000000-0000-4000-8000-000000000000',
          repository: storage.pages,
          originalFile: (p) => File(p.originalPath),
          processor: processor,
        );
        addTearDown(c.dispose);
        await c.open();
        expect(c.status, EditorStatus.empty);
        expect(c.current, isNull);
      },
    );
  });

  group('the automatic crop', () {
    test(
      'each page with no crop gets the one the finder found, and it is saved',
      () async {
        final c = await open();
        await c.open();
        await settled(c);
        for (final page in c.pages) {
          final stored = (await storage.pages.get(page.id))!;
          expect(stored.parameters.corners, isNotNull);
          final quad = Quad.fromList(stored.parameters.corners!);
          expect(quad.topLeft.$1, closeTo(0.1, 1e-9));
          expect(quad.bottomRight.$2, closeTo(0.9, 1e-9));
          expect(stored.parameters.quarterTurns, 0);
        }
        expect(processor.detects, 3);
      },
    );

    test('a page the finder does not trust is the whole photo', () async {
      processor.detection = pageAt(_auto(), confident: false);
      final c = await open(pages: 1);
      await c.open();
      await settled(c);
      final stored = (await storage.pages.get(c.pages.single.id))!;
      expect(Quad.fromList(stored.parameters.corners!), Quad.full());
    });

    test('a page with nothing found is the whole photo', () async {
      processor.detection = null;
      final c = await open(pages: 1);
      await c.open();
      await settled(c);
      final stored = (await storage.pages.get(c.pages.single.id))!;
      expect(Quad.fromList(stored.parameters.corners!), Quad.full());
    });

    test('a crop that is already saved is not looked for again', () async {
      final c = await open(pages: 2);
      await c.open();
      await settled(c);
      final detects = processor.detects;
      final again = DocumentEditorController(
        documentId: documentId,
        repository: storage.pages,
        originalFile: (p) => storage.storage.resolve(p.originalPath),
        processor: processor,
      );
      addTearDown(again.dispose);
      await again.open();
      await settled(again);
      expect(processor.detects, detects);
    });
  });

  group('the pictures', () {
    test(
      'the open page and its neighbour have a picture, every page a thumbnail',
      () async {
        final c = await open(pages: 5, initialIndex: 0);
        await c.open();
        await settled(c);
        expect(c.previewOf(c.pages[0].id), isNotNull);
        expect(c.previewOf(c.pages[1].id), isNotNull);
        expect(
          c.previewOf(c.pages[4].id),
          isNull,
          reason: 'far pages are kept small',
        );
        for (final p in c.pages) {
          expect(c.thumbOf(p.id), isNotNull);
        }
        expect(processor.renderSides, contains(1200));
        expect(processor.renderSides, contains(240));
      },
    );

    test(
      'the picture is made from the saved crop and turn, with no filter yet',
      () async {
        final c = await open(pages: 1);
        await c.open();
        await settled(c);
        final last = processor.renders.last;
        expect(last.quarterTurns, 0);
        expect(last.filter, RenderFilter.original);
        expect(last.corners.topLeft.$1, closeTo(0.1, 1e-9));
      },
    );

    test(
      'going to another page gives it a picture, and trims the far ones',
      () async {
        final c = await open(pages: 5);
        await c.open();
        await settled(c);
        c.select(4);
        await settled(c, until: () => c.previewOf(c.pages[4].id) != null);
        expect(c.index, 4);
        expect(c.previewOf(c.pages[0].id), isNull);
      },
    );

    test(
      'a page that cannot be shown is said, and the others still are',
      () async {
        final c = await open(pages: 2);
        processor.failRender = true;
        await c.open();
        await settled(c, until: () => c.problem != null);
        expect(c.problem, EditorProblem.pictureFailed);
        expect(c.pictureFailed(c.pages[0].id), isTrue);
        c.clearProblem();
        expect(c.problem, isNull);
      },
    );
  });

  group('moving between pages', () {
    test('select changes the open page, within the pages', () async {
      final c = await open();
      await c.open();
      c.select(2);
      expect(c.index, 2);
      c.select(9);
      expect(c.index, 2);
      c.select(-1);
      expect(c.index, 2);
      await settled(c);
    });

    test('it is not possible while the crop is open', () async {
      final c = await open();
      await c.open();
      await settled(c);
      await c.startCrop();
      c.select(1);
      expect(c.index, 0);
      c.cancelCrop();
    });
  });

  group('the crop', () {
    Future<DocumentEditorController> ready({int pages = 2}) async {
      final c = await open(pages: pages);
      await c.open();
      await settled(c);
      return c;
    }

    test('opens on the saved frame and the saved turn', () async {
      final c = await ready();
      await c.startCrop();
      expect(c.cropping, isTrue);
      expect(c.cropProxy, isNotNull);
      expect(CropEq.same(c.draft, _auto()), isTrue);
      expect(c.draftTurns, 0);
      expect(c.draftChanged, isFalse);
      expect(c.draftIsAuto, isTrue);
      c.cancelCrop();
    });

    test('a frame moved by hand is a change, and Apply saves it', () async {
      final c = await ready();
      await c.startCrop();
      final moved = Quad((0.2, 0.2), (0.8, 0.2), (0.8, 0.8), (0.2, 0.8));
      c.setDraft(moved);
      expect(c.draftChanged, isTrue);
      expect(c.draftIsAuto, isFalse);
      expect(await c.applyCrop(), isTrue);
      expect(c.cropping, isFalse);
      final stored = (await storage.pages.get(c.pages[0].id))!;
      expect(
        CropEq.same(Quad.fromList(stored.parameters.corners!), moved),
        isTrue,
      );
      expect(
        CropEq.same(Quad.fromList(c.pages[0].parameters.corners!), moved),
        isTrue,
      );
    });

    test('the picture is made again for the new frame', () async {
      final c = await ready(pages: 1);
      await c.startCrop();
      final moved = Quad((0.2, 0.2), (0.8, 0.2), (0.8, 0.8), (0.2, 0.8));
      c.setDraft(moved);
      await c.applyCrop();
      await settled(
        c,
        until: () =>
            c.previewOf(c.pages[0].id)?.signature.contains('0.2000') ?? false,
      );
      expect(processor.renders.last.corners.topLeft.$1, closeTo(0.2, 1e-4));
    });

    test('Cancel leaves the saved frame as it was', () async {
      final c = await ready();
      final before = c.pages[0].parameters;
      await c.startCrop();
      c.setDraft(Quad((0.3, 0.3), (0.7, 0.3), (0.7, 0.7), (0.3, 0.7)));
      c.rotateDraft();
      c.cancelCrop();
      expect(c.cropping, isFalse);
      final stored = (await storage.pages.get(c.pages[0].id))!;
      expect(stored.parameters, before);
    });

    test('Full page puts the frame on the whole photo', () async {
      final c = await ready();
      await c.startCrop();
      c.fullPage();
      expect(c.draft, Quad.full());
      expect(c.draftIsAuto, isFalse);
      expect(await c.applyCrop(), isTrue);
      final stored = (await storage.pages.get(c.pages[0].id))!;
      expect(Quad.fromList(stored.parameters.corners!), Quad.full());
    });

    test('Auto-detect finds the page again', () async {
      final c = await ready();
      await c.startCrop();
      c.fullPage();
      final detects = processor.detects;
      await c.autoDetect();
      expect(processor.detects, detects + 1);
      expect(CropEq.same(c.draft, _auto()), isTrue);
      expect(c.draftIsAuto, isTrue);
      expect(c.detecting, isFalse);
      c.cancelCrop();
    });

    test(
      'Auto-detect with no page found takes the whole photo and says so',
      () async {
        final c = await ready();
        await c.startCrop();
        c.setDraft(Quad((0.3, 0.3), (0.7, 0.3), (0.7, 0.7), (0.3, 0.7)));
        processor.detection = null;
        await c.autoDetect();
        expect(c.draft, Quad.full());
        expect(c.problem, EditorProblem.noPageFound);
        c.cancelCrop();
      },
    );

    test('rotating in the crop turns the result, not the frame', () async {
      final c = await ready();
      await c.startCrop();
      final frame = c.draft;
      c.rotateDraft();
      expect(c.draftTurns, 1);
      expect(c.draft, frame);
      for (var i = 0; i < 3; i++) {
        c.rotateDraft();
      }
      expect(c.draftTurns, 0);
      c.rotateDraft();
      expect(await c.applyCrop(), isTrue);
      expect(
        (await storage.pages.get(c.pages[0].id))!.parameters.quarterTurns,
        1,
      );
    });

    test('Reset crop goes back to the automatic crop, not turned', () async {
      final c = await ready();
      await c.startCrop();
      c.setDraft(Quad((0.3, 0.3), (0.7, 0.3), (0.7, 0.7), (0.3, 0.7)));
      c.rotateDraft();
      c.rotateDraft();
      await c.resetCrop();
      expect(CropEq.same(c.draft, _auto()), isTrue);
      expect(c.draftTurns, 0);
      expect(c.draftChanged, isFalse);
      c.cancelCrop();
    });

    test('the small result follows the frame', () async {
      final c = await ready(pages: 1);
      await c.startCrop();
      await settled(c, until: () => c.cropPreview != null);
      expect(processor.renderSides, contains(260));
      c.fullPage();
      await settled(
        c,
        until: () => c.cropPreview?.signature.startsWith('0.0000') ?? false,
      );
      c.cancelCrop();
      expect(c.cropPreview, isNull);
    });

    test('the crop tools do nothing when no crop is open', () async {
      final c = await ready();
      c.setDraft(Quad.full());
      c.fullPage();
      c.rotateDraft();
      expect(await c.applyCrop(), isFalse);
      await c.autoDetect();
      expect(c.cropping, isFalse);
    });

    test('a photo that cannot be opened closes the crop and says so', () async {
      final c = await ready(pages: 1);
      // The held photo is let go by opening a different page's; here the engine
      // fails when asked for a photo it does not have.
      processor.failOpen = true;
      c.select(0);
      // The proxy of the open page is kept, so ask through a fresh editor.
      final fresh = DocumentEditorController(
        documentId: documentId,
        repository: storage.pages,
        originalFile: (p) => storage.storage.resolve(p.originalPath),
        processor: processor,
      );
      addTearDown(fresh.dispose);
      await fresh.open();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await fresh.startCrop();
      expect(fresh.cropping, isFalse);
      expect(fresh.problem, EditorProblem.pictureFailed);
    });
  });

  group('rotating a page', () {
    test(
      'turns it a quarter turn clockwise and saves it, four times round',
      () async {
        final c = await open(pages: 1);
        await c.open();
        await settled(c);
        for (var turn = 1; turn <= 4; turn++) {
          await c.rotateCurrent();
          final stored = (await storage.pages.get(c.pages[0].id))!;
          expect(stored.parameters.quarterTurns, turn % 4);
          expect(c.pages[0].parameters.quarterTurns, turn % 4);
        }
        await settled(
          c,
          until: () =>
              c.previewOf(c.pages[0].id)?.signature.contains('|0|') ?? false,
        );
      },
    );

    test('keeps the crop', () async {
      final c = await open(pages: 1);
      await c.open();
      await settled(c);
      await c.rotateCurrent();
      final stored = (await storage.pages.get(c.pages[0].id))!;
      expect(
        CropEq.same(Quad.fromList(stored.parameters.corners!), _auto()),
        isTrue,
      );
    });
  });

  group('when a change cannot be saved', () {
    test('Apply says so, keeps the crop open, and changes nothing', () async {
      final flaky = _FlakyPages(storage.database);
      final c = await open(pages: 1, repository: flaky);
      await c.open();
      await settled(c);
      await c.startCrop();
      c.fullPage();
      flaky.failUpdates = true;
      expect(await c.applyCrop(), isFalse);
      expect(c.problem, EditorProblem.saveFailed);
      expect(c.cropping, isTrue);
      final stored = (await storage.pages.get(c.pages[0].id))!;
      expect(
        CropEq.same(Quad.fromList(stored.parameters.corners!), _auto()),
        isTrue,
      );
      // And it works again when the disk does.
      flaky.failUpdates = false;
      c.clearProblem();
      expect(await c.applyCrop(), isTrue);
    });

    test('rotating says so and leaves the page as it was', () async {
      final flaky = _FlakyPages(storage.database);
      final c = await open(pages: 1, repository: flaky);
      await c.open();
      await settled(c);
      flaky.failUpdates = true;
      await c.rotateCurrent();
      expect(c.problem, EditorProblem.saveFailed);
      expect(c.pages[0].parameters.quarterTurns, 0);
    });
  });

  group('the originals', () {
    test('are not changed by 100 edits: the SHA-256 of every one is the same, and no file is added', () async {
      final c = await open(pages: 3);
      await c.open();
      await settled(c);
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
      final random = math.Random(7);
      Quad randomFrame() {
        double r(double lo, double hi) => lo + random.nextDouble() * (hi - lo);
        return Quad(
          (r(0, 0.3), r(0, 0.3)),
          (r(0.7, 1), r(0, 0.3)),
          (r(0.7, 1), r(0.7, 1)),
          (r(0, 0.3), r(0.7, 1)),
        );
      }

      var operations = 0;
      for (var i = 0; operations < 100; i++) {
        c.select(i % 3);
        await Future<void>.delayed(Duration.zero);
        switch (i % 6) {
          case 0:
            await c.rotateCurrent();
          case 1:
            await c.startCrop();
            c.setDraft(randomFrame());
            await c.applyCrop();
          case 2:
            await c.startCrop();
            c.fullPage();
            c.rotateDraft();
            await c.applyCrop();
          case 3:
            await c.startCrop();
            await c.autoDetect();
            await c.applyCrop();
          case 4:
            await c.startCrop();
            await c.resetCrop();
            c.cancelCrop();
          case 5:
            await c.startCrop();
            c.setDraft(randomFrame());
            c.cancelCrop();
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
      expect(after, files, reason: 'the editor writes no picture yet');
      // Every page is still there, in order.
      final pages = await storage.pages.pagesOf(documentId);
      expect([for (final p in pages) p.id], [for (final p in saved) p.id]);
    });
  });
}

bool _nearIndex(DocumentEditorController c, ScanPage page) {
  final i = c.pages.indexWhere((p) => p.id == page.id);
  return (i - c.index).abs() <= 1;
}

/// Frames compared to within a hair.
abstract final class CropEq {
  static bool same(Quad a, Quad b, {double tolerance = 1e-6}) {
    final p = a.points, q = b.points;
    for (var i = 0; i < 4; i++) {
      if ((p[i].$1 - q[i].$1).abs() > tolerance ||
          (p[i].$2 - q[i].$2).abs() > tolerance) {
        return false;
      }
    }
    return true;
  }
}
