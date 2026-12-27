// The state of the PDF viewer (P8-T3, features/pdf_viewer/presentation/
// pdf_viewer_controller.dart): opening, the password question, the page in
// view, what is recorded about the document, and the promise that the file is
// only read. A fake opener stands in for PDFium; the library and the file are
// real.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:document_app/features/pdf_viewer/presentation/pdf_viewer_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/document_test_kit.dart';
import '../support/fake_pdf_viewer.dart';
import '../support/sha256.dart';

void main() {
  late TestLibrary lib;
  late DocumentStorage storage;
  late Document document;
  late File file;
  late Uint8List bytes;
  late FakePdfOpener opener;
  late PdfViewerController controller;

  setUp(() async {
    lib = await TestLibrary.open();
    storage = lib.storage;
    bytes = Uint8List.fromList(List.generate(2000, (i) => i % 251));
    document = await lib.add(title: 'Contract', bytes: bytes);
    file = storage.storage.resolve(document.relativePath);
    opener = FakePdfOpener(pages: 12);
    controller = PdfViewerController(
      document: document,
      file: file,
      opener: opener,
      documents: storage.documents,
    );
  });

  tearDown(() async {
    controller.dispose();
    await lib.dispose();
  });

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 50));

  group('opening', () {
    test('goes from opening to ready with the page count; the file is the one given', () async {
      final phases = <PdfViewerPhase>[];
      controller.addListener(() => phases.add(controller.phase));
      expect(controller.phase, PdfViewerPhase.opening);
      await controller.open();
      expect(controller.phase, PdfViewerPhase.ready);
      expect(controller.pageCount, 12);
      expect(controller.page, 1);
      expect(opener.calls.single, (file.path, null));
      expect(
        phases,
        containsAllInOrder([PdfViewerPhase.opening, PdfViewerPhase.ready]),
      );
    });

    test('opening is recorded, with the page count the document did not have, and the file is untouched', () async {
      final sha = sha256Hex(file.readAsBytesSync());
      final stat = file.statSync();
      expect(document.pageCount, isNull);
      await controller.open();
      await settle();
      final recorded = (await storage.documents.get(document.id))!;
      expect(recorded.lastOpenedAt, isNotNull);
      expect(recorded.pageCount, 12);
      expect(recorded.title, 'Contract');
      // The bytes, the size and the time of the PDF are what they were.
      expect(sha256Hex(file.readAsBytesSync()), sha);
      expect(file.statSync().size, stat.size);
      expect(file.statSync().modified, stat.modified);
    });

    test('a page count that is already right is not written again', () async {
      final known = await storage.documents.update(
        document.copyWith(pageCount: 12),
      );
      final again = PdfViewerController(
        document: known,
        file: file,
        opener: opener,
        documents: storage.documents,
      );
      addTearDown(again.dispose);
      await again.open();
      await settle();
      final recorded = (await storage.documents.get(document.id))!;
      expect(recorded.pageCount, 12);
      expect(recorded.lastOpenedAt, isNotNull);
    });

    test('a failure to record never stops the reading', () async {
      final orphan = PdfViewerController(
        document: document.copyWith(),
        file: file,
        opener: opener,
        documents: storage.documents,
      );
      addTearDown(orphan.dispose);
      await storage.documents.softDelete(document.id);
      await orphan.open();
      await settle();
      expect(orphan.phase, PdfViewerPhase.ready);
    });

    test('with no library nothing is recorded', () async {
      final plain = PdfViewerController(
        document: document,
        file: file,
        opener: opener,
      );
      addTearDown(plain.dispose);
      await plain.open();
      expect(plain.phase, PdfViewerPhase.ready);
      expect((await storage.documents.get(document.id))!.lastOpenedAt, isNull);
    });
  });

  group('a file that cannot be opened', () {
    test('a damaged file and an unreadable one are failures with their reason, and Retry opens again', () async {
      opener.failWith = PdfOpenErrorCode.damaged;
      await controller.open();
      expect(controller.phase, PdfViewerPhase.failed);
      expect(controller.failure, PdfOpenErrorCode.damaged);
      opener.failWith = PdfOpenErrorCode.unreadable;
      await controller.retry();
      expect(controller.failure, PdfOpenErrorCode.unreadable);
      opener.failWith = null;
      await controller.retry();
      expect(controller.phase, PdfViewerPhase.ready);
      expect(controller.failure, isNull);
      expect(opener.calls.length, 3);
    });

    test('an error of any other kind is "damaged"', () async {
      final strange = PdfViewerController(
        document: document,
        file: file,
        opener: _Throws(StateError('boom')),
      );
      addTearDown(strange.dispose);
      await strange.open();
      expect(strange.phase, PdfViewerPhase.failed);
      expect(strange.failure, PdfOpenErrorCode.damaged);
    });

    test('Retry does nothing unless it failed', () async {
      await controller.open();
      await controller.retry();
      expect(opener.calls.length, 1);
    });
  });

  group('the password question', () {
    setUp(() => opener.password = 'open sesame');

    test('a protected file asks; a wrong password asks again with the flag; the right one opens it', () async {
      await controller.open();
      expect(controller.phase, PdfViewerPhase.needsPassword);
      expect(controller.wrongPassword, isFalse);

      await controller.submitPassword('nope');
      expect(controller.phase, PdfViewerPhase.needsPassword);
      expect(controller.wrongPassword, isTrue);

      await controller.submitPassword('open sesame');
      expect(controller.phase, PdfViewerPhase.ready);
      expect(controller.wrongPassword, isFalse);
      expect(controller.pdf!.wasProtected, isTrue);
      expect(opener.calls.map((c) => c.$2), [null, 'nope', 'open sesame']);
    });

    test('a password is sent only while the question is open', () async {
      await controller.open();
      await controller.submitPassword('open sesame');
      final calls = opener.calls.length;
      await controller.submitPassword('again');
      expect(opener.calls.length, calls);
    });

    test('giving up the question is "gave up" and opens nothing', () async {
      await controller.open();
      controller.cancelPassword();
      expect(controller.gaveUp, isTrue);
      expect(opener.opened, isEmpty);
    });

    test('the password is in no record: not in the document, a title, a path or the state', () async {
      await controller.open();
      await controller.submitPassword('open sesame');
      await settle();
      final recorded = (await storage.documents.get(document.id))!;
      final everything =
          '${recorded.title}${recorded.relativePath}${recorded.originalFileName}'
          '${controller.phase}${controller.failure}${controller.pdf}';
      expect(everything.contains('open sesame'), isFalse);
      expect(
        const PdfOpenException(PdfOpenErrorCode.wrongPassword)
            .toString()
            .contains('sesame'),
        isFalse,
      );
    });

    test(
      'a protected file that turns out damaged fails instead of asking again',
      () async {
        await controller.open();
        opener.failWith = PdfOpenErrorCode.damaged;
        await controller.submitPassword('open sesame');
        expect(controller.phase, PdfViewerPhase.failed);
      },
    );
  });

  group('the pages', () {
    test(
      'the page in view follows what the view says, and stays within the pages',
      () async {
        await controller.open();
        final seen = <int>[];
        controller.addListener(() => seen.add(controller.page));
        controller.pageChanged(4);
        controller.pageChanged(4);
        controller.pageChanged(99);
        controller.pageChanged(0);
        expect(seen, [4, 12, 1]);
      },
    );

    test('going to a page tells the view and shows it; a number that is not a page does nothing', () async {
      await controller.open();
      final view = FakeReadingView();
      controller.ready(_Recorder(view.wentTo));
      expect(await controller.goTo(7), isTrue);
      expect(view.wentTo, [7]);
      expect(controller.page, 7);
      expect(await controller.goTo(0), isFalse);
      expect(await controller.goTo(13), isFalse);
      expect(view.wentTo, [7]);
    });
  });

  group('closing', () {
    test(
      'disposing lets the file go; an open that finishes after is let go too',
      () async {
        await controller.open();
        final first = opener.opened.single;
        controller.dispose();
        expect(first.disposed, isTrue);

        final slow = FakePdfOpener()..gate = Completer<void>();
        final late = PdfViewerController(
          document: document,
          file: file,
          opener: slow,
        );
        final opening = late.open();
        late.dispose();
        slow.gate!.complete();
        await opening;
        expect(slow.opened.single.disposed, isTrue);
        // The tearDown disposes the first one again: harmless.
        controller = PdfViewerController(
          document: document,
          file: file,
          opener: opener,
        );
      },
    );

    test('a second open that overtakes an older one wins', () async {
      final gate = Completer<void>();
      final twice = FakePdfOpener(pages: 3)..gate = gate;
      final c = PdfViewerController(
        document: document,
        file: file,
        opener: twice,
      );
      addTearDown(c.dispose);
      final first = c.open();
      twice.failWith = PdfOpenErrorCode.damaged;
      final second = c.open();
      gate.complete();
      await Future.wait([first, second]);
      expect(c.phase, PdfViewerPhase.failed);
    });
  });
}

class _Throws implements PdfOpener {
  _Throws(this.error);

  final Object error;

  @override
  Future<OpenedPdf> open(String path, {String? password}) async => throw error;
}

class _Recorder implements PdfViewControl {
  _Recorder(this.log);

  final List<int> log;

  @override
  Future<void> goToPage(int pageNumber) async => log.add(pageNumber);
}
