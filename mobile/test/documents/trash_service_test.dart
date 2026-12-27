// The trash (features/documents/data/trash_service.dart): bringing documents
// back, deleting them for good in the safe order (a file is never deleted
// before its record, and a failure puts everything back), finishing a
// deletion that was cut short, and the 30-day clean-up.
import 'dart:io';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/drift_document_repository.dart';
import 'package:document_app/features/documents/data/trash_service.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/document_test_kit.dart';

/// A repository whose deleting for good fails for chosen documents, as a
/// database that is full or locked would.
class _FailingRepository extends DriftDocumentRepository {
  _FailingRepository(super.db, this.failFor);

  final Set<String> failFor;

  @override
  Future<void> deleteForever(String id) {
    if (failFor.contains(id)) throw StateError('database failure');
    return super.deleteForever(id);
  }
}

void main() {
  late DateTime now;
  late TestLibrary kit;
  late TrashService trash;

  AppStorage storage() => kit.storage.storage;

  Future<Document> add(String title) =>
      kit.add(title: title, bytes: List.generate(64, (i) => i));

  bool fileExists(Document d) => storage().exists(d.relativePath);

  setUp(() async {
    now = DateTime.utc(2026, 12, 14, 12);
    kit = await TestLibrary.open(clock: () => now);
    trash = TrashService(
      documents: kit.storage.documents,
      storage: storage(),
      clock: () => now,
    );
  });

  tearDown(() async {
    await kit.storage.close();
    await kit.dispose();
  });

  group('the trash', () {
    test(
      'deleting a document keeps its file; the list says when it goes',
      () async {
        final a = await add('A');
        await kit.storage.documents.softDelete(a.id);
        expect(fileExists(a), isTrue);

        final items = await trash.list();
        expect(items.single.document.id, a.id);
        expect(items.single.deletesAt, now.add(const Duration(days: 30)));
        expect(items.single.daysLeft(now), 30);
        expect(
          items.single.daysLeft(now.add(const Duration(days: 29, hours: 1))),
          1,
        );
        expect(items.single.daysLeft(now.add(const Duration(days: 31))), 0);
      },
    );

    test('restore brings the document back with its file', () async {
      final a = await add('A');
      await kit.storage.documents.softDelete(a.id);
      await trash.restore(a.id);
      expect(await trash.list(), isEmpty);
      expect((await kit.storage.documents.get(a.id))!.title, 'A');
      expect(fileExists(a), isTrue);
    });
  });

  group('deleting for good', () {
    test('removes the record, the recognised text and the files', () async {
      final a = await add('A');
      final b = await add('B');
      await kit.storage.ocrText.replaceDocument(a.id, [
        OcrPage(
          documentId: a.id,
          pageNumber: 1,
          language: 'eng',
          text: 'text of A',
          confidence: 90,
        ),
      ]);
      await kit.storage.documents.softDelete(a.id);

      await trash.deleteForever(a.id);

      expect(
        await kit.storage.documents.get(a.id, includeDeleted: true),
        isNull,
      );
      expect(await kit.storage.ocrText.pagesOf(a.id), isEmpty);
      expect(fileExists(a), isFalse);
      expect(
        Directory(storage().resolve('pages/${a.id}').path).existsSync(),
        isFalse,
      );
      expect(
        await storage().trashEntries(),
        isEmpty,
        reason: 'nothing left behind',
      );
      // Another document is not touched.
      expect(fileExists(b), isTrue);
      expect(await kit.storage.documents.get(b.id), isNotNull);
    });

    test(
      'refuses a document that is not in the trash and deletes nothing',
      () async {
        final a = await add('A');
        await expectLater(
          trash.deleteForever(a.id),
          throwsA(isA<DocumentNotInTrashException>()),
        );
        expect(fileExists(a), isTrue);
        expect(await kit.storage.documents.get(a.id), isNotNull);
        await expectLater(
          trash.deleteForever(DocumentId.generate()),
          throwsA(isA<DocumentNotFoundException>()),
        );
      },
    );

    test('when the record cannot be removed, the files go back exactly as they were', () async {
      final a = await add('A');
      final before = await File(storage().resolve(a.relativePath).path)
          .readAsBytes();
      await kit.storage.documents.softDelete(a.id);
      final failing = TrashService(
        documents: _FailingRepository(kit.storage.database, {a.id}),
        storage: storage(),
        clock: () => now,
      );

      await expectLater(failing.deleteForever(a.id), throwsStateError);

      expect(fileExists(a), isTrue);
      expect(
        await File(storage().resolve(a.relativePath).path).readAsBytes(),
        before,
      );
      expect(await storage().trashEntries(), isEmpty);
      // Still in the trash, so it can be tried again or restored.
      final left = await kit.storage.documents.get(a.id, includeDeleted: true);
      expect(left!.isDeleted, isTrue);
      await trash.restore(a.id);
      expect(fileExists(a), isTrue);
    });

    test('a record that names files outside its own folder is refused before anything moves', () async {
      final other = DocumentId.generate();
      final id = DocumentId.generate();
      await storage().writeAtomic('pages/$other/original/x.pdf', [1, 2, 3]);
      await storage().writeAtomic('pages/$id/original/y.pdf', [4]);
      final time = DateTime.utc(2026, 12, 7);
      await kit.storage.documents.create(
        Document(
          id: id,
          title: 'Odd',
          originalFileName: 'odd.pdf',
          kind: DocumentKind.pdf,
          mimeType: 'application/pdf',
          source: DocumentSource.import,
          sizeBytes: 3,
          relativePath: 'pages/$other/original/x.pdf',
          createdAt: time,
          updatedAt: time,
        ),
      );
      await kit.storage.documents.softDelete(id);

      await expectLater(
        trash.deleteForever(id),
        throwsA(isA<TrashException>()),
      );

      expect(storage().exists('pages/$other/original/x.pdf'), isTrue);
      expect(storage().exists('pages/$id/original/y.pdf'), isTrue);
      expect(await storage().trashEntries(), isEmpty);
    });

    test(
      'emptying the trash deletes what it can and counts what it cannot',
      () async {
        final a = await add('A');
        final b = await add('B');
        final c = await add('C');
        final keep = await add('Keep');
        for (final d in [a, b, c]) {
          await kit.storage.documents.softDelete(d.id);
        }
        final failing = TrashService(
          documents: _FailingRepository(kit.storage.database, {b.id}),
          storage: storage(),
          clock: () => now,
        );

        final result = await failing.emptyTrash();

        expect(result.deleted, 2);
        expect(result.failed, 1);
        expect(fileExists(a), isFalse);
        expect(fileExists(c), isFalse);
        expect(fileExists(b), isTrue, reason: 'the one that failed is intact');
        expect(fileExists(keep), isTrue);
        expect((await trash.list()).map((t) => t.document.id), [b.id]);
      },
    );
  });

  group('the 30 days', () {
    test('a document is deleted at 30 days and not a moment before', () async {
      final old = await add('Old');
      final recent = await add('Recent');
      await kit.storage.documents.softDelete(old.id);
      now = now.add(const Duration(days: 10));
      await kit.storage.documents.softDelete(recent.id);

      // 29 days 23 hours after `old` went to the trash.
      now = DateTime.utc(
        2026,
        12,
        14,
        12,
      ).add(const Duration(days: 29, hours: 23));
      var result = await trash.purgeExpired();
      expect(result.deleted, 0);
      expect(fileExists(old), isTrue);

      now = DateTime.utc(2026, 12, 14, 12).add(const Duration(days: 30));
      result = await trash.purgeExpired();
      expect(result.deleted, 1);
      expect(fileExists(old), isFalse);
      expect(
        fileExists(recent),
        isTrue,
        reason: 'deleted 20 days ago, still waits',
      );
      expect((await trash.list()).map((t) => t.document.id), [recent.id]);
    });

    test('a document restored in time is not deleted, and a new deletion starts a new 30 days', () async {
      final a = await add('A');
      await kit.storage.documents.softDelete(a.id);
      now = now.add(const Duration(days: 20));
      await trash.restore(a.id);
      await kit.storage.documents.softDelete(a.id);
      now = now.add(const Duration(days: 20));
      expect((await trash.purgeExpired()).deleted, 0);
      expect(fileExists(a), isTrue);
    });

    test('documents that are not in the trash are never touched', () async {
      final a = await add('A');
      now = now.add(const Duration(days: 400));
      expect((await trash.purgeExpired()).deleted, 0);
      expect(fileExists(a), isTrue);
    });
  });

  group('after a stop in the middle of a deletion', () {
    test('a folder whose record is still there goes back to pages', () async {
      final a = await add('A');
      await kit.storage.documents.softDelete(a.id);
      // The app stopped after step 1: folder moved, record not yet removed.
      await storage().moveDirectory('pages/${a.id}', 'trash/${a.id}.0a1b2c3d');
      expect(fileExists(a), isFalse);

      await trash.recoverInterrupted();

      expect(fileExists(a), isTrue);
      expect(await storage().trashEntries(), isEmpty);
    });

    test('a folder whose record is gone is deleted', () async {
      final id = DocumentId.generate();
      await storage().writeAtomic('trash/$id.0a1b2c3d/original/x.pdf', [1]);

      await trash.recoverInterrupted();

      expect(await storage().trashEntries(), isEmpty);
    });

    test('a folder that is not one of ours is left alone, and a taken place is not overwritten', () async {
      await storage().writeAtomic('trash/something-else/file.txt', [1]);
      final a = await add('A');
      await kit.storage.documents.softDelete(a.id);
      // The place is taken again (it should not happen): the held folder stays.
      await storage().writeAtomic('trash/${a.id}.0a1b2c3d/original/z.pdf', [9]);

      await trash.recoverInterrupted();

      expect(storage().exists('trash/something-else/file.txt'), isTrue);
      expect(storage().exists('trash/${a.id}.0a1b2c3d/original/z.pdf'), isTrue);
      expect(fileExists(a), isTrue);
    });

    test(
      'maintain finishes the job, deletes the expired and never throws',
      () async {
        final a = await add('A');
        final old = await add('Old');
        await kit.storage.documents.softDelete(a.id);
        await storage().moveDirectory(
          'pages/${a.id}',
          'trash/${a.id}.0a1b2c3d',
        );
        await kit.storage.documents.softDelete(old.id);
        now = now.add(const Duration(days: 31));

        await trash.maintain();

        expect(
          fileExists(a),
          isFalse,
          reason: 'a is also 31 days old: deleted for good',
        );
        expect(
          await kit.storage.documents.get(a.id, includeDeleted: true),
          isNull,
        );
        expect(fileExists(old), isFalse);
        expect(await storage().trashEntries(), isEmpty);

        // A broken database does not stop the app.
        await kit.storage.close();
        await trash.maintain();
      },
    );
  });
}
