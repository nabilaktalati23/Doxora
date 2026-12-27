// The reorder tool (P8-T6b, features/pdf_tools/data/reorder_operation.dart) run
// by the real runner on a real library, with the fake world of the rotate tests:
// the new order, what is kept, the check that follows each page to its place,
// signed and protected files, the resource guard, and nothing left behind by
// anything that goes wrong.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/data/reorder_operation.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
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
    final dir = Directory.systemTemp.createTempSync('doxora_reorder_');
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

  /// 1..12 with the first page sent to the end.
  List<int> firstToEnd() => [for (var i = 2; i <= 12; i++) i, 1];

  PdfReorderOperation reorder(
    List<int> order, {
    OpenedPdf? source,
    bool? signed,
  }) => PdfReorderOperation(
    title: 'Report - Reordered',
    order: order,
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

  test('makes one new document with the pages in the new order, the original alone', () async {
    final source = await addSource('Report');
    final before = sha256Hex(File(pathOf(source)).readAsBytesSync());

    final result = await runner.run(reorder(firstToEnd()), [source.id]);

    final made = result.documents.single;
    expect(made.title, 'Report - Reordered');
    expect(made.pageCount, 12);
    expect(world.reorders.single, firstToEnd());
    expect(sha256Hex(File(pathOf(source)).readAsBytesSync()), before);
    expect(await documentCount(), 2);
    expect(exportsLeft(), isEmpty);
  });

  test('the rotation of each page goes with the page', () async {
    final source = await addSource(
      'Report',
      file: FakeRotateFile(turns: [1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2]),
    );
    final result = await runner.run(reorder(firstToEnd()), [source.id]);
    expect(result.documents, hasLength(1));
    final made = world.files.values.last; // the file the save wrote
    expect(made.turns.first, 0);
    expect(made.turns[10], 2, reason: 'page 12 moved to place 11');
    expect(made.turns.last, 1, reason: 'page 1 moved to the end');
  });

  test(
    'an order that moves no page is refused before anything opens',
    () async {
      final source = await addSource('Report');
      final before = await documentCount();
      final e = await failureOf(
        runner.run(reorder([for (var i = 1; i <= 12; i++) i]), [source.id]),
      );
      expect(e.code, ToolErrorCode.unknown);
      expect(world.opens, isEmpty);
      await expectNothingKept(before);
    },
  );

  test('an order for another number of pages says the file changed', () async {
    final source = await addSource('Report');
    final before = await documentCount();
    final e = await failureOf(
      runner.run(reorder([2, 1, 3, 4, 5]), [source.id]),
    );
    expect(e.code, ToolErrorCode.inputChanged);
    expect(world.reorders, isEmpty);
    expect(world.opened.single.disposed, isTrue);
    await expectNothingKept(before);
  });

  group('the check of the result', () {
    Future<ToolException> refused(void Function() fault) async {
      final source = await addSource('Report');
      fault();
      return failureOf(runner.run(reorder(firstToEnd()), [source.id]));
    }

    test('the wrong page in a place is refused, nothing is kept', () async {
      final e = await refused(() => world.swapFirstTwoInResult = true);
      expect(e.code, ToolErrorCode.outputInvalid);
      expect(e.detail, contains('place 1'));
      await expectNothingKept(1);
    });

    test('a result that kept the order of the source (an engine that cannot '
        'move pages in a document) is refused', () async {
      final e = await refused(() => world.keepSourceOrder = true);
      expect(e.code, ToolErrorCode.outputInvalid);
      expect(e.detail, contains('place 1'));
      await expectNothingKept(1);
    });

    test(
      'the order is followed by the text when every page has one size',
      () async {
        final source = await addSource(
          'Report',
          file: FakeRotateFile(
            shapes: List.filled(12, '100x200'),
            texts: [for (var i = 1; i <= 12; i++) 'page $i'],
          ),
        );
        world.keepSourceOrder = true;
        final e = await failureOf(
          runner.run(reorder(firstToEnd()), [source.id]),
        );
        expect(e.code, ToolErrorCode.outputInvalid);
        await expectNothingKept(1);
      },
    );

    test('a different number of pages is refused', () async {
      final e = await refused(() => world.pagesInResult = 11);
      expect(e.code, ToolErrorCode.outputInvalid);
      await expectNothingKept(1);
    });
  });

  group('a signed file', () {
    test('must be agreed to first; yes saves it incrementally', () async {
      final source = await addSource(
        'Contract',
        file: FakeRotateFile(signed: true),
      );
      final asked = <ToolConfirmKind>[];
      await runner.run(
        reorder(firstToEnd()),
        [source.id],
        confirm: (kind) async {
          asked.add(kind);
          expect(world.reorders, isEmpty, reason: 'asked before the save');
          return true;
        },
      );
      expect(asked, [ToolConfirmKind.signedDocument]);
      expect(world.reorders.single, firstToEnd());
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
        final op = reorder(firstToEnd(), source: handed);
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
            reorder(firstToEnd(), source: handed),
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
        expect(world.reorders, isEmpty, reason: 'no new file was started');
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
        final e = await failureOf(
          runner.run(reorder(firstToEnd()), [source.id]),
        );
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
      final e = await failureOf(runner.run(reorder(firstToEnd()), [source.id]));
      expect(e.code, ToolErrorCode.notEnoughSpace);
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
        final run = runner.run(reorder(firstToEnd()), [
          source.id,
        ], cancel: cancel);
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

    test('a failed save keeps nothing and says so', () async {
      final source = await addSource('Report');
      world.saveFailure = const FileSystemException(
        'write failed',
        'x',
        OSError('No space left on device', 28),
      );
      final e = await failureOf(runner.run(reorder(firstToEnd()), [source.id]));
      expect(e.code, ToolErrorCode.noSpace);
      await expectNothingKept(1);
    });
  });
}
