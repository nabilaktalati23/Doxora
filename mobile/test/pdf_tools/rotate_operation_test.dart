// The rotate tool (P8-T6, features/pdf_tools/data/rotate_operation.dart) run by
// the real runner on a real library, with a fake world that is the opener, the
// assembler and the signature detector: which pages are turned, what is kept,
// the open document the screen hands over, signed and protected files, the
// resource guard, the check of the result, and nothing left behind by anything
// that goes wrong.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/data/rotate_operation.dart';
import 'package:document_app/features/pdf_tools/domain/rotate_limits.dart';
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
    final dir = Directory.systemTemp.createTempSync('doxora_rotate_');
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

  Future<Document> addSource(
    String title, {
    FakeRotateFile? file,
    int sizeBytes = 2048,
  }) async {
    final document = await lib.add(
      title: title,
      bytes: pdf,
      sizeBytes: sizeBytes,
    );
    world.files[pathOf(document)] = file ?? FakeRotateFile();
    return document;
  }

  List<int> turnsOf({int pages = 12, Map<int, int> some = const {}}) => [
    for (var i = 0; i < pages; i++) some[i] ?? 0,
  ];

  PdfRotateOperation rotate(
    List<int> turns, {
    String title = 'Report - Rotated',
    OpenedPdf? source,
    bool? signed,
  }) => PdfRotateOperation(
    title: title,
    quarterTurns: turns,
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

  group('a rotation', () {
    test('makes one new document with the same pages, turns what was asked and leaves the original alone', () async {
      final source = await addSource('Report');
      final before = sha256Hex(File(pathOf(source)).readAsBytesSync());
      final modified = File(pathOf(source)).statSync().modified;

      final result = await runner.run(
        rotate(turnsOf(some: {0: 1, 4: 3, 11: 2})),
        [source.id],
      );

      final made = result.documents.single;
      expect(made.title, 'Report - Rotated');
      expect(made.pageCount, 12);
      expect(made.source, DocumentSource.generated);
      expect(world.saves.single.$1, turnsOf(some: {0: 1, 4: 3, 11: 2}));
      expect(world.saves.single.$2, isFalse, reason: 'not incremental');
      expect(File(pathOf(source)).readAsBytesSync().length, pdf.length);
      expect(sha256Hex(File(pathOf(source)).readAsBytesSync()), before);
      expect(File(pathOf(source)).statSync().modified, modified);
      expect(await documentCount(), 2);
      expect(exportsLeft(), isEmpty);
    });

    test('a name already used gets a number and nothing is replaced', () async {
      final source = await addSource('Report');
      await runner.run(rotate(turnsOf(some: {0: 1})), [source.id]);
      final second = await runner.run(rotate(turnsOf(some: {1: 1})), [
        source.id,
      ]);
      expect(second.documents.single.title, 'Report - Rotated (2)');
      expect(
        (await storage.documents.list()).where(
          (d) => d.title == 'Report - Rotated',
        ),
        hasLength(1),
      );
    });

    test('the bar waits while it encodes, then follows the bytes', () async {
      final source = await addSource('Report');
      final seen = <ToolProgress>[];
      await runner.run(rotate(turnsOf(some: {0: 1})), [
        source.id,
      ], onProgress: seen.add);
      expect(seen.where((p) => p.indeterminate), isNotEmpty);
      final fractions = [for (final p in seen) p.fraction];
      expect([...fractions]..sort(), fractions);
      expect(seen.last.fraction, 1);
    });

    test('a rotation with no turned page is refused', () async {
      final source = await addSource('Report');
      final before = await documentCount();
      final e = await failureOf(runner.run(rotate(turnsOf()), [source.id]));
      expect(e.code, ToolErrorCode.unknown);
      expect(world.opens, isEmpty);
      await expectNothingKept(before);
    });

    test('turns that are not one for each page say the file changed', () async {
      final source = await addSource('Report');
      final before = await documentCount();
      final e = await failureOf(
        runner.run(rotate(turnsOf(pages: 5, some: {0: 1})), [source.id]),
      );
      expect(e.code, ToolErrorCode.inputChanged);
      expect(world.saves, isEmpty);
      expect(world.opened.single.disposed, isTrue);
      await expectNothingKept(before);
    });
  });

  group('the open document of the screen', () {
    test(
      'is used as it is, the file is not opened again, and it is let go of',
      () async {
        final source = await addSource('Report');
        final handed = await world.open(pathOf(source));
        world.opens.clear();
        await runner.run(rotate(turnsOf(some: {0: 1}), source: handed), [
          source.id,
        ]);
        expect(
          world.opens.where((o) => o.$1 == pathOf(source)),
          isEmpty,
          reason: 'the source is not opened a second time',
        );
        expect((handed as FakeRotateOpened).disposed, isTrue);
      },
    );

    test(
      'a run that is refused before the save gives it back untouched',
      () async {
        final source = await addSource('Report');
        final handed = await world.open(pathOf(source)) as FakeRotateOpened;
        resources.freeBytes = 1024;
        final op = rotate(turnsOf(some: {0: 1}), source: handed);
        await failureOf(runner.run(op, [source.id]));
        expect(op.reclaim(), same(handed));
        expect(handed.disposed, isFalse);
        expect(op.reclaim(), isNull, reason: 'given back once');
      },
    );

    test('a run that used it gives nothing back', () async {
      final source = await addSource('Report');
      final handed = await world.open(pathOf(source));
      final op = rotate(turnsOf(some: {0: 1}), source: handed);
      await runner.run(op, [source.id]);
      expect(op.reclaim(), isNull);
    });

    test('a retry has none to use, so it opens the file again and asks for the password', () async {
      final source = await addSource(
        'Report',
        file: FakeRotateFile(password: 'sesame'),
      );
      final handed = await world.open(pathOf(source), password: 'sesame');
      final op = rotate(turnsOf(some: {0: 1}), source: handed);
      var asked = 0;
      Future<String?> password(ToolInput input, {required bool wrong}) async {
        asked++;
        return 'sesame';
      }

      await runner.run(op, [source.id], passwordProvider: password);
      // The result is opened with the password (1) ...
      expect(asked, 1);
      // ... and a second run (what Retry does) has no document to use.
      final again = await runner.run(op, [
        source.id,
      ], passwordProvider: password);
      expect(again.documents, hasLength(1));
      expect(asked, 3, reason: 'the file once, its result once');
    });
  });

  group('the resources', () {
    test(
      'not enough space or memory, or an unreadable phone: nothing is opened',
      () async {
        final source = await addSource('Report', sizeBytes: 2048);
        final size = File(pathOf(source)).lengthSync();
        resources.freeBytes = RotateLimits.diskNeeded(size) - 1;
        var e = await failureOf(
          runner.run(rotate(turnsOf(some: {0: 1})), [source.id]),
        );
        expect(e.code, ToolErrorCode.notEnoughSpace);
        expect(e.needed, RotateLimits.diskNeeded(size));
        resources
          ..freeBytes = 1 << 40
          ..availableMemoryBytes = RotateLimits.memoryNeeded(size) - 1;
        e = await failureOf(
          runner.run(rotate(turnsOf(some: {0: 1})), [source.id]),
        );
        expect(e.code, ToolErrorCode.notEnoughMemory);
        resources
          ..availableMemoryBytes = 1 << 40
          ..failWith = StateError('x');
        e = await failureOf(
          runner.run(rotate(turnsOf(some: {0: 1})), [source.id]),
        );
        expect(e.code, ToolErrorCode.resourcesUnknown);
        expect(world.opens, isEmpty);
        expect(await documentCount(), 1);
        expect(exportsLeft(), isEmpty);
      },
    );

    test('a signed file needs the space of an output twice as large', () async {
      final source = await addSource(
        'Contract',
        file: FakeRotateFile(signed: true),
      );
      final size = File(pathOf(source)).lengthSync();
      resources.freeBytes = RotateLimits.diskNeeded(size, signed: true) - 1;
      final e = await failureOf(
        runner.run(rotate(turnsOf(some: {0: 1})), [source.id]),
      );
      expect(e.code, ToolErrorCode.notEnoughSpace);
      expect(e.needed, RotateLimits.diskNeeded(size, signed: true));
      expect(
        RotateLimits.diskNeeded(size, signed: true),
        greaterThan(RotateLimits.diskNeeded(size)),
      );
    });
  });

  group('a signed file', () {
    test('the person must agree before anything is opened or saved; yes saves it incrementally', () async {
      final source = await addSource(
        'Contract',
        file: FakeRotateFile(signed: true),
      );
      final asked = <ToolConfirmKind>[];
      await runner.run(
        rotate(turnsOf(some: {0: 1})),
        [source.id],
        confirm: (kind) async {
          asked.add(kind);
          expect(world.saves, isEmpty, reason: 'asked before the save');
          expect(world.opens, isEmpty, reason: 'asked before the open');
          return true;
        },
      );
      expect(asked, [ToolConfirmKind.signedDocument]);
      expect(world.saves.single.$2, isTrue, reason: 'incremental');
      expect(world.signatureChecks, [pathOf(source)]);
    });

    test(
      'no is a cancel: nothing is made and the document stays usable',
      () async {
        final source = await addSource(
          'Contract',
          file: FakeRotateFile(signed: true),
        );
        final handed = await world.open(pathOf(source)) as FakeRotateOpened;
        final before = await documentCount();
        final op = rotate(turnsOf(some: {0: 1}), source: handed);
        await expectLater(
          runner.run(op, [source.id], confirm: (kind) async => false),
          throwsA(isA<ToolCancelled>()),
        );
        expect(world.saves, isEmpty);
        expect(op.reclaim(), same(handed));
        expect(handed.disposed, isFalse);
        await expectNothingKept(before);
      },
    );

    test('with no way to ask, it fails and keeps nothing', () async {
      final source = await addSource(
        'Contract',
        file: FakeRotateFile(signed: true),
      );
      final before = await documentCount();
      final e = await failureOf(
        runner.run(rotate(turnsOf(some: {0: 1})), [source.id]),
      );
      expect(e.code, ToolErrorCode.unknown);
      await expectNothingKept(before);
    });

    test('an unsigned file raises no question', () async {
      final source = await addSource('Report');
      var asked = 0;
      await runner.run(
        rotate(turnsOf(some: {0: 1})),
        [source.id],
        confirm: (kind) async {
          asked++;
          return true;
        },
      );
      expect(asked, 0);
    });

    test('what the screen already knows is not looked for again', () async {
      final source = await addSource(
        'Contract',
        file: FakeRotateFile(signed: true),
      );
      await runner.run(rotate(turnsOf(some: {0: 1}), signed: true), [
        source.id,
      ], confirm: (kind) async => true);
      expect(world.signatureChecks, isEmpty);
    });
  });

  group('a protected file', () {
    test('its result is opened again with the password, asked through the sheet, and the protection is checked', () async {
      final source = await addSource(
        'Secret',
        file: FakeRotateFile(password: 'sesame'),
      );
      final handed = await world.open(pathOf(source), password: 'sesame');
      final order = <String>[];
      final result = await runner.run(
        rotate(turnsOf(some: {2: 1}), source: handed),
        [source.id],
        passwordProvider: (input, {required wrong}) async {
          order.add('password wrong=$wrong');
          return wrong ? 'sesame' : 'nope';
        },
        confirm: (kind) async {
          order.add('confirm ${kind.name}');
          return true;
        },
      );
      expect(order, ['password wrong=false', 'password wrong=true']);
      expect(result.documents, hasLength(1));
      expect(
        world.files.values.where((f) => f.password == 'sesame').length,
        2,
        reason: 'the result is protected like the source',
      );
    });

    test('no "unprotected" question: nothing is removed', () async {
      final source = await addSource(
        'Secret',
        file: FakeRotateFile(password: 'sesame'),
      );
      final handed = await world.open(pathOf(source), password: 'sesame');
      var asked = 0;
      await runner.run(
        rotate(turnsOf(some: {0: 1}), source: handed),
        [source.id],
        passwordProvider: (input, {required wrong}) async => 'sesame',
        confirm: (kind) async {
          asked++;
          return true;
        },
      );
      expect(asked, 0);
    });

    test('giving up the password for the check keeps nothing', () async {
      final source = await addSource(
        'Secret',
        file: FakeRotateFile(password: 'sesame'),
      );
      final handed = await world.open(pathOf(source), password: 'sesame');
      final before = await documentCount();
      await expectLater(
        runner.run(rotate(turnsOf(some: {0: 1}), source: handed), [
          source.id,
        ], passwordProvider: (input, {required wrong}) async => null),
        throwsA(isA<ToolCancelled>()),
      );
      await expectNothingKept(before);
    });

    test('a result that lost the protection is refused', () async {
      final source = await addSource(
        'Secret',
        file: FakeRotateFile(password: 'sesame'),
      );
      final handed = await world.open(pathOf(source), password: 'sesame');
      world.dropProtection = true;
      final before = await documentCount();
      final e = await failureOf(
        runner.run(rotate(turnsOf(some: {0: 1}), source: handed), [
          source.id,
        ], passwordProvider: (input, {required wrong}) async => 'sesame'),
      );
      expect(e.code, ToolErrorCode.outputInvalid);
      expect(e.detail, contains('not protected'));
      await expectNothingKept(before);
    });

    test(
      'opening the file again asks for the password and never keeps it',
      () async {
        final source = await addSource(
          'Secret',
          file: FakeRotateFile(password: 'topsecret'),
        );
        final before = await documentCount();
        final e = await failureOf(
          runner.run(rotate(turnsOf(some: {0: 1})), [source.id]),
        );
        expect(e.code, ToolErrorCode.passwordRequired);
        expect(e.toString(), isNot(contains('topsecret')));
        await expectNothingKept(before);
      },
    );
  });

  group('the check of the result', () {
    Future<ToolException> refused(
      WidgetTester? _,
      void Function() fault, {
      FakeRotateFile? file,
    }) async {
      final source = await addSource('Report', file: file);
      fault();
      return failureOf(runner.run(rotate(turnsOf(some: {3: 1})), [source.id]));
    }

    test(
      'a page with the wrong rotation is refused and nothing is kept',
      () async {
        final before = 1;
        final e = await refused(null, () => world.wrongTurnOnPage = 7);
        expect(e.code, ToolErrorCode.outputInvalid);
        expect(e.detail, contains('page 8'));
        await expectNothingKept(before);
      },
    );

    test('bookmarks lost are refused: nothing is dropped silently', () async {
      final e = await refused(null, () => world.outlineLost = 2);
      expect(e.code, ToolErrorCode.outputInvalid);
      expect(e.detail, contains('bookmarks'));
      await expectNothingKept(1);
    });

    test('a different number of pages is refused', () async {
      final e = await refused(null, () => world.pagesInResult = 11);
      expect(e.code, ToolErrorCode.outputInvalid);
      await expectNothingKept(1);
    });

    test(
      'pages that already have a rotation get the turn added to it',
      () async {
        final source = await addSource(
          'Report',
          file: FakeRotateFile(turns: [1, 2, 3, 0, 1, 1, 0, 0, 0, 0, 0, 2]),
        );
        final result = await runner.run(
          rotate(turnsOf(some: {0: 3, 1: 2, 11: 2})),
          [source.id],
        );
        expect(result.documents, hasLength(1));
        final saved = world.files.entries
            .firstWhere((e) => e.key != pathOf(source))
            .value;
        expect(saved.turns, [0, 0, 3, 0, 1, 1, 0, 0, 0, 0, 0, 0]);
      },
    );

    test(
      'the source is opened with the library password only when asked',
      () async {
        final source = await addSource('Report');
        await runner.run(rotate(turnsOf(some: {0: 1})), [source.id]);
        expect(world.opens.every((o) => o.$2 == null), isTrue);
      },
    );
  });

  group('what goes wrong', () {
    test('a damaged source names the input and keeps nothing', () async {
      final source = await addSource(
        'Broken',
        file: FakeRotateFile(failWith: PdfOpenErrorCode.damaged),
      );
      final before = await documentCount();
      final e = await failureOf(
        runner.run(rotate(turnsOf(some: {0: 1})), [source.id]),
      );
      expect(e.code, ToolErrorCode.inputUnreadable);
      expect(e.inputIndex, 0);
      await expectNothingKept(before);
    });

    test(
      'a save that fails keeps nothing and lets go of the document',
      () async {
        final source = await addSource('Report');
        world.saveFailure = const ToolException(ToolErrorCode.writeFailed, 'x');
        final before = await documentCount();
        final e = await failureOf(
          runner.run(rotate(turnsOf(some: {0: 1})), [source.id]),
        );
        expect(e.code, ToolErrorCode.writeFailed);
        expect(world.opened.single.disposed, isTrue);
        await expectNothingKept(before);
      },
    );

    test('a full disk while it writes is "no space"', () async {
      final source = await addSource('Report');
      world.saveFailure = const FileSystemException(
        'write failed',
        'x',
        OSError('No space left on device', 28),
      );
      final e = await failureOf(
        runner.run(rotate(turnsOf(some: {0: 1})), [source.id]),
      );
      expect(e.code, ToolErrorCode.noSpace);
      expect(exportsLeft(), isEmpty);
    });

    test(
      'Cancel while it saves keeps nothing, and the original is untouched',
      () async {
        final source = await addSource('Report');
        final bytes = File(pathOf(source)).readAsBytesSync();
        world.gate = Completer<void>();
        final cancel = CancelToken();
        final before = await documentCount();
        final run = runner.run(rotate(turnsOf(some: {0: 1})), [
          source.id,
        ], cancel: cancel);
        while (world.saves.isEmpty) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        cancel.cancel();
        world.gate!.complete();
        await expectLater(run, throwsA(isA<ToolCancelled>()));
        expect(world.opened.single.disposed, isTrue);
        expect(File(pathOf(source)).readAsBytesSync(), bytes);
        await expectNothingKept(before);
      },
    );

    test('the original is never touched, whatever happens', () async {
      final source = await addSource('Report');
      final bytes = File(pathOf(source)).readAsBytesSync();
      final modified = File(pathOf(source)).statSync().modified;
      world.wrongTurnOnPage = 0;
      await runner
          .run(rotate(turnsOf(some: {0: 1})), [source.id])
          .then((_) {}, onError: (_) {});
      expect(File(pathOf(source)).readAsBytesSync(), bytes);
      expect(File(pathOf(source)).statSync().modified, modified);
    });
  });
}
