// The export service (P8-T2, features/export/data/document_export_service.dart):
// Save as PDF, Share PDF and image export from the pages of a scan as they are
// now, with progress, cancellation and errors, and the scan, its pages and its
// originals never changed. Real storage, the real final renderer and the real PDF
// engine; the share sheet is a fake that keeps what it was given.
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/image_exception.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/editor/data/storage_final_renderer.dart';
import 'package:document_app/features/editor/domain/final_renderer.dart';
import 'package:document_app/features/export/data/document_export_service.dart';
import 'package:document_app/features/export/domain/export_models.dart';
import 'package:document_app/features/export/domain/export_name.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/document_test_kit.dart';
import '../support/fake_image_decoder.dart';
import '../support/pdf_reader.dart';
import '../support/scan_kit.dart';
import '../support/sha256.dart';
import '../support/synthetic_scene.dart';

/// Keeps what the share sheet is given (the files are deleted after it closes).
class _Sheet implements ShareSheet {
  final List<List<({String name, String mime, Uint8List bytes})>> shared = [];
  Object? failWith;
  void Function()? onShare;

  @override
  Future<void> shareFiles(List<ShareFile> files) async {
    onShare?.call();
    if (failWith != null) throw failWith!;
    shared.add([
      for (final f in files)
        (name: f.name, mime: f.mimeType, bytes: File(f.path).readAsBytesSync()),
    ]);
  }
}

/// A renderer that fails or hands back what it is told.
class _FakeRenderer implements FinalRenderer {
  _FakeRenderer(this.run);

  final Future<List<FinalPage>> Function() run;
  final List<({FinalQuality quality, Set<String>? pageIds, bool bakeTurns})>
  calls = [];

  @override
  Future<List<FinalPage>> renderDocument(
    String documentId, {
    FinalQuality quality = FinalQuality.high,
    Set<String>? pageIds,
    bool bakeTurns = false,
    void Function(RenderProgress progress)? onProgress,
    CancelToken? cancel,
  }) {
    calls.add((quality: quality, pageIds: pageIds, bakeTurns: bakeTurns));
    return run();
  }
}

