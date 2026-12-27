// The runner every PDF tool goes through (P8, features/pdf_tools/data/
// pdf_tool_runner.dart): inputs only read, results written to a work folder,
// checked, and kept all or none; progress, cancellation, passwords, errors; and
// no partial file or record left by anything that goes wrong. A fake tool stands
// in for the real ones; the PDFs are real, made by the app's own engine.
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/image/image_exception.dart';
import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/domain/tool_naming.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/document_test_kit.dart';
import '../support/fake_tool.dart';
import '../support/sha256.dart';

void main() {
  late TestLibrary lib;
  late DocumentStorage storage;
  late Directory scratch;
  late Uint8List pdf;
  late PdfToolRunner runner;

  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('doxora_toolpdf_');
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
    scratch = Directory.systemTemp.createTempSync('doxora_toolrun_');
    runner = PdfToolRunner(storage: storage);
  });

  tearDown(() async {
    await lib.dispose();
    if (scratch.existsSync()) scratch.deleteSync(recursive: true);
  });

  Future<Document> addPdf(String title) => lib.add(title: title, bytes: pdf);

  /// A tool that writes [count] valid PDFs called [title].
  FakeTool writes(int count, {String title = 'Result'}) => FakeTool((c) async {
    final outputs = <ToolOutputFile>[];
    for (var i = 0; i < count; i++) {
      c.throwIfCancelled();
      final file = c.newFile('out$i.pdf')..writeAsBytesSync(pdf);
      outputs.add(ToolOutputFile(file: file, title: title, pageCount: 1));
      c.report(i + 1, count);
    }
    return outputs;
  });

  List<String> pagesFolders() {
    final dir = Directory('${lib.directory.path}/pages');
    return dir.existsSync()
        ? [for (final e in dir.listSync()) e.path.split(RegExp(r'[\\/]')).last]
        : [];
  }

  List<FileSystemEntity> exportsLeft() {
    final dir = Directory('${lib.directory.path}/exports');
    return dir.existsSync() ? dir.listSync(recursive: true) : [];
  }

  bool tmpLeft() => lib.directory
      .listSync(recursive: true)
      .any((f) => f.path.endsWith('.tmp'));

  Future<int> documentCount() async => (await storage.documents.list()).length;

  Future<void> expectNothingLeft(
    List<String> foldersBefore,
    int documentsBefore,
  ) async {
    expect(await documentCount(), documentsBefore);
    expect(pagesFolders()..sort(), foldersBefore..sort());
    expect(exportsLeft(), isEmpty);
    expect(tmpLeft(), isFalse);
    expect(runner.isBusy, isFalse);
  }

  Future<ToolErrorCode> codeOf(Future<Object?> run) async {
    try {
      await run;
    } on ToolException catch (e) {
      return e.code;
    }
    fail('no ToolException');
  }

  group('a run that works', () {
    test('keeps the result as a new document of the library; the input is as it was', () async {
      final input = await addPdf('Source');
      final sha = sha256Hex(
        storage.storage.resolve(input.relativePath).readAsBytesSync(),
      );
      final stamp = storage.storage.resolve(input.relativePath).statSync();
      final result = await runner.run(writes(1, title: 'Merged'), [input.id]);

      final made = result.documents.single;
      expect(made.title, 'Merged');
      expect(made.kind, DocumentKind.pdf);
      expect(made.mimeType, 'application/pdf');
      expect(made.source, DocumentSource.generated);
      expect(made.pageCount, 1);
      expect(made.originalFileName, 'Merged.pdf');
      expect(made.relativePath, 'pages/${made.id}/document.pdf');
      final file = storage.storage.resolve(made.relativePath);
      expect(file.readAsBytesSync(), pdf);
      expect(made.sizeBytes, pdf.length);
      expect((await storage.documents.get(made.id))!.title, 'Merged');

      // The input is as it was, byte for byte and in time.
      final file0 = storage.storage.resolve(input.relativePath);
      expect(sha256Hex(file0.readAsBytesSync()), sha);
      expect(file0.statSync().modified, stamp.modified);
      expect((await storage.documents.get(input.id))!.title, 'Source');
      expect(exportsLeft(), isEmpty);
      expect(tmpLeft(), isFalse);
    });

    test('several results are all kept, each its own document, with titles made unique', () async {
      final input = await addPdf('Source');
      await addPdf('Part');
      final result = await runner.run(writes(3, title: 'Part'), [input.id]);
      expect(
        [for (final d in result.documents) d.title],
        ['Part (2)', 'Part (3)', 'Part (4)'],
      );
      expect(result.documents.map((d) => d.id).toSet().length, 3);
      for (final d in result.documents) {
        expect(storage.storage.exists(d.relativePath), isTrue);
      }
      expect(await documentCount(), 5);
    });

    test('a title with characters a file cannot have is made safe', () async {
      final input = await addPdf('Source');
      final result = await runner.run(writes(1, title: 'a/b: c*'), [input.id]);
      expect(result.documents.single.title, 'a_b. c_');
    });

    test('progress runs from preparing to saving and ends at one, never going back', () async {
      final input = await addPdf('Source');
      final seen = <ToolProgress>[];
      await runner.run(writes(4), [input.id], onProgress: seen.add);
      expect(seen.first.stage, ToolStage.preparing);
      expect(seen.last.stage, ToolStage.saving);
      expect(seen.last.fraction, 1);
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i].fraction, greaterThanOrEqualTo(seen[i - 1].fraction));
      }
      expect(
        seen.where((p) => p.stage == ToolStage.working && p.total == 4).length,
        4,
      );
      expect(seen.map((p) => p.stage).toSet(), {
        ToolStage.preparing,
        ToolStage.working,
        ToolStage.checking,
        ToolStage.saving,
      });
    });

    test('a second run may follow the first', () async {
      final input = await addPdf('Source');
      await runner.run(writes(1), [input.id]);
      await runner.run(writes(1), [input.id]);
      expect(await documentCount(), 3);
    });
  });

  group('the inputs', () {
    test('how many and which are checked before the tool starts', () async {
      final a = await addPdf('A');
      final image = await lib.add(
        title: 'Photo',
        kind: DocumentKind.image,
        extension: 'jpg',
        bytes: [1, 2, 3],
      );
      var started = false;
      final tool = FakeTool(
        (c) async {
          started = true;
          return [];
        },
        min: 2,
        max: 3,
      );
      final before = pagesFolders();
      final docs = await documentCount();
      expect(await codeOf(runner.run(tool, [])), ToolErrorCode.wrongInputCount);
      expect(
        await codeOf(runner.run(tool, [a.id])),
        ToolErrorCode.wrongInputCount,
      );
      expect(
        await codeOf(runner.run(tool, [a.id, a.id, a.id, a.id])),
        ToolErrorCode.wrongInputCount,
      );
      expect(
        await codeOf(runner.run(tool, [a.id, image.id])),
        ToolErrorCode.inputKind,
      );
      expect(
        await codeOf(runner.run(tool, [a.id, 'nope'])),
        ToolErrorCode.inputMissing,
      );
      expect(started, isFalse);
      await expectNothingLeft(before, docs);
    });

    test('the input a failure is about is named', () async {
      final a = await addPdf('A');
      try {
        await runner.run(FakeTool((c) async => [], min: 2), [a.id, 'nope']);
        fail('no failure');
      } on ToolException catch (e) {
        expect(e.inputIndex, 1);
        expect(e.code, ToolErrorCode.inputMissing);
      }
    });

    test('a document in the trash or without its file is missing', () async {
      final a = await addPdf('A');
      final b = await addPdf('B');
      await storage.documents.softDelete(b.id);
      expect(
        await codeOf(runner.run(writes(1), [a.id, b.id])),
        ToolErrorCode.inputMissing,
      );
      storage.storage.resolve(a.relativePath).deleteSync();
      expect(
        await codeOf(runner.run(writes(1), [a.id])),
        ToolErrorCode.inputMissing,
      );
    });

    test(
      'a tool that changes an input fails the run, and nothing is kept',
      () async {
        final a = await addPdf('A');
        final before = pagesFolders();
        final docs = await documentCount();
        final tool = FakeTool((c) async {
          // A faulty tool: it writes into its input.
          c.inputs.first.file.writeAsBytesSync([...pdf, 0x0A]);
          final file = c.newFile('o.pdf')..writeAsBytesSync(pdf);
          return [ToolOutputFile(file: file, title: 'X')];
        });
        expect(
          await codeOf(runner.run(tool, [a.id])),
          ToolErrorCode.inputChanged,
        );
        await expectNothingLeft(before, docs);
      },
    );
  });

  group('what is checked before anything is kept', () {
    test('a result that is not a PDF, empty, missing or outside the work folder keeps nothing, even if the first was good', () async {
      final a = await addPdf('A');
      final before = pagesFolders();
      final docs = await documentCount();
      final outside = File('${scratch.path}/outside.pdf')
        ..writeAsBytesSync(pdf);
      final cases = <String, void Function(ToolContext, List<ToolOutputFile>)>{
        'not a PDF': (c, o) => o.add(
          ToolOutputFile(
            file: (c.newFile('bad.pdf')
              ..writeAsStringSync('hello, this is text')),
            title: 'Bad',
          ),
        ),
        'empty': (c, o) => o.add(
          ToolOutputFile(
            file: c.newFile('e.pdf')..writeAsBytesSync([]),
            title: 'E',
          ),
        ),
        'cut short': (c, o) => o.add(
          ToolOutputFile(
            file: c.newFile('s.pdf')
              ..writeAsBytesSync(pdf.sublist(0, pdf.length - 30)),
            title: 'S',
          ),
        ),
        'missing': (c, o) =>
            o.add(ToolOutputFile(file: c.newFile('m.pdf'), title: 'M')),
        'outside': (c, o) => o.add(ToolOutputFile(file: outside, title: 'O')),
      };
      for (final entry in cases.entries) {
        final tool = FakeTool((c) async {
          final outputs = <ToolOutputFile>[
            ToolOutputFile(
              file: c.newFile('good.pdf')..writeAsBytesSync(pdf),
              title: 'Good',
            ),
          ];
          entry.value(c, outputs);
          return outputs;
        });
        expect(
          await codeOf(runner.run(tool, [a.id])),
          ToolErrorCode.outputInvalid,
          reason: entry.key,
        );
        await expectNothingLeft(before, docs);
      }
      expect(
        outside.existsSync(),
        isTrue,
        reason: 'the runner never touches what is outside',
      );
    });

    test('a tool that makes nothing fails', () async {
      final a = await addPdf('A');
      expect(
        await codeOf(runner.run(FakeTool((c) async => []), [a.id])),
        ToolErrorCode.outputInvalid,
      );
    });

    test('a result may be refused by a stricter check', () async {
      final a = await addPdf('A');
      final strict = PdfToolRunner(storage: storage, validator: _Refuses());
      final before = pagesFolders();
      final docs = await documentCount();
      expect(
        await codeOf(strict.run(writes(2), [a.id])),
        ToolErrorCode.outputInvalid,
      );
      await expectNothingLeft(before, docs);
    });
  });

  group('failure, cancel and the way back', () {
    test('what the tool throws is said as a code and leaves nothing', () async {
      final a = await addPdf('A');
      final before = pagesFolders();
      final docs = await documentCount();
      Future<ToolErrorCode> failWith(Object error) async {
        final code = await codeOf(
          runner.run(FakeTool((c) async => throw error), [a.id]),
        );
        await expectNothingLeft(before, docs);
        return code;
      }

      expect(
        await failWith(
          const FileSystemException('w', 'x', OSError('full', 28)),
        ),
        ToolErrorCode.noSpace,
      );
      expect(
        await failWith(const FileSystemException('w', 'x', OSError('', 13))),
        ToolErrorCode.writeFailed,
      );
      expect(
        await failWith(const PdfException(PdfErrorCode.noSpace, 'x')),
        ToolErrorCode.noSpace,
      );
      expect(
        await failWith(const PdfException(PdfErrorCode.outputFailed, 'x')),
        ToolErrorCode.writeFailed,
      );
      expect(
        await failWith(
          const PdfException(PdfErrorCode.unsupportedImage, 'x', pageIndex: 1),
        ),
        ToolErrorCode.inputUnreadable,
      );
      expect(
        await failWith(
          const ToolException(ToolErrorCode.wrongPassword, 'x', 0),
        ),
        ToolErrorCode.wrongPassword,
      );
      expect(
        await failWith(StateError('secret detail')),
        ToolErrorCode.unknown,
      );
      // A detail the runner makes up never carries what the error said.
      try {
        await runner.run(
          FakeTool((c) async => throw StateError('secret detail')),
          [a.id],
        );
      } on ToolException catch (e) {
        expect(e.toString().contains('secret detail'), isFalse);
      }
    });

    test('a cancel before, during and after the work keeps nothing', () async {
      final a = await addPdf('A');
      final before = pagesFolders();
      final docs = await documentCount();
      // Before it starts.
      final early = CancelToken()..cancel();
      await expectLater(
        runner.run(writes(3), [a.id], cancel: early),
        throwsA(isA<ToolCancelled>()),
      );
      await expectNothingLeft(before, docs);
      // In the middle of the work.
      for (final stopAt in [1, 2, 3]) {
        final token = CancelToken();
        await expectLater(
          runner.run(
            writes(3),
            [a.id],
            cancel: token,
            onProgress: (p) {
              if (p.stage == ToolStage.working && p.done == stopAt) {
                token.cancel();
              }
            },
          ),
          throwsA(isA<ToolCancelled>()),
          reason: 'cancel at $stopAt',
        );
        await expectNothingLeft(before, docs);
      }
      // While the results are being checked (the last chance).
      final token = CancelToken();
      await expectLater(
        runner.run(
          writes(2),
          [a.id],
          cancel: token,
          onProgress: (p) {
            if (p.stage == ToolStage.checking) token.cancel();
          },
        ),
        throwsA(isA<ToolCancelled>()),
      );
      await expectNothingLeft(before, docs);
    });

    test('if keeping fails half way, the files already moved and the records are taken back', () async {
      final a = await addPdf('A');
      final before = pagesFolders();
      final docs = await documentCount();
      // The third identifier repeats the second, so the second record cannot be
      // made after the first was.
      final ids = [
        DocumentId.generate(), // the work folder
        'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
        'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
        'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
      ];
      var next = 0;
      final broken = PdfToolRunner(storage: storage, newId: () => ids[next++]);
      expect(
        await codeOf(broken.run(writes(3), [a.id])),
        isIn([ToolErrorCode.unknown, ToolErrorCode.writeFailed]),
      );
      await expectNothingLeft(before, docs);
      expect(await storage.documents.get(ids[1]), isNull);
    });

    test('a second run at once is refused', () async {
      final a = await addPdf('A');
      final gate = Future<void>.delayed(const Duration(milliseconds: 50));
      final slow = FakeTool((c) async {
        await gate;
        final file = c.newFile('o.pdf')..writeAsBytesSync(pdf);
        return [ToolOutputFile(file: file, title: 'X')];
      });
      final first = runner.run(slow, [a.id]);
      expect(runner.isBusy, isTrue);
      expect(() => runner.run(slow, [a.id]), throwsStateError);
      await first;
      expect(runner.isBusy, isFalse);
    });

    test('a tool may only make plain file names in its folder', () async {
      final a = await addPdf('A');
      for (final bad in ['../x.pdf', 'a/b.pdf', r'a\b.pdf', '.hidden']) {
        expect(
          await codeOf(
            runner.run(
              FakeTool((c) async {
                c.newFile(bad);
                return [];
              }),
              [a.id],
            ),
          ),
          ToolErrorCode.unknown,
          reason: bad,
        );
      }
    });
  });

  group('passwords', () {
    FakeTool askingTwice(List<String> seen) => FakeTool((c) async {
      seen.add(await c.requestPassword(0));
      seen.add(await c.requestPassword(0, wrong: true));
      final file = c.newFile('o.pdf')..writeAsBytesSync(pdf);
      return [ToolOutputFile(file: file, title: 'Unlocked')];
    });

    test('the tool is given what the person types, and the wrong flag, and nothing keeps it', () async {
      final a = await addPdf('Locked');
      final seen = <String>[];
      final asked = <(String, bool)>[];
      final result = await runner.run(
        askingTwice(seen),
        [a.id],
        passwordProvider: (input, {required wrong}) async {
          asked.add((input.document.title, wrong));
          return wrong ? 'second' : 'first';
        },
      );
      expect(seen, ['first', 'second']);
      expect(asked, [('Locked', false), ('Locked', true)]);
      expect(result.documents.single.title, 'Unlocked');
      // The password is in no record: not in a title, a path or a file name.
      for (final d in await storage.documents.list()) {
        expect(
          '${d.title}${d.relativePath}${d.originalFileName}'.contains('first'),
          isFalse,
        );
      }
    });

    test('no way to ask is "password required"; giving up stops the run with nothing kept', () async {
      final a = await addPdf('Locked');
      final before = pagesFolders();
      final docs = await documentCount();
      expect(
        await codeOf(runner.run(askingTwice([]), [a.id])),
        ToolErrorCode.passwordRequired,
      );
      await expectLater(
        runner.run(askingTwice([]), [
          a.id,
        ], passwordProvider: (_, {required wrong}) async => null),
        throwsA(isA<ToolCancelled>()),
      );
      await expectNothingLeft(before, docs);
    });

    test('a wrong password the tool reports is passed on without the password in it', () async {
      final a = await addPdf('Locked');
      try {
        await runner.run(
          FakeTool((c) async {
            await c.requestPassword(0);
            throw ToolException(ToolErrorCode.wrongPassword, 'did not open', 0);
          }),
          [a.id],
          passwordProvider: (_, {required wrong}) async => 'hunter2',
        );
        fail('no failure');
      } on ToolException catch (e) {
        expect(e.code, ToolErrorCode.wrongPassword);
        expect(e.toString().contains('hunter2'), isFalse);
      }
    });
  });

  group('names', () {
    test('a title is made unique without regard to case', () {
      expect(ToolNaming.uniqueTitle('Merged', {}), 'Merged');
      expect(ToolNaming.uniqueTitle('Merged', {'merged'}), 'Merged (2)');
      expect(
        ToolNaming.uniqueTitle('Merged', {'Merged', 'merged (2)'}),
        'Merged (3)',
      );
      expect(
        ToolNaming.uniqueTitle('Dosya (2)', {'Dosya (2)'}),
        'Dosya (2) (2)',
      );
    });
  });

  // Keeps the analyzer from calling the image error import unused: a tool that
  // fails with the image engine's error is also "unknown" here.
  test(
    'an error of the image engine is an unknown failure with nothing left',
    () async {
      final a = await addPdf('A');
      expect(
        await codeOf(
          runner.run(
            FakeTool(
              (c) async => throw const ImageProcessingException(
                ImageErrorCode.unreadable,
                'x',
              ),
            ),
            [a.id],
          ),
        ),
        ToolErrorCode.unknown,
      );
      expect(exportsLeft(), isEmpty);
    },
  );
}

class _Refuses implements ToolOutputValidator {
  int calls = 0;

  @override
  Future<void> validate(ToolOutputFile output) async {
    if (++calls == 2) {
      throw const ToolException(ToolErrorCode.outputInvalid, 'page count');
    }
  }
}
