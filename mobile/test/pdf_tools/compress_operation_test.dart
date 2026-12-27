// The compress tool (P8-T8, features/pdf_tools/data/compress_operation.dart) run
// by the real runner on a real library, with the fake world of the rotate tests
// and a fake compressor: the level it is given, what the new file is checked
// for, a file that does not get smaller, a protected or signed file, the limits,
// and nothing left behind by anything that goes wrong. The PDFium compressor
// itself is measured on the phone (docs/measurements/p8-t8).
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/compress_operation.dart';
import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/domain/compress_level.dart';
import 'package:document_app/features/pdf_tools/domain/image_compressor.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/document_test_kit.dart';
import '../support/fake_compress.dart';
import '../support/fake_merge.dart';
import '../support/fake_rotate.dart';
import '../support/sha256.dart';

void main() {
  late TestLibrary lib;
  late DocumentStorage storage;
  late Uint8List pdf;
  late Uint8List big; // the same PDF with a lot of room after it: a source
  late PdfToolRunner runner;
  late FakeRotateWorld world;
  late FakeCompressor compressor;
  late FakeResources resources;

  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('doxora_compress_');
    final jpg = File('${dir.path}/a.jpg')
      ..writeAsBytesSync(img.encodeJpg(img.Image(width: 30, height: 40)));
    await const FilePdfEngine().imagesToPdf(
      PdfJob(
        pages: [PdfPageInput(path: jpg.path)],
        outputPath: '${dir.path}/a.pdf',
      ),
    );
    pdf = File('${dir.path}/a.pdf').readAsBytesSync();
    big = Uint8List.fromList([...pdf, ...List.filled(40000, 0x20)]);
    dir.deleteSync(recursive: true);
  });

  setUp(() async {
    lib = await TestLibrary.open();
    storage = lib.storage;
    runner = PdfToolRunner(storage: storage);
    world = FakeRotateWorld(pdf);
    compressor = FakeCompressor();
    resources = FakeResources();
  });

  tearDown(() async {
    await lib.dispose();
  });

  String pathOf(Document d) => storage.storage.resolve(d.relativePath).path;

  Future<Document> addSource(
    String title, {
    FakeRotateFile? file,
    List<int>? bytes,
  }) async {
    final document = await lib.add(
      title: title,
      bytes: bytes ?? big,
      sizeBytes: (bytes ?? big).length,
    );
    world.files[pathOf(document)] = file ?? FakeRotateFile();
    return document;
  }

  PdfCompressOperation compress({
    CompressLevel level = CompressLevel.balanced,
    bool? signed,
    PdfImageCompressor? using,
  }) => PdfCompressOperation(
    title: 'Report - Compressed',
    level: level,
    opener: world,
    assembler: world,
    compressor: using ?? compressor,
    resources: resources,
    resourcePath: lib.directory.path,
    signatures: world,
    signed: signed,
  );

  Future<int> documentCount() async => (await storage.documents.list()).length;

  List<FileSystemEntity> exportsLeft() {
    final dir = Directory('${lib.directory.path}/exports');
    return dir.existsSync() ? dir.listSync(recursive: true) : [];
  }

  Future<ToolException> failureOf(Future<Object?> run) async {
    try {
      await run;
    } on ToolException catch (e) {
      return e;
    }
    fail('no ToolException');
  }

  Future<void> expectNothingKept(int documentsBefore) async {
    expect(await documentCount(), documentsBefore);
    expect(exportsLeft(), isEmpty);
    expect(runner.isBusy, isFalse);
  }

  group('a compression', () {
    test(
      'makes one new document with the same pages, smaller, the original alone',
      () async {
        final source = await addSource('Report');
        final before = sha256Hex(File(pathOf(source)).readAsBytesSync());
        final modified = File(pathOf(source)).statSync().modified;

        final result = await runner.run(compress(), [source.id]);

        final made = result.documents.single;
        expect(made.title, 'Report - Compressed');
        expect(made.pageCount, 12);
        expect(made.source, DocumentSource.generated);
        expect(made.sizeBytes, lessThan(source.sizeBytes));
        expect(compressor.calls, [CompressLevel.balanced]);
        expect(world.documentSaves, 1);
        expect(sha256Hex(File(pathOf(source)).readAsBytesSync()), before);
        expect(File(pathOf(source)).statSync().modified, modified);
        expect(
          world.opened.first.disposed,
          isTrue,
          reason: 'memory given back',
        );
        expect(await documentCount(), 2);
        expect(exportsLeft(), isEmpty);
      },
    );

    test('each level reaches the compressor as it is', () async {
      final source = await addSource('Report');
      for (final level in CompressLevel.values) {
        await runner.run(compress(level: level), [source.id]);
      }
      expect(compressor.calls, CompressLevel.values);
    });

    test('the levels are the agreed ones', () {
      expect(
        [for (final l in CompressLevel.values) (l.name, l.maxDpi, l.quality)],
        [('light', 220, 85), ('balanced', 150, 70), ('strong', 110, 50)],
      );
    });

    test('the bar moves with the pages, then follows the bytes', () async {
      final source = await addSource('Report');
      final seen = <ToolProgress>[];
      await runner.run(compress(), [source.id], onProgress: seen.add);
      final fractions = [for (final p in seen) p.fraction];
      expect([...fractions]..sort(), fractions);
      expect(
        seen.where((p) => !p.indeterminate && p.fraction > 0 && p.fraction < 1),
        isNotEmpty,
      );
      expect(seen.last.fraction, 1);
    });
  });

  group('a file that does not get smaller', () {
    test('no image made smaller: nothing is saved and nothing kept', () async {
      final source = await addSource('Report');
      compressor.report = const CompressReport(
        images: 3,
        replaced: 0,
        skipped: 3,
        failed: 0,
        bytesBefore: 100,
        bytesAfter: 100,
      );
      final e = await failureOf(runner.run(compress(), [source.id]));
      expect(e.code, ToolErrorCode.nothingSmaller);
      expect(world.documentSaves, 0, reason: 'no file was written');
      expect(world.opened.single.disposed, isTrue);
      await expectNothingKept(1);
    });

    test('a result that is not at least 5% smaller is refused', () async {
      // The source is as small as what the fake writes.
      final source = await addSource('Report', bytes: pdf);
      final e = await failureOf(runner.run(compress(), [source.id]));
      expect(e.code, ToolErrorCode.nothingSmaller);
      expect(world.documentSaves, 1);
      await expectNothingKept(1);
    });
  });

  group('the check of the result', () {
    Future<ToolException> refused(void Function() fault) async {
      final source = await addSource('Report');
      fault();
      return failureOf(runner.run(compress(), [source.id]));
    }

    test('a page with another rotation is refused', () async {
      final e = await refused(() => world.wrongTurnOnPage = 4);
      expect(e.code, ToolErrorCode.outputInvalid);
      expect(e.detail, contains('page 5'));
      await expectNothingKept(1);
    });

    test('pages with the text of other pages are refused', () async {
      final e = await refused(() => world.swapFirstTwoInResult = true);
      expect(e.code, ToolErrorCode.outputInvalid);
      await expectNothingKept(1);
    });

    test('bookmarks lost are refused: nothing is dropped silently', () async {
      final e = await refused(() => world.outlineLost = 2);
      expect(e.code, ToolErrorCode.outputInvalid);
      expect(e.detail, contains('bookmarks'));
      await expectNothingKept(1);
    });

    test('another number of pages is refused', () async {
      final e = await refused(() => world.pagesInResult = 11);
      expect(e.code, ToolErrorCode.outputInvalid);
      await expectNothingKept(1);
    });
  });

  group('the limits', () {
    test('a file above the largest the tool takes is refused first', () async {
      final source = await addSource('Huge');
      final file = File(pathOf(source));
      final handle = file.openSync(mode: FileMode.append)
        ..truncateSync(CompressLimits.maxSourceBytes + 1024);
      handle.closeSync();
      final e = await failureOf(runner.run(compress(), [source.id]));
      expect(e.code, ToolErrorCode.tooLarge);
      expect(e.needed, greaterThan(CompressLimits.maxSourceBytes));
      expect(e.available, CompressLimits.maxSourceBytes);
      expect(world.opens, isEmpty);
      await expectNothingKept(1);
    });

    test('not enough free space stops it before anything is opened', () async {
      final source = await addSource('Report');
      resources.freeBytes = 1024;
      final e = await failureOf(runner.run(compress(), [source.id]));
      expect(e.code, ToolErrorCode.notEnoughSpace);
      expect(e.needed, CompressLimits.diskNeeded(big.length));
      expect(world.opens, isEmpty);
      await expectNothingKept(1);
    });

    test('not enough memory stops it too (twice the file and more)', () async {
      final source = await addSource('Report');
      resources.availableMemoryBytes = 1024;
      final e = await failureOf(runner.run(compress(), [source.id]));
      expect(e.code, ToolErrorCode.notEnoughMemory);
      expect(e.needed, CompressLimits.memoryNeeded(big.length));
      expect(
        CompressLimits.memoryNeeded(100),
        100 * 2 + CompressLimits.memoryMarginBytes,
      );
      expect(world.opens, isEmpty);
      await expectNothingKept(1);
    });

    test('the phone could not be asked: it does not start', () async {
      final source = await addSource('Report');
      resources.failWith = StateError('no');
      final e = await failureOf(runner.run(compress(), [source.id]));
      expect(e.code, ToolErrorCode.resourcesUnknown);
      expect(world.opens, isEmpty);
      await expectNothingKept(1);
    });
  });

  group('a signed file', () {
    test('must be agreed to first; yes makes the new file', () async {
      final source = await addSource(
        'Contract',
        file: FakeRotateFile(signed: true),
      );
      final asked = <ToolConfirmKind>[];
      await runner.run(
        compress(),
        [source.id],
        confirm: (kind) async {
          asked.add(kind);
          expect(world.opens, isEmpty, reason: 'asked before the open');
          expect(world.documentSaves, 0, reason: 'asked before the save');
          return true;
        },
      );
      expect(asked, [ToolConfirmKind.signedDocument]);
      expect(world.signatureChecks, [pathOf(source)]);
    });

    test('no is a cancel: nothing is made', () async {
      final source = await addSource(
        'Contract',
        file: FakeRotateFile(signed: true),
      );
      await expectLater(
        runner.run(compress(), [source.id], confirm: (kind) async => false),
        throwsA(isA<ToolCancelled>()),
      );
      expect(world.opens, isEmpty);
      expect(compressor.calls, isEmpty);
      await expectNothingKept(1);
    });
  });

  group('a protected file', () {
    test(
      'is refused before anything is made, and the password is not kept',
      () async {
        final source = await addSource(
          'Secret',
          file: FakeRotateFile(password: 'sesame'),
        );
        var asked = 0;
        final e = await failureOf(
          runner.run(
            compress(),
            [source.id],
            passwordProvider: (input, {required wrong}) async {
              asked++;
              return 'sesame';
            },
          ),
        );
        expect(e.code, ToolErrorCode.unknown);
        expect(e.detail, contains('protected'));
        expect(e.toString(), isNot(contains('sesame')));
        expect(asked, 1);
        expect(compressor.calls, isEmpty, reason: 'no image was touched');
        expect(world.documentSaves, 0);
        expect(world.opened.single.disposed, isTrue);
        await expectNothingKept(1);
      },
    );

    test('without a password it is refused as protected too', () async {
      final source = await addSource(
        'Secret',
        file: FakeRotateFile(password: 'sesame'),
      );
      final e = await failureOf(runner.run(compress(), [source.id]));
      expect(e.code, ToolErrorCode.passwordRequired);
      expect(compressor.calls, isEmpty);
      await expectNothingKept(1);
    });
  });

  group('cancel and failure', () {
    test('Cancel while the images are written keeps nothing', () async {
      final source = await addSource('Report');
      final bytes = File(pathOf(source)).readAsBytesSync();
      compressor.gate = Completer<void>();
      final cancel = CancelToken();
      final run = runner.run(compress(), [source.id], cancel: cancel);
      while (compressor.calls.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      cancel.cancel();
      compressor.gate!.complete();
      await expectLater(run, throwsA(isA<ToolCancelled>()));
      expect(world.opened.single.disposed, isTrue);
      expect(world.documentSaves, 0);
      expect(File(pathOf(source)).readAsBytesSync(), bytes);
      await expectNothingKept(1);
    });

    test('Cancel while the file is written keeps nothing', () async {
      final source = await addSource('Report');
      world.gate = Completer<void>();
      final cancel = CancelToken();
      final run = runner.run(compress(), [source.id], cancel: cancel);
      while (world.documentSaves == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      cancel.cancel();
      world.gate!.complete();
      await expectLater(run, throwsA(isA<ToolCancelled>()));
      expect(world.opened.single.disposed, isTrue);
      await expectNothingKept(1);
    });

    test('a full disk while it writes is "no space"', () async {
      final source = await addSource('Report');
      world.saveFailure = const FileSystemException(
        'write failed',
        'x',
        OSError('No space left on device', 28),
      );
      final e = await failureOf(runner.run(compress(), [source.id]));
      expect(e.code, ToolErrorCode.noSpace);
      await expectNothingKept(1);
    });

    test(
      'a compressor that fails keeps nothing and gives the memory back',
      () async {
        final source = await addSource('Report');
        compressor.failure = const ToolException(ToolErrorCode.unknown, 'x');
        await expectLater(
          runner.run(compress(), [source.id]),
          throwsA(isA<ToolException>()),
        );
        expect(world.opened.single.disposed, isTrue);
        await expectNothingKept(1);
      },
    );

    test('the original is never touched, whatever happens', () async {
      final source = await addSource('Report');
      final bytes = File(pathOf(source)).readAsBytesSync();
      final modified = File(pathOf(source)).statSync().modified;
      world.wrongTurnOnPage = 0;
      await runner.run(compress(), [source.id]).then((_) {}, onError: (_) {});
      expect(File(pathOf(source)).readAsBytesSync(), bytes);
      expect(File(pathOf(source)).statSync().modified, modified);
    });
  });
}
