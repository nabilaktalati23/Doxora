// The session that saves each captured page at once (P6-T5,
// features/scanner/data/storage_scan_session.dart): the original is written to
// the app's storage before the shutter returns, in the order of the shutter, in
// a document that is made with the first page, and appended to later; a failure
// leaves nothing behind.
import 'dart:io';

import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/scanner/data/storage_scan_session.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/page_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/document_test_kit.dart';

void main() {
  late TestLibrary lib;
  late Directory cache;
  late DocumentStorage storage;
  var shots = 0;

  setUp(() async {
    lib = await TestLibrary.open();
    storage = lib.storage;
    cache = Directory.systemTemp.createTempSync('doxora_cache_');
    shots = 0;
  });

  tearDown(() async {
    await lib.dispose();
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  });

  /// A capture as the camera leaves it: a JPEG in the cache, [w] by [h].
  CapturedPhoto shoot({int w = 8, int h = 6, int shade = 100}) {
    final image = img.Image(width: w, height: h);
    img.fill(image, color: img.ColorRgb8(shade, shade, shade));
    final bytes = img.encodeJpg(image);
    final file = File('${cache.path}/shot_${shots++}.jpg')
      ..writeAsBytesSync(bytes);
    return CapturedPhoto(
      path: file.path,
      bytes: bytes.length,
      took: const Duration(milliseconds: 300),
    );
  }

  StorageScanSession session({String? appendTo}) => StorageScanSession(
    openStorage: () async => storage,
    title: (now) => 'Scan ${now.year}',
    appendTo: appendTo,
    clock: () => DateTime(2026, 12, 8, 10, 30),
  );

  test('nothing exists until the first page is taken', () async {
    final s = session();
    expect(s.documentId, isNull);
    expect(s.pageCount, 0);
    expect(s.outcome, isNull);
    expect(await storage.documents.list(), isEmpty);
  });

  test(
    'the first page makes the scanned document and is on the disk at once',
    () async {
      final s = session();
      final photo = shoot(w: 12, h: 8);
      final original = File(photo.path).readAsBytesSync();
      final page = await s.save(photo);

      final document = (await storage.documents.get(s.documentId!))!;
      expect(document.source, DocumentSource.scan);
      expect(document.title, 'Scan 2026');
      expect(document.pageCount, 1);

      expect(page.position, 0);
      expect(page.originalPath, startsWith('pages/${document.id}/original/'));
      expect(page.originalPath, endsWith('.jpg'));
      expect(page.originalSizeBytes, original.length);
      expect(page.originalWidth, 12);
      expect(page.originalHeight, 8);
      expect(
        storage.storage.resolve(page.originalPath).readAsBytesSync(),
        original,
        reason: 'the saved original is the capture, byte for byte',
      );
      expect(s.originalFile(page).existsSync(), isTrue);
      expect(File(photo.path).existsSync(), isFalse, reason: 'cache cleared');
      expect(s.outcome?.pageCount, 1);
      expect(s.outcome?.documentId, document.id);
    },
  );

  test('pages keep the order of the shutter, in one document', () async {
    final s = session();
    final ids = <String>[];
    for (var i = 0; i < 5; i++) {
      ids.add((await s.save(shoot(shade: 20 * i))).id);
    }
    final pages = await storage.pages.pagesOf(s.documentId!);
    expect([for (final p in pages) p.id], ids);
    expect([for (final p in pages) p.position], [0, 1, 2, 3, 4]);
    expect(s.pageCount, 5);
    expect((await storage.documents.get(s.documentId!))!.pageCount, 5);
    expect([for (final p in s.added) p.id], ids);
  });

  test('saves started together are still saved in order', () async {
    final s = session();
    final a = shoot(shade: 10), b = shoot(shade: 60), c = shoot(shade: 120);
    final saved = await Future.wait([s.save(a), s.save(b), s.save(c)]);
    expect([for (final p in saved) p.position], [0, 1, 2]);
    final pages = await storage.pages.pagesOf(s.documentId!);
    expect([for (final p in pages) p.id], [for (final p in saved) p.id]);
  });

  test('after the app is killed, every page taken so far is back', () async {
    final s = session();
    for (var i = 0; i < 3; i++) {
      await s.save(shoot());
    }
    final id = s.documentId!;
    // A new process knows only the storage.
    final again = await storage.pages.pagesOf(id);
    expect(again.length, 3);
    for (final page in again) {
      expect(storage.storage.exists(page.originalPath), isTrue);
    }
  });

  group('append mode', () {
    test(
      'adds to an existing scan, after its pages, and counts them',
      () async {
        final first = session();
        final one = await first.save(shoot(shade: 30));
        final two = await first.save(shoot(shade: 90));
        final before = storage.storage
            .resolve(one.originalPath)
            .readAsBytesSync();

        final more = session(appendTo: first.documentId);
        expect(more.pageCount, 0, reason: 'not read until the first save');
        final three = await more.save(shoot(shade: 150));
        expect(more.documentId, first.documentId);
        expect(more.pageCount, 3);
        expect(more.added.length, 1);
        expect(three.position, 2);
        final pages = await storage.pages.pagesOf(first.documentId!);
        expect([for (final p in pages) p.id], [one.id, two.id, three.id]);
        expect(
          storage.storage.resolve(one.originalPath).readAsBytesSync(),
          before,
          reason: 'the earlier original is never touched',
        );
        expect(more.outcome?.pageCount, 3);
      },
    );

    test(
      'refuses a document that does not exist, and writes nothing',
      () async {
        final ghost = DocumentId.generate();
        final s = session(appendTo: ghost);
        final photo = shoot();
        await expectLater(
          s.save(photo),
          throwsA(isA<PageDocumentNotFoundException>()),
        );
        expect(await storage.documents.list(), isEmpty);
        final folder = Directory('${lib.directory.path}/pages/$ghost');
        expect(folder.existsSync(), isFalse);
      },
    );

    test('refuses a document that is not a scan', () async {
      final imported = await lib.add(title: 'Contract');
      final s = session(appendTo: imported.id);
      await expectLater(
        s.save(shoot()),
        throwsA(isA<PageDocumentNotFoundException>()),
      );
      expect(await storage.pages.pagesOf(imported.id), isEmpty);
    });
  });

  group('when saving fails', () {
    test(
      'a capture that is not there leaves no document and no file',
      () async {
        final s = session();
        const photo = CapturedPhoto(
          path: '/nowhere/missing.jpg',
          bytes: 1,
          took: Duration.zero,
        );
        await expectLater(s.save(photo), throwsA(anything));
        expect(await storage.documents.list(), isEmpty);
        expect(s.pageCount, 0);
        expect(s.added, isEmpty);
        final pagesFolder = Directory('${lib.directory.path}/pages');
        final files = pagesFolder.existsSync()
            ? pagesFolder.listSync(recursive: true).whereType<File>()
            : <File>[];
        expect(files, isEmpty);
      },
    );

    test(
      'the next page after a failure still works and keeps the order',
      () async {
        final s = session();
        const missing = CapturedPhoto(
          path: '/nowhere/missing.jpg',
          bytes: 1,
          took: Duration.zero,
        );
        await expectLater(s.save(missing), throwsA(anything));
        final page = await s.save(shoot());
        expect(page.position, 0);
        expect(s.pageCount, 1);
        final document = (await storage.documents.get(s.documentId!))!;
        expect(document.pageCount, 1);
      },
    );

    test(
      'a page that fails in the middle of a scan does not disturb the others',
      () async {
        final s = session();
        final a = await s.save(shoot());
        await expectLater(
          s.save(
            const CapturedPhoto(
              path: '/nowhere/missing.jpg',
              bytes: 1,
              took: Duration.zero,
            ),
          ),
          throwsA(anything),
        );
        final c = await s.save(shoot());
        final pages = await storage.pages.pagesOf(s.documentId!);
        expect([for (final p in pages) p.id], [a.id, c.id]);
        expect([for (final p in pages) p.position], [0, 1]);
      },
    );
  });

  test(
    'a file that is not a JPEG is still saved, with its size unknown',
    () async {
      final s = session();
      final file = File('${cache.path}/odd.jpg')
        ..writeAsStringSync('not a jpeg');
      final page = await s.save(
        CapturedPhoto(path: file.path, bytes: 10, took: Duration.zero),
      );
      expect(page.originalWidth, isNull);
      expect(page.originalHeight, isNull);
      expect(page.originalSizeBytes, 10);
    },
  );
}
