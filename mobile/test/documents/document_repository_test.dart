// The Drift implementation of DocumentRepository, on an in-memory database:
// insert, read, list in every order, update, rename, soft delete and restore.
import 'package:document_app/core/storage/app_database.dart';
import 'package:document_app/features/documents/data/drift_document_repository.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime _at(int minute) => DateTime.utc(2026, 12, 7, 10, minute);

Document _doc({
  String? id,
  String title = 'Rental agreement',
  DocumentKind kind = DocumentKind.pdf,
  int sizeBytes = 1000,
  int? pageCount,
  int createdMinute = 0,
  int updatedMinute = 0,
  DateTime? lastOpenedAt,
  String? thumbnailPath,
}) {
  final documentId = id ?? DocumentId.generate();
  return Document(
    id: documentId,
    title: title,
    originalFileName: 'IMG_0042.pdf',
    kind: kind,
    mimeType: kind == DocumentKind.pdf ? 'application/pdf' : 'image/jpeg',
    source: DocumentSource.import,
    sizeBytes: sizeBytes,
    pageCount: pageCount,
    relativePath: 'pages/$documentId/original/page.bin',
    thumbnailPath: thumbnailPath,
    createdAt: _at(createdMinute),
    updatedAt: _at(updatedMinute),
    lastOpenedAt: lastOpenedAt,
  );
}

