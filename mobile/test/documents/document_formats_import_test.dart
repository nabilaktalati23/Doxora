// Every format the importer accepts (PDF, pictures, Word, spreadsheets,
// presentations, text), what it refuses, and that a refusal or a failure
// leaves nothing behind. Importing only stores: nothing here opens a file.
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/storage/app_database.dart';
import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/document_importer.dart';
import 'package:document_app/features/documents/data/drift_document_repository.dart';
import 'package:document_app/features/documents/data/import_format.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_import.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/sample_files.dart';

class _DirectoryAt implements AppDirectories {
  _DirectoryAt(this.directory);

  final Directory directory;

  @override
  Future<Directory> root() async => directory;
}

class _Source implements ImportSource {
  _Source(this.name, this.bytes, {this.mimeType, this.failAfter});

  @override
  final String name;

  @override
  final String? mimeType;

  final List<int> bytes;
  final int? failAfter;

  @override
  Future<int?> length() async => bytes.length;

  @override
  Stream<List<int>> openRead() async* {
    const chunk = 4096;
    final limit = failAfter == null || failAfter! > bytes.length
        ? bytes.length
        : failAfter!;
    for (var i = 0; i < limit; i += chunk) {
      yield bytes.sublist(i, i + chunk < limit ? i + chunk : limit);
      await Future<void>.delayed(Duration.zero);
    }
    if (failAfter != null) throw const FileSystemException('read error');
  }
}

List<int> _pdf() => [...'%PDF-1.7\n'.codeUnits, ...List.filled(300, 7)];
List<int> _jpeg() => [
  0xFF,
  0xD8,
  0xFF,
  0xE0,
  ...List.filled(200, 3),
  0xFF,
  0xD9,
];
List<int> _png() => [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  ...List.filled(200, 1),
];
List<int> _webp() => [
  ...'RIFF'.codeUnits,
  1,
  2,
  3,
  4,
  ...'WEBP'.codeUnits,
  ...List.filled(200, 5),
];

/// One supported format: a file name, bytes that are really that format, and
/// what the record must say.
class _Case {
  const _Case(
    this.name,
    this.bytes,
    this.format,
    this.kind,
    this.mime,
    this.stored,
  );

  final String name;
  final List<int> Function() bytes;
  final ImportFormat format;
  final DocumentKind kind;
  final String mime;
  final String stored;
}

final _cases = <_Case>[
  _Case(
    'a.pdf',
    _pdf,
    ImportFormat.pdf,
    DocumentKind.pdf,
    'application/pdf',
    'pdf',
  ),
  _Case(
    'a.jpg',
    _jpeg,
    ImportFormat.jpeg,
    DocumentKind.image,
    'image/jpeg',
    'jpg',
  ),
  _Case(
    'a.jpeg',
    _jpeg,
    ImportFormat.jpeg,
    DocumentKind.image,
    'image/jpeg',
    'jpg',
  ),
  _Case(
    'a.png',
    _png,
    ImportFormat.png,
    DocumentKind.image,
    'image/png',
    'png',
  ),
  _Case(
    'a.webp',
    _webp,
    ImportFormat.webp,
    DocumentKind.image,
    'image/webp',
    'webp',
  ),
  _Case(
    'a.doc',
    buildDoc,
    ImportFormat.doc,
    DocumentKind.word,
    'application/msword',
    'doc',
  ),
  _Case(
    'a.docx',
    buildDocx,
    ImportFormat.docx,
    DocumentKind.word,
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'docx',
  ),
  _Case(
    'a.odt',
    buildOdt,
    ImportFormat.odt,
    DocumentKind.word,
    'application/vnd.oasis.opendocument.text',
    'odt',
  ),
  _Case(
    'a.rtf',
    buildRtf,
    ImportFormat.rtf,
    DocumentKind.word,
    'application/rtf',
    'rtf',
  ),
  _Case(
    'a.xls',
    buildXls,
    ImportFormat.xls,
    DocumentKind.spreadsheet,
    'application/vnd.ms-excel',
    'xls',
  ),
  _Case(
    'a.xlsx',
    buildXlsx,
    ImportFormat.xlsx,
    DocumentKind.spreadsheet,
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'xlsx',
  ),
  _Case(
    'a.csv',
    buildCsv,
    ImportFormat.csv,
    DocumentKind.spreadsheet,
    'text/csv',
    'csv',
  ),
  _Case(
    'a.ods',
    buildOds,
    ImportFormat.ods,
    DocumentKind.spreadsheet,
    'application/vnd.oasis.opendocument.spreadsheet',
    'ods',
  ),
  _Case(
    'a.ppt',
    buildPpt,
    ImportFormat.ppt,
    DocumentKind.presentation,
    'application/vnd.ms-powerpoint',
    'ppt',
  ),
  _Case(
    'a.pptx',
    buildPptx,
    ImportFormat.pptx,
    DocumentKind.presentation,
    'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'pptx',
  ),
  _Case(
    'a.odp',
    buildOdp,
    ImportFormat.odp,
    DocumentKind.presentation,
    'application/vnd.oasis.opendocument.presentation',
    'odp',
  ),
  _Case(
    'a.txt',
    () => buildText('Hello, world.\n'),
    ImportFormat.txt,
    DocumentKind.text,
    'text/plain',
    'txt',
  ),
  _Case(
    'a.md',
    buildMarkdown,
    ImportFormat.md,
    DocumentKind.text,
    'text/markdown',
    'md',
  ),
];

