// What the Files screen works from (files_controller.dart): the documents of the
// database, the search, the category, the order, the selection, and the work of
// rename, delete with undo, share and import.
import 'dart:async';

import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_import.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:document_app/features/documents/presentation/files_controller.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/document_test_kit.dart';

DateTime _at(int minute) => DateTime.utc(2026, 12, 7, 10, minute);

void main() {
  late TestLibrary kit;
  late FakePicker picker;
  late FakeSharer sharer;
  late FilesController controller;

  /// Waits until the controller has a list (the database answers on its own
  /// time).
  Future<void> settled() async {
    for (var i = 0; i < 200; i++) {
      if (controller.status != FilesStatus.loading) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    fail('the controller never left loading');
  }

  /// Waits for the list to change after a write.
  Future<void> changed() =>
      Future<void>.delayed(const Duration(milliseconds: 40));

  setUp(() async {
    kit = await TestLibrary.open();
    picker = FakePicker();
    sharer = FakeSharer();
    controller = FilesController(
      library: kit.library,
      picker: picker,
      sharer: sharer,
    );
  });

  tearDown(() async {
    controller.dispose();
    await kit.storage.close();
    await kit.dispose();
  });

  group('the library', () {
    test(
      'is loading until the storage is open, then ready and empty',
      () async {
        final opening = Completer<TestLibrary>();
        final library = DocumentLibrary(
          () async => (await opening.future).storage,
        );
        final waiting = FilesController(library: library);
        addTearDown(waiting.dispose);
        expect(waiting.status, FilesStatus.loading);

        final other = await TestLibrary.open();
        addTearDown(() async {
          await other.storage.close();
          await other.dispose();
        });
        unawaited(library.start());
        opening.complete(other);
        for (var i = 0; i < 100 && waiting.status == FilesStatus.loading; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        expect(waiting.status, FilesStatus.ready);
        expect(waiting.isLibraryEmpty, isTrue);
        expect(waiting.visible, isEmpty);
      },
    );

    test('a library that cannot open is failed, and retry opens it', () async {
      var attempts = 0;
      final good = await TestLibrary.open();
      addTearDown(() async {
        await good.storage.close();
        await good.dispose();
      });
      final library = DocumentLibrary(() async {
        attempts++;
        if (attempts == 1) throw StateError('no disk');
        return good.storage;
      });
      final failing = FilesController(library: library);
      addTearDown(failing.dispose);
      await library.start();
      expect(failing.status, FilesStatus.failed);

      await failing.retry();
      for (var i = 0; i < 100 && failing.status != FilesStatus.ready; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(failing.status, FilesStatus.ready);
      expect(attempts, 2);
    });

    test('shows what is in the database, and follows it', () async {
      await settled();
      expect(controller.visible, isEmpty);
      final a = await kit.add(title: 'First');
      await changed();
      expect(controller.visible.map((d) => d.id), [a.id]);
      final b = await kit.add(title: 'Second', updatedAt: _at(5));
      await changed();
      expect(controller.visible.map((d) => d.id), [b.id, a.id]);
    });

    test('does not list what is in the trash', () async {
      final a = await kit.add(title: 'Keep');
      final b = await kit.add(title: 'Gone');
      await settled();
      await kit.storage.documents.softDelete(b.id);
      await changed();
      expect(controller.visible.map((d) => d.id), [a.id]);
    });
  });

  group('search in the text of the pages', () {
    test(
      'the piece shown is of the corrected text, with the word marked',
      () async {
        final doc = await kit.add(title: 'Lease', updatedAt: _at(1));
        await kit.storage.ocrText.replaceDocument(doc.id, [
          OcrPage(
            documentId: doc.id,
            pageNumber: 1,
            language: 'eng',
            text: 'The rnonthly rent is due',
            confidence: 60,
          ),
        ]);
        await kit.storage.ocrText.saveEditedText(
          doc.id,
          1,
          'The monthly rent is due',
        );
        await settled();
        controller.setQuery('monthly');
        await changed();
        expect(controller.visible.map((d) => d.id), [doc.id]);
        final match = controller.contentMatchOf(doc.id)!;
        expect(match.snippet, contains('The monthly rent'));
        expect(match.highlights, hasLength(1));
        final mark = match.highlights.single;
        expect(match.snippet.substring(mark.start, mark.end), 'monthly');
      },
    );
  });

  group('search by name', () {
    setUp(() async {
      await kit.add(title: 'Rental agreement', updatedAt: _at(1));
      await kit.add(title: 'Kira sözleşmesi', updatedAt: _at(2));
      await kit.add(title: 'فاتورة Atlas Market', updatedAt: _at(3));
      await kit.add(
        title: 'Scan 0042',
        originalFileName: 'IMG_Invoice.pdf',
        updatedAt: _at(4),
      );
      await settled();
    });

    List<String> titles() => controller.visible.map((d) => d.title).toList();

    test('finds by a part of the title, in any case', () {
      controller.setQuery('RENT');
      expect(titles(), ['Rental agreement']);
    });

    test('finds Turkish names typed without the special letters', () {
      controller.setQuery('sozlesme');
      expect(titles(), ['Kira sözleşmesi']);
    });

    test('finds Arabic and Latin words of one name', () {
      controller.setQuery('atlas فاتورة');
      expect(titles(), ['فاتورة Atlas Market']);
    });

    test('also finds by the name the file had when it came in', () {
      controller.setQuery('invoice');
      expect(titles(), ['Scan 0042']);
    });

    test(
      'a query that matches nothing leaves the list empty, not the library',
      () {
        controller.setQuery('zzz');
        expect(controller.visible, isEmpty);
        expect(controller.isLibraryEmpty, isFalse);
        expect(controller.isFiltering, isTrue);
      },
    );

    test('clearing the query brings everything back', () {
      controller.setQuery('rent');
      controller.setQuery('');
      expect(controller.visible, hasLength(4));
      expect(controller.isFiltering, isFalse);
    });
  });

  group('category', () {
    setUp(() async {
      await kit.add(title: 'a', kind: DocumentKind.pdf, updatedAt: _at(1));
      await kit.add(
        title: 'b',
        kind: DocumentKind.word,
        extension: 'docx',
        updatedAt: _at(2),
      );
      await kit.add(
        title: 'c',
        kind: DocumentKind.word,
        extension: 'odt',
        updatedAt: _at(3),
      );
      await kit.add(
        title: 'd',
        kind: DocumentKind.spreadsheet,
        extension: 'csv',
        updatedAt: _at(4),
      );
      await settled();
    });

    test('lists only the categories that have documents, in order', () {
      expect(controller.availableKinds, [
        DocumentKind.pdf,
        DocumentKind.word,
        DocumentKind.spreadsheet,
      ]);
    });

    test('shows only one category', () {
      controller.setKind(DocumentKind.word);
      expect(controller.visible.map((d) => d.title), ['c', 'b']);
      controller.setKind(null);
      expect(controller.visible, hasLength(4));
    });

    test('works together with the search', () {
      controller.setKind(DocumentKind.word);
      controller.setQuery('b');
      expect(controller.visible.map((d) => d.title), ['b']);
    });

    test('clearFilters resets both', () {
      controller.setKind(DocumentKind.pdf);
      controller.setQuery('zzz');
      controller.clearFilters();
      expect(controller.kind, isNull);
      expect(controller.query, '');
      expect(controller.visible, hasLength(4));
    });

    test(
      'a category that lost its last document leaves the list empty',
      () async {
        controller.setKind(DocumentKind.spreadsheet);
        final d = controller.visible.single;
        await kit.storage.documents.softDelete(d.id);
        await changed();
        expect(controller.visible, isEmpty);
        expect(
          controller.availableKinds,
          isNot(contains(DocumentKind.spreadsheet)),
        );
        expect(controller.kind, DocumentKind.spreadsheet);
      },
    );
  });

  group('order', () {
    setUp(() async {
      await kit.add(title: 'banana', sizeBytes: 500, updatedAt: _at(1));
      await kit.add(title: 'Apple', sizeBytes: 9000, updatedAt: _at(5));
      await kit.add(title: 'cherry', sizeBytes: 100, updatedAt: _at(9));
      await settled();
    });

    List<String> titles() => controller.visible.map((d) => d.title).toList();

    test('newest first by default', () {
      expect(controller.sort, FilesSort.newest);
      expect(titles(), ['cherry', 'Apple', 'banana']);
    });

    test('every order', () {
      final expected = {
        FilesSort.newest: ['cherry', 'Apple', 'banana'],
        FilesSort.oldest: ['banana', 'Apple', 'cherry'],
        FilesSort.nameAscending: ['Apple', 'banana', 'cherry'],
        FilesSort.nameDescending: ['cherry', 'banana', 'Apple'],
        FilesSort.largest: ['Apple', 'banana', 'cherry'],
        FilesSort.smallest: ['cherry', 'banana', 'Apple'],
      };
      for (final entry in expected.entries) {
        controller.setSort(entry.key);
        expect(titles(), entry.value, reason: entry.key.name);
      }
    });

    test('the order holds when the search narrows the list', () {
      controller.setSort(FilesSort.nameDescending);
      controller.setQuery('an');
      expect(titles(), ['banana']);
    });

    test('a rename moves the document to the top of the newest list', () async {
      final banana = controller.visible.last;
      await controller.rename(banana.id, 'banana split');
      await changed();
      expect(titles().first, 'banana split');
    });
  });

  group('selection', () {
    late List<Document> docs;

    setUp(() async {
      docs = [
        await kit.add(title: 'a', updatedAt: _at(1)),
        await kit.add(title: 'b', updatedAt: _at(2)),
        await kit.add(title: 'c', updatedAt: _at(3)),
      ];
      await settled();
    });

    test('starts empty; a toggle selects and unselects', () {
      expect(controller.selecting, isFalse);
      controller.toggleSelection(docs[0].id);
      expect(controller.selecting, isTrue);
      expect(controller.selectedCount, 1);
      expect(controller.isSelected(docs[0].id), isTrue);
      controller.toggleSelection(docs[0].id);
      expect(controller.selecting, isFalse);
    });

    test('select all takes what is visible only', () {
      controller.setQuery('b');
      controller.selectAllVisible();
      expect(controller.selectedDocuments.map((d) => d.title), ['b']);
      expect(controller.allVisibleSelected, isTrue);
      controller.setQuery('');
      expect(controller.allVisibleSelected, isFalse);
    });

    test('clear leaves selecting', () {
      controller.selectAllVisible();
      expect(controller.selectedCount, 3);
      controller.clearSelection();
      expect(controller.selecting, isFalse);
    });

    test('selected documents come in the order of the list', () {
      controller.toggleSelection(docs[0].id);
      controller.toggleSelection(docs[2].id);
      expect(controller.selectedDocuments.map((d) => d.title), ['c', 'a']);
    });

    test('a document that disappears is dropped from the selection', () async {
      controller.toggleSelection(docs[1].id);
      await kit.storage.documents.softDelete(docs[1].id);
      await changed();
      expect(controller.selecting, isFalse);
    });
  });

  group('rename', () {
    test('changes the title in the database', () async {
      final d = await kit.add(title: 'Old name');
      await settled();
      final renamed = await controller.rename(d.id, '  New name ');
      expect(renamed.title, 'New name');
      await changed();
      expect(controller.visible.single.title, 'New name');
      expect((await kit.storage.documents.get(d.id))!.title, 'New name');
    });

    test('refuses a blank or a too long name and keeps the old one', () async {
      final d = await kit.add(title: 'Keep me');
      await settled();
      await expectLater(
        controller.rename(d.id, '   '),
        throwsA(isA<InvalidDocumentTitleException>()),
      );
      await expectLater(
        controller.rename(d.id, 'x' * 201),
        throwsA(isA<InvalidDocumentTitleException>()),
      );
      expect((await kit.storage.documents.get(d.id))!.title, 'Keep me');
    });
  });

  group('delete and undo', () {
    test(
      'delete puts the documents in the trash and gives them back for undo',
      () async {
        final a = await kit.add(title: 'a', updatedAt: _at(1));
        final b = await kit.add(title: 'b', updatedAt: _at(2));
        final c = await kit.add(title: 'c', updatedAt: _at(3));
        await settled();
        controller.toggleSelection(a.id);
        controller.toggleSelection(b.id);

        final deleted = await controller.delete([a.id, b.id]);
        expect(deleted.map((d) => d.id), [a.id, b.id]);
        expect(
          controller.selecting,
          isFalse,
          reason: 'the selection is cleared',
        );
        await changed();
        expect(controller.visible.map((d) => d.id), [c.id]);
        expect((await kit.storage.documents.listDeleted()).length, 2);

        await controller.restore(deleted);
        await changed();
        expect(controller.visible.map((d) => d.id), [c.id, b.id, a.id]);
        expect(await kit.storage.documents.listDeleted(), isEmpty);
      },
    );

    test('the bytes of a deleted document stay on the disk', () async {
      final d = await kit.add(title: 'with a file', bytes: [1, 2, 3]);
      await settled();
      await controller.delete([d.id]);
      expect(kit.storage.storage.exists(d.relativePath), isTrue);
    });

    test('an id that is already gone is skipped, not an error', () async {
      final a = await kit.add(title: 'a');
      await settled();
      await kit.storage.documents.softDelete(a.id);
      expect(await controller.delete([a.id]), isEmpty);
    });
  });

  group('share', () {
    test('asks the sharer for exactly the documents', () async {
      final a = await kit.add(title: 'a');
      final b = await kit.add(title: 'b');
      await settled();
      await controller.share([a, b]);
      expect(sharer.shared.single.map((d) => d.id), [a.id, b.id]);
    });

    test('a share that fails throws, for the screen to say so', () async {
      final a = await kit.add(title: 'a');
      await settled();
      sharer.failWith = const DocumentShareException('no room');
      await expectLater(
        controller.share([a]),
        throwsA(isA<DocumentShareException>()),
      );
    });
  });

  group('import', () {
    test('brings in what the picker offers and the list follows', () async {
      await settled();
      picker.sources = [
        MemoryImportSource('Report.pdf', pdfBytes()),
        MemoryImportSource('photo.png', pngBytes()),
        MemoryImportSource('notes.xyz', 'x'.codeUnits),
      ];
      final progress = <ImportProgress?>[];
      controller.addListener(() => progress.add(controller.importProgress));

      final report = await controller.importDocuments();
      expect(report, isNotNull);
      expect(report!.imported, hasLength(2));
      expect(report.failures.single.reason, ImportFailure.unsupportedType);
      expect(picker.opened, 1);
      expect(picker.released, 1, reason: 'the picker is told it is over');
      expect(controller.importing, isFalse);
      expect(progress.whereType<ImportProgress>().isNotEmpty, isTrue);
      expect(progress.last, isNull);

      await changed();
      expect(controller.visible.map((d) => d.title).toSet(), {
        'Report',
        'photo',
      });
      expect(controller.availableKinds, [DocumentKind.pdf, DocumentKind.image]);
    });

    test('the same file again is reported, not added', () async {
      await settled();
      picker.sources = [MemoryImportSource('a.pdf', pdfBytes())];
      await controller.importDocuments();
      picker.sources = [MemoryImportSource('b.pdf', pdfBytes())];
      final report = await controller.importDocuments();
      expect(report!.duplicates, hasLength(1));
      await changed();
      expect(controller.visible, hasLength(1));
    });

    test('a picker closed with no choice is nothing', () async {
      await settled();
      picker.sources = const [];
      expect(await controller.importDocuments(), isNull);
      expect(controller.importing, isFalse);
      expect(picker.released, 1);
    });

    test('a second import while one runs does not start', () async {
      await settled();
      picker.sources = [MemoryImportSource('a.pdf', pdfBytes())];
      final first = controller.importDocuments();
      expect(controller.importing, isTrue);
      expect(await controller.importDocuments(), isNull);
      await first;
      expect(picker.opened, 1);
    });
  });

  group('pictures', () {
    test(
      'an image has a file for its picture, other documents do not',
      () async {
        final image = await kit.add(
          title: 'pic',
          kind: DocumentKind.image,
          extension: 'png',
          bytes: pngBytes(),
        );
        final pdf = await kit.add(title: 'doc', bytes: pdfBytes());
        await settled();
        expect(controller.fileOf(image)!.existsSync(), isTrue);
        expect(controller.fileOf(pdf), isNull);
      },
    );
  });
}
