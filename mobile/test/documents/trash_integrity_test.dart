// What the trash keeps and what it removes, checked on a real file system and
// the real tables: a restore gives back the document with every file byte for
// byte, its recognised text and the pages of a scan; deleting for good removes
// the record, the files, the pages and the recognised text, and nothing of any
// other document.
import 'dart:io';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/trash_service.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:document_app/features/scanner/domain/page_repository.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/document_test_kit.dart';

class _Scan {
  _Scan(this.document, this.originals, this.processed, this.files);

  final Document document;
  final List<String> originals;
  final List<String> processed;

  /// Every file of the scan, relative to the storage.
  final List<String> files;
}

void main() {
  late TestLibrary kit;
  late TrashService trash;

  AppStorage storage() => kit.storage.storage;

  setUp(() async {
    kit = await TestLibrary.open();
    trash = kit.storage.trash;
  });

  tearDown(() async {
    await kit.storage.close();
    await kit.dispose();
  });

  Future<void> text(String id, int pages) =>
      kit.storage.ocrText.replaceDocument(id, [
        for (var n = 1; n <= pages; n++)
          OcrPage(
            documentId: id,
            pageNumber: n,
            language: 'ara+eng',
            text: 'page $n of $id',
            confidence: 80.0 + n,
          ),
      ]);

  /// A scan of two pages: the captures, the edited pictures, the page records.
  Future<_Scan> scan(String title) async {
    final id = DocumentId.generate();
    final originals = <String>[];
    final processed = <String>[];
    final time = DateTime.utc(2026, 12, 7);
    await kit.storage.documents.create(
      Document(
        id: id,
        title: title,
        originalFileName: '$title.pdf',
        kind: DocumentKind.pdf,
        mimeType: 'application/pdf',
        source: DocumentSource.scan,
        sizeBytes: 0,
        relativePath: AppStorage.scanPdfPath(id),
        createdAt: time,
        updatedAt: time,
      ),
    );
    for (var n = 0; n < 2; n++) {
      final pageId = DocumentId.generate();
      final original = AppStorage.originalPagePath(id, pageId, 'jpg');
      await storage().writeAtomic(original, List.filled(32, n + 1));
      await kit.storage.pages.add(
        NewPage(
          documentId: id,
          id: pageId,
          originalPath: original,
          originalSizeBytes: 32,
        ),
      );
      final edited = AppStorage.processedPagePath(id, pageId);
      await storage().writeAtomic(edited, List.filled(16, n + 5));
      await kit.storage.pages.setProcessed(
        pageId,
        processedPath: edited,
        parameters: PageParameters.defaults(),
      );
      originals.add(original);
      processed.add(edited);
    }
    return _Scan(
      await kit.storage.documents.get(id) as Document,
      originals,
      processed,
      [...originals, ...processed],
    );
  }

  Future<List<int>> bytes(String path) =>
      File(storage().resolve(path).path).readAsBytes();

  Future<int> pageRows() async =>
      (await kit.storage.database.select(kit.storage.database.pages).get())
          .length;

  Future<int> textRows() async =>
      (await kit.storage.database.select(kit.storage.database.ocrPages).get())
          .length;

  test('restoring gives back the file byte for byte, the text and the pages of a scan', () async {
    final pdf = await kit.add(
      title: 'Lease',
      bytes: List.generate(500, (i) => i % 251),
    );
    await text(pdf.id, 3);
    final scanned = await scan('Scan');
    await text(scanned.document.id, 2);

    final pdfBefore = await bytes(pdf.relativePath);
    final filesBefore = [for (final f in scanned.files) await bytes(f)];
    final textBefore = await kit.storage.ocrText.pagesOf(pdf.id);
    final pagesBefore = await kit.storage.pages.pagesOf(scanned.document.id);
    final pageRowsBefore = await pageRows();
    final textRowsBefore = await textRows();

    for (final d in [pdf, scanned.document]) {
      await kit.storage.documents.softDelete(d.id);
    }
    // While it is in the trash nothing is touched.
    expect(storage().exists(pdf.relativePath), isTrue);
    expect(await pageRows(), pageRowsBefore);
    expect(await textRows(), textRowsBefore);

    await trash.restore(pdf.id);
    await trash.restore(scanned.document.id);

    expect(await bytes(pdf.relativePath), pdfBefore);
    for (var i = 0; i < scanned.files.length; i++) {
      expect(
        await bytes(scanned.files[i]),
        filesBefore[i],
        reason: scanned.files[i],
      );
    }
    final textAfter = await kit.storage.ocrText.pagesOf(pdf.id);
    expect(
      textAfter.map((p) => (p.pageNumber, p.text, p.confidence, p.language)),
      textBefore.map((p) => (p.pageNumber, p.text, p.confidence, p.language)),
    );
    expect(
      (await kit.storage.ocrText.pagesOf(scanned.document.id)),
      hasLength(2),
    );
    final pagesAfter = await kit.storage.pages.pagesOf(scanned.document.id);
    expect(
      pagesAfter.map((p) => (p.id, p.originalPath, p.processedPath)),
      pagesBefore.map((p) => (p.id, p.originalPath, p.processedPath)),
    );
    expect(await pageRows(), pageRowsBefore);
    expect(await textRows(), textRowsBefore);
  });

  test('deleting for good removes the files, the pages and the recognised text, and nothing of another document', () async {
    final pdf = await kit.add(title: 'Lease', bytes: List.filled(300, 7));
    await text(pdf.id, 3);
    final scanned = await scan('Scan');
    await text(scanned.document.id, 2);
    final other = await kit.add(title: 'Other', bytes: List.filled(40, 9));
    await text(other.id, 4);
    final otherScan = await scan('Other scan');
    await text(otherScan.document.id, 1);

    expect(await textRows(), 3 + 2 + 4 + 1);
    expect(await pageRows(), 4);

    for (final d in [pdf, scanned.document]) {
      await kit.storage.documents.softDelete(d.id);
      await trash.deleteForever(d.id);
    }

    // The records, the recognised text and the page records of those two: gone.
    for (final id in [pdf.id, scanned.document.id]) {
      expect(await kit.storage.documents.get(id, includeDeleted: true), isNull);
      expect(await kit.storage.ocrText.pagesOf(id), isEmpty);
      expect(await kit.storage.pages.pagesOf(id), isEmpty);
      expect(
        Directory(storage().resolve('pages/$id').path).existsSync(),
        isFalse,
        reason: 'the folder of $id',
      );
    }
    expect(storage().exists(pdf.relativePath), isFalse);
    for (final f in scanned.files) {
      expect(storage().exists(f), isFalse, reason: f);
    }
    expect(
      await storage().trashEntries(),
      isEmpty,
      reason: 'nothing is held back',
    );

    // Only the other two documents' rows are left, all of them intact.
    expect(await textRows(), 4 + 1);
    expect(await pageRows(), 2);
    expect(await kit.storage.ocrText.pagesOf(other.id), hasLength(4));
    expect(
      await kit.storage.ocrText.pagesOf(otherScan.document.id),
      hasLength(1),
    );
    expect(await bytes(other.relativePath), List.filled(40, 9));
    for (final f in otherScan.files) {
      expect(storage().exists(f), isTrue, reason: f);
    }
  });
}