/// The bytes of a sample, made different from every other sample by a final
/// byte (a new line for text, which stays text).
List<int> _unique(_Case c, int n) => [
  ...c.bytes(),
  if (c.format.container == ImportContainer.text)
    ...List.filled(n + 1, 10)
  else
    n % 250,
];

void main() {
  late Directory temp;
  late AppStorage storage;
  late AppDatabase db;
  late DocumentRepository documents;
  late DocumentImporter importer;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('doxora_formats_');
    storage = AppStorage(_DirectoryAt(temp));
    await storage.ensureLayout();
    db = AppDatabase.forExecutor(NativeDatabase.memory());
    documents = DriftDocumentRepository(db);
    importer = DocumentImporter(storage: storage, documents: documents);
  });

  tearDown(() async {
    await db.close();
    if (temp.existsSync()) await temp.delete(recursive: true);
  });

  List<FileSystemEntity> pages() =>
      Directory('${temp.path}${Platform.pathSeparator}pages')
          .listSync(recursive: true);

  Future<void> expectNothingKept() async {
    expect(await documents.list(), isEmpty);
    expect(await documents.listDeleted(), isEmpty);
    expect(pages(), isEmpty, reason: 'no file and no folder left');
  }

  Future<ImportFailed> refused(ImportSource source) async {
    final outcome = await importer.importOne(source);
    expect(outcome, isA<ImportFailed>(), reason: source.name);
    return outcome as ImportFailed;
  }

  group('the list of formats', () {
    test('has the 18 extensions of the task and no other', () {
      expect(ImportFormat.allExtensions.toSet(), {
        for (final c in _cases) c.name.split('.').last,
      });
      expect(ImportFormat.allExtensions, hasLength(18));
    });

    test('no extension belongs to two formats', () {
      final seen = <String>{};
      for (final format in ImportFormat.values) {
        for (final extension in format.extensions) {
          expect(seen.add(extension), isTrue, reason: extension);
        }
      }
    });

    test('every format has what a record needs', () {
      final plain = RegExp(r'^[a-z0-9]{1,8}$');
      for (final format in ImportFormat.values) {
        expect(format.extensions, isNotEmpty, reason: format.name);
        expect(
          plain.hasMatch(format.storedExtension),
          isTrue,
          reason: format.name,
        );
        expect(format.mimeType, contains('/'), reason: format.name);
        expect(
          format.acceptsMimeType(format.mimeType),
          isTrue,
          reason: format.name,
        );
        for (final alias in format.mimeAliases) {
          expect(format.acceptsMimeType(alias), isTrue, reason: alias);
        }
        expect(ImportFormat.forName('x.${format.storedExtension}'), format);
      }
    });

    test('the categories group the formats as the library will', () {
      Set<ImportFormat> of(DocumentKind kind) =>
          ImportFormat.values.where((f) => f.kind == kind).toSet();
      expect(of(DocumentKind.pdf), {ImportFormat.pdf});
      expect(of(DocumentKind.image), {
        ImportFormat.jpeg,
        ImportFormat.png,
        ImportFormat.webp,
      });
      expect(of(DocumentKind.word), {
        ImportFormat.doc,
        ImportFormat.docx,
        ImportFormat.odt,
        ImportFormat.rtf,
      });
      expect(of(DocumentKind.spreadsheet), {
        ImportFormat.xls,
        ImportFormat.xlsx,
        ImportFormat.csv,
        ImportFormat.ods,
      });
      expect(of(DocumentKind.presentation), {
        ImportFormat.ppt,
        ImportFormat.pptx,
        ImportFormat.odp,
      });
      expect(of(DocumentKind.text), {ImportFormat.txt, ImportFormat.md});
      for (final kind in DocumentKind.values) {
        expect(of(kind), isNotEmpty, reason: '${kind.name} has a format');
      }
    });
  });

  group('each supported format is imported', () {
    for (final c in _cases) {
      test(c.name, () async {
        final bytes = c.bytes();
        final outcome = await importer.importOne(
          _Source(c.name, bytes, mimeType: c.mime),
        );
        expect(outcome, isA<ImportSucceeded>(), reason: '$outcome');
        final document = (outcome as ImportSucceeded).document;

        expect(document.kind, c.kind);
        expect(document.mimeType, c.mime);
        expect(document.extension, c.stored);
        expect(document.source, DocumentSource.import);
        expect(document.originalFileName, c.name);
        expect(document.title, 'a');
        expect(document.sizeBytes, bytes.length);
        expect(
          document.pageCount,
          c.kind == DocumentKind.image ? 1 : isNull,
          reason: 'only a picture is known to be one page',
        );
        expect(
          document.relativePath,
          matches(
            RegExp(
              '^pages/${document.id}/original/[0-9a-f-]{36}\\.${c.stored}\$',
            ),
          ),
        );
        expect(
          await storage.resolve(document.relativePath).readAsBytes(),
          bytes,
        );
        expect(await documents.get(document.id), document);
      });
    }

    test('with no type reported, or one that says nothing', () async {
      for (final mime in [null, 'application/octet-stream']) {
        for (final c in _cases) {
          // A different byte at the end makes each file its own, not a duplicate.
          final bytes = [...c.bytes(), if (c.kind == DocumentKind.text) 10];
          final outcome = await importer.importOne(
            _Source('n${mime.hashCode}${c.name}', bytes, mimeType: mime),
            allowDuplicate: true,
          );
          expect(outcome, isA<ImportSucceeded>(), reason: '${c.name} $mime');
        }
      }
    });

    test('whatever the case of the extension, which the name keeps', () async {
      final outcome = await importer.importOne(
        _Source('REPORT.DOCX', buildDocx()),
      );
      final document = (outcome as ImportSucceeded).document;
      expect(document.originalFileName, 'REPORT.DOCX');
      expect(document.extension, 'docx');
      expect(document.kind, DocumentKind.word);
    });

    test('names in Arabic and Turkish, with spaces, are kept', () async {
      for (final name in [
        'عقد الإيجار 2026.docx',
        'Kira sözleşmesi İı (son).xlsx',
      ]) {
        final bytes = name.endsWith('docx') ? buildDocx() : buildXlsx();
        final outcome = await importer.importOne(_Source(name, bytes));
        expect((outcome as ImportSucceeded).document.originalFileName, name);
      }
    });

    test('the bytes are stored as they came, even binary ones', () async {
      final bytes = buildOle2('WordDocument', paddingBytes: 100000);
      final outcome = await importer.importOne(_Source('big.doc', bytes));
      final stored = (outcome as ImportSucceeded).document;
      expect(await storage.resolve(stored.relativePath).readAsBytes(), bytes);
    });

    test('all of them in one batch, and the library groups them', () async {
      final report = await importer.importAll([
        for (var i = 0; i < _cases.length; i++)
          _Source(_cases[i].name, _unique(_cases[i], i)),
      ]);
      expect(
        report.failures.map((f) => '${f.name}: ${f.reason.name} ${f.detail}'),
        isEmpty,
      );
      expect(report.imported, hasLength(_cases.length));
      expect(report.duplicates, isEmpty);

      Future<int> count(DocumentKind kind) async =>
          (await documents.list(kinds: {kind})).length;
      expect(await count(DocumentKind.pdf), 1);
      expect(await count(DocumentKind.image), 4);
      expect(await count(DocumentKind.word), 4);
      expect(await count(DocumentKind.spreadsheet), 4);
      expect(await count(DocumentKind.presentation), 3);
      expect(await count(DocumentKind.text), 2);

      // Every record has its file and every file its record.
      final records = await documents.list();
      final files = [
        for (final entity in pages())
          if (entity is File)
            entity.path.substring(temp.path.length + 1).replaceAll(r'\', '/'),
      ]..sort();
      expect(files, records.map((d) => d.relativePath).toList()..sort());
    });
  });

  group('what the type of the system must agree with', () {
    test('a type of another format is refused', () async {
      final cases = {
        'a.docx': 'application/pdf',
        'a.xlsx': 'text/csv',
        'a.pptx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'a.doc': 'application/vnd.ms-excel',
        'a.odt': 'application/vnd.oasis.opendocument.spreadsheet',
        'a.txt': 'text/markdown',
        'a.rtf': 'text/plain',
        'a.pdf': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'a.png': 'image/jpeg',
      };
      for (final entry in cases.entries) {
        final bytes = _cases.firstWhere((c) => c.name == entry.key).bytes();
        final failure = await refused(
          _Source(entry.key, bytes, mimeType: entry.value),
        );
        expect(failure.reason, ImportFailure.typeMismatch, reason: entry.key);
      }
      await expectNothingKept();
    });

    test('the other names that systems give a format are accepted', () async {
      final cases = {
        'a.docx': ['application/zip', 'application/x-zip-compressed'],
        'a.csv': [
          'application/vnd.ms-excel',
          'text/plain',
          'text/comma-separated-values',
        ],
        'a.md': ['text/plain', 'text/x-markdown'],
        'a.rtf': ['text/rtf', 'application/x-rtf'],
        'a.doc': ['application/x-msword'],
        'a.pdf': ['application/pdf; charset=binary', 'Application/PDF'],
      };
      var n = 0;
      for (final entry in cases.entries) {
        for (final mime in entry.value) {
          final base = _cases.firstWhere((c) => c.name == entry.key).bytes();
          final outcome = await importer.importOne(
            _Source(
              'n${n++}.${entry.key.split('.').last}',
              base,
              mimeType: mime,
            ),
            allowDuplicate: true,
          );
          expect(
            outcome,
            isA<ImportSucceeded>(),
            reason: '${entry.key} as $mime',
          );
        }
      }
    });
  });

  group('names that are not supported', () {
    test('are refused before anything is read or kept', () async {
      for (final name in [
        'macro.docm',
        'sheet.xlsm',
        'slides.pptm',
        'notes.pages',
        'numbers.numbers',
        'keynote.key',
        'photo.heic',
        'photo.heif',
        'picture.gif',
        'picture.bmp',
        'archive.zip',
        'run.exe',
        'page.html',
        'data.json',
        'data.xml',
        'noextension',
        'trailing.',
        '.hidden',
        'double.pdf.exe',
      ]) {
        final failure = await refused(_Source(name, buildDocx()));
        expect(failure.reason, ImportFailure.unsupportedType, reason: name);
      }
      await expectNothingKept();
    });
  });

  group('bytes that are not what the name says', () {
    Future<void> expectCorrupt(
      String name,
      List<int> bytes, [
      String? mention,
    ]) async {
      final failure = await refused(_Source(name, bytes));
      expect(failure.reason, ImportFailure.corrupt, reason: name);
      if (mention != null) {
        expect(failure.detail, contains(mention), reason: name);
      }
    }

    test('a Word, Excel or PowerPoint file of the wrong kind', () async {
      await expectCorrupt('a.docx', buildXlsx(), 'word/document.xml');
      await expectCorrupt('a.xlsx', buildPptx(), 'xl/workbook.xml');
      await expectCorrupt('a.pptx', buildDocx(), 'ppt/presentation.xml');
      await expectCorrupt('a.docx', _pdf());
      await expectCorrupt('a.xlsx', buildText('just text'));
      await expectNothingKept();
    });

    test(
      'an OpenDocument file of the wrong kind or with no mimetype',
      () async {
        await expectCorrupt('a.odt', buildOds(), 'opendocument.spreadsheet');
        await expectCorrupt('a.ods', buildOdp(), 'opendocument.presentation');
        await expectCorrupt('a.odp', buildOdt(), 'opendocument.text');
        await expectCorrupt('a.odt', buildDocx(), 'mimetype');
        await expectNothingKept();
      },
    );

    test('an old Office file of the wrong kind', () async {
      await expectCorrupt('a.doc', buildXls(), 'WordDocument');
      await expectCorrupt('a.xls', buildDoc(), 'Workbook');
      await expectCorrupt('a.ppt', buildDoc(), 'PowerPoint Document');
      await expectCorrupt('a.doc', buildDocx());
      await expectCorrupt('a.xls', buildText('a,b,c\n1,2,3\n'));
      await expectNothingKept();
    });

    test('a ZIP that is cut off or damaged', () async {
      final whole = buildDocx();
      await expectCorrupt('a.docx', whole.sublist(0, whole.length - 30));
      await expectCorrupt('a.docx', whole.sublist(0, 40));
      final damaged = Uint8List.fromList(whole)
        ..fillRange(whole.length - 40, whole.length - 30, 0xEE);
      await expectCorrupt('a.docx', damaged);
      await expectCorrupt('a.odt', [0x50, 0x4B, 0x03, 0x04, 1, 2, 3]);
      await expectNothingKept();
    });

    test('RTF, text and CSV that are really something else', () async {
      await expectCorrupt('a.rtf', buildText('plain, not rich'));
      await expectCorrupt('a.rtf', _pdf());
      await expectCorrupt('a.txt', _png());
      await expectCorrupt('a.md', buildDocx());
      await expectCorrupt('a.csv', buildXlsx());
      await expectCorrupt('a.txt', [
        ...'text'.codeUnits,
        0,
        ...'more'.codeUnits,
      ]);
      await expectCorrupt(
        'a.txt',
        List.generate(500, (i) => i % 3 == 0 ? 1 : 65),
      );
      await expectCorrupt('a.txt', _pdf());
      await expectNothingKept();
    });

    test('an empty file of any format', () async {
      for (final c in _cases) {
        final failure = await refused(_Source(c.name, const []));
        expect(failure.reason, ImportFailure.empty, reason: c.name);
      }
      await expectNothingKept();
    });
  });

  group('text in any encoding is text', () {
    test(
      'UTF-8, with a byte-order mark, UTF-16, Windows Turkish and Arabic',
      () async {
        final samples = <String, List<int>>{
          'utf8.txt': buildText('İstanbul, Ağrı, ışık — فاتورة Atlas\n'),
          'bom.txt': [0xEF, 0xBB, 0xBF, ...'hello\n'.codeUnits],
          'utf16le.txt': [
            0xFF,
            0xFE,
            for (final u in 'hi there'.codeUnits) ...[u, 0],
          ],
          'utf16be.csv': [
            0xFE,
            0xFF,
            for (final u in 'a,b'.codeUnits) ...[0, u],
          ],
          // Windows-1254 "ğüşıİ" and Windows-1256 "مرحبا", not valid UTF-8.
          'turkish.txt': [0xF0, 0xFC, 0xFE, 0xFD, 0xDD, 0x0A],
          'arabic.txt': [0xE3, 0xD1, 0xCD, 0xC8, 0xC7, 0x0A],
          'crlf-tabs.csv': buildText('a\tb\r\n1\t2\r\n'),
          'readme.md': buildMarkdown(),
        };
        for (final entry in samples.entries) {
          final outcome = await importer.importOne(
            _Source(entry.key, entry.value),
          );
          expect(outcome, isA<ImportSucceeded>(), reason: entry.key);
        }
      },
    );
  });

  group('password-protected Office files', () {
    test('are kept as they are: they are documents, only closed', () async {
      var n = 0;
      for (final name in ['locked.docx', 'locked.xlsx', 'locked.pptx']) {
        final bytes = buildOle2('EncryptedPackage', paddingBytes: 2048 + n++);
        final outcome = await importer.importOne(_Source(name, bytes));
        expect(outcome, isA<ImportSucceeded>(), reason: name);
        final document = (outcome as ImportSucceeded).document;
        expect(
          await storage.resolve(document.relativePath).readAsBytes(),
          bytes,
        );
      }
    });

    test('an OLE2 file without the encrypted package is not one', () async {
      final failure = await refused(_Source('fake.docx', buildDoc()));
      expect(failure.reason, ImportFailure.corrupt);
    });

    test('OpenDocument files are never OLE2', () async {
      final failure = await refused(
        _Source('locked.odt', buildEncryptedOpenXml()),
      );
      expect(failure.reason, ImportFailure.corrupt);
    });
  });

  group('duplicates and failures in every family', () {
    test('the same file twice, in each format, is imported once', () async {
      for (var i = 0; i < _cases.length; i++) {
        final c = _cases[i];
        final bytes = _unique(c, i);
        final first = await importer.importOne(
          _Source('one.${c.stored}', bytes),
        );
        final second = await importer.importOne(
          _Source('two.${c.stored}', bytes),
        );
        expect(first, isA<ImportSucceeded>(), reason: c.name);
        expect(second, isA<ImportDuplicate>(), reason: c.name);
        expect(
          (second as ImportDuplicate).existing,
          (first as ImportSucceeded).document,
        );
      }
    });

    test('a read error half way leaves nothing, in each family', () async {
      for (final c in _cases) {
        final bytes = [...c.bytes(), ...List.filled(50000, 65)];
        final failure = await refused(
          _Source('big.${c.stored}', bytes, failAfter: 20000),
        );
        expect(failure.reason, ImportFailure.copyFailed, reason: c.name);
      }
      await expectNothingKept();
    });

    test(
      'a record that cannot be saved removes the copy of a Word file',
      () async {
        final failing = _FailingCreate(db);
        final other = DocumentImporter(storage: storage, documents: failing);
        final outcome = await other.importOne(_Source('a.docx', buildDocx()));
        expect((outcome as ImportFailed).reason, ImportFailure.saveFailed);
        await expectNothingKept();
      },
    );

    test('a file refused after the copy (structure) leaves nothing, and the rest go on', () async {
      final report = await importer.importAll([
        _Source('good.docx', buildDocx()),
        _Source('bad.docx', buildXlsx()),
        _Source('good.csv', buildCsv()),
      ]);
      expect(report.outcomes.map((o) => o.runtimeType), [
        ImportSucceeded,
        ImportFailed,
        ImportSucceeded,
      ]);
      expect(await documents.list(), hasLength(2));
      expect(pages().whereType<File>(), hasLength(2));
    });
  });

  group('Document.extension', () {
    test('is the extension of the stored file, in lower case', () {
      Document at(String path) => Document(
        id: '3f2b8c1e-9a4d-4e6f-8b7a-1c2d3e4f5a6b',
        title: 't',
        originalFileName: 'T.DOCX',
        kind: DocumentKind.word,
        mimeType: 'x/y',
        source: DocumentSource.import,
        sizeBytes: 1,
        relativePath: path,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );
      expect(at('pages/a/original/b.docx').extension, 'docx');
      expect(at('pages/a/original/b.JPG').extension, 'jpg');
      expect(at('pages/a.b/original/noext').extension, '');
    });
  });
}

class _FailingCreate extends DriftDocumentRepository {
  _FailingCreate(super.db);

  @override
  Future<void> create(Document document) =>
      throw StateError('the database is not writable');
}
