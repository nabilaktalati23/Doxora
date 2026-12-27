// The import pipeline (lib/features/documents/data/document_importer.dart):
// PDF and images, what is refused, missing and unreadable files, duplicates,
// failures half way and their clean-up, and that the database and the disk
// always agree.
import 'dart:io';

import 'package:document_app/core/storage/app_database.dart';
import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/document_importer.dart';
import 'package:document_app/features/documents/data/drift_document_repository.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/documents/domain/document_import.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _DirectoryAt implements AppDirectories {
  _DirectoryAt(this.directory);

  final Directory directory;

  @override
  Future<Directory> root() async => directory;
}

/// A file made of bytes in memory, which can fail after some of them.
class _MemorySource implements ImportSource {
  _MemorySource(
    this.name,
    this.bytes, {
    this.mimeType,
    this.failAfter,
    this.reportedLength,
    this.failOnOpen = false,
  });

  @override
  final String name;

  @override
  final String? mimeType;

  final List<int> bytes;

  /// The stream throws after this many bytes.
  final int? failAfter;

  /// What `length()` says, when it is not the real length.
  final int? reportedLength;

  final bool failOnOpen;

  @override
  Future<int?> length() async => reportedLength ?? bytes.length;

  @override
  Stream<List<int>> openRead() async* {
    if (failOnOpen) throw const FileSystemException('permission denied');
    const chunk = 16 * 1024;
    // With failAfter, only that many bytes arrive, and then the read fails.
    final limit = failAfter == null || failAfter! > bytes.length
        ? bytes.length
        : failAfter!;
    for (var i = 0; i < limit; i += chunk) {
      final end = (i + chunk < limit) ? i + chunk : limit;
      yield bytes.sublist(i, end);
      await Future<void>.delayed(Duration.zero);
    }
    if (failAfter != null) {
      throw const FileSystemException('read error half way');
    }
  }
}

List<int> _pdf([int extra = 200, int seed = 1]) => [
  ...'%PDF-1.7\n'.codeUnits,
  for (var i = 0; i < extra; i++) (i * 7 + seed) % 256,
  ...'\n%%EOF'.codeUnits,
];

List<int> _jpeg([int extra = 100, int seed = 1]) => [
  0xFF,
  0xD8,
  0xFF,
  0xE0,
  for (var i = 0; i < extra; i++) (i * 3 + seed) % 256,
  0xFF,
  0xD9,
];

List<int> _png([int extra = 100]) => [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  for (var i = 0; i < extra; i++) i % 256,
];

List<int> _webp([int extra = 100]) => [
  ...'RIFF'.codeUnits,
  1,
  2,
  3,
  4,
  ...'WEBP'.codeUnits,
  for (var i = 0; i < extra; i++) i % 256,
];

