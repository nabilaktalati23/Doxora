// The extract or delete tool (P8-T7, features/pdf_tools/data/extract_operation.dart)
// run by the real runner on a real library, with the fake world of the rotate
// tests: which pages the new file gets, what is checked in the result, signed
// and protected files, the resource guard, and nothing left behind by anything
// that goes wrong.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/extract_operation.dart';
import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/document_test_kit.dart';
import '../support/fake_merge.dart';
import '../support/fake_rotate.dart';
import '../support/sha256.dart';

void main() {
  late TestLibrary lib;
  late DocumentStorage storage;
  late Uint8List pdf;
  late PdfToolRunner runner;
  late FakeRotateWorld world;
  late FakeResources resources;

  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('doxora_extract_');
    final jpg = File('${dir.path}/a.jpg')
      ..writeAsBytesSync(img.encodeJpg(img.Image(width: 30, height: 40)));
    await const FilePdfEngine().imagesToPdf(
      PdfJob(
        pages: [PdfPageInput(path: jpg.path)],
        outputPath: '${dir.path}/a.pdf',
      ),
    );
    pdf = File('${dir.path}/a.pdf').readAsBytesSync();
    dir.deleteSync(recursive: true);
  });

  setUp(() async {
    lib = await TestLibrary.open();
    storage = lib.storage;
    runner = PdfToolRunner(storage: storage);
    world = FakeRotateWorld(pdf);
    resources = FakeResources();
  });

  tearDown(() async {
    await lib.dispose();
  });

  String pathOf(Document d) => storage.storage.resolve(d.relativePath).path;

  Future<Document> addSource(String title, {FakeRotateFile? file}) async {
    final document = await lib.add(title: title, bytes: pdf, sizeBytes: 2048);
    world.files[pathOf(document)] = file ?? FakeRotateFile();
    return document;
  }

  PdfExtractOperation extract(
    List<int> keep, {
    int sourcePages = 12,
    FakeRotateOpened? source,
    bool? signed,
  }) => PdfExtractOperation(
    title: 'Report - Extracted',
    keep: keep,
    sourcePages: sourcePages,
    opener: world,
    assembler: world,
    resources: resources,
    resourcePath: lib.directory.path,
    signatures: world,
    signed: signed,
    source: source,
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

  group('what the new file gets', () {
    test('Extract: one new document with the chosen pages only, the original alone', () async {
      final source = await addSource('Report');
      final before = sha256Hex(File(pathOf(source)).readAsBytesSync());

      final result = await runner.run(extract([2, 5, 6]), [source.id]);

      final made = result.documents.single;
      expect(made.title, 'Report - Extracted');
      expect(made.pageCount, 3);
      expect(world.reorders.single, [2, 5, 6]);
      expect(sha256Hex(File(pathOf(source)).readAsBytesSync()), before);
      final out = world.files.values.last;
      expect(out.texts, ['text of page 2', 'text of page 5', 'text of page 6']);
      expect(await documentCount(), 2);
      expect(exportsLeft(), isEmpty);
    });

    test('Delete: the other pages are what is kept, in their order', () async {
      final source = await addSource('Report');
      final keep = [1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12]; // page 4 deleted
      final result = await runner.run(extract(keep), [source.id]);
      expect(result.documents.single.pageCount, 11);
      expect(world.files.values.last.texts, [
        for (final n in keep) 'text of page $n',
      ]);
    });

    test('the rotation of a kept page goes with it', () async {
      final source = await addSource(
        'Report',
        file: FakeRotateFile(turns: [0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3]),
      );
      await runner.run(extract([2, 12]), [source.id]);
      expect(world.files.values.last.turns, [1, 3]);
    });

    test('the bar waits while it encodes, then follows the bytes', () async {
      final source = await addSource('Report');
      final seen = <ToolProgress>[];
      await runner.run(extract([1, 2]), [source.id], onProgress: seen.add);
      expect(seen.where((p) => p.indeterminate), isNotEmpty);
      expect(seen.last.fraction, 1);
    });
  });

  group('a choice that cannot be made', () {
    for (final entry in {
      'no page': <int>[],
      'every page': [for (var i = 1; i <= 12; i++) i],
      'a page that is not there': [1, 13],
      'a page number of zero': [0, 1],
      'pages not in ascending order': [3, 2],
      'the same page twice': [2, 2],
    }.entries) {
      test('${entry.key} is refused before anything opens', () async {
        final source = await addSource('Report');
        final before = await documentCount();
        final e = await failureOf(
          runner.run(extract(entry.value), [source.id]),
        );
        expect(e.code, ToolErrorCode.unknown);
        expect(world.opens, isEmpty);
        await expectNothingKept(before);
      });
    }

    test(
      'a file that has another number of pages now says it changed',
      () async {
        final source = await addSource('Report');
        final before = await documentCount();
        final e = await failureOf(
          runner.run(extract([1, 2], sourcePages: 5), [source.id]),
        );
        expect(e.code, ToolErrorCode.inputChanged);
        expect(world.reorders, isEmpty);
        expect(world.opened.single.disposed, isTrue);
        await expectNothingKept(before);
      },
    );
  });

  group('the check of the result', () {
    Future<ToolException> refused(void Function() fault) async {
      final source = await addSource('Report');
      fault();
      return failureOf(runner.run(extract([2, 5, 6]), [source.id]));
    }

    test('the wrong page in a place is refused, nothing is kept', () async {
      final e = await refused(() => world.swapFirstTwoInResult = true);
      expect(e.code, ToolErrorCode.outputInvalid);
      expect(e.detail, contains('place 1'));
      await expectNothingKept(1);
    });

    test('a different number of pages is refused', () async {
      final e = await refused(() => world.pagesInResult = 4);
      expect(e.code, ToolErrorCode.outputInvalid);
      expect(e.detail, contains('4 pages'));
      await expectNothingKept(1);
    });

    test('pages of one size are told apart by their text', () async {
      final source = await addSource(
        'Report',
        file: FakeRotateFile(
          shapes: List.filled(12, '100x200'),
          texts: [for (var i = 1; i <= 12; i++) 'page $i'],
        ),
      );
      world.swapFirstTwoInResult = true;
      final e = await failureOf(runner.run(extract([2, 5]), [source.id]));
      expect(e.code, ToolErrorCode.outputInvalid);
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
        extract([1, 2]),
        [source.id],
        confirm: (kind) async {
          asked.add(kind);
          expect(world.reorders, isEmpty, reason: 'asked before the save');
          return true;
        },
      );
      expect(asked, [ToolConfirmKind.signedDocument]);
      expect(world.reorders.single, [1, 2]);
    });

    test(
      'no is a cancel: nothing is made, the open document stays usable',
      () async {
        final source = await addSource(
          'Contract',
          file: FakeRotateFile(signed: true),
        );
        final handed = await world.open(pathOf(source)) as FakeRotateOpened;
        final before = await documentCount();
        final op = extract([1, 2], source: handed);
        await expectLater(
          runner.run(op, [source.id], confirm: (kind) async => false),
          throwsA(isA<ToolCancelled>()),
        );
        expect(world.reorders, isEmpty);
        expect(handed.disposed, isFalse);
        expect(op.reclaim(), same(handed));
        await expectNothingKept(before);
      },
    );
  });

  group('a protected file', () {
    test(
      'is refused before anything is made, and no password is asked',
      () async {
        final source = await addSource(
          'Secret',
          file: FakeRotateFile(password: 'sesame'),
        );
        final handed = await world.open(
          pathOf(source),
          password: 'sesame',
        ) as FakeRotateOpened;
        var asked = 0;
        final e = await failureOf(
          runner.run(
            extract([1, 2], source: handed),
            [source.id],
            passwordProvider: (input, {required wrong}) async {
              asked++;
              return 'sesame';
            },
          ),
        );
        expect(e.code, ToolErrorCode.unknown);
        expect(e.detail, contains('protected'));
        expect(asked, 0);
        expect(world.reorders, isEmpty);
        expect(handed.disposed, isTrue);
        await expectNothingKept(1);
      },
    );

    test(
      'opened by the tool, it is refused too and nothing is saved',
      () async {
        final source = await addSource(
          'Secret',
          file: FakeRotateFile(password: 'sesame'),
        );
        final e = await failureOf(runner.run(extract([1, 2]), [source.id]));
        expect(e.code, ToolErrorCode.passwordRequired);
        expect(world.reorders, isEmpty);
        await expectNothingKept(1);
      },
    );
  });

  group('the resources', () {
    test('not enough free space stops it before anything is opened', () async {
      final source = await addSource('Report');
      resources.freeBytes = 1024;
      final e = await failureOf(runner.run(extract([1, 2]), [source.id]));
      expect(e.code, ToolErrorCode.notEnoughSpace);
      expect(world.opens, isEmpty);
      await expectNothingKept(1);
    });

    test('not enough memory stops it too', () async {
      final source = await addSource('Report');
      resources.availableMemoryBytes = 1024;
      final e = await failureOf(runner.run(extract([1, 2]), [source.id]));
      expect(e.code, ToolErrorCode.notEnoughMemory);
      expect(world.opens, isEmpty);
      await expectNothingKept(1);
    });
  });

  group('cancel and failure', () {
    test(
      'Cancel while it saves keeps nothing, the original is untouched',
      () async {
        final source = await addSource('Report');
        final bytes = File(pathOf(source)).readAsBytesSync();
        world.gate = Completer<void>();
        final cancel = CancelToken();
        final run = runner.run(extract([1, 2]), [source.id], cancel: cancel);
        while (world.reorders.isEmpty) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        cancel.cancel();
        world.gate!.complete();
        await expectLater(run, throwsA(isA<ToolCancelled>()));
        expect(world.opened.single.disposed, isTrue);
        expect(File(pathOf(source)).readAsBytesSync(), bytes);
        await expectNothingKept(1);
      },
    );

    test(
      'a full disk while it writes is "no space" and keeps nothing',
      () async {
        final source = await addSource('Report');
        world.saveFailure = const FileSystemException(
          'write failed',
          'x',
          OSError('No space left on device', 28),
        );
        final e = await failureOf(runner.run(extract([1, 2]), [source.id]));
        expect(e.code, ToolErrorCode.noSpace);
        await expectNothingKept(1);
      },
    );
  });
}
