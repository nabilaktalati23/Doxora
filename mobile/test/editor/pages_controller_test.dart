// Page management in the editor's state (P7-T5): reordering, deleting with Undo
// (and the last page taking the scan to the trash), retaking, adding, rotating
// any page, the thumbnails kept between visits, and the originals that no
// operation may touch (roadmap P7-AC4).
import 'dart:io';
import 'dart:math' as math;

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/editor/data/storage_thumbnail_store.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/scanner/data/drift_page_repository.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/document_test_kit.dart';
import '../support/fake_editor_processor.dart';
import '../support/scan_kit.dart';
import '../support/sha256.dart';

Quad _auto() => Quad((0.1, 0.12), (0.9, 0.1), (0.88, 0.9), (0.12, 0.92));

class _FlakyPages extends DriftPageRepository {
  _FlakyPages(super.database);

  bool failReorder = false;
  bool failDelete = false;

  @override
  Future<List<ScanPage>> reorder(String documentId, List<String> ids) {
    if (failReorder) throw StateError('disk full');
    return super.reorder(documentId, ids);
  }

  @override
  Future<ScanPage> softDelete(String pageId) {
    if (failDelete) throw StateError('disk full');
    return super.softDelete(pageId);
  }
}

Future<void> until(bool Function() done) async {
  for (var i = 0; i < 600; i++) {
    if (done()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('the editor did not get there');
}

void main() {
  late TestLibrary lib;
  late DocumentStorage storage;
  late Directory cache;
  late ScanKit kit;
  late FakeEditorProcessor processor;

  setUp(() async {
    lib = await TestLibrary.open();
    storage = lib.storage;
    cache = Directory.systemTemp.createTempSync('doxora_pm_cache_');
    kit = ScanKit(storage, cache);
    processor = FakeEditorProcessor(detection: pageAt(_auto()));
  });

  tearDown(() async {
    await lib.dispose();
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  });

  DocumentEditorController editorOn(
    String documentId, {
    DriftPageRepository? repository,
    bool thumbnails = true,
    int initialIndex = 0,
  }) {
    final c = DocumentEditorController(
      documentId: documentId,
      repository: repository ?? storage.pages,
      originalFile: (p) => storage.storage.resolve(p.originalPath),
      processor: processor,
      documents: storage.documents,
      thumbnails: thumbnails ? StorageThumbnailStore(storage) : null,
      initialIndex: initialIndex,
    );
    addTearDown(c.dispose);
    return c;
  }

  /// An editor on a scan of [pages] pages, settled (crops saved, pictures made).
  Future<(DocumentEditorController, String)> open({
    int pages = 4,
    DriftPageRepository? repository,
    bool thumbnails = true,
    int initialIndex = 0,
  }) async {
    final (documentId, _) = await kit.scan(pages);
    final c = editorOn(
      documentId,
      repository: repository,
      thumbnails: thumbnails,
      initialIndex: initialIndex,
    );
    await c.open();
    await until(
      () => c.pages.every(
        (p) =>
            p.parameters.corners != null &&
            (c.thumbOf(p.id) != null || c.thumbFileOf(p) != null),
      ),
    );
    return (c, documentId);
  }

  List<String> ids(DocumentEditorController c) => [
    for (final p in c.pages) p.id,
  ];

  group('reordering', () {
    test(
      'moves a page, saves the order, and keeps every page\'s edits',
      () async {
        final (c, documentId) = await open();
        // Give each page edits of its own.
        for (var i = 0; i < 4; i++) {
          await storage.pages.updateParameters(
            c.pages[i].id,
            c.pages[i].parameters.copyWith(
              quarterTurns: i % 4,
              filter: PageFilter.values[i],
              brightness: i / 10,
              shadowRemoval: i.isOdd,
            ),
          );
        }
        await c.reload();
        final before = {for (final p in c.pages) p.id: p.parameters};
        final order = ids(c);
        expect(await c.movePage(0, 3), isTrue);
        expect(ids(c), [order[1], order[2], order[3], order[0]]);
        final saved = await storage.pages.pagesOf(documentId);
        expect([for (final p in saved) p.id], ids(c));
        expect([for (final p in saved) p.position], [0, 1, 2, 3]);
        for (final p in saved) {
          expect(
            p.parameters,
            before[p.id],
            reason: 'edits stay with the page',
          );
        }
      },
    );

    test('the page that was open stays open', () async {
      final (c, _) = await open();
      c.select(2);
      final open2 = c.current!.id;
      await c.movePage(0, 3);
      expect(c.current!.id, open2);
      await c.movePage(3, 0);
      expect(c.current!.id, open2);
      await c.movePage(c.index, 0);
      expect(c.index, 0);
    });

    test('is the same after the scan is opened again', () async {
      final (c, documentId) = await open();
      await c.movePage(1, 3);
      await c.movePage(0, 2);
      final expected = ids(c);
      final again = editorOn(documentId);
      await again.open();
      expect(ids(again), expected);
      for (var i = 0; i < expected.length; i++) {
        expect(again.pages[i].parameters, c.pages[i].parameters);
      }
    });

    test('moving by a number of places stays inside the scan, and nothing moved is false', () async {
      final (c, _) = await open();
      final order = ids(c);
      expect(await c.movePageBy(0, -1), isFalse);
      expect(await c.movePageBy(3, 1), isFalse);
      expect(await c.movePage(1, 1), isFalse);
      expect(await c.movePage(-1, 2), isFalse);
      expect(await c.movePage(0, 9), isFalse);
      expect(ids(c), order);
      expect(await c.movePageBy(0, 99), isTrue);
      expect(ids(c).last, order.first);
      expect(await c.movePageBy(3, -99), isTrue);
      expect(ids(c), order);
    });

    test('a failure puts the pages back as they were and says so', () async {
      final flaky = _FlakyPages(storage.database);
      final (c, documentId) = await open(repository: flaky);
      final order = ids(c);
      flaky.failReorder = true;
      expect(await c.movePage(0, 2), isFalse);
      expect(ids(c), order);
      expect(c.problem, EditorProblem.saveFailed);
      expect([
        for (final p in await storage.pages.pagesOf(documentId)) p.id,
      ], order);
    });

    test('the pictures of the pages are not made again after a move', () async {
      final (c, _) = await open();
      await until(() => c.pages.every((p) => c.thumbFileOf(p) != null));
      processor.renderSides.clear();
      await c.movePage(0, 3);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      // The page that is open may need a picture for its new neighbours, but no
      // thumbnail is made again.
      expect(processor.renderSides.where((s) => s == 240), isEmpty);
    });

    test('is not possible while the crop or the filters are open', () async {
      final (c, _) = await open();
      final order = ids(c);
      await c.startCrop();
      expect(await c.movePage(0, 2), isFalse);
      expect(await c.deletePage(0), isNull);
      c.cancelCrop();
      await c.startLook(LookTab.filter);
      expect(await c.movePage(0, 2), isFalse);
      expect(await c.deletePage(0), isNull);
      c.cancelLook();
      expect(ids(c), order);
    });
  });

  group('rotating any page', () {
    test(
      'turns the page at an index, not only the open one, and saves it',
      () async {
        final (c, _) = await open();
        await c.rotatePage(2);
        expect(
          (await storage.pages.get(c.pages[2].id))!.parameters.quarterTurns,
          1,
        );
        expect(c.pages[0].parameters.quarterTurns, 0);
        await c.rotatePage(2);
        await c.rotatePage(2);
        await c.rotatePage(2);
        expect(c.pages[2].parameters.quarterTurns, 0);
        await c.rotatePage(9);
      },
    );
  });

  group('deleting a page', () {
    test('removes it from the scan, keeps its files, and Undo brings it back where it was', () async {
      final (c, documentId) = await open();
      final order = ids(c);
      final gone = c.pages[1];
      final original = storage.storage.resolve(gone.originalPath);
      final hash = sha256Hex(original.readAsBytesSync());
      final deletion = await c.deletePage(1);
      expect(deletion, isNotNull);
      expect(deletion!.wholeScan, isFalse);
      expect(ids(c), [order[0], order[2], order[3]]);
      expect([
        for (final p in await storage.pages.pagesOf(documentId)) p.id,
      ], ids(c));
      expect(original.existsSync(), isTrue, reason: 'the original is kept');
      expect(sha256Hex(original.readAsBytesSync()), hash);
      expect((await storage.documents.get(documentId))!.pageCount, 3);

      await deletion.undo();
      expect(ids(c), order);
      expect([
        for (final p in await storage.pages.pagesOf(documentId)) p.id,
      ], order);
      expect((await storage.documents.get(documentId))!.pageCount, 4);
    });

    test('the edits of a page come back with it', () async {
      final (c, _) = await open();
      await storage.pages.updateParameters(
        c.pages[2].id,
        c.pages[2].parameters.copyWith(
          filter: PageFilter.blackWhite,
          sharpness: 0.5,
          quarterTurns: 3,
        ),
      );
      await c.reload();
      final edits = c.pages[2].parameters;
      final deletion = (await c.deletePage(2))!;
      await deletion.undo();
      expect(c.pages[2].parameters, edits);
    });

    test(
      'keeps the open page open, or the nearest one if it was the one deleted',
      () async {
        final (c, _) = await open();
        c.select(3);
        final open3 = c.current!.id;
        await c.deletePage(0);
        expect(c.current!.id, open3);
        expect(c.index, 2);
        c.select(2);
        await c.deletePage(2);
        expect(c.index, 1);
      },
    );

    test('a failure leaves the page where it was and says so', () async {
      final flaky = _FlakyPages(storage.database);
      final (c, _) = await open(repository: flaky);
      flaky.failDelete = true;
      expect(await c.deletePage(1), isNull);
      expect(c.pages.length, 4);
      expect(c.problem, EditorProblem.saveFailed);
    });

    test('Undo works after the editor is closed', () async {
      final (c, documentId) = await open();
      final deletion = (await c.deletePage(0))!;
      c.dispose();
      await deletion.undo();
      expect((await storage.pages.pagesOf(documentId)).length, 4);
    });

    test('the last page takes the whole scan to the trash, and Undo brings the scan and its page back', () async {
      final (c, documentId) = await open(pages: 1);
      final page = c.pages.single;
      final deletion = (await c.deletePage(0))!;
      expect(deletion.wholeScan, isTrue);
      expect(c.documentDeleted, isTrue);
      expect(await storage.documents.get(documentId), isNull);
      expect((await storage.documents.listDeleted()).map((d) => d.id), [
        documentId,
      ]);
      expect(storage.storage.exists(page.originalPath), isTrue);

      await deletion.undo();
      expect(c.documentDeleted, isFalse);
      expect(await storage.documents.get(documentId), isNotNull);
      expect(ids(c), [page.id]);
      expect(c.status, EditorStatus.ready);
    });

    test('deleting every page one by one ends in the trash for the scan, with all originals kept', () async {
      final (c, documentId) = await open(pages: 3);
      final files = [
        for (final p in c.pages) storage.storage.resolve(p.originalPath),
      ];
      await c.deletePage(0);
      await c.deletePage(0);
      final last = await c.deletePage(0);
      expect(last!.wholeScan, isTrue);
      expect(await storage.documents.get(documentId), isNull);
      expect(files.every((f) => f.existsSync()), isTrue);
    });
  });

  group('retaking a page', () {
    test(
      'the new picture takes its place, and Undo puts the old one back',
      () async {
        final (c, documentId) = await open();
        final order = ids(c);
        final old = c.pages[1];
        final oldFile = storage.storage.resolve(old.originalPath);
        final oldHash = sha256Hex(oldFile.readAsBytesSync());
        final fresh = await kit.replace(documentId, old.id);
        final replacement = await c.afterReplace(old.id);
        expect(replacement, isNotNull);
        expect(c.pages.length, 4);
        expect(c.pages[1].id, fresh.id);
        expect(ids(c)[0], order[0]);
        expect(ids(c)[2], order[2]);
        // The new page is cropped automatically; the old one is only set aside.
        await until(() => c.pages[1].parameters.corners != null);
        expect(oldFile.existsSync(), isTrue);
        expect(sha256Hex(oldFile.readAsBytesSync()), oldHash);

        await replacement!.undo();
        expect(ids(c), order);
        expect(c.pages[1].id, old.id);
      },
    );

    test(
      'afterReplace says nothing was replaced when the scanner added nothing',
      () async {
        final (c, _) = await open();
        expect(await c.afterReplace(c.pages[1].id), isNull);
        expect(c.pages.length, 4);
      },
    );
  });

  group('adding pages', () {
    test(
      'reload shows the new pages at the end, cropped, and keeps the open page',
      () async {
        final (c, documentId) = await open(pages: 2);
        c.select(1);
        final openId = c.current!.id;
        final added = await kit.append(documentId, 3);
        await c.reload();
        expect(c.pages.length, 5);
        expect(ids(c).sublist(2), [for (final p in added) p.id]);
        expect(c.current!.id, openId);
        await until(() => c.pages.every((p) => p.parameters.corners != null));
        for (final p in c.pages.sublist(2)) {
          await until(
            () => c.thumbOf(p.id) != null || c.thumbFileOf(p) != null,
          );
        }
        expect((await storage.documents.get(documentId))!.pageCount, 5);
      },
    );
  });

  group('the thumbnails kept between visits', () {
    String thumbFolder(String documentId) =>
        '${lib.directory.path}/pages/$documentId/thumb';

    test(
      'every page gets a thumbnail file, recorded on the page and decodable',
      () async {
        final (c, documentId) = await open();
        await until(() => c.pages.every((p) => c.thumbFileOf(p) != null));
        for (final p in c.pages) {
          final file = c.thumbFileOf(p)!;
          expect(file.path, contains('thumb'));
          expect(file.existsSync(), isTrue);
          expect(img.decodeJpg(file.readAsBytesSync()), isNotNull);
          expect((await storage.pages.get(p.id))!.thumbnailPath, isNotNull);
        }
        expect(Directory(thumbFolder(documentId)).listSync().length, 4);
      },
    );

    test('a scan opened again does not make its pictures again', () async {
      final (c, documentId) = await open();
      await until(() => c.pages.every((p) => c.thumbFileOf(p) != null));
      processor.renderSides.clear();
      final again = editorOn(documentId);
      await again.open();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(processor.renderSides.where((s) => s == 240), isEmpty);
      for (final p in again.pages) {
        expect(again.thumbFileOf(p), isNotNull);
      }
    });

    test(
      'a changed look makes a new thumbnail and removes the old one',
      () async {
        final (c, documentId) = await open(pages: 2);
        await until(() => c.pages.every((p) => c.thumbFileOf(p) != null));
        final before = c.thumbFileOf(c.pages[0])!.path;
        await c.startLook(LookTab.filter);
        await until(() => c.lookPreview != null);
        c.setLookFilter(PageFilter.grayscale);
        await c.applyLook();
        await until(() {
          final f = c.thumbFileOf(c.pages[0]);
          return f != null && f.path != before;
        });
        expect(File(before).existsSync(), isFalse);
        expect(Directory(thumbFolder(documentId)).listSync().length, 2);
      },
    );

    test('a thumbnail that does not match the page is not used', () async {
      final (c, _) = await open(pages: 1);
      await until(() => c.thumbFileOf(c.pages[0]) != null);
      final page = c.pages[0];
      // Settings changed behind the editor's back: the saved picture is stale.
      final changed = await storage.pages.updateParameters(
        page.id,
        page.parameters.copyWith(filter: PageFilter.blackWhite),
      );
      expect(c.thumbFileOf(changed), isNull);
    });

    test('moving, deleting and restoring pages does not remake or lose the thumbnails', () async {
      final (c, _) = await open();
      await until(() => c.pages.every((p) => c.thumbFileOf(p) != null));
      processor.renderSides.clear();
      await c.movePage(0, 3);
      final deletion = (await c.deletePage(1))!;
      await deletion.undo();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(processor.renderSides.where((s) => s == 240), isEmpty);
      expect(c.pages.every((p) => c.thumbFileOf(p) != null), isTrue);
    });
  });

  test('100 page operations leave every original, kept or set aside, with the same SHA-256', () async {
    final (c, documentId) = await open(pages: 5);
    final tracked = <String, String>{};
    void track(Iterable<ScanPage> pages) {
      for (final p in pages) {
        tracked[p.originalPath] = sha256Hex(
          storage.storage.resolve(p.originalPath).readAsBytesSync(),
        );
      }
    }

    track(c.pages);
    final random = math.Random(5);
    final deletions = <PageDeletion>[];
    var operations = 0;
    while (operations < 100) {
      final n = c.pages.length;
      switch (operations % 9) {
        case 0:
          await c.movePage(random.nextInt(n), random.nextInt(n));
        case 1:
          await c.movePageBy(random.nextInt(n), random.nextInt(5) - 2);
        case 2:
          await c.rotatePage(random.nextInt(n));
        case 3:
          if (n > 2) {
            final d = await c.deletePage(random.nextInt(n));
            if (d != null) deletions.add(d);
          }
        case 4:
          if (deletions.isNotEmpty) await deletions.removeLast().undo();
        case 5:
          track(await kit.append(documentId, 1));
          await c.reload();
        case 6:
          final old = c.pages[random.nextInt(c.pages.length)];
          track([await kit.replace(documentId, old.id)]);
          await c.afterReplace(old.id);
        case 7:
          await c.startLook(LookTab.filter);
          c.setLookFilter(PageFilter.values[random.nextInt(5)]);
          await c.applyLook();
        case 8:
          await c.startCrop();
          c.fullPage();
          await c.applyCrop();
      }
      operations++;
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
    for (final entry in tracked.entries) {
      final file = storage.storage.resolve(entry.key);
      expect(file.existsSync(), isTrue, reason: 'kept: ${entry.key}');
      expect(sha256Hex(file.readAsBytesSync()), entry.value, reason: entry.key);
    }
    // The only files that are not originals are the small thumbnails.
    final files = Directory('${lib.directory.path}/pages')
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.path.replaceAll('\\', '/'));
    for (final path in files) {
      expect(
        path.contains('/original/') || path.contains('/thumb/'),
        isTrue,
        reason: path,
      );
    }
    // The pages that are left are in order without gaps.
    final alive = await storage.pages.pagesOf(documentId);
    expect([
      for (final p in alive) p.position,
    ], List.generate(alive.length, (i) => i));
  });

  test('a scan of 50 pages: opens, keeps its thumbnails, reorders, deletes and restores', () async {
    final (c, documentId) = await open(pages: 50);
    await until(() => c.pages.every((p) => c.thumbFileOf(p) != null));
    expect(c.pages.length, 50);
    final order = ids(c);
    await c.movePage(0, 49);
    await c.movePage(25, 1);
    expect(ids(c).length, 50);
    final deletion = (await c.deletePage(10))!;
    expect(c.pages.length, 49);
    await deletion.undo();
    expect(c.pages.length, 50);
    final again = editorOn(documentId);
    await again.open();
    expect(ids(again), ids(c));
    expect(ids(again).toSet(), order.toSet());
    for (final p in again.pages) {
      expect(
        again.thumbFileOf(p),
        isNotNull,
        reason: 'opens from saved thumbnails',
      );
    }
  });
}