void main() {
  late AppDatabase db;
  late DateTime now;
  late DocumentRepository repository;

  setUp(() {
    db = AppDatabase.forExecutor(NativeDatabase.memory());
    now = _at(30);
    repository = DriftDocumentRepository(db, clock: () => now);
  });

  tearDown(() => db.close());

  group('create and get', () {
    test('stores a document and reads back the same one', () async {
      final doc = _doc(pageCount: 6, thumbnailPath: 'pages/x/thumb/a.jpg');
      await repository.create(doc);
      expect(await repository.get(doc.id), doc);
    });

    test('keeps every field, including the nullable ones left empty', () async {
      final doc = _doc();
      await repository.create(doc);
      final back = (await repository.get(doc.id))!;
      expect(back.pageCount, isNull);
      expect(back.thumbnailPath, isNull);
      expect(back.lastOpenedAt, isNull);
      expect(back.deletedAt, isNull);
      expect(back.ocrStatus, OcrStatus.none);
      expect(back.originalFileName, 'IMG_0042.pdf');
      expect(back.source, DocumentSource.import);
    });

    test('keeps titles in Arabic, Turkish and English exactly', () async {
      for (final title in [
        'فاتورة Atlas Market',
        'Kira sözleşmesi İıĞğ',
        'Invoice',
      ]) {
        final doc = _doc(title: title);
        await repository.create(doc);
        expect((await repository.get(doc.id))!.title, title);
      }
    });

    test(
      'a second document with the same id is refused and the first stays',
      () async {
        final doc = _doc();
        await repository.create(doc);
        await expectLater(
          repository.create(_doc(id: doc.id, title: 'Other')),
          throwsA(isA<DocumentAlreadyExistsException>()),
        );
        expect((await repository.get(doc.id))!.title, 'Rental agreement');
      },
    );

    test('get of an unknown id is null', () async {
      expect(await repository.get(DocumentId.generate()), isNull);
    });

    test('times come back as UTC, to the millisecond', () async {
      final doc = _doc();
      await repository.create(doc);
      final back = (await repository.get(doc.id))!;
      expect(back.createdAt.isUtc, isTrue);
      expect(back.createdAt, doc.createdAt);
    });
  });

  group('list', () {
    late Document old, middle, recent;

    setUp(() async {
      old = _doc(
        title: 'banana',
        kind: DocumentKind.image,
        sizeBytes: 500,
        createdMinute: 1,
        updatedMinute: 1,
      );
      middle = _doc(
        title: 'Apple',
        sizeBytes: 9000,
        createdMinute: 2,
        updatedMinute: 5,
      );
      recent = _doc(
        title: 'cherry',
        sizeBytes: 100,
        createdMinute: 3,
        updatedMinute: 9,
      );
      for (final d in [middle, recent, old]) {
        await repository.create(d);
      }
    });

    test('newest first by default', () async {
      expect((await repository.list()).map((d) => d.id), [
        recent.id,
        middle.id,
        old.id,
      ]);
    });

    test('oldest first', () async {
      expect(
        (await repository.list(sort: DocumentSort.oldest)).map((d) => d.id),
        [old.id, middle.id, recent.id],
      );
    });

    test('largest first', () async {
      expect(
        (await repository.list(sort: DocumentSort.largest)).map((d) => d.id),
        [middle.id, old.id, recent.id],
      );
    });

    test('by title, ignoring case', () async {
      expect(
        (await repository.list(sort: DocumentSort.title)).map((d) => d.title),
        ['Apple', 'banana', 'cherry'],
      );
    });

    test('only the kinds asked for', () async {
      expect(
        (await repository.list(kinds: {DocumentKind.image})).map((d) => d.id),
        [old.id],
      );
      expect((await repository.list(kinds: {DocumentKind.pdf})).length, 2);
      expect(
        (await repository.list(kinds: {DocumentKind.pdf, DocumentKind.image}))
            .length,
        3,
      );
      expect(await repository.list(kinds: <DocumentKind>{}), isEmpty);
    });

    test(
      'equal times fall back to the id, so the order is always the same',
      () async {
        final ids = [for (var i = 0; i < 5; i++) DocumentId.generate()]..sort();
        for (final id in ids.reversed) {
          await repository.create(
            _doc(id: id, createdMinute: 20, updatedMinute: 20),
          );
        }
        final listed = (await repository.list(sort: DocumentSort.oldest))
            .map((d) => d.id)
            .where(ids.contains)
            .toList();
        expect(listed, ids);
      },
    );

    test('an empty library lists nothing', () async {
      final empty = DriftDocumentRepository(
        AppDatabase.forExecutor(NativeDatabase.memory()),
      );
      expect(await empty.list(), isEmpty);
      expect(await empty.listDeleted(), isEmpty);
      expect(await empty.recent(), isEmpty);
    });

    test('watch gives the list and then every change', () async {
      final stream = repository.watch();
      final seen = <int>[];
      final sub = stream.listen((docs) => seen.add(docs.length));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await repository.create(_doc(title: 'new'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await repository.softDelete(recent.id);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();
      expect(seen, [3, 4, 3]);
    });
  });

  group('update', () {
    test('changes the mutable fields and stamps the modified time', () async {
      final doc = _doc();
      await repository.create(doc);
      final saved = await repository.update(
        doc.copyWith(
          title: '  Lease  ',
          sizeBytes: 5555,
          pageCount: 12,
          thumbnailPath: 'pages/${doc.id}/thumb/p.jpg',
          ocrStatus: OcrStatus.done,
        ),
      );
      expect(saved.title, 'Lease');
      expect(saved.sizeBytes, 5555);
      expect(saved.pageCount, 12);
      expect(saved.thumbnailPath, 'pages/${doc.id}/thumb/p.jpg');
      expect(saved.ocrStatus, OcrStatus.done);
      expect(saved.updatedAt, now);
      expect(saved.createdAt, doc.createdAt);
      expect(await repository.get(doc.id), saved);
    });

    test('cannot change what is fixed', () async {
      final doc = _doc();
      await repository.create(doc);
      Future<void> refused(Document changed, String field) => expectLater(
        repository.update(changed),
        throwsA(
          isA<InvalidDocumentUpdateException>().having(
            (e) => e.field,
            'field',
            field,
          ),
        ),
      );
      await refused(
        Document(
          id: doc.id,
          title: doc.title,
          originalFileName: 'other.pdf',
          kind: doc.kind,
          mimeType: doc.mimeType,
          source: doc.source,
          sizeBytes: doc.sizeBytes,
          relativePath: doc.relativePath,
          createdAt: doc.createdAt,
          updatedAt: doc.updatedAt,
        ),
        'originalFileName',
      );
      await refused(
        Document(
          id: doc.id,
          title: doc.title,
          originalFileName: doc.originalFileName,
          kind: DocumentKind.image,
          mimeType: doc.mimeType,
          source: doc.source,
          sizeBytes: doc.sizeBytes,
          relativePath: doc.relativePath,
          createdAt: doc.createdAt,
          updatedAt: doc.updatedAt,
        ),
        'kind',
      );
      await refused(
        Document(
          id: doc.id,
          title: doc.title,
          originalFileName: doc.originalFileName,
          kind: doc.kind,
          mimeType: doc.mimeType,
          source: doc.source,
          sizeBytes: doc.sizeBytes,
          relativePath: 'pages/${doc.id}/original/moved.bin',
          createdAt: doc.createdAt,
          updatedAt: doc.updatedAt,
        ),
        'relativePath',
      );
      expect(await repository.get(doc.id), doc, reason: 'nothing was changed');
    });

    test('does not move a document in or out of the trash', () async {
      final doc = _doc();
      await repository.create(doc);
      final saved = await repository.update(
        doc.copyWith(deletedAt: _at(1), title: 'Still here'),
      );
      expect(saved.deletedAt, isNull);
    });

    test('an unknown or trashed document cannot be updated', () async {
      final doc = _doc();
      await expectLater(
        repository.update(doc),
        throwsA(isA<DocumentNotFoundException>()),
      );
      await repository.create(doc);
      await repository.softDelete(doc.id);
      await expectLater(
        repository.update(doc.copyWith(title: 'x')),
        throwsA(isA<DocumentNotFoundException>()),
      );
    });

    test(
      'a title over 200 characters is refused and the old one stays',
      () async {
        final doc = _doc();
        await repository.create(doc);
        await expectLater(
          repository.update(
            doc.copyWith(title: 'a' * (maxDocumentTitleLength + 1)),
          ),
          throwsA(isA<InvalidDocumentTitleException>()),
        );
        expect((await repository.get(doc.id))!.title, 'Rental agreement');
        expect(
          () => doc.copyWith(title: '   '),
          throwsArgumentError,
          reason: 'the record itself already refuses a blank title',
        );
      },
    );
  });

  group('rename', () {
    test(
      'sets the trimmed title and the modified time, keeps the file name',
      () async {
        final doc = _doc();
        await repository.create(doc);
        final renamed = await repository.rename(doc.id, '  Lease 2026  ');
        expect(renamed.title, 'Lease 2026');
        expect(renamed.updatedAt, now);
        expect(renamed.originalFileName, 'IMG_0042.pdf');
        expect(renamed.relativePath, doc.relativePath);
      },
    );

    test('accepts Arabic and a title of exactly 200 characters', () async {
      final doc = _doc();
      await repository.create(doc);
      expect(
        (await repository.rename(doc.id, 'عقد الإيجار')).title,
        'عقد الإيجار',
      );
      final longest = 'a' * maxDocumentTitleLength;
      expect((await repository.rename(doc.id, longest)).title, longest);
    });

    test('refuses a blank title and one over 200 characters', () async {
      final doc = _doc();
      await repository.create(doc);
      for (final bad in ['', '   ', 'a' * (maxDocumentTitleLength + 1)]) {
        await expectLater(
          repository.rename(doc.id, bad),
          throwsA(isA<InvalidDocumentTitleException>()),
        );
      }
      expect((await repository.get(doc.id))!.title, 'Rental agreement');
    });

    test('an unknown or trashed document cannot be renamed', () async {
      await expectLater(
        repository.rename(DocumentId.generate(), 'x'),
        throwsA(isA<DocumentNotFoundException>()),
      );
      final doc = _doc();
      await repository.create(doc);
      await repository.softDelete(doc.id);
      await expectLater(
        repository.rename(doc.id, 'x'),
        throwsA(isA<DocumentNotFoundException>()),
      );
    });
  });

  group('soft delete and restore', () {
    test(
      'delete hides the document from get and list, and keeps it in the trash',
      () async {
        final doc = _doc();
        await repository.create(doc);
        final deleted = await repository.softDelete(doc.id);
        expect(deleted.deletedAt, now);
        expect(deleted.updatedAt, doc.updatedAt, reason: 'not a modification');
        expect(await repository.get(doc.id), isNull);
        expect(await repository.list(), isEmpty);
        expect((await repository.listDeleted()).map((d) => d.id), [doc.id]);
        expect(
          (await repository.get(doc.id, includeDeleted: true))!.isDeleted,
          isTrue,
        );
      },
    );

    test('nothing is removed: the row is still in the database', () async {
      final doc = _doc();
      await repository.create(doc);
      await repository.softDelete(doc.id);
      expect(await db.select(db.documents).get(), hasLength(1));
    });

    test('undo within the window brings it back unchanged', () async {
      final doc = _doc(pageCount: 4);
      await repository.create(doc);
      await repository.softDelete(doc.id);
      final back = await repository.restore(doc.id);
      expect(back, doc);
      expect((await repository.list()).single, doc);
      expect(await repository.listDeleted(), isEmpty);
    });

    test('deleting twice keeps the first time', () async {
      final doc = _doc();
      await repository.create(doc);
      await repository.softDelete(doc.id);
      now = _at(45);
      final again = await repository.softDelete(doc.id);
      expect(again.deletedAt, _at(30));
    });

    test('restoring one that is not in the trash changes nothing', () async {
      final doc = _doc();
      await repository.create(doc);
      expect(await repository.restore(doc.id), doc);
    });

    test('the trash lists the one deleted last first', () async {
      final a = _doc();
      final b = _doc();
      await repository.create(a);
      await repository.create(b);
      await repository.softDelete(a.id);
      now = _at(40);
      await repository.softDelete(b.id);
      expect((await repository.listDeleted()).map((d) => d.id), [b.id, a.id]);
    });

    test('an unknown id is an error', () async {
      await expectLater(
        repository.softDelete(DocumentId.generate()),
        throwsA(isA<DocumentNotFoundException>()),
      );
      await expectLater(
        repository.restore(DocumentId.generate()),
        throwsA(isA<DocumentNotFoundException>()),
      );
    });
  });

  group('recent and opened', () {
    test('markOpened sets the opened time and not the modified time', () async {
      final doc = _doc();
      await repository.create(doc);
      final opened = await repository.markOpened(doc.id);
      expect(opened.lastOpenedAt, now);
      expect(opened.updatedAt, doc.updatedAt);
    });

    test(
      'the recent list goes by opened, else by created, newest first',
      () async {
        final a = _doc(createdMinute: 1);
        final b = _doc(createdMinute: 2);
        final c = _doc(createdMinute: 3);
        for (final d in [a, b, c]) {
          await repository.create(d);
        }
        expect((await repository.recent()).map((d) => d.id), [
          c.id,
          b.id,
          a.id,
        ]);
        await repository.markOpened(a.id);
        expect((await repository.recent()).map((d) => d.id), [
          a.id,
          c.id,
          b.id,
        ]);
      },
    );

    test('the recent list has a limit and skips the trash', () async {
      final docs = [for (var i = 0; i < 5; i++) _doc(createdMinute: i)];
      for (final d in docs) {
        await repository.create(d);
      }
      await repository.softDelete(docs.last.id);
      final recent = await repository.recent(limit: 2);
      expect(recent.map((d) => d.id), [docs[3].id, docs[2].id]);
      expect(await repository.recent(limit: 0), isEmpty);
    });

    test('a trashed document cannot be marked opened', () async {
      final doc = _doc();
      await repository.create(doc);
      await repository.softDelete(doc.id);
      await expectLater(
        repository.markOpened(doc.id),
        throwsA(isA<DocumentNotFoundException>()),
      );
    });
  });

  group('scale', () {
    test('2,000 documents list in order and quickly', () async {
      await db.batch((batch) {
        for (var i = 0; i < 2000; i++) {
          final id = DocumentId.generate();
          batch.insert(
            db.documents,
            DocumentsCompanion.insert(
              id: id,
              title: 'Document $i',
              originalFileName: 'f$i.pdf',
              kind: 'pdf',
              mimeType: 'application/pdf',
              source: 'import',
              sizeBytes: i,
              relativePath: 'pages/$id/original/p.pdf',
              createdAtMs: i,
              updatedAtMs: i,
            ),
          );
        }
      });
      final clock = Stopwatch()..start();
      final listed = await repository.list();
      clock.stop();
      expect(listed, hasLength(2000));
      expect(listed.first.title, 'Document 1999');
      expect(clock.elapsedMilliseconds, lessThan(1000));
    });
  });

  group('findBySize', () {
    test(
      'finds the documents of that size, alive ones first, trash included',
      () async {
        final a = _doc(sizeBytes: 777, updatedMinute: 1);
        final b = _doc(sizeBytes: 777, updatedMinute: 5);
        final c = _doc(sizeBytes: 777, updatedMinute: 9);
        final other = _doc(sizeBytes: 778);
        for (final d in [a, b, c, other]) {
          await repository.create(d);
        }
        await repository.softDelete(c.id);
        expect((await repository.findBySize(777)).map((d) => d.id), [
          b.id,
          a.id,
          c.id,
        ]);
        expect(
          (await repository.findBySize(
            777,
            includeDeleted: false,
          )).map((d) => d.id),
          [b.id, a.id],
        );
        expect(await repository.findBySize(1), isEmpty);
      },
    );
  });
}
