// The split tool (P8-T5, features/pdf_tools/data/split_operation.dart) run by the
// real runner on a real library, with a fake opener, assembler and phone: the
// parts of ranges and of Every page, the names, the limits, the space guard
// and the question about growth, protected sources, and nothing left behind by
// anything that goes wrong.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/data/split_operation.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/page_ranges.dart';
import 'package:document_app/features/pdf_tools/domain/split_limits.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/document_test_kit.dart';
import '../support/fake_merge.dart';
import '../support/sha256.dart';

void main() {
  late TestLibrary lib;
  late DocumentStorage storage;
  late Uint8List pdf;
  late PdfToolRunner runner;
  late FakeAssembler assembler;
  late FakeResources resources;
  late FakeMergeOpener opener;

  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('doxora_split_');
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
    assembler = FakeAssembler(pdf);
    resources = FakeResources();
    opener = FakeMergeOpener({});
  });

  tearDown(() async {
    await lib.dispose();
  });

  String pathOf(Document d) => storage.storage.resolve(d.relativePath).path;

  Future<Document> addSource(String title, {FakeSource? source}) async {
    final document = await lib.add(title: title, bytes: pdf);
    opener.sources[pathOf(document)] = source ?? FakeSource(pages: 12);
    return document;
  }

  PdfSplitOperation split({
    SplitMode mode = SplitMode.ranges,
    String ranges = '1-3,5,8-12',
    String base = 'Report',
  }) => PdfSplitOperation(
    mode: mode,
    baseName: base,
    ranges: PageRanges.parse(ranges).ranges,
    opener: opener,
    assembler: assembler,
    resources: resources,
    resourcePath: lib.directory.path,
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

  /// A file that is a PDF to the check of the runner, of [size] bytes.
  Uint8List sized(int size) {
    final bytes = Uint8List(size);
    final head = '%PDF-1.4\n'.codeUnits;
    final tail = '\n%%EOF\n'.codeUnits;
    bytes.setRange(0, head.length, head);
    bytes.setRange(size - tail.length, size, tail);
    return bytes;
  }

  group('by ranges', () {
    test('one new document per range, in the order typed, with the names of the record', () async {
      final source = await addSource('Report');
      final before = sha256Hex(File(pathOf(source)).readAsBytesSync());

      final result = await runner.run(split(), [source.id]);

      expect(
        [for (final d in result.documents) d.title],
        ['Report_part_001', 'Report_part_002', 'Report_part_003'],
      );
      expect([for (final d in result.documents) d.pageCount], [3, 1, 5]);
      expect(assembler.savedParts, [
        [1, 2, 3],
        [5],
        [8, 9, 10, 11, 12],
      ]);
      expect(
        result.documents.every((d) => d.source == DocumentSource.generated),
        isTrue,
      );
      expect(sha256Hex(File(pathOf(source)).readAsBytesSync()), before);
      expect(opener.opened.single.disposed, isTrue);
      expect(exportsLeft(), isEmpty);
    });

    test('the first part is the newest, so a list of the newest first shows them in order', () async {
      final source = await addSource('Report');
      final result = await runner.run(split(), [source.id]);
      final times = [for (final d in result.documents) d.createdAt];
      expect(times[0].isAfter(times[1]), isTrue);
      expect(times[1].isAfter(times[2]), isTrue);
      final listed = await storage.documents.list();
      expect(
        listed
            .where((d) => d.title.startsWith('Report_part'))
            .map((d) => d.title)
            .toList(),
        ['Report_part_001', 'Report_part_002', 'Report_part_003'],
      );
    });

    test('a name already used gets a number and nothing is replaced', () async {
      final source = await addSource('Report');
      await runner.run(split(ranges: '1-2'), [source.id]);
      final second = await runner.run(split(ranges: '3-4'), [source.id]);
      expect(second.documents.single.title, 'Report_part_001 (2)');
      expect(
        (await storage.documents.list()).where(
          (d) => d.title == 'Report_part_001',
        ),
        hasLength(1),
      );
    });

    test('a page after the last is refused, with the page count, and nothing is written', () async {
      final source = await addSource('Report', source: FakeSource(pages: 10));
      final before = await documentCount();
      final e = await failureOf(
        runner.run(split(ranges: '1-3,9-12'), [source.id]),
      );
      expect(e.code, ToolErrorCode.pagesOutOfRange);
      expect(e.available, 10);
      expect(assembler.savedParts, isEmpty);
      expect(opener.opened.single.disposed, isTrue);
      await expectNothingKept(before);
    });

    test('progress is determinate, part by part, and ends at one', () async {
      final source = await addSource('Report');
      final seen = <ToolProgress>[];
      await runner.run(split(), [source.id], onProgress: seen.add);
      expect(seen.last.fraction, 1);
      expect(seen.where((p) => p.indeterminate), isEmpty);
      final done = [
        for (final p in seen)
          if (p.stage == ToolStage.working) p.done,
      ];
      expect(done, containsAllInOrder([0, 1, 2, 3]));
      expect(
        seen
            .firstWhere((p) => p.stage == ToolStage.working && p.total > 0)
            .total,
        3,
      );
      final fractions = [for (final p in seen) p.fraction];
      expect([...fractions]..sort(), fractions);
    });
  });

  group('every page', () {
    test(
      'one document per page, called after the page of the original',
      () async {
        final source = await addSource('Report', source: FakeSource(pages: 5));
        final result = await runner.run(split(mode: SplitMode.everyPage), [
          source.id,
        ]);
        expect(
          [for (final d in result.documents) d.title],
          [
            'Report_page_001',
            'Report_page_002',
            'Report_page_003',
            'Report_page_004',
            'Report_page_005',
          ],
        );
        expect(assembler.savedParts, [
          [1],
          [2],
          [3],
          [4],
          [5],
        ]);
        expect(result.documents.every((d) => d.pageCount == 1), isTrue);
      },
    );

    test('two hundred pages are allowed and the guard reads the space only now and then', () async {
      final source = await addSource('Big', source: FakeSource(pages: 200));
      final result = await runner.run(
        split(mode: SplitMode.everyPage, base: 'Big'),
        [source.id],
      );
      expect(result.documents, hasLength(200));
      expect(result.documents.first.title, 'Big_page_001');
      expect(result.documents.last.title, 'Big_page_200');
      // Once before the run, then after outputs 3, 8, 13 ... 198.
      expect(resources.paths.length, 1 + 40);
    });

    test('more than two hundred pages are refused, with the numbers', () async {
      final source = await addSource('Huge', source: FakeSource(pages: 201));
      final before = await documentCount();
      final e = await failureOf(
        runner.run(split(mode: SplitMode.everyPage), [source.id]),
      );
      expect(e.code, ToolErrorCode.tooManyOutputs);
      expect(e.needed, 201);
      expect(e.available, SplitLimits.maxOutputs);
      expect(assembler.savedParts, isEmpty);
      await expectNothingKept(before);
    });

    test('more than two hundred ranges are refused too', () async {
      final source = await addSource('Huge', source: FakeSource(pages: 500));
      final many = [for (var i = 1; i <= 201; i++) i].join(',');
      final e = await failureOf(runner.run(split(ranges: many), [source.id]));
      expect(e.code, ToolErrorCode.tooManyOutputs);
    });
  });

  group('the resources', () {
    test(
      'not enough space or memory, or an unreadable phone: nothing is opened',
      () async {
        final source = await addSource('Report');
        final size = File(pathOf(source)).lengthSync();
        resources.freeBytes = SplitLimits.diskNeeded(size) - 1;
        var e = await failureOf(runner.run(split(), [source.id]));
        expect(e.code, ToolErrorCode.notEnoughSpace);
        expect(e.needed, SplitLimits.diskNeeded(size));
        resources
          ..freeBytes = 1 << 40
          ..availableMemoryBytes = SplitLimits.memoryNeeded(size) - 1;
        e = await failureOf(runner.run(split(), [source.id]));
        expect(e.code, ToolErrorCode.notEnoughMemory);
        resources
          ..availableMemoryBytes = 1 << 40
          ..failWith = StateError('x');
        e = await failureOf(runner.run(split(), [source.id]));
        expect(e.code, ToolErrorCode.resourcesUnknown);
        expect(opener.calls, isEmpty);
        expect(await documentCount(), 1);
        expect(exportsLeft(), isEmpty);
      },
    );

    test('the space runs out while the outputs are made: it stops and keeps nothing', () async {
      final source = await addSource('Report', source: FakeSource(pages: 200));
      // 10 MB each, 200 of them is 2 GB; there are 300 MB of room.
      assembler.partMaker = (i, pages) => sized(10 * 1024 * 1024);
      resources.freeBytes = 300 * 1024 * 1024;
      final before = await documentCount();
      final e = await failureOf(
        runner.run(split(mode: SplitMode.everyPage), [source.id]),
      );
      expect(e.code, ToolErrorCode.notEnoughSpace);
      expect(e.available, 300 * 1024 * 1024);
      expect(e.needed, greaterThan(1500 * 1024 * 1024));
      expect(
        assembler.savedParts.length,
        3,
        reason: 'stopped at the third output',
      );
      expect(opener.opened.single.disposed, isTrue);
      await expectNothingKept(before);
    });

    test('outputs far larger than the source: the person is asked once, no stops the run', () async {
      final source = await addSource('Report', source: FakeSource(pages: 5));
      assembler.partMaker = (i, pages) => sized(25 * 1024 * 1024);
      final asked = <int>[];
      final before = await documentCount();
      await expectLater(
        runner.run(
          split(mode: SplitMode.everyPage),
          [source.id],
          confirmSize: (bytes) async {
            asked.add(bytes);
            return false;
          },
        ),
        throwsA(isA<ToolCancelled>()),
      );
      expect(asked, [125 * 1024 * 1024]);
      expect(
        assembler.savedParts.length,
        1,
        reason: 'asked after the first, a large output',
      );
      await expectNothingKept(before);
    });

    test('yes goes on, and the question is not asked again', () async {
      final source = await addSource('Report', source: FakeSource(pages: 5));
      assembler.partMaker = (i, pages) => sized(25 * 1024 * 1024);
      var asked = 0;
      final result = await runner.run(
        split(mode: SplitMode.everyPage),
        [source.id],
        confirmSize: (bytes) async {
          asked++;
          return true;
        },
      );
      expect(asked, 1);
      expect(result.documents, hasLength(5));
    });

    test(
      'with no way to ask, growth is an error and nothing is kept',
      () async {
        final source = await addSource('Report', source: FakeSource(pages: 5));
        assembler.partMaker = (i, pages) => sized(25 * 1024 * 1024);
        final before = await documentCount();
        final e = await failureOf(
          runner.run(split(mode: SplitMode.everyPage), [source.id]),
        );
        expect(e.code, ToolErrorCode.unknown);
        await expectNothingKept(before);
      },
    );

    test('a phone that cannot be read in the middle stops the run', () async {
      final source = await addSource('Report', source: FakeSource(pages: 10));
      final before = await documentCount();
      var reads = 0;
      final flaky = _FlakyResources(() => ++reads > 1);
      final op = PdfSplitOperation(
        mode: SplitMode.everyPage,
        baseName: 'R',
        opener: opener,
        assembler: assembler,
        resources: flaky,
        resourcePath: lib.directory.path,
      );
      final e = await failureOf(runner.run(op, [source.id]));
      expect(e.code, ToolErrorCode.resourcesUnknown);
      await expectNothingKept(before);
    });
  });

  group('protected sources', () {
    test('the password is asked for, the question about unprotected outputs comes before any output is made', () async {
      final source = await addSource(
        'Secret',
        source: FakeSource(pages: 4, password: 'sesame'),
      );
      final order = <String>[];
      final result = await runner.run(
        split(ranges: '1-2,3-4', base: 'Secret'),
        [source.id],
        passwordProvider: (input, {required wrong}) async {
          order.add('password wrong=$wrong');
          return wrong ? 'sesame' : 'nope';
        },
        confirm: (kind) async {
          order.add(
            'confirm ${kind.name} saved=${assembler.savedParts.length}',
          );
          return true;
        },
      );
      expect(order, [
        'password wrong=false',
        'password wrong=true',
        'confirm unprotectedResult saved=0',
      ]);
      expect(result.documents, hasLength(2));
    });

    test(
      'no to the question is a cancel and nothing is made or kept',
      () async {
        final source = await addSource(
          'Secret',
          source: FakeSource(pages: 4, password: 'x'),
        );
        final before = await documentCount();
        await expectLater(
          runner.run(
            split(ranges: '1-2'),
            [source.id],
            passwordProvider: (input, {required wrong}) async => 'x',
            confirm: (kind) async => false,
          ),
          throwsA(isA<ToolCancelled>()),
        );
        expect(assembler.savedParts, isEmpty);
        expect(opener.opened.single.disposed, isTrue);
        await expectNothingKept(before);
      },
    );

    test('an unprotected source raises no question', () async {
      final source = await addSource('Open');
      var asked = 0;
      await runner.run(
        split(),
        [source.id],
        confirm: (kind) async {
          asked++;
          return true;
        },
      );
      expect(asked, 0);
    });

    test(
      'giving up the password keeps nothing, and the error never holds it',
      () async {
        final source = await addSource(
          'Secret',
          source: FakeSource(pages: 4, password: 'topsecret'),
        );
        final before = await documentCount();
        await expectLater(
          runner.run(split(), [
            source.id,
          ], passwordProvider: (input, {required wrong}) async => null),
          throwsA(isA<ToolCancelled>()),
        );
        await expectNothingKept(before);
        final e = await failureOf(runner.run(split(), [source.id]));
        expect(e.code, ToolErrorCode.passwordRequired);
        expect(e.toString(), isNot(contains('topsecret')));
      },
    );
  });

  group('what goes wrong', () {
    test('a damaged source names the input and keeps nothing', () async {
      final source = await addSource(
        'Broken',
        source: FakeSource(failWith: PdfOpenErrorCode.damaged),
      );
      final before = await documentCount();
      final e = await failureOf(runner.run(split(), [source.id]));
      expect(e.code, ToolErrorCode.inputUnreadable);
      expect(e.inputIndex, 0);
      await expectNothingKept(before);
    });

    test(
      'a part that fails in the middle: none of the others is kept',
      () async {
        final source = await addSource('Report');
        assembler
          ..failOnPart = 2
          ..partFailure = const ToolException(ToolErrorCode.writeFailed, 'x');
        final before = await documentCount();
        final e = await failureOf(runner.run(split(), [source.id]));
        expect(e.code, ToolErrorCode.writeFailed);
        expect(assembler.savedParts.length, 2);
        expect(opener.opened.single.disposed, isTrue);
        await expectNothingKept(before);
      },
    );

    test('a full disk while a part is written is "no space"', () async {
      final source = await addSource('Report');
      assembler
        ..failOnPart = 3
        ..partFailure = const FileSystemException(
          'write failed',
          'x',
          OSError('No space left on device', 28),
        );
      final e = await failureOf(runner.run(split(), [source.id]));
      expect(e.code, ToolErrorCode.noSpace);
      expect(exportsLeft(), isEmpty);
    });

    test(
      'a part with the wrong number of pages is refused and nothing is kept',
      () async {
        final source = await addSource('Report');
        assembler.pageCountForPart[2] = 4;
        final before = await documentCount();
        final e = await failureOf(runner.run(split(), [source.id]));
        expect(e.code, ToolErrorCode.outputInvalid);
        await expectNothingKept(before);
      },
    );

    test(
      'Cancel in the middle: the outputs already made are not kept',
      () async {
        final source = await addSource('Report');
        assembler
          ..gateOnPart = 2
          ..partGate = Completer<void>();
        final cancel = CancelToken();
        final before = await documentCount();
        final run = runner.run(split(), [source.id], cancel: cancel);
        while (assembler.savedParts.length < 2) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        cancel.cancel();
        assembler.partGate!.complete();
        await expectLater(run, throwsA(isA<ToolCancelled>()));
        expect(opener.opened.single.disposed, isTrue);
        await expectNothingKept(before);
      },
    );

    test('the original is never touched, whatever happens', () async {
      final source = await addSource('Report');
      final path = pathOf(source);
      final bytes = File(path).readAsBytesSync();
      final modified = File(path).statSync().modified;
      assembler
        ..failOnPart = 2
        ..partFailure = StateError('x');
      await runner.run(split(), [source.id]).then((_) {}, onError: (_) {});
      expect(File(path).readAsBytesSync(), bytes);
      expect(File(path).statSync().modified, modified);
    });
  });

  group('taking the outputs out and bringing them back', () {
    test('discard moves all of them to the trash at once and restore brings all back', () async {
      final source = await addSource('Report');
      final result = await runner.run(split(), [source.id]);
      expect(await documentCount(), 4);
      await runner.discard(result.documents);
      expect(await documentCount(), 1, reason: 'only the source is listed');
      expect((await storage.documents.listDeleted()).length, 3);
      await runner.restore(result.documents);
      expect(await documentCount(), 4);
      expect((await storage.documents.listDeleted()), isEmpty);
    });
  });
}

class _FlakyResources extends FakeResources {
  _FlakyResources(this.fail);

  final bool Function() fail;

  @override
  Future<ResourceSnapshot> read(String path) async {
    if (fail()) throw StateError('gone');
    return super.read(path);
  }
}