void main() {
  late Directory temp;
  late AppStorage storage;
  late AppDatabase db;
  late DocumentRepository documents;
  late DocumentImporter importer;
  late DateTime now;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('doxora_import_');
    storage = AppStorage(_DirectoryAt(temp));
    await storage.ensureLayout();
    db = AppDatabase.forExecutor(NativeDatabase.memory());
    now = DateTime.utc(2026, 12, 7, 12);
    documents = DriftDocumentRepository(db, clock: () => now);
    importer = DocumentImporter(
      storage: storage,
      documents: documents,
      clock: () => now,
    );
  });

  tearDown(() async {
    await db.close();
    if (temp.existsSync()) await temp.delete(recursive: true);
  });

  /// Every file under pages/, relative to the root.
  List<String> filesOnDisk() {
    final pages = Directory('${temp.path}${Platform.pathSeparator}pages');
    return [
      for (final entity in pages.listSync(recursive: true))
        if (entity is File)
          entity.path
              .substring(temp.path.length + 1)
              .replaceAll(Platform.pathSeparator, '/'),
    ]..sort();
  }

  List<String> foldersOnDisk() {
    final pages = Directory('${temp.path}${Platform.pathSeparator}pages');
    return [
      for (final entity in pages.listSync())
        if (entity is Directory) entity.path,
    ];
  }

  Future<void> expectDiskAndDatabaseAgree() async {
    final everything = [
      ...await documents.list(),
      ...await documents.listDeleted(),
    ];
    final paths = everything.map((d) => d.relativePath).toList()..sort();
    expect(filesOnDisk(), paths, reason: 'every file has a record and back');
    for (final d in everything) {
      expect(
        await storage.length(d.relativePath),
        d.sizeBytes,
        reason: 'size of ${d.title}',
      );
    }
    expect(filesOnDisk().where((f) => f.endsWith('.tmp')), isEmpty);
  }

  group('PDF', () {
    test('is copied into the private storage and recorded', () async {
      final bytes = _pdf(5000);
      final outcome = await importer.importOne(
        _MemorySource(
          'Rental agreement.pdf',
          bytes,
          mimeType: 'application/pdf',
        ),
      );
      final document = (outcome as ImportSucceeded).document;

      expect(document.kind, DocumentKind.pdf);
      expect(document.mimeType, 'application/pdf');
      expect(document.source, DocumentSource.import);
      expect(document.title, 'Rental agreement');
      expect(document.originalFileName, 'Rental agreement.pdf');
      expect(document.sizeBytes, bytes.length);
      expect(
        document.pageCount,
        isNull,
        reason: 'counted by the PDF engine later',
      );
      expect(document.createdAt, now);
      expect(document.updatedAt, now);
      expect(document.deletedAt, isNull);
      expect(document.thumbnailPath, isNull);
      expect(DocumentId.isValid(document.id), isTrue);
      expect(
        document.relativePath,
        matches(RegExp('^pages/${document.id}/original/[0-9a-f-]{36}\\.pdf\$')),
      );
      expect(await storage.resolve(document.relativePath).readAsBytes(), bytes);
      expect(await documents.get(document.id), document);
    });

    test('with some bytes before its header is still a PDF', () async {
      final bytes = [...List.filled(300, 0x20), ..._pdf()];
      final outcome = await importer.importOne(_MemorySource('a.pdf', bytes));
      expect(outcome, isA<ImportSucceeded>());
    });

    test('a large PDF is copied whole', () async {
      final bytes = _pdf(3 * 1024 * 1024);
      final outcome = await importer.importOne(_MemorySource('big.pdf', bytes));
      final document = (outcome as ImportSucceeded).document;
      expect(document.sizeBytes, bytes.length);
      expect(await storage.resolve(document.relativePath).readAsBytes(), bytes);
    });

    test('a real file on the disk is read through its path', () async {
      final file = File('${temp.path}${Platform.pathSeparator}source.pdf');
      await file.writeAsBytes(_pdf(400));
      final outcome = await importer.importOne(FileImportSource(file));
      final document = (outcome as ImportSucceeded).document;
      expect(document.originalFileName, 'source.pdf');
      expect(
        await file.exists(),
        isTrue,
        reason: 'the original is not touched',
      );
    });
  });

  group('images', () {
    test('JPEG, PNG and WebP are one-page images', () async {
      final cases = {
        'photo.jpg': (_jpeg(), 'image/jpeg', 'jpg'),
        'photo2.JPEG': (_jpeg(50, 9), 'image/jpeg', 'jpg'),
        'scan.png': (_png(), 'image/png', 'png'),
        'web.webp': (_webp(), 'image/webp', 'webp'),
      };
      for (final entry in cases.entries) {
        final (bytes, mime, extension) = entry.value;
        final outcome = await importer.importOne(
          _MemorySource(entry.key, bytes),
        );
        final document = (outcome as ImportSucceeded).document;
        expect(document.kind, DocumentKind.image, reason: entry.key);
        expect(document.mimeType, mime, reason: entry.key);
        expect(document.pageCount, 1, reason: entry.key);
        expect(
          document.relativePath,
          endsWith('.$extension'),
          reason: entry.key,
        );
        expect(document.originalFileName, entry.key);
        expect(
          await storage.resolve(document.relativePath).readAsBytes(),
          bytes,
        );
      }
      await expectDiskAndDatabaseAgree();
    });

    test(
      'keeps a name in Arabic and drops any folder in front of it',
      () async {
        final outcome = await importer.importOne(
          _MemorySource('DCIM/Camera\\فاتورة Atlas.jpg', _jpeg()),
        );
        final document = (outcome as ImportSucceeded).document;
        expect(document.originalFileName, 'فاتورة Atlas.jpg');
        expect(document.title, 'فاتورة Atlas');
      },
    );

    test('control characters are removed from the name', () async {
      final outcome = await importer.importOne(
        _MemorySource('bad\u0000na\u0007me.png', _png()),
      );
      expect(
        (outcome as ImportSucceeded).document.originalFileName,
        'badname.png',
      );
    });

    test(
      'a very long name is cut, and the title stays within the limit',
      () async {
        final outcome = await importer.importOne(
          _MemorySource('${'x' * 400}.png', _png()),
        );
        final document = (outcome as ImportSucceeded).document;
        expect(document.originalFileName.runes.length, 255);
        expect(document.title.runes.length, maxDocumentTitleLength);
      },
    );
  });

  group('what is refused', () {
    Future<void> expectRefused(
      ImportSource source,
      ImportFailure reason,
    ) async {
      final outcome = await importer.importOne(source);
      expect(outcome, isA<ImportFailed>(), reason: source.name);
      expect((outcome as ImportFailed).reason, reason, reason: source.name);
      expect(await documents.list(), isEmpty);
      expect(filesOnDisk(), isEmpty);
      expect(foldersOnDisk(), isEmpty, reason: 'no folder left either');
    }

    test('an extension that is not supported', () async {
      for (final name in [
        'archive.zip',
        'macro.docm',
        'photo.heic',
        'noextension',
        'a.gif',
      ]) {
        await expectRefused(
          _MemorySource(name, _pdf()),
          ImportFailure.unsupportedType,
        );
      }
    });

    test('a type that does not fit the extension', () async {
      await expectRefused(
        _MemorySource('a.pdf', _pdf(), mimeType: 'image/png'),
        ImportFailure.typeMismatch,
      );
      await expectRefused(
        _MemorySource('a.png', _png(), mimeType: 'text/plain'),
        ImportFailure.typeMismatch,
      );
    });

    test('a type that says nothing, or the right one, is accepted', () async {
      for (final mime in [
        null,
        'application/octet-stream',
        'application/pdf; charset=binary',
      ]) {
        final outcome = await importer.importOne(
          _MemorySource(
            'a$mime.pdf'.replaceAll(RegExp('[^a-z.]'), ''),
            _pdf(10, mime?.length ?? 0),
            mimeType: mime,
          ),
        );
        expect(outcome, isA<ImportSucceeded>(), reason: '$mime');
      }
    });

    test('a file with no bytes', () async {
      await expectRefused(
        _MemorySource('a.pdf', const []),
        ImportFailure.empty,
      );
    });

    test('bytes that are not what the name says', () async {
      await expectRefused(
        _MemorySource('fake.pdf', 'just some text'.codeUnits),
        ImportFailure.corrupt,
      );
      await expectRefused(
        _MemorySource('photo.jpg', _png()),
        ImportFailure.corrupt,
      );
      await expectRefused(
        _MemorySource('photo.png', _pdf()),
        ImportFailure.corrupt,
      );
      await expectRefused(
        _MemorySource('truncated.png', const [0x89, 0x50]),
        ImportFailure.corrupt,
      );
    });
  });

  group('missing and unreadable files', () {
    test('a file that is not there', () async {
      final missing = File('${temp.path}${Platform.pathSeparator}gone.pdf');
      final outcome = await importer.importOne(FileImportSource(missing));
      expect((outcome as ImportFailed).reason, ImportFailure.notFound);
      expect(await documents.list(), isEmpty);
      expect(filesOnDisk(), isEmpty);
    });

    test('a file deleted between the pick and the import', () async {
      final file = File('${temp.path}${Platform.pathSeparator}vanishing.pdf');
      await file.writeAsBytes(_pdf());
      final source = FileImportSource(file);
      await file.delete();
      final outcome = await importer.importOne(source);
      expect((outcome as ImportFailed).reason, ImportFailure.notFound);
    });

    test('a folder offered as a file', () async {
      final folder = await Directory(
        '${temp.path}${Platform.pathSeparator}folder.pdf',
      ).create();
      final outcome = await importer.importOne(
        FileImportSource(File(folder.path)),
      );
      expect(outcome, isA<ImportFailed>());
      expect(
        (outcome as ImportFailed).reason,
        anyOf(ImportFailure.unreadable, ImportFailure.notFound),
      );
      expect(await documents.list(), isEmpty);
    });

    test('a file the system will not let us open', () async {
      final outcome = await importer.importOne(
        _MemorySource('locked.pdf', _pdf(), failOnOpen: true),
      );
      expect((outcome as ImportFailed).reason, ImportFailure.unreadable);
      expect(await documents.list(), isEmpty);
      expect(filesOnDisk(), isEmpty);
    });
  });

  group('duplicates', () {
    test('the same file again is not imported twice', () async {
      final bytes = _pdf(2000);
      final first = await importer.importOne(_MemorySource('a.pdf', bytes));
      final second = await importer.importOne(_MemorySource('a.pdf', bytes));

      expect(second, isA<ImportDuplicate>());
      expect(
        (second as ImportDuplicate).existing,
        (first as ImportSucceeded).document,
      );
      expect(await documents.list(), hasLength(1));
      expect(filesOnDisk(), [first.document.relativePath]);
      expect(foldersOnDisk(), hasLength(1));
      await expectDiskAndDatabaseAgree();
    });

    test('the same bytes under another name are the same file', () async {
      final bytes = _jpeg(900);
      await importer.importOne(_MemorySource('IMG_1.jpg', bytes));
      final outcome = await importer.importOne(
        _MemorySource('copy of it.jpg', bytes),
      );
      expect(outcome, isA<ImportDuplicate>());
      expect(await documents.list(), hasLength(1));
    });

    test(
      'another file with the same name and size is not a duplicate',
      () async {
        final a = _pdf(500, 1);
        final b = _pdf(500, 2);
        expect(a.length, b.length);
        expect(a, isNot(b));
        await importer.importOne(_MemorySource('same name.pdf', a));
        final outcome = await importer.importOne(
          _MemorySource('same name.pdf', b),
        );
        expect(outcome, isA<ImportSucceeded>());
        expect(await documents.list(), hasLength(2));
        await expectDiskAndDatabaseAgree();
      },
    );

    test(
      'a copy in the trash still counts, and is left in the trash',
      () async {
        final bytes = _pdf(700);
        final first = await importer.importOne(_MemorySource('a.pdf', bytes));
        final id = (first as ImportSucceeded).document.id;
        await documents.softDelete(id);

        final outcome = await importer.importOne(_MemorySource('a.pdf', bytes));
        expect(outcome, isA<ImportDuplicate>());
        expect((outcome as ImportDuplicate).existing.isDeleted, isTrue);
        expect(await documents.list(), isEmpty);
        expect((await documents.listDeleted()).single.id, id);
      },
    );

    test(
      'the person can ask to import it again, as a separate document',
      () async {
        final bytes = _pdf(300);
        final first = await importer.importOne(_MemorySource('a.pdf', bytes));
        final again = await importer.importOne(
          _MemorySource('a.pdf', bytes),
          allowDuplicate: true,
        );
        final firstDoc = (first as ImportSucceeded).document;
        final secondDoc = (again as ImportSucceeded).document;
        expect(secondDoc.id, isNot(firstDoc.id));
        expect(secondDoc.relativePath, isNot(firstDoc.relativePath));
        expect(
          await documents.get(firstDoc.id),
          firstDoc,
          reason: 'not overwritten',
        );
        expect(await documents.list(), hasLength(2));
        await expectDiskAndDatabaseAgree();
      },
    );

    test('two equal files in one batch: the second is the duplicate', () async {
      final bytes = _png(800);
      final report = await importer.importAll([
        _MemorySource('one.png', bytes),
        _MemorySource('two.png', bytes),
      ]);
      expect(report.imported, hasLength(1));
      expect(report.duplicates, hasLength(1));
      expect(report.duplicates.single.name, 'two.png');
    });

    test(
      'a record whose file is missing from the disk is not a duplicate',
      () async {
        final bytes = _pdf(600);
        final first = await importer.importOne(_MemorySource('a.pdf', bytes));
        await storage.deleteFile(
          (first as ImportSucceeded).document.relativePath,
        );
        final outcome = await importer.importOne(_MemorySource('a.pdf', bytes));
        expect(outcome, isA<ImportSucceeded>());
      },
    );
  });

  group('failures and clean-up', () {
    test('a read error half way leaves nothing behind', () async {
      final outcome = await importer.importOne(
        _MemorySource('a.pdf', _pdf(200000), failAfter: 64 * 1024),
      );
      expect((outcome as ImportFailed).reason, ImportFailure.copyFailed);
      expect(await documents.list(), isEmpty);
      expect(filesOnDisk(), isEmpty);
      expect(foldersOnDisk(), isEmpty);
    });

    test('a file that is shorter than it said is a failed copy', () async {
      final outcome = await importer.importOne(
        _MemorySource('a.pdf', _pdf(100), reportedLength: 99999),
      );
      expect((outcome as ImportFailed).reason, ImportFailure.copyFailed);
      expect(await documents.list(), isEmpty);
      expect(filesOnDisk(), isEmpty);
      expect(foldersOnDisk(), isEmpty);
    });

    test('a folder that cannot be made fails the copy and stores nothing', () async {
      const blocked = '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b';
      // A file where the document's folder should be.
      await File(
        '${temp.path}${Platform.pathSeparator}pages${Platform.pathSeparator}$blocked',
      ).writeAsBytes([1]);
      final ids = [blocked, DocumentId.generate()];
      final blockedImporter = DocumentImporter(
        storage: storage,
        documents: documents,
        clock: () => now,
        newId: () => ids.length > 1 ? ids.removeAt(0) : ids.first,
      );
      final outcome = await blockedImporter.importOne(
        _MemorySource('a.pdf', _pdf()),
      );
      expect((outcome as ImportFailed).reason, ImportFailure.copyFailed);
      expect(await documents.list(), isEmpty);
    });

    test('a record that cannot be saved removes the copy', () async {
      final failing = _FailingCreate(db);
      final failingImporter = DocumentImporter(
        storage: storage,
        documents: failing,
        clock: () => now,
      );
      final outcome = await failingImporter.importOne(
        _MemorySource('a.pdf', _pdf(5000)),
      );
      expect((outcome as ImportFailed).reason, ImportFailure.saveFailed);
      expect(await documents.list(), isEmpty);
      expect(filesOnDisk(), isEmpty);
      expect(foldersOnDisk(), isEmpty);
    });

    test('a failure never touches what was imported before', () async {
      final ok = await importer.importOne(_MemorySource('keep.pdf', _pdf(900)));
      final before = (ok as ImportSucceeded).document;
      await importer.importOne(
        _MemorySource('bad.pdf', _pdf(200000), failAfter: 32 * 1024),
      );
      await importer.importOne(_MemorySource('worse.pdf', 'text'.codeUnits));
      expect(await documents.list(), [before]);
      expect(filesOnDisk(), [before.relativePath]);
      await expectDiskAndDatabaseAgree();
    });

    test('an id that is already used is not reused', () async {
      final first = await importer.importOne(
        _MemorySource('first.pdf', _pdf(100)),
      );
      final taken = (first as ImportSucceeded).document;
      final fresh = DocumentId.generate();
      final fileId = DocumentId.generate();
      final ids = [taken.id, fresh, fileId];
      final reusing = DocumentImporter(
        storage: storage,
        documents: documents,
        clock: () => now,
        newId: () => ids.removeAt(0),
      );
      final outcome = await reusing.importOne(
        _MemorySource('second.pdf', _pdf(150)),
      );
      final second = (outcome as ImportSucceeded).document;
      expect(second.id, fresh);
      expect(
        await documents.get(taken.id),
        taken,
        reason: 'the first is intact',
      );
      await expectDiskAndDatabaseAgree();
    });
  });

  group('batches and progress', () {
    test(
      'one bad file does not stop the others, and the order is kept',
      () async {
        final report = await importer.importAll([
          _MemorySource('a.pdf', _pdf(100, 1)),
          _MemorySource('notes.xyz', 'x'.codeUnits),
          _MemorySource('b.png', _png()),
          _MemorySource('a2.pdf', _pdf(100, 1)),
          _MemorySource('fake.jpg', 'not a picture'.codeUnits),
          _MemorySource('c.webp', _webp()),
        ]);
        expect(report.outcomes.map((o) => o.name), [
          'a.pdf',
          'notes.xyz',
          'b.png',
          'a2.pdf',
          'fake.jpg',
          'c.webp',
        ]);
        expect(report.outcomes.map((o) => o.runtimeType), [
          ImportSucceeded,
          ImportFailed,
          ImportSucceeded,
          ImportDuplicate,
          ImportFailed,
          ImportSucceeded,
        ]);
        expect(report.imported, hasLength(3));
        expect(report.duplicates, hasLength(1));
        expect(report.failures.map((f) => f.reason), [
          ImportFailure.unsupportedType,
          ImportFailure.corrupt,
        ]);
        expect(report.allImported, isFalse);
        await expectDiskAndDatabaseAgree();
        expect(await documents.list(), hasLength(3));
      },
    );

    test('nothing offered is an empty report', () async {
      final report = await importer.importAll(const []);
      expect(report.outcomes, isEmpty);
      expect(report.allImported, isFalse);
    });

    test('progress goes through the stages and counts the files', () async {
      final events = <ImportProgress>[];
      await importer.importAll([
        _MemorySource('a.pdf', _pdf(100, 1)),
        _MemorySource('b.png', _png()),
      ], onProgress: events.add);
      for (final fileIndex in [1, 2]) {
        final mine = events.where((e) => e.fileIndex == fileIndex).toList();
        expect(mine.every((e) => e.fileCount == 2), isTrue);
        expect(mine.map((e) => e.stage).toSet(), {
          ImportStage.checking,
          ImportStage.copying,
          ImportStage.comparing,
          ImportStage.saving,
        });
        expect(mine.first.stage, ImportStage.checking);
        expect(mine.last.stage, ImportStage.saving);
        expect(mine.last.fraction, 1.0);
      }
      expect(events.first.name, 'a.pdf');
      expect(events.last.name, 'b.png');
    });

    test('a large file reports its progress while it is copied', () async {
      final events = <ImportProgress>[];
      await importer.importOne(
        _MemorySource('big.pdf', _pdf(2 * 1024 * 1024)),
        onProgress: events.add,
      );
      final copying = events
          .where((e) => e.stage == ImportStage.copying)
          .toList();
      expect(copying.length, greaterThan(3));
      final fractions = copying.map((e) => e.fraction!).toList();
      expect(fractions.first, 0);
      expect(fractions.last, 1);
      for (var i = 1; i < fractions.length; i++) {
        expect(fractions[i], greaterThanOrEqualTo(fractions[i - 1]));
      }
    });

    test('a failed file still reports that it was being checked', () async {
      final events = <ImportProgress>[];
      await importer.importOne(
        _MemorySource('x.xyz', 'x'.codeUnits),
        onProgress: events.add,
      );
      expect(events.single.stage, ImportStage.checking);
    });
  });

  group('database and disk after a mixed import', () {
    test('every record has its file, every file has its record', () async {
      await importer.importAll([
        _MemorySource('1.pdf', _pdf(300, 1)),
        _MemorySource('2.jpg', _jpeg()),
        _MemorySource('3.pdf', _pdf(300, 1)),
        _MemorySource('4.png', _png()),
        _MemorySource('5.pdf', 'broken'.codeUnits),
        _MemorySource('6.webp', _webp(), failAfter: 8),
        _MemorySource('7.pdf', _pdf(300, 5)),
      ]);
      final listed = await documents.list();
      expect(listed.map((d) => d.originalFileName).toSet(), {
        '1.pdf',
        '2.jpg',
        '4.png',
        '7.pdf',
      });
      await expectDiskAndDatabaseAgree();
      for (final d in listed) {
        expect(DocumentId.isValid(d.id), isTrue);
        expect(d.relativePath, startsWith('pages/${d.id}/original/'));
      }
      expect(listed.map((d) => d.id).toSet(), hasLength(listed.length));
    });
  });
}

/// A repository whose `create` always fails, as a full disk or a locked
/// database would.
class _FailingCreate extends DriftDocumentRepository {
  _FailingCreate(super.db);

  @override
  Future<void> create(Document document) =>
      throw StateError('the database is not writable');
}
