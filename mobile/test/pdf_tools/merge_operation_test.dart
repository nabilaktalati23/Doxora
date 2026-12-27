// The merge tool (P8-T4, features/pdf_tools/data/merge_operation.dart) run by the
// real runner on a real library, with a fake opener, assembler and phone:
// resources checked first, protected inputs and the question about an
// unprotected result, saving with the assembler, the check of the page count, and
// nothing left behind by anything that goes wrong.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/merge_operation.dart';
import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/merge_naming.dart';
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
    final dir = Directory.systemTemp.createTempSync('doxora_merge_');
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

  Future<Document> addPdf(String title, {FakeSource? source}) async {
    final document = await lib.add(title: title, bytes: pdf);
    opener.sources[pathOf(document)] = source ?? FakeSource();
    return document;
  }

  PdfMergeOperation merge({String title = 'First - Merged'}) =>
      PdfMergeOperation(
        title: title,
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

  int sizeOf(Document a, Document b) =>
      File(pathOf(a)).lengthSync() + File(pathOf(b)).lengthSync();

  group('a merge that works', () {
    test(
      'keeps one new document with the pages of all, in the order given',
      () async {
        final a = await addPdf('A', source: FakeSource(pages: 2));
        final b = await addPdf('B', source: FakeSource(pages: 5));
        final c = await addPdf('C', source: FakeSource(pages: 1));
        final before = sha256Hex(File(pathOf(b)).readAsBytesSync());

        final result = await runner.run(merge(), [b.id, c.id, a.id]);

        expect(result.documents, hasLength(1));
        final made = result.documents.single;
        expect(made.title, 'First - Merged');
        expect(made.pageCount, 8);
        expect(made.kind, DocumentKind.pdf);
        expect(made.source, DocumentSource.generated);
        expect(
          [for (final p in assembler.lastSources) p.pageCount],
          [5, 1, 2],
          reason: 'the order the person gave',
        );
        expect(sha256Hex(File(pathOf(b)).readAsBytesSync()), before);
        expect(opener.opened.every((p) => p.disposed), isTrue);
        expect(exportsLeft(), isEmpty);
      },
    );

    test('a title already used gets a number', () async {
      final a = await addPdf('A');
      final b = await addPdf('B');
      await runner.run(merge(), [a.id, b.id]);
      final second = await runner.run(merge(), [a.id, b.id]);
      expect(second.documents.single.title, 'First - Merged (2)');
    });

    test('progress ends at one, waits once while encoding, then moves with the bytes', () async {
      final a = await addPdf('A');
      final b = await addPdf('B');
      assembler.writtenSteps = 10;
      final seen = <ToolProgress>[];
      await runner.run(merge(), [a.id, b.id], onProgress: seen.add);
      expect(seen.last.fraction, 1);
      expect(seen.where((p) => p.indeterminate), isNotEmpty);
      final fractions = [for (final p in seen) p.fraction];
      expect([...fractions]..sort(), fractions, reason: 'never goes back');
      expect(
        seen.where((p) => p.stage == ToolStage.working && !p.indeterminate),
        isNotEmpty,
      );
    });

    test('the default title is the first title and " - Merged"', () {
      expect(MergeNaming.defaultTitle('Report'), 'Report - Merged');
      expect(MergeNaming.defaultTitle('  '), 'Document - Merged');
    });

    test('the resources are read for the volume of the library', () async {
      final a = await addPdf('A');
      final b = await addPdf('B');
      await runner.run(merge(), [a.id, b.id]);
      expect(resources.paths, [lib.directory.path]);
    });
  });

  group('how many inputs', () {
    test(
      'two to twenty; one or twenty-one stop before anything is read',
      () async {
        final ids = <String>[];
        for (var i = 0; i < 21; i++) {
          ids.add((await addPdf('D$i')).id);
        }
        expect(
          (await failureOf(runner.run(merge(), ids.take(1).toList()))).code,
          ToolErrorCode.wrongInputCount,
        );
        expect(
          (await failureOf(runner.run(merge(), ids))).code,
          ToolErrorCode.wrongInputCount,
        );
        expect(opener.calls, isEmpty);
        expect(resources.paths, isEmpty);
        final twenty = await runner.run(merge(), ids.take(20).toList());
        expect(twenty.documents, hasLength(1));
        expect(MergeLimits.maxFiles, 20);
      },
    );
  });

  group('the resources are checked first', () {
    test('not enough space: nothing is opened, written or kept', () async {
      final a = await addPdf('A');
      final b = await addPdf('B');
      final sum = sizeOf(a, b);
      resources.freeBytes = MergeLimits.diskNeeded(sum) - 1;
      final before = await documentCount();
      final e = await failureOf(runner.run(merge(), [a.id, b.id]));
      expect(e.code, ToolErrorCode.notEnoughSpace);
      expect(e.needed, MergeLimits.diskNeeded(sum));
      expect(e.available, MergeLimits.diskNeeded(sum) - 1);
      expect(opener.calls, isEmpty);
      expect(assembler.saves, 0);
      await expectNothingKept(before);
    });

    test('exactly what is needed is enough', () async {
      final a = await addPdf('A');
      final b = await addPdf('B');
      final sum = sizeOf(a, b);
      resources
        ..freeBytes = MergeLimits.diskNeeded(sum)
        ..availableMemoryBytes = MergeLimits.memoryNeeded(sum);
      expect((await runner.run(merge(), [a.id, b.id])).documents, hasLength(1));
    });

    test(
      'not enough memory: the headroom is what is above the system threshold',
      () async {
        final a = await addPdf('A');
        final b = await addPdf('B');
        final sum = sizeOf(a, b);
        resources
          ..availableMemoryBytes = MergeLimits.memoryNeeded(sum) + 1000
          ..thresholdBytes = 1001;
        final before = await documentCount();
        final e = await failureOf(runner.run(merge(), [a.id, b.id]));
        expect(e.code, ToolErrorCode.notEnoughMemory);
        expect(e.available, MergeLimits.memoryNeeded(sum) - 1);
        expect(opener.calls, isEmpty);
        await expectNothingKept(before);
      },
    );

    test('memory the system already calls low is no headroom at all', () async {
      final a = await addPdf('A');
      final b = await addPdf('B');
      resources.lowMemory = true;
      final e = await failureOf(runner.run(merge(), [a.id, b.id]));
      expect(e.code, ToolErrorCode.notEnoughMemory);
      expect(e.available, 0);
    });

    test(
      'a phone that cannot say what it has does not start the merge',
      () async {
        final a = await addPdf('A');
        final b = await addPdf('B');
        resources.failWith = StateError('no channel');
        final before = await documentCount();
        final e = await failureOf(runner.run(merge(), [a.id, b.id]));
        expect(e.code, ToolErrorCode.resourcesUnknown);
        expect(opener.calls, isEmpty);
        await expectNothingKept(before);
      },
    );

    test('the numbers: twice the inputs, five percent and the margins', () {
      const mb = 1024 * 1024;
      expect(MergeLimits.diskNeeded(0), 50 * mb);
      expect(MergeLimits.diskNeeded(100 * mb), 210 * mb + 50 * mb);
      expect(MergeLimits.memoryNeeded(100 * mb), 200 * mb + 150 * mb);
    });
  });

  group('protected inputs', () {
    test(
      'the password is asked for that file only, and again if it was wrong',
      () async {
        final a = await addPdf('A');
        final b = await addPdf('B', source: FakeSource(password: 'sesame'));
        final asked = <(String, bool)>[];
        final answers = ['nope', 'sesame'];
        var confirmed = 0;
        final result = await runner.run(
          merge(),
          [a.id, b.id],
          passwordProvider: (input, {required wrong}) async {
            asked.add((input.document.title, wrong));
            return answers.removeAt(0);
          },
          confirm: (kind) async {
            confirmed++;
            expect(kind, ToolConfirmKind.unprotectedResult);
            return true;
          },
        );
        expect(result.documents, hasLength(1));
        expect(asked, [('B', false), ('B', true)]);
        expect(confirmed, 1);
      },
    );

    test('the question about an unprotected result comes after every input is open and before the save', () async {
      final a = await addPdf('A', source: FakeSource(password: 'x'));
      final b = await addPdf('B');
      final order = <String>[];
      await runner.run(
        merge(),
        [a.id, b.id],
        passwordProvider: (input, {required wrong}) async {
          order.add('password');
          return 'x';
        },
        confirm: (kind) async {
          order.add(
            'confirm opened=${opener.opened.length} saves=${assembler.saves}',
          );
          return true;
        },
      );
      expect(order, ['password', 'confirm opened=2 saves=0']);
    });

    test(
      'no is a cancel: nothing is saved or kept and every file is let go',
      () async {
        final a = await addPdf('A', source: FakeSource(password: 'x'));
        final b = await addPdf('B');
        final before = await documentCount();
        await expectLater(
          runner.run(
            merge(),
            [a.id, b.id],
            passwordProvider: (input, {required wrong}) async => 'x',
            confirm: (kind) async => false,
          ),
          throwsA(isA<ToolCancelled>()),
        );
        expect(assembler.saves, 0);
        expect(opener.opened.every((p) => p.disposed), isTrue);
        await expectNothingKept(before);
      },
    );

    test('inputs that are not protected raise no question', () async {
      final a = await addPdf('A');
      final b = await addPdf('B');
      var asked = 0;
      await runner.run(
        merge(),
        [a.id, b.id],
        confirm: (kind) async {
          asked++;
          return true;
        },
      );
      expect(asked, 0);
    });

    test('giving up the password is a cancel and keeps nothing', () async {
      final a = await addPdf('A', source: FakeSource(password: 'x'));
      final b = await addPdf('B');
      final before = await documentCount();
      await expectLater(
        runner.run(merge(), [
          a.id,
          b.id,
        ], passwordProvider: (input, {required wrong}) async => null),
        throwsA(isA<ToolCancelled>()),
      );
      await expectNothingKept(before);
    });

    test('no way to ask is "password required" and the error never holds the password', () async {
      final a = await addPdf('A', source: FakeSource(password: 'topsecret'));
      final b = await addPdf('B');
      final e = await failureOf(runner.run(merge(), [a.id, b.id]));
      expect(e.code, ToolErrorCode.passwordRequired);
      expect(e.toString(), isNot(contains('topsecret')));
      expect(e.inputIndex, 0);
    });
  });

  group('what goes wrong', () {
    test('a damaged input names its place, lets go of the others and keeps nothing', () async {
      final a = await addPdf('A');
      final b = await addPdf(
        'B',
        source: FakeSource(failWith: PdfOpenErrorCode.damaged),
      );
      final c = await addPdf('C');
      final before = await documentCount();
      final e = await failureOf(runner.run(merge(), [a.id, b.id, c.id]));
      expect(e.code, ToolErrorCode.inputUnreadable);
      expect(e.inputIndex, 1);
      expect(opener.opened.every((p) => p.disposed), isTrue);
      expect(assembler.saves, 0);
      await expectNothingKept(before);
    });

    test('a failed save keeps nothing and lets every input go', () async {
      final a = await addPdf('A');
      final b = await addPdf('B');
      assembler.failWith = const ToolException(ToolErrorCode.writeFailed, 'x');
      final before = await documentCount();
      final e = await failureOf(runner.run(merge(), [a.id, b.id]));
      expect(e.code, ToolErrorCode.writeFailed);
      expect(opener.opened.every((p) => p.disposed), isTrue);
      await expectNothingKept(before);
    });

    test('a full disk while writing is "no space"', () async {
      final a = await addPdf('A');
      final b = await addPdf('B');
      assembler.failWith = const FileSystemException(
        'write failed',
        'x',
        OSError('No space left on device', 28),
      );
      final e = await failureOf(runner.run(merge(), [a.id, b.id]));
      expect(e.code, ToolErrorCode.noSpace);
    });

    test(
      'a result with a different number of pages than the inputs is refused',
      () async {
        final a = await addPdf('A', source: FakeSource(pages: 2));
        final b = await addPdf('B', source: FakeSource(pages: 2));
        assembler.reportedPages = 3;
        final before = await documentCount();
        final e = await failureOf(runner.run(merge(), [a.id, b.id]));
        expect(e.code, ToolErrorCode.outputInvalid);
        await expectNothingKept(before);
      },
    );

    test(
      'Cancel during the save stops it and leaves no file and no record',
      () async {
        final a = await addPdf('A');
        final b = await addPdf('B');
        assembler.gate = Completer<void>();
        final cancel = CancelToken();
        final before = await documentCount();
        final run = runner.run(merge(), [a.id, b.id], cancel: cancel);
        while (assembler.saves == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        cancel.cancel();
        assembler.gate!.complete();
        await expectLater(run, throwsA(isA<ToolCancelled>()));
        expect(opener.opened.every((p) => p.disposed), isTrue);
        await expectNothingKept(before);
      },
    );

    test(
      'Cancel while the inputs are being opened stops before the save',
      () async {
        final a = await addPdf('A');
        final b = await addPdf('B');
        final cancel = CancelToken();
        final before = await documentCount();
        final run = runner.run(
          merge(),
          [a.id, b.id],
          cancel: cancel,
          onProgress: (p) {
            if (p.stage == ToolStage.working) cancel.cancel();
          },
        );
        await expectLater(run, throwsA(isA<ToolCancelled>()));
        expect(assembler.saves, 0);
        expect(opener.opened.every((p) => p.disposed), isTrue);
        await expectNothingKept(before);
      },
    );

    test('an input without its file is missing', () async {
      final a = await addPdf('A');
      final b = await addPdf('B');
      File(pathOf(b)).deleteSync();
      final e = await failureOf(runner.run(merge(), [a.id, b.id]));
      expect(e.code, ToolErrorCode.inputMissing);
      expect(e.inputIndex, 1);
    });
  });
}
