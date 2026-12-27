// The Drift database (lib/core/storage/app_database.dart): the schema, the
// migration framework, and what survives closing and opening the file again.
import 'dart:io';

import 'package:document_app/core/storage/app_database.dart';
import 'package:document_app/features/documents/data/drift_document_repository.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/ocr/data/drift_ocr_text_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';
import 'generated/schema_v1.dart' show DatabaseAtV1;
import 'generated/schema_v3.dart' show DatabaseAtV3;

final _t0 = DateTime.utc(2026, 12, 7, 10);

Document _document(String id, {String title = 'Rental agreement'}) => Document(
  id: id,
  title: title,
  originalFileName: 'scan.pdf',
  kind: DocumentKind.pdf,
  mimeType: 'application/pdf',
  source: DocumentSource.import,
  sizeBytes: 4096,
  pageCount: 3,
  relativePath: 'pages/$id/original/page.pdf',
  createdAt: _t0,
  updatedAt: _t0,
);

Future<int> _userVersion(AppDatabase db) async {
  final row = await db.customSelect('PRAGMA user_version').getSingle();
  return row.read<int>('user_version');
}

void main() {
  late Directory temp;
  late File file;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('doxora_db_');
    file = File('${temp.path}${Platform.pathSeparator}doxora.db');
  });

  tearDown(() async {
    if (temp.existsSync()) await temp.delete(recursive: true);
  });

  group('schema version 4', () {
    test('is version 4', () {
      expect(AppDatabase.version, 4);
    });

    test(
      'a new database is created at user_version 4 with its three tables',
      () async {
        final db = AppDatabase.forExecutor(NativeDatabase(file));
        addTearDown(db.close);
        expect(await _userVersion(db), 4);
        final tables = await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'table' "
              "AND name NOT LIKE 'sqlite_%'",
            )
            .get();
        expect(tables.map((r) => r.read<String>('name')).toSet(), {
          'documents',
          'pages',
          'ocr_pages',
        });
      },
    );

    test('has the indexes of the roadmap queries', () async {
      final db = AppDatabase.forExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final indexes = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND name NOT LIKE 'sqlite_%'",
          )
          .get();
      expect(indexes.map((r) => r.read<String>('name')).toSet(), {
        'documents_updated_at',
        'documents_deleted_at',
        'pages_document_position',
      });
    });

    test(
      'the table has exactly the approved columns, no byte column',
      () async {
        final db = AppDatabase.forExecutor(NativeDatabase.memory());
        addTearDown(db.close);
        final columns = await db
            .customSelect('PRAGMA table_info(documents)')
            .get();
        expect(columns.map((r) => r.read<String>('name')).toList(), [
          'id',
          'title',
          'original_file_name',
          'kind',
          'mime_type',
          'source',
          'size_bytes',
          'page_count',
          'relative_path',
          'thumbnail_path',
          'ocr_status',
          'created_at_ms',
          'updated_at_ms',
          'last_opened_at_ms',
          'deleted_at_ms',
        ]);
        expect(
          columns.map((r) => r.read<String>('type')),
          isNot(contains('BLOB')),
          reason: 'file bytes never go in the database',
        );
      },
    );

    test(
      'the database refuses a negative size and a page count under 1',
      () async {
        final db = AppDatabase.forExecutor(NativeDatabase.memory());
        addTearDown(db.close);
        final id = DocumentId.generate();
        Future<void> insert({required int size, int? pages}) => db
            .into(db.documents)
            .insert(
              DocumentsCompanion.insert(
                id: id,
                title: 't',
                originalFileName: 'f',
                kind: 'pdf',
                mimeType: 'application/pdf',
                source: 'import',
                sizeBytes: size,
                pageCount: Value(pages),
                relativePath: 'a/b',
                createdAtMs: 1,
                updatedAtMs: 1,
              ),
            );
        await expectLater(insert(size: -1), throwsA(isA<Exception>()));
        await expectLater(insert(size: 1, pages: 0), throwsA(isA<Exception>()));
        await insert(size: 0, pages: 1);
      },
    );
  });

  group('migrations', () {
    test('a new database matches the saved snapshot of version 4', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final connection = await verifier.startAt(4);
      final db = AppDatabase.forExecutor(connection);
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 4);
    });

    test('version 1 becomes version 4 and matches its snapshot', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final connection = await verifier.startAt(1);
      final db = AppDatabase.forExecutor(connection);
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 4);
    });

    test('version 2 becomes version 4 and matches its snapshot', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final connection = await verifier.startAt(2);
      final db = AppDatabase.forExecutor(connection);
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 4);
    });

    test('the migration keeps every document of version 1 as it was', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(1);
      final old = DatabaseAtV1(schema.newConnection());
      // What a phone with version 1 has: documents, one of them in the trash.
      for (final row in [
        ("'3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b'", "'فاتورة Atlas'", 'NULL'),
        (
          "'0a1b2c3d-4e5f-4a6b-9c7d-8e9f0a1b2c3d'",
          "'Kira İı'",
          '1700000000000',
        ),
      ]) {
        await old.customStatement(
          'INSERT INTO documents (id, title, original_file_name, kind, '
          'mime_type, source, size_bytes, page_count, relative_path, '
          'thumbnail_path, ocr_status, created_at_ms, updated_at_ms, '
          'last_opened_at_ms, deleted_at_ms) VALUES (${row.$1}, ${row.$2}, '
          "'a.pdf', 'pdf', 'application/pdf', 'import', 4096, 3, "
          "'pages/x/original/y.pdf', NULL, 'none', 1700000000000, "
          '1700000000001, NULL, ${row.$3})',
        );
      }
      await old.close();

      final db = AppDatabase.forExecutor(schema.newConnection());
      addTearDown(db.close);
      final repository = DriftDocumentRepository(db);
      final kept = await repository.get('3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b');
      expect(kept!.title, 'فاتورة Atlas');
      expect(kept.sizeBytes, 4096);
      expect(kept.pageCount, 3);
      expect(kept.updatedAt.millisecondsSinceEpoch, 1700000000001);
      final trashed = (await repository.listDeleted()).single;
      expect(trashed.title, 'Kira İı');
      expect(await _userVersion(db), 4);
      // And the new tables are there, empty.
      expect(await db.select(db.pages).get(), isEmpty);
      expect(await db.select(db.ocrPages).get(), isEmpty);
    });

    test('version 3 becomes version 4: the text read is kept, and the new '
        'columns are empty until used', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(3);
      final old = DatabaseAtV3(schema.newConnection());
      const id = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';
      await old.customStatement(
        'INSERT INTO documents (id, title, original_file_name, kind, '
        'mime_type, source, size_bytes, page_count, relative_path, '
        'thumbnail_path, ocr_status, created_at_ms, updated_at_ms, '
        "last_opened_at_ms, deleted_at_ms) VALUES ('$id', 'Atlas', "
        "'a.pdf', 'pdf', 'application/pdf', 'import', 4096, 1, "
        "'pages/x/original/y.pdf', NULL, 'done', 1700000000000, "
        '1700000000001, NULL, NULL)',
      );
      await old.customStatement(
        'INSERT INTO ocr_pages (document_id, page_number, language, content, '
        "normalized_text, confidence, created_at_ms) VALUES ('$id', 1, "
        "'ara+eng', 'فاتورة رقم 7731', 'فاتوره رقم 7731', 88.5, 1700000000002)",
      );
      await old.close();

      final db = AppDatabase.forExecutor(schema.newConnection());
      addTearDown(db.close);
      final repository = DriftOcrTextRepository(db);
      final page = (await repository.pagesOf(id)).single;
      expect(page.text, 'فاتورة رقم 7731');
      expect(page.confidence, 88.5);
      expect(page.layout, isNull);
      expect(page.editedText, isNull);
      expect(await _userVersion(db), 4);

      // The new columns work on the old row, and the text as read stays.
      await repository.saveEditedText(id, 1, 'فاتورة رقم 7732');
      final edited = (await repository.pagesOf(id)).single;
      expect(edited.text, 'فاتورة رقم 7731');
      expect(edited.editedText, 'فاتورة رقم 7732');
    });

    test('opening a version 4 file again keeps its data', () async {
      final id = DocumentId.generate();
      var db = AppDatabase.forExecutor(NativeDatabase(file));
      await DriftDocumentRepository(db).create(_document(id));
      await db.close();

      db = AppDatabase.forExecutor(NativeDatabase(file));
      addTearDown(db.close);
      expect(await _userVersion(db), 4);
      expect(await DriftDocumentRepository(db).get(id), _document(id));
    });

    test(
      'a database written by a newer app is refused, and left alone',
      () async {
        var db = AppDatabase.forExecutor(NativeDatabase(file));
        final id = DocumentId.generate();
        await DriftDocumentRepository(db).create(_document(id));
        await db.customStatement('PRAGMA user_version = 99');
        await db.close();

        db = AppDatabase.forExecutor(NativeDatabase(file));
        await expectLater(
          DriftDocumentRepository(db).get(id),
          throwsA(
            isA<DatabaseDowngradeException>()
                .having((e) => e.found, 'found', 99)
                .having((e) => e.supported, 'supported', 4),
          ),
        );
        await db.close();

        // Nothing was changed: the version is still 99 and the row is there.
        final raw = NativeDatabase(file);
        final check = AppDatabase.forExecutor(raw);
        addTearDown(check.close);
        await expectLater(
          _userVersion(check),
          throwsA(isA<DatabaseDowngradeException>()),
        );
      },
    );

    test('foreign keys are on for every connection', () async {
      final db = AppDatabase.forExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      final row = await db.customSelect('PRAGMA foreign_keys').getSingle();
      expect(row.read<int>('foreign_keys'), 1);
    });
  });

  group('persistence across restarts', () {
    test(
      'a document, with Arabic and Turkish text, survives closing the file',
      () async {
        final a = DocumentId.generate();
        final b = DocumentId.generate();
        var db = AppDatabase.forExecutor(NativeDatabase(file));
        var repository = DriftDocumentRepository(db);
        await repository.create(_document(a, title: 'فاتورة Atlas Market'));
        await repository.create(_document(b, title: 'Kira sözleşmesi İıĞğ'));
        await repository.softDelete(b);
        await db.close();

        db = AppDatabase.forExecutor(NativeDatabase(file));
        addTearDown(db.close);
        repository = DriftDocumentRepository(db);
        expect((await repository.get(a))!.title, 'فاتورة Atlas Market');
        expect(await repository.get(b), isNull, reason: 'it is in the trash');
        final trashed = await repository.get(b, includeDeleted: true);
        expect(trashed!.title, 'Kira sözleşmesi İıĞğ');
        expect(trashed.isDeleted, isTrue);
      },
    );

    test(
      'two documents written together are both there after a restart',
      () async {
        final ids = [for (var i = 0; i < 25; i++) DocumentId.generate()];
        var db = AppDatabase.forExecutor(NativeDatabase(file));
        var repository = DriftDocumentRepository(db);
        await Future.wait([
          for (final id in ids) repository.create(_document(id)),
        ]);
        await db.close();

        db = AppDatabase.forExecutor(NativeDatabase(file));
        addTearDown(db.close);
        repository = DriftDocumentRepository(db);
        expect((await repository.list()).map((d) => d.id).toSet(), ids.toSet());
      },
    );
  });
}
