// The clean-up of what an interrupted write leaves (documents/data/
// orphan_sweeper.dart, roadmap P5-T2): `*.tmp` files and folders no document
// owns are removed; everything that belongs to a record, in the trash or out of
// it, and everything that is too young or looks wrong, is left alone.
import 'dart:io';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/orphan_sweeper.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/document_test_kit.dart';

void main() {
  late TestLibrary kit;
  late DateTime now;
  late DateTime clockNow;

  AppStorage storage() => kit.storage.storage;

  /// A sweeper whose clock is [ahead] later than the folders were made.
  OrphanSweeper sweeper({Duration ahead = const Duration(days: 2)}) =>
      OrphanSweeper(
        documents: kit.storage.documents,
        storage: storage(),
        clock: () => now.add(ahead),
      );

  Future<String> orphan([String file = 'original/x.jpg']) async {
    final id = DocumentId.generate();
    await storage().writeAtomic('pages/$id/$file', [1, 2, 3]);
    return id;
  }

  bool folderExists(String id) =>
      Directory(storage().resolve('pages/$id').path).existsSync();

  setUp(() async {
    now = DateTime.now();
    clockNow = now;
    kit = await TestLibrary.open(clock: () => clockNow);
  });

  tearDown(() async {
    await kit.storage.close();
    await kit.dispose();
  });

  test('removes the leftovers of a cut write, whatever the folder', () async {
    final a = await kit.add(title: 'A', bytes: [1, 2, 3, 4]);
    final folder = 'pages/${a.id}';
    await storage().writeAtomic('$folder/original/page.pdf.1a2b3c4d.tmp', [9]);
    await storage().writeAtomic('$folder/processed/x.jpg.tmp', [9]);
    await storage().writeAtomic('$folder/document.pdf.tmp', [9]);

    final result = await sweeper().sweep();

    expect(result.tempFiles, 3);
    expect(storage().exists('$folder/original/page.pdf.1a2b3c4d.tmp'), isFalse);
    expect(storage().exists('$folder/processed/x.jpg.tmp'), isFalse);
    expect(storage().exists('$folder/document.pdf.tmp'), isFalse);
    expect(
      storage().exists(a.relativePath),
      isTrue,
      reason: 'the document itself',
    );
  });

  test('removes a folder that no document owns', () async {
    final a = await kit.add(title: 'A', bytes: [1]);
    final lost = await orphan();

    final result = await sweeper().sweep();

    expect(result.folders, 1);
    expect(folderExists(lost), isFalse);
    expect(storage().exists(a.relativePath), isTrue);
  });

  test(
    'never touches a folder that has a record, in the trash or out of it',
    () async {
      final alive = await kit.add(title: 'Alive', bytes: [1]);
      final trashed = await kit.add(title: 'Trashed', bytes: [2]);
      await kit.storage.documents.softDelete(trashed.id);
      // A file inside a living document's folder that no page record names (the
      // original of a deleted page, say) stays too.
      await storage().writeAtomic('pages/${alive.id}/original/spare.jpg', [7]);
      final lost = await orphan();

      await sweeper(ahead: const Duration(days: 400)).sweep();

      expect(storage().exists(alive.relativePath), isTrue);
      expect(storage().exists('pages/${alive.id}/original/spare.jpg'), isTrue);
      expect(storage().exists(trashed.relativePath), isTrue);
      expect(folderExists(lost), isFalse);
    },
  );

  test(
    'a folder that is not named like a document is not a document folder',
    () async {
      final a = await kit.add(title: 'A', bytes: [1]);
      await storage().writeAtomic('pages/notes/readme.txt', [1]);
      await storage().writeAtomic('pages/${DocumentId.generate()}-copy/x.jpg', [
        1,
      ]);
      await orphan();

      await sweeper().sweep();

      expect(storage().exists('pages/notes/readme.txt'), isTrue);
      expect(storage().exists(a.relativePath), isTrue);
    },
  );

  test('a second sweep changes nothing: the files, the records and the text are the same', () async {
    final pdf = await kit.add(
      title: 'Lease',
      bytes: List.generate(300, (i) => i % 251),
    );
    await kit.storage.ocrText.replaceDocument(pdf.id, [
      OcrPage(
        documentId: pdf.id,
        pageNumber: 1,
        language: 'eng',
        text: 'the text',
        confidence: 90,
      ),
    ]);
    final trashed = await kit.add(title: 'Trashed', bytes: [5, 6, 7]);
    await kit.storage.documents.softDelete(trashed.id);
    final lost = await orphan();
    await storage().writeAtomic('pages/${pdf.id}/document.pdf.tmp', [1]);

    final first = await sweeper().sweep();
    expect(first.folders, 1);
    expect(first.tempFiles, 1);
    expect(folderExists(lost), isFalse);

    // The state after the first sweep, then three more sweeps.
    final pdfBytes = await File(storage().resolve(pdf.relativePath).path)
        .readAsBytes();
    for (var i = 0; i < 3; i++) {
      final again = await sweeper().sweep();
      expect(again.folders, 0, reason: 'sweep ${i + 2}');
      expect(again.tempFiles, 0, reason: 'sweep ${i + 2}');
      expect(again.skipped, isFalse);
    }
    await kit.storage.maintain(clock: () => now.add(const Duration(days: 2)));

    expect(
      await File(storage().resolve(pdf.relativePath).path).readAsBytes(),
      pdfBytes,
    );
    expect(storage().exists(trashed.relativePath), isTrue);
    expect((await kit.storage.ocrText.pagesOf(pdf.id)).single.text, 'the text');
    expect((await kit.storage.documents.list()).map((d) => d.id), [pdf.id]);
    expect((await kit.storage.documents.listDeleted()).map((d) => d.id), [
      trashed.id,
    ]);
  });

  test('a folder younger than a day is left alone', () async {
    await kit.add(title: 'A', bytes: [1]);
    final fresh = await orphan();

    final result = await sweeper(ahead: const Duration(hours: 23)).sweep();
    expect(result.folders, 0);
    expect(folderExists(fresh), isTrue);

    final later = await sweeper(ahead: const Duration(hours: 25)).sweep();
    expect(later.folders, 1);
    expect(folderExists(fresh), isFalse);
  });

  test(
    'with folders and no record at all (a lost database) nothing is deleted',
    () async {
      final one = await orphan();
      final two = await orphan();

      final result = await sweeper(ahead: const Duration(days: 400)).sweep();

      expect(result.skipped, isTrue);
      expect(result.folders, 0);
      expect(folderExists(one), isTrue);
      expect(folderExists(two), isTrue);
    },
  );

  test('when most folders have no owner, nothing is deleted', () async {
    await kit.add(title: 'Only one', bytes: [1]);
    final lost = [for (var i = 0; i < 5; i++) await orphan()];

    final result = await sweeper(ahead: const Duration(days: 400)).sweep();

    expect(result.skipped, isTrue);
    for (final id in lost) {
      expect(folderExists(id), isTrue);
    }
  });

  test(
    'the library maintenance does the trash and the sweep, and never throws',
    () async {
      final trashed = await kit.add(title: 'Old', bytes: [1]);
      await kit.storage.documents.softDelete(trashed.id);
      final keep = await kit.add(title: 'Keep', bytes: [2]);
      final lost = await orphan();
      await storage().writeAtomic('pages/${keep.id}/original/y.tmp', [1]);

      clockNow = now.add(const Duration(days: 31));
      await kit.storage.maintain(clock: () => clockNow);

      expect(
        storage().exists(trashed.relativePath),
        isFalse,
        reason: '31 days in the trash',
      );
      expect(
        await kit.storage.documents.get(trashed.id, includeDeleted: true),
        isNull,
      );
      expect(folderExists(lost), isFalse);
      expect(storage().exists('pages/${keep.id}/original/y.tmp'), isFalse);
      expect(storage().exists(keep.relativePath), isTrue);
      expect((await kit.storage.documents.list()).map((Document d) => d.id), [
        keep.id,
      ]);

      // A database that cannot be read does not stop the app from opening.
      await kit.storage.close();
      await kit.storage.maintain();
    },
  );
}