void main() {
  late TestLibrary lib;
  late DocumentStorage storage;
  late Directory cache;
  late ScanKit kit;
  late _Sheet sheet;
  late DocumentExportService service;
  late Scene scene;

  setUpAll(() {
    scene = makeScene(scenes['easy']!, w: 480, h: 640, seed: 3);
  });

  setUp(() async {
    lib = await TestLibrary.open();
    storage = lib.storage;
    cache = Directory.systemTemp.createTempSync('doxora_export_');
    kit = ScanKit(storage, cache);
    sheet = _Sheet();
  });

  tearDown(() async {
    await lib.dispose();
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  });

  Future<(String, List<ScanPage>)> scan(int count) async {
    final (id, pages) = await kit.scan(count);
    final photos = {
      for (final p in pages)
        storage.storage.resolve(p.originalPath).path: scene.frame,
    };
    service = DocumentExportService(
      storage: storage,
      renderer: StorageFinalRenderer(
        storage: storage,
        processor: DartImageProcessor(decoder: FakeImageDecoder(photos)),
      ),
      shareSheet: sheet,
    );
    return (id, pages);
  }

  Future<void> edit(ScanPage page, PageParameters Function(PageParameters) f) =>
      storage.pages.updateParameters(page.id, f(page.parameters));

  ExportRequest request(
    String id,
    ExportKind kind, {
    String name = 'Fatura',
    ExportQuality quality = ExportQuality.high,
    PdfPaper paper = PdfPaper.fit,
    Set<String>? pageIds,
  }) => ExportRequest(
    documentId: id,
    kind: kind,
    name: name,
    quality: quality,
    paper: paper,
    pageIds: pageIds,
  );

  File pdfFile(String id) => storage.storage.resolve('pages/$id/document.pdf');

  List<FileSystemEntity> exportsLeft() {
    final dir = Directory('${lib.directory.path}/exports');
    return dir.existsSync() ? dir.listSync(recursive: true) : [];
  }

  bool tmpLeft() => lib.directory
      .listSync(recursive: true)
      .any((f) => f.path.endsWith('.tmp'));

  String hashOf(ScanPage p) =>
      sha256Hex(storage.storage.resolve(p.originalPath).readAsBytesSync());

  group('nothing happens by itself', () {
    test(
      'a scan has no PDF and no export until an export is asked for',
      () async {
        final (id, _) = await scan(3);
        final document = (await storage.documents.get(id))!;
        expect(document.isScanWithoutPdf, isTrue);
        expect(pdfFile(id).existsSync(), isFalse);
        expect(exportsLeft(), isEmpty);
      },
    );
  });

  group('Save as PDF', () {
    test('writes the document\'s PDF, records it in Files and names the document; the scan is unchanged', () async {
      final (id, pages) = await scan(4);
      await edit(pages[1], (p) => p.copyWith(quarterTurns: 1));
      final originals = [for (final p in pages) hashOf(p)];
      final settings = [
        for (final p in await storage.pages.pagesOf(id)) p.parameters,
      ];

      final result = await service.export(
        request(id, ExportKind.savePdf, name: 'Fatura İşğüş تقرير'),
      );

      expect(result.kind, ExportKind.savePdf);
      expect(result.pageCount, 4);
      expect(result.name, 'Fatura İşğüş تقرير');
      final bytes = pdfFile(id).readAsBytesSync();
      expect(result.sizeBytes, bytes.length);
      final pdf = readPdf(bytes);
      expect(pdf.pages.length, 4);
      expect(pdf.title, 'Fatura İşğüş تقرير');
      // The turned page is turned by a rotation, the others are as shot.
      expect(pdf.pages[1].rotate, 90);

      final document = (await storage.documents.get(id))!;
      expect(document.isScanWithoutPdf, isFalse);
      expect(document.sizeBytes, bytes.length);
      expect(document.pageCount, 4);
      expect(document.title, 'Fatura İşğüş تقرير');

      // Nothing of the scan changed.
      final after = await storage.pages.pagesOf(id);
      expect([for (final p in after) p.id], [for (final p in pages) p.id]);
      expect([for (final p in after) p.parameters], settings);
      expect([for (final p in pages) hashOf(p)], originals);
      expect(tmpLeft(), isFalse);
      expect(exportsLeft(), isEmpty);
    });

    test('progress runs from the preparing of each page to the writing, and ends at one', () async {
      final (id, _) = await scan(3);
      final seen = <ExportProgress>[];
      await service.export(
        request(id, ExportKind.savePdf),
        onProgress: seen.add,
      );
      expect(seen.first.stage, ExportStage.preparing);
      expect(seen.first.done, 0);
      expect(seen.last.stage, ExportStage.writing);
      expect(seen.last.fraction, closeTo(1, 1e-9));
      expect(seen.last.done, seen.last.total);
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i].fraction, greaterThanOrEqualTo(seen[i - 1].fraction));
      }
      expect(seen.where((p) => p.stage == ExportStage.preparing).length, 4);
    });

    test('the page size is the one chosen (the scenes are wide, so the pages are landscape)', () async {
      final (id, _) = await scan(2);
      for (final (paper, w, h) in [
        (PdfPaper.a4, 841.89, 595.276),
        (PdfPaper.letter, 792.0, 612.0),
      ]) {
        await service.export(request(id, ExportKind.savePdf, paper: paper));
        final page = readPdf(pdfFile(id).readAsBytesSync()).pages[0];
        expect(page.boxWidth, closeTo(w, 0.01), reason: paper.name);
        expect(page.boxHeight, closeTo(h, 0.01), reason: paper.name);
      }
      await service.export(request(id, ExportKind.savePdf));
      final fit = readPdf(pdfFile(id).readAsBytesSync()).pages[0];
      expect(fit.boxWidth / fit.boxHeight, closeTo(40 / 30, 0.001));
    });

    test('a second save replaces the PDF with a complete new one', () async {
      final (id, pages) = await scan(2);
      await service.export(request(id, ExportKind.savePdf));
      final first = pdfFile(id).lengthSync();
      await storage.pages.reorder(id, [pages[1].id, pages[0].id]);
      await service.export(request(id, ExportKind.savePdf, name: 'Yeni'));
      final pdf = readPdf(pdfFile(id).readAsBytesSync());
      expect(pdf.pages.length, 2);
      expect(pdf.title, 'Yeni');
      expect((await storage.documents.get(id))!.title, 'Yeni');
      expect(first, greaterThan(0));
      expect(tmpLeft(), isFalse);
    });
  });

  group('Share PDF', () {
    test('hands the PDF to the share sheet under the name and adds nothing to Files; the name is still applied', () async {
      final (id, _) = await scan(3);
      final result = await service.export(
        request(id, ExportKind.sharePdf, name: 'Rapor'),
      );
      expect(result.kind, ExportKind.sharePdf);
      expect(sheet.shared.length, 1);
      final file = sheet.shared.single.single;
      expect(file.name, 'Rapor.pdf');
      expect(file.mime, 'application/pdf');
      expect(readPdf(file.bytes).pages.length, 3);
      // Nothing was kept: no PDF in the document, no copy in exports/.
      expect(pdfFile(id).existsSync(), isFalse);
      expect(exportsLeft(), isEmpty);
      final document = (await storage.documents.get(id))!;
      expect(document.isScanWithoutPdf, isTrue);
      expect(document.title, 'Rapor');
    });

    test('a share sheet that cannot open fails with "share failed", leaves nothing and does not rename', () async {
      final (id, _) = await scan(2);
      final before = (await storage.documents.get(id))!.title;
      sheet.failWith = StateError('no app');
      await expectLater(
        service.export(request(id, ExportKind.sharePdf, name: 'Rapor')),
        throwsA(
          isA<ExportException>().having(
            (e) => e.code,
            'code',
            ExportErrorCode.shareFailed,
          ),
        ),
      );
      expect(exportsLeft(), isEmpty);
      expect((await storage.documents.get(id))!.title, before);
    });
  });

  group('Export as images', () {
    test('exactly the chosen pages, in order, named by their number in the scan, as JPEG files, and the temporary copies are removed', () async {
      final (id, pages) = await scan(10);
      final chosen = {pages[7].id, pages[1].id, pages[4].id};
      final result = await service.export(
        request(id, ExportKind.images, name: 'Sayfa', pageIds: chosen),
      );
      expect(result.pageCount, 3);
      final files = sheet.shared.single;
      expect(
        [for (final f in files) f.name],
        ['Sayfa-02.jpg', 'Sayfa-05.jpg', 'Sayfa-08.jpg'],
      );
      for (final f in files) {
        expect(f.mime, 'image/jpeg');
        expect(f.bytes.sublist(0, 2), [0xFF, 0xD8]);
      }
      expect(exportsLeft(), isEmpty);
      expect(pdfFile(id).existsSync(), isFalse);
    });

    test('all pages when none are chosen; a page the person turned has the turn in its pixels', () async {
      final (id, pages) = await scan(3);
      await edit(pages[0], (p) => p.copyWith(quarterTurns: 1));
      await service.export(request(id, ExportKind.images));
      final files = sheet.shared.single;
      expect(files.length, 3);
      // The untouched pages are the originals themselves; the turned page is
      // a different, rendered picture.
      expect(sha256Hex(files[1].bytes), hashOf(pages[1]));
      expect(sha256Hex(files[2].bytes), hashOf(pages[2]));
      expect(sha256Hex(files[0].bytes), isNot(hashOf(pages[0])));
    });

    test('choosing no page is an error, not an empty export', () async {
      final (id, _) = await scan(2);
      await expectLater(
        service.export(request(id, ExportKind.images, pageIds: {})),
        throwsA(
          isA<ExportException>().having(
            (e) => e.code,
            'code',
            ExportErrorCode.noPages,
          ),
        ),
      );
      expect(sheet.shared, isEmpty);
    });
  });

  group('stopping and failing', () {
    test('a cancel stops after the page being made, leaves no PDF and no temporary file, and keeps an earlier PDF', () async {
      final (id, _) = await scan(6);
      await service.export(request(id, ExportKind.savePdf, name: 'Eski'));
      final old = sha256Hex(pdfFile(id).readAsBytesSync());
      final token = CancelToken();
      await expectLater(
        service.export(
          request(id, ExportKind.savePdf, name: 'Yeni'),
          cancel: token,
          onProgress: (p) {
            if (p.stage == ExportStage.preparing && p.done == 2) {
              token.cancel();
            }
          },
        ),
        throwsA(isA<ExportCancelled>()),
      );
      expect(sha256Hex(pdfFile(id).readAsBytesSync()), old);
      expect(tmpLeft(), isFalse);
      expect((await storage.documents.get(id))!.title, 'Eski');
    });

    test('a cancel while writing the PDF is also a clean cancel', () async {
      final (id, _) = await scan(3);
      final token = CancelToken();
      await expectLater(
        service.export(
          request(id, ExportKind.sharePdf),
          cancel: token,
          onProgress: (p) {
            if (p.stage == ExportStage.writing && p.done == 1) token.cancel();
          },
        ),
        throwsA(isA<ExportCancelled>()),
      );
      expect(sheet.shared, isEmpty);
      expect(exportsLeft(), isEmpty);
      expect(tmpLeft(), isFalse);
    });

    test('a cancel before an image export copies nothing', () async {
      final (id, _) = await scan(3);
      final token = CancelToken()..cancel();
      await expectLater(
        service.export(request(id, ExportKind.images), cancel: token),
        throwsA(isA<ExportCancelled>()),
      );
      expect(sheet.shared, isEmpty);
      expect(exportsLeft(), isEmpty);
    });

    test('what went wrong is said as a code: no space, a page, a file, anything else', () async {
      final (id, _) = await scan(1);
      Future<ExportErrorCode> codeOf(Object error) async {
        final failing = DocumentExportService(
          storage: storage,
          renderer: _FakeRenderer(() async => throw error),
          shareSheet: sheet,
        );
        try {
          await failing.export(request(id, ExportKind.savePdf));
        } on ExportException catch (e) {
          return e.code;
        }
        fail('no exception');
      }

      expect(
        await codeOf(
          const FileSystemException('write', 'x', OSError('No space', 28)),
        ),
        ExportErrorCode.noSpace,
      );
      expect(
        await codeOf(const FileSystemException('write', 'x', OSError('', 13))),
        ExportErrorCode.writeFailed,
      );
      expect(
        await codeOf(
          const ImageProcessingException(
            ImageErrorCode.unsupportedImage,
            'bad',
          ),
        ),
        ExportErrorCode.pageFailed,
      );
      expect(
        await codeOf(
          const ImageProcessingException(ImageErrorCode.outputFailed, 'disk'),
        ),
        ExportErrorCode.writeFailed,
      );
      expect(
        await codeOf(const PageChangedWhileRendering('p')),
        ExportErrorCode.pageFailed,
      );
      expect(await codeOf(StateError('?')), ExportErrorCode.unknown);
    });

    test('a page whose file is gone fails the export and leaves an earlier PDF alone', () async {
      final (id, _) = await scan(2);
      await service.export(request(id, ExportKind.savePdf));
      final old = sha256Hex(pdfFile(id).readAsBytesSync());
      final missing = DocumentExportService(
        storage: storage,
        renderer: _FakeRenderer(
          () async => [
            FinalPage(
              page: (await storage.pages.pagesOf(id)).first,
              path: 'pages/$id/original/none.jpg',
              imageWidth: 10,
              imageHeight: 10,
              rotation: 0,
              bytes: 1,
              kind: FinalPageKind.rendered,
            ),
          ],
        ),
        shareSheet: sheet,
      );
      await expectLater(
        missing.export(request(id, ExportKind.savePdf, name: 'Baska')),
        throwsA(
          isA<ExportException>().having(
            (e) => e.code,
            'code',
            ExportErrorCode.pageFailed,
          ),
        ),
      );
      expect(sha256Hex(pdfFile(id).readAsBytesSync()), old);
      expect(tmpLeft(), isFalse);
      expect((await storage.documents.get(id))!.title, isNot('Baska'));
    });

    test(
      'a name that cannot be used is a programming error, not an export',
      () async {
        final (id, _) = await scan(1);
        for (final bad in ['', '  ', 'a/b', 'x:y', 'dot.']) {
          await expectLater(
            service.export(request(id, ExportKind.savePdf, name: bad)),
            throwsArgumentError,
            reason: bad,
          );
        }
      },
    );

    test('a scan that is not there', () async {
      await scan(1);
      await expectLater(
        service.export(request('nope', ExportKind.savePdf)),
        throwsA(
          isA<ExportException>().having(
            (e) => e.code,
            'code',
            ExportErrorCode.noPages,
          ),
        ),
      );
    });
  });

  group('what the renderer is asked for', () {
    test('High by default, Standard only when chosen; images bake the turns and take the chosen pages; a PDF is always the whole document', () async {
      final (id, _) = await scan(1);
      final renderer = _FakeRenderer(() async => throw const RenderCancelled());
      final probing = DocumentExportService(
        storage: storage,
        renderer: renderer,
        shareSheet: sheet,
      );
      Future<void> run(ExportRequest r) async {
        try {
          await probing.export(r);
        } on ExportCancelled {
          // The fake stops at once.
        }
      }

      expect(ExportQuality.high.size.longSide, 2339);
      expect(ExportQuality.standard.size.longSide, 1754);
      expect(ExportQuality.high.size.keepOriginals, isTrue);
      expect(ExportQuality.standard.size.keepOriginals, isFalse);
      expect(request(id, ExportKind.savePdf).quality, ExportQuality.high);

      await run(request(id, ExportKind.savePdf));
      await run(
        request(id, ExportKind.sharePdf, quality: ExportQuality.standard),
      );
      await run(request(id, ExportKind.images, pageIds: {'a', 'b'}));
      await run(request(id, ExportKind.savePdf, pageIds: {'a'}));
      final c = renderer.calls;
      expect(c[0].quality, FinalQuality.high);
      expect(c[0].bakeTurns, isFalse);
      expect(c[0].pageIds, isNull);
      expect(c[1].quality, FinalQuality.standard);
      expect(c[2].bakeTurns, isTrue);
      expect(c[2].pageIds, {'a', 'b'});
      expect(c[3].pageIds, isNull, reason: 'a PDF is the whole document');
    });
  });

  group('the name', () {
    test('what can and cannot be used', () {
      expect(ExportName.problemOf(''), ExportNameProblem.empty);
      expect(ExportName.problemOf('   '), ExportNameProblem.empty);
      expect(ExportName.problemOf('a' * 101), ExportNameProblem.tooLong);
      expect(ExportName.problemOf('a' * 100), isNull);
      for (final c in r'\/:*?"<>|'.split('')) {
        expect(
          ExportName.problemOf('a${c}b'),
          ExportNameProblem.badCharacters,
          reason: c,
        );
      }
      expect(ExportName.problemOf('end.'), ExportNameProblem.badCharacters);
      expect(ExportName.problemOf('a\u0007b'), ExportNameProblem.badCharacters);
      for (final good in [
        'Fatura 2026',
        'İşğüşçıÖ',
        'فاتورة الكهرباء',
        ' padded ',
        'dots.inside',
        '😀 smile',
      ]) {
        expect(ExportName.problemOf(good), isNull, reason: good);
      }
    });

    test('a title becomes a name to start from', () {
      expect(
        ExportName.suggest('Scan 2026-12-09 21:14'),
        'Scan 2026-12-09 21.14',
      );
      expect(ExportName.suggest('a/b*c'), 'a_b_c');
      expect(ExportName.suggest('///'), '___');
      expect(ExportName.suggest('   '), 'Document');
      expect(ExportName.suggest('x.'), 'x');
      expect(ExportName.suggest('é' * 150).runes.length, 100);
      expect(ExportName.problemOf(ExportName.suggest('Scan 21:14 ?')), isNull);
    });

    test('the file names', () {
      expect(ExportName.pdfFileName(' Fatura '), 'Fatura.pdf');
      expect(ExportName.imageFileName('Fatura', 3, 9), 'Fatura-03.jpg');
      expect(ExportName.imageFileName('Fatura', 3, 120), 'Fatura-003.jpg');
      expect(ExportName.imageFileName('Fatura', 12, 12), 'Fatura-12.jpg');
    });
  });
}
