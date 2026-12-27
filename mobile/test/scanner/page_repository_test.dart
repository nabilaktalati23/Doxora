// The Drift implementation of PageRepository (P6-T0): pages in order, the two
// pictures kept apart, soft delete and restore, replace, reset, the page count
// of the document, and, above all, that an original is never touched (D-35).
import 'dart:io';

import 'package:document_app/core/storage/app_database.dart';
import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/drift_document_repository.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:document_app/features/scanner/data/drift_page_repository.dart';
import 'package:document_app/features/scanner/domain/page_repository.dart';
import 'package:document_app/features/scanner/domain/scan_document.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _DirectoryAt implements AppDirectories {
  _DirectoryAt(this.directory);

  final Directory directory;

  @override
  Future<Directory> root() async => directory;
}

void main() {
  late AppDatabase db;
  late DocumentRepository documents;
  late PageRepository pages;
  late DateTime now;
  late String docId;

  /// A new page whose capture is at the place the layout gives it.
  NewPage capture(
    String forDocument, {
    PageParameters? parameters,
    String? id,
  }) {
    final pageId = id ?? DocumentId.generate();
    return NewPage(
      id: pageId,
      documentId: forDocument,
      originalPath: AppStorage.originalPagePath(forDocument, pageId, 'jpg'),
      originalSizeBytes: 3000000,
      originalWidth: 3000,
      originalHeight: 4000,
      thumbnailPath: AppStorage.thumbnailPath(forDocument, pageId),
      parameters: parameters,
    );
  }

  Future<List<ScanPage>> addPages(int count, {String? to}) async => [
    for (var i = 0; i < count; i++) await pages.add(capture(to ?? docId)),
  ];

  List<String> ids(List<ScanPage> list) => list.map((p) => p.id).toList();

  Future<int?> pageCountOfDocument([String? id]) async =>
      (await documents.get(id ?? docId))!.pageCount;

  setUp(() async {
    db = AppDatabase.forExecutor(NativeDatabase.memory());
    now = DateTime.utc(2026, 12, 7, 12);
    documents = DriftDocumentRepository(db, clock: () => now);
    pages = DriftPageRepository(db, clock: () => now);
    docId = DocumentId.generate();
    await documents.create(
      ScanDocument.create(id: docId, title: 'Scan', now: now),
    );
  });

  tearDown(() => db.close());

  group('adding pages', () {
    test('a page goes to the end, with its capture and the defaults', () async {
      final page = await pages.add(capture(docId));
      expect(page.position, 0);
      expect(page.documentId, docId);
      expect(page.originalWidth, 3000);
      expect(page.originalSizeBytes, 3000000);
      expect(page.processedPath, isNull);
      expect(page.parameters.isDefault, isTrue);
      expect(page.isEdited, isFalse);
      expect(page.currentPath, page.originalPath);
      expect(page.createdAt, now);
      expect(await pages.get(page.id), page);
    });

    test(
      'pages are in the order they were added, and read back the same',
      () async {
        final added = await addPages(5);
        expect(added.map((p) => p.position), [0, 1, 2, 3, 4]);
        expect(await pages.pagesOf(docId), added);
      },
    );

    test('the page count of the document follows', () async {
      expect(await pageCountOfDocument(), isNull);
      await addPages(3);
      expect(await pageCountOfDocument(), 3);
    });

    test('the corners found in the capture are kept with the page', () async {
      final corners = [0.1, 0.1, 0.9, 0.1, 0.9, 0.9, 0.1, 0.9];
      final page = await pages.add(
        capture(docId, parameters: PageParameters(corners: corners)),
      );
      expect((await pages.get(page.id))!.parameters.corners, corners);
    });

    test('a page of another document is separate', () async {
      final other = DocumentId.generate();
      await documents.create(
        ScanDocument.create(id: other, title: 'B', now: now),
      );
      await addPages(2);
      await addPages(1, to: other);
      expect((await pages.pagesOf(docId)).length, 2);
      expect((await pages.pagesOf(other)).single.position, 0);
      expect(await pageCountOfDocument(other), 1);
    });

    test('twenty pages added at once get twenty different positions', () async {
      await Future.wait([
        for (var i = 0; i < 20; i++) pages.add(capture(docId)),
      ]);
      final list = await pages.pagesOf(docId);
      expect(list.map((p) => p.position), List.generate(20, (i) => i));
      expect(await pageCountOfDocument(), 20);
    });

    test(
      'a document that does not exist or is in the trash takes no page',
      () async {
        await expectLater(
          pages.add(capture(DocumentId.generate())),
          throwsA(isA<PageDocumentNotFoundException>()),
        );
        await documents.softDelete(docId);
        await expectLater(
          pages.add(capture(docId)),
          throwsA(isA<PageDocumentNotFoundException>()),
        );
      },
    );

    test('a capture must be a file directly in the original folder of the document', () async {
      final other = DocumentId.generate();
      final id = DocumentId.generate();
      Future<void> refused(String path) => expectLater(
        pages.add(
          NewPage(
            id: id,
            documentId: docId,
            originalPath: path,
            originalSizeBytes: 1,
          ),
        ),
        throwsA(isA<InvalidPageException>()),
        reason: path,
      );
      await refused(AppStorage.originalPagePath(other, id, 'jpg'));
      await refused(AppStorage.processedPagePath(docId, id));
      await refused('pages/$docId/original/sub/$id.jpg');
      await refused('pages/$docId/$id.jpg');
      await refused('elsewhere/$id.jpg');
      expect(await pages.pagesOf(docId), isEmpty);
    });

    test(
      'the same page id twice, and an id that is not a UUID, are refused',
      () async {
        final first = await pages.add(capture(docId));
        await expectLater(
          pages.add(capture(docId, id: first.id)),
          throwsA(isA<InvalidPageException>()),
        );
        await expectLater(
          pages.add(
            NewPage(
              id: 'page-1',
              documentId: docId,
              originalPath: 'pages/$docId/original/page-1.jpg',
              originalSizeBytes: 1,
            ),
          ),
          throwsA(isA<InvalidPageException>()),
        );
        expect((await pages.pagesOf(docId)).length, 1);
      },
    );

    test('a thumbnail must be in the thumbnail folder', () async {
      final id = DocumentId.generate();
      await expectLater(
        pages.add(
          NewPage(
            id: id,
            documentId: docId,
            originalPath: AppStorage.originalPagePath(docId, id, 'jpg'),
            originalSizeBytes: 1,
            thumbnailPath: AppStorage.originalPagePath(docId, id, 'jpg'),
          ),
        ),
        throwsA(isA<InvalidPageException>()),
      );
    });
  });

  group('order', () {
    test(
      'reorder puts the pages in the order given and renumbers them',
      () async {
        final list = await addPages(4);
        final order = [list[2].id, list[0].id, list[3].id, list[1].id];
        final result = await pages.reorder(docId, order);
        expect(ids(result), order);
        expect(result.map((p) => p.position), [0, 1, 2, 3]);
        expect(ids(await pages.pagesOf(docId)), order);
      },
    );

    test('reordering to the same order changes nothing', () async {
      final list = await addPages(3);
      now = now.add(const Duration(minutes: 5));
      await pages.reorder(docId, ids(list));
      expect(await pages.pagesOf(docId), list);
    });

    test(
      'an order that is not exactly the pages of the document is refused',
      () async {
        final list = await addPages(3);
        final stranger = await pages.add(capture(docId));
        await pages.softDelete(stranger.id);
        final other = DocumentId.generate();
        await documents.create(
          ScanDocument.create(id: other, title: 'B', now: now),
        );
        final foreign = (await addPages(1, to: other)).single;
        for (final bad in [
          [list[0].id, list[1].id],
          [...ids(list), list[0].id],
          [...ids(list), foreign.id],
          [...ids(list), stranger.id],
          [list[0].id, list[0].id, list[1].id],
          <String>[],
        ]) {
          await expectLater(
            pages.reorder(docId, bad),
            throwsA(isA<InvalidPageException>()),
            reason: '$bad',
          );
        }
        expect(await pages.pagesOf(docId), list, reason: 'nothing was changed');
      },
    );

    test('watching gives the list and then every change', () async {
      final seen = <int>[];
      final sub = pages.watchPagesOf(docId).listen((p) => seen.add(p.length));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      final a = await pages.add(capture(docId));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      await pages.add(capture(docId));
      await Future<void>.delayed(const Duration(milliseconds: 40));
      await pages.softDelete(a.id);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      await sub.cancel();
      expect(seen, [0, 1, 2, 1]);
    });
  });

  group('the two pictures', () {
    late ScanPage page;

    setUp(() async => page = await pages.add(capture(docId)));

    test('choosing crop and filter only records the choice', () async {
      final chosen = PageParameters(
        corners: [0.1, 0.1, 0.9, 0.1, 0.9, 0.9, 0.1, 0.9],
        filter: PageFilter.blackWhite,
        contrast: 0.3,
      );
      final saved = await pages.updateParameters(page.id, chosen);
      expect(saved.parameters, chosen);
      expect(saved.processedPath, isNull, reason: 'nothing was processed yet');
      expect(saved.originalPath, page.originalPath);
      expect(saved.isEdited, isTrue);
    });

    test('the processed picture is recorded with what made it', () async {
      final chosen = PageParameters(
        filter: PageFilter.grayscale,
        quarterTurns: 1,
      );
      final processed = AppStorage.processedPagePath(docId, page.id);
      final saved = await pages.setProcessed(
        page.id,
        processedPath: processed,
        parameters: chosen,
      );
      expect(saved.processedPath, processed);
      expect(saved.parameters, chosen);
      expect(saved.currentPath, processed);
      expect(
        saved.originalPath,
        page.originalPath,
        reason: 'the original stays',
      );
      expect(saved.hasProcessed, isTrue);
    });

    test('the processed picture can be made again from the original', () async {
      final processed = AppStorage.processedPagePath(docId, page.id);
      await pages.setProcessed(
        page.id,
        processedPath: processed,
        parameters: PageParameters(filter: PageFilter.color),
      );
      final again = await pages.setProcessed(
        page.id,
        processedPath: processed,
        parameters: PageParameters(
          filter: PageFilter.magicColor,
          brightness: 0.2,
        ),
      );
      expect(again.parameters.filter, PageFilter.magicColor);
      expect(again.originalPath, page.originalPath);
    });

    test(
      'the original can never be handed over as the processed picture',
      () async {
        final params = PageParameters(filter: PageFilter.color);
        for (final path in [
          page.originalPath,
          AppStorage.originalPagePath(docId, DocumentId.generate(), 'jpg'),
          AppStorage.processedPagePath(DocumentId.generate(), page.id),
          'pages/$docId/processed/sub/x.jpg',
          '../escape.jpg',
        ]) {
          await expectLater(
            pages.setProcessed(
              page.id,
              processedPath: path,
              parameters: params,
            ),
            throwsA(isA<InvalidPageException>()),
            reason: path,
          );
        }
        final after = (await pages.get(page.id))!;
        expect(after.processedPath, isNull);
        expect(after.originalPath, page.originalPath);
      },
    );

    test(
      'resetting takes the page back to its capture and keeps the original',
      () async {
        await pages.setProcessed(
          page.id,
          processedPath: AppStorage.processedPagePath(docId, page.id),
          parameters: PageParameters(filter: PageFilter.grayscale),
          thumbnailPath: AppStorage.thumbnailPath(docId, page.id),
        );
        final reset = await pages.resetToOriginal(page.id);
        expect(reset.processedPath, isNull);
        expect(
          reset.thumbnailPath,
          isNull,
          reason: 'it showed the processed picture',
        );
        expect(reset.parameters.isDefault, isTrue);
        expect(reset.isEdited, isFalse);
        expect(reset.currentPath, page.originalPath);
        expect(reset.originalPath, page.originalPath);
        expect(reset.originalSizeBytes, page.originalSizeBytes);
        expect(reset.originalWidth, page.originalWidth);
      },
    );

    test(
      'a page can be edited, reset and edited again, as often as wanted',
      () async {
        for (var round = 0; round < 5; round++) {
          await pages.setProcessed(
            page.id,
            processedPath: AppStorage.processedPagePath(docId, page.id),
            parameters: PageParameters(quarterTurns: round % 4),
          );
          await pages.resetToOriginal(page.id);
        }
        final end = (await pages.get(page.id))!;
        expect(end.originalPath, page.originalPath);
        expect(end.isEdited, isFalse);
      },
    );

    test('a thumbnail is recorded on its own', () async {
      final path = AppStorage.thumbnailPath(docId, page.id);
      expect((await pages.setThumbnail(page.id, path)).thumbnailPath, path);
      await expectLater(
        pages.setThumbnail(
          page.id,
          AppStorage.processedPagePath(docId, page.id),
        ),
        throwsA(isA<InvalidPageException>()),
      );
    });

    test(
      'a page that does not exist, or is deleted, cannot be edited',
      () async {
        await expectLater(
          pages.updateParameters(DocumentId.generate(), PageParameters()),
          throwsA(isA<PageNotFoundException>()),
        );
        await pages.softDelete(page.id);
        await expectLater(
          pages.updateParameters(page.id, PageParameters()),
          throwsA(isA<PageNotFoundException>()),
        );
        await expectLater(
          pages.resetToOriginal(page.id),
          throwsA(isA<PageNotFoundException>()),
        );
      },
    );
  });

  group('deleting and bringing back', () {
    test(
      'a deleted page leaves the list, the others move up, the count follows',
      () async {
        final list = await addPages(4);
        final deleted = await pages.softDelete(list[1].id);
        expect(deleted.isDeleted, isTrue);
        expect(deleted.deletedAt, now);
        expect(ids(await pages.pagesOf(docId)), [
          list[0].id,
          list[2].id,
          list[3].id,
        ]);
        expect((await pages.pagesOf(docId)).map((p) => p.position), [0, 1, 2]);
        expect(await pageCountOfDocument(), 3);
        expect(await pages.get(list[1].id), isNull);
        expect(
          (await pages.get(list[1].id, includeDeleted: true))!.isDeleted,
          isTrue,
        );
        expect(ids(await pages.deletedPagesOf(docId)), [list[1].id]);
      },
    );

    test(
      'nothing is removed: the row and its original path are still there',
      () async {
        final page = await pages.add(capture(docId));
        await pages.softDelete(page.id);
        expect(await db.select(db.pages).get(), hasLength(1));
        final kept = (await pages.get(page.id, includeDeleted: true))!;
        expect(kept.originalPath, page.originalPath);
      },
    );

    test('restoring puts the page back where it was', () async {
      final list = await addPages(4);
      await pages.softDelete(list[1].id);
      final back = await pages.restore(list[1].id);
      expect(back.isDeleted, isFalse);
      expect(back.position, 1);
      expect(ids(await pages.pagesOf(docId)), ids(list));
      expect(await pageCountOfDocument(), 4);
    });

    test(
      'restoring after more pages were removed puts it at the end',
      () async {
        final list = await addPages(4);
        await pages.softDelete(list[3].id);
        await pages.softDelete(list[2].id);
        await pages.softDelete(list[1].id);
        final back = await pages.restore(list[3].id);
        expect(
          back.position,
          1,
          reason: 'the pages that remain are 0 and this one',
        );
        expect((await pages.pagesOf(docId)).map((p) => p.position), [0, 1]);
      },
    );

    test(
      'undoing several deletes in the reverse order restores the order',
      () async {
        final list = await addPages(5);
        await pages.softDelete(list[1].id);
        await pages.softDelete(list[2].id);
        await pages.softDelete(list[4].id);
        await pages.restore(list[4].id);
        await pages.restore(list[2].id);
        await pages.restore(list[1].id);
        expect(ids(await pages.pagesOf(docId)), ids(list));
        expect(await pageCountOfDocument(), 5);
      },
    );

    test(
      'deleting twice, and restoring one that is not deleted, change nothing',
      () async {
        final list = await addPages(2);
        final first = await pages.softDelete(list[0].id);
        now = now.add(const Duration(minutes: 1));
        expect(await pages.softDelete(list[0].id), first);
        expect(await pages.restore(list[1].id), await pages.get(list[1].id));
      },
    );

    test(
      'the last page deleted leaves the document with no page count',
      () async {
        final page = await pages.add(capture(docId));
        await pages.softDelete(page.id);
        expect(await pageCountOfDocument(), isNull);
        await pages.restore(page.id);
        expect(await pageCountOfDocument(), 1);
      },
    );

    test('an unknown page is an error', () async {
      await expectLater(
        pages.softDelete(DocumentId.generate()),
        throwsA(isA<PageNotFoundException>()),
      );
      await expectLater(
        pages.restore(DocumentId.generate()),
        throwsA(isA<PageNotFoundException>()),
      );
    });
  });

  group('replacing a page', () {
    test(
      'the new page takes the place and the old one can be brought back',
      () async {
        final list = await addPages(3);
        final fresh = await pages.replace(list[1].id, capture(docId));
        expect(fresh.position, 1);
        expect(ids(await pages.pagesOf(docId)), [
          list[0].id,
          fresh.id,
          list[2].id,
        ]);
        expect(await pageCountOfDocument(), 3);
        final old = (await pages.get(list[1].id, includeDeleted: true))!;
        expect(old.isDeleted, isTrue);
        expect(
          old.originalPath,
          list[1].originalPath,
          reason: 'its capture is kept',
        );
      },
    );

    test(
      'undoing a replace is the new page deleted and the old one restored',
      () async {
        final list = await addPages(3);
        final fresh = await pages.replace(list[1].id, capture(docId));
        await pages.softDelete(fresh.id);
        await pages.restore(list[1].id);
        expect(ids(await pages.pagesOf(docId)), ids(list));
      },
    );

    test('only by a page of the same document', () async {
      final list = await addPages(1);
      final other = DocumentId.generate();
      await documents.create(
        ScanDocument.create(id: other, title: 'B', now: now),
      );
      await expectLater(
        pages.replace(list.single.id, capture(other)),
        throwsA(isA<InvalidPageException>()),
      );
      expect(ids(await pages.pagesOf(docId)), ids(list));
    });

    test('a page that is gone cannot be replaced', () async {
      await expectLater(
        pages.replace(DocumentId.generate(), capture(docId)),
        throwsA(isA<PageNotFoundException>()),
      );
    });
  });

  group('the original is never touched (decision D-35)', () {
    late Directory temp;
    late AppStorage storage;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('doxora_pages_');
      storage = AppStorage(_DirectoryAt(temp));
      await storage.ensureLayout();
    });

    tearDown(() async {
      if (temp.existsSync()) await temp.delete(recursive: true);
    });

    test(
      'after every kind of change, each capture is where it was, byte for byte',
      () async {
        // Five captures with files of their own.
        final originals = <String, List<int>>{};
        final added = <ScanPage>[];
        for (var i = 0; i < 5; i++) {
          final id = DocumentId.generate();
          final bytes = List.generate(2000, (n) => (n * (i + 3)) % 256);
          final page = capture(docId, id: id);
          await storage.writeAtomic(page.originalPath, bytes);
          originals[page.originalPath] = bytes;
          added.add(await pages.add(page));
        }

        // Edit them, make processed pictures, reset, reorder, replace, delete,
        // restore: everything the editor will do.
        for (final page in added) {
          final processed = AppStorage.processedPagePath(docId, page.id);
          await storage.writeAtomic(processed, [9, 9, 9]);
          await pages.setProcessed(
            page.id,
            processedPath: processed,
            parameters: PageParameters(
              corners: [0.1, 0.1, 0.9, 0.1, 0.9, 0.9, 0.1, 0.9],
              filter: PageFilter.blackWhite,
            ),
          );
        }
        await pages.resetToOriginal(added[0].id);
        await pages.reorder(docId, ids(added).reversed.toList());
        await pages.updateParameters(
          added[1].id,
          PageParameters(quarterTurns: 2, sharpness: 0.5),
        );
        final replacement = capture(docId);
        await storage.writeAtomic(replacement.originalPath, [7]);
        await pages.replace(added[2].id, replacement);
        await pages.softDelete(added[3].id);
        await pages.restore(added[3].id);
        await pages.softDelete(added[4].id);

        // Every original the session ever had is still on the disk, unchanged,
        // and still named by its page.
        for (final entry in originals.entries) {
          expect(
            await storage.resolve(entry.key).readAsBytes(),
            entry.value,
            reason: entry.key,
          );
        }
        for (final page in added) {
          final row = (await pages.get(page.id, includeDeleted: true))!;
          expect(row.originalPath, page.originalPath);
          expect(row.originalSizeBytes, page.originalSizeBytes);
          expect(row.originalWidth, page.originalWidth);
          expect(row.originalPath, isNot(row.processedPath));
        }
      },
    );

    test('the repository has no way to give a processed path inside the original folder', () async {
      final page = await pages.add(capture(docId));
      await expectLater(
        pages.setProcessed(
          page.id,
          processedPath: page.originalPath,
          parameters: PageParameters(),
        ),
        throwsA(isA<InvalidPageException>()),
      );
    });
  });

  group('scale', () {
    test(
      '300 pages list in order and quickly, and a reorder is one list',
      () async {
        await db.batch((batch) {
          for (var i = 0; i < 300; i++) {
            final id = DocumentId.generate();
            batch.insert(
              db.pages,
              PagesCompanion.insert(
                id: id,
                documentId: docId,
                position: i,
                originalPath: AppStorage.originalPagePath(docId, id, 'jpg'),
                originalSizeBytes: 1000,
                createdAtMs: i,
                updatedAtMs: i,
              ),
            );
          }
        });
        final clock = Stopwatch()..start();
        final list = await pages.pagesOf(docId);
        clock.stop();
        expect(list.map((p) => p.position), List.generate(300, (i) => i));
        expect(clock.elapsedMilliseconds, lessThan(1000));
        final shuffled = ids(list)..shuffle();
        final result = await pages.reorder(docId, shuffled);
        expect(ids(result), shuffled);
      },
    );
  });
}
