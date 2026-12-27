// What is handed to the share sheet (share_plus_document_sharer.dart): files named
// after the titles, copies that are removed afterwards, and the original left
// alone.
import 'dart:io';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/share_plus_document_sharer.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

class _DirectoryAt implements AppDirectories {
  _DirectoryAt(this.directory);

  final Directory directory;

  @override
  Future<Directory> root() async => directory;
}

void main() {
  late Directory temp;
  late AppStorage storage;
  late List<ShareParams> sent;
  late List<Map<String, List<int>>> seen;
  late SharePlusDocumentSharer sharer;
  Object? sendFails;

  Future<Document> stored(
    String title,
    String extension,
    List<int> bytes,
  ) async {
    final id = DocumentId.generate();
    final path = AppStorage.originalPagePath(
      id,
      DocumentId.generate(),
      extension,
    );
    await storage.writeAtomic(path, bytes);
    return Document(
      id: id,
      title: title,
      originalFileName: '$title.$extension',
      kind: DocumentKind.pdf,
      mimeType: 'application/pdf',
      source: DocumentSource.import,
      sizeBytes: bytes.length,
      relativePath: path,
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );
  }

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('doxora_share_');
    storage = AppStorage(_DirectoryAt(temp));
    await storage.ensureLayout();
    sent = [];
    seen = [];
    sendFails = null;
    sharer = SharePlusDocumentSharer(
      storage: storage,
      send: (params) async {
        // What the receiving app could read at this moment.
        seen.add({
          for (final file in params.files!)
            file.name: await File(file.path).readAsBytes(),
        });
        sent.add(params);
        if (sendFails != null) throw sendFails!;
      },
    );
  });

  tearDown(() async {
    if (temp.existsSync()) await temp.delete(recursive: true);
  });

  int exportsLeft() => storage.exportsDirectory.listSync().length;

  test('shares a copy named after the title, with its type', () async {
    final doc = await stored('Rental agreement', 'pdf', [1, 2, 3]);
    await sharer.share([doc]);
    final file = sent.single.files!.single;
    expect(file.name, 'Rental agreement.pdf');
    expect(file.mimeType, 'application/pdf');
    expect(file.path, isNot(storage.resolve(doc.relativePath).path));
    expect(seen.single['Rental agreement.pdf'], [1, 2, 3]);
  });

  test('removes the copy afterwards and never touches the original', () async {
    final doc = await stored('a', 'pdf', [9, 9]);
    await sharer.share([doc]);
    expect(exportsLeft(), 0);
    expect(await storage.resolve(doc.relativePath).readAsBytes(), [9, 9]);
  });

  test('shares several documents in one go', () async {
    final a = await stored('One', 'pdf', [1]);
    final b = await stored('Two', 'docx', [2]);
    await sharer.share([a, b]);
    expect(seen.single.keys, ['One.pdf', 'Two.docx']);
    expect(sent, hasLength(1));
  });

  test('two documents with the same title do not replace each other', () async {
    final a = await stored('Scan', 'pdf', [1]);
    final b = await stored('scan', 'pdf', [2]);
    final c = await stored('Scan', 'pdf', [3]);
    await sharer.share([a, b, c]);
    expect(seen.single.keys, ['Scan.pdf', 'scan (2).pdf', 'Scan (3).pdf']);
    expect(seen.single['scan (2).pdf'], [2]);
  });

  test('keeps a title in Arabic or Turkish', () async {
    final doc = await stored('عقد الإيجار İı', 'pdf', [1]);
    await sharer.share([doc]);
    expect(seen.single.keys.single, 'عقد الإيجار İı.pdf');
  });

  test('a title with characters a file cannot have is made safe', () async {
    final doc = await stored(r'a/b\c:d*e?f"g<h>i|j', 'pdf', [1]);
    await sharer.share([doc]);
    expect(seen.single.keys.single, 'a_b_c_d_e_f_g_h_i_j.pdf');
  });

  test('a document whose file is gone cannot be shared', () async {
    final doc = await stored('lost', 'pdf', [1]);
    await storage.deleteFile(doc.relativePath);
    await expectLater(
      sharer.share([doc]),
      throwsA(isA<DocumentShareException>()),
    );
    expect(sent, isEmpty);
    expect(exportsLeft(), 0);
  });

  test('one missing file stops the whole share before it is sent', () async {
    final ok = await stored('ok', 'pdf', [1]);
    final lost = await stored('lost', 'pdf', [2]);
    await storage.deleteFile(lost.relativePath);
    await expectLater(
      sharer.share([ok, lost]),
      throwsA(isA<DocumentShareException>()),
    );
    expect(sent, isEmpty);
    expect(exportsLeft(), 0);
  });

  test(
    'a share sheet that fails is a share exception, and the copy goes',
    () async {
      final doc = await stored('a', 'pdf', [1]);
      sendFails = StateError('no activity');
      await expectLater(
        sharer.share([doc]),
        throwsA(isA<DocumentShareException>()),
      );
      expect(exportsLeft(), 0);
    },
  );

  test('nothing to share is nothing', () async {
    await sharer.share(const []);
    expect(sent, isEmpty);
  });

  test('exports left by an interrupted share are cleared', () async {
    await storage.writeAtomic('exports/old/leftover.pdf', [1]);
    await storage.clearExports();
    expect(exportsLeft(), 0);
    expect(storage.exportsDirectory.existsSync(), isTrue);
  });

  group('file names', () {
    test('are cut, trimmed and never empty', () {
      expect(
        SharePlusDocumentSharer.fileNameFor('  ..hidden.. ', 'pdf'),
        'hidden.pdf',
      );
      expect(SharePlusDocumentSharer.fileNameFor('...', 'pdf'), 'document.pdf');
      expect(SharePlusDocumentSharer.fileNameFor('', 'txt'), 'document.txt');
      expect(
        SharePlusDocumentSharer.fileNameFor('x' * 300, 'pdf'),
        '${'x' * 100}.pdf',
      );
      expect(SharePlusDocumentSharer.fileNameFor('name', ''), 'name');
      expect(
        SharePlusDocumentSharer.fileNameFor('a\u0000b\u0007c', 'pdf'),
        'a_b_c.pdf',
      );
    });
  });
}
