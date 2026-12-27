// What P8-T5 added to the state of a tool screen (features/pdf_tools/presentation/
// tool_run_controller.dart): the question about outputs that grow far beyond the
// source, and the delete of all the outputs of a run with one Undo.
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/document_test_kit.dart';
import '../support/fake_tool.dart';

void main() {
  late TestLibrary lib;
  late DocumentStorage storage;
  late Uint8List pdf;
  late ToolRunController controller;
  late String inputId;

  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('doxora_toolundo_');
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
    controller = ToolRunController(runner: PdfToolRunner(storage: storage));
    inputId = (await lib.add(title: 'Source', bytes: pdf)).id;
  });

  tearDown(() async {
    controller.dispose();
    await lib.dispose();
  });

  FakeTool makes(int count, {Future<void> Function(ToolContext c)? first}) =>
      FakeTool((c) async {
        await first?.call(c);
        return [
          for (var i = 0; i < count; i++)
            ToolOutputFile(
              file: c.newFile('o$i.pdf')..writeAsBytesSync(pdf),
              title: 'Out ${i + 1}',
              pageCount: 1,
            ),
        ];
      });

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(done(), isTrue);
  }

  Future<int> listed() async => (await storage.documents.list()).length;

  group('the question about a large result', () {
    test(
      'is asked with the size, and the answer goes back to the tool',
      () async {
        final run = controller.start(
          makes(2, first: (c) => c.confirmLargeResult(600 * 1024 * 1024)),
          [inputId],
        );
        await until(() => controller.confirmRequest != null);
        expect(controller.confirmRequest!.kind, ToolConfirmKind.largeResult);
        expect(controller.confirmRequest!.bytes, 600 * 1024 * 1024);
        controller.answerConfirm(true);
        await run;
        expect(controller.phase, ToolPhase.done);
        expect(controller.confirmRequest, isNull);
      },
    );

    test('no stops the run and nothing is kept', () async {
      final run = controller.start(
        makes(2, first: (c) => c.confirmLargeResult(1)),
        [inputId],
      );
      await until(() => controller.confirmRequest != null);
      controller.answerConfirm(false);
      await run;
      expect(controller.phase, ToolPhase.idle);
      expect(await listed(), 1);
    });

    test('Cancel answers no for the person', () async {
      final run = controller.start(
        makes(2, first: (c) => c.confirmLargeResult(1)),
        [inputId],
      );
      await until(() => controller.confirmRequest != null);
      controller.cancel();
      await run;
      expect(controller.confirmRequest, isNull);
      expect(await listed(), 1);
    });
  });

  group('delete all the outputs, and Undo', () {
    test(
      'all the outputs go to the trash together and all come back together',
      () async {
        await controller.start(makes(3), [inputId]);
        expect(controller.phase, ToolPhase.done);
        expect(await listed(), 4);
        expect(controller.resultDiscarded, isFalse);

        await controller.discardResult();
        expect(controller.resultDiscarded, isTrue);
        expect(
          await listed(),
          1,
          reason: 'only the source is left in the list',
        );
        expect((await storage.documents.listDeleted()).length, 3);

        await controller.restoreResult();
        expect(controller.resultDiscarded, isFalse);
        expect(await listed(), 4);
        expect(await storage.documents.listDeleted(), isEmpty);
      },
    );

    test('the source is never touched', () async {
      final before = storage.storage.resolve(
        (await storage.documents.get(inputId))!.relativePath,
      );
      final bytes = before.readAsBytesSync();
      await controller.start(makes(2), [inputId]);
      await controller.discardResult();
      await controller.restoreResult();
      expect(before.readAsBytesSync(), bytes);
      expect((await storage.documents.get(inputId))!.deletedAt, isNull);
    });

    test(
      'doing it twice, or restoring what was not deleted, changes nothing',
      () async {
        await controller.start(makes(2), [inputId]);
        await controller.restoreResult();
        expect(await listed(), 3);
        await controller.discardResult();
        await controller.discardResult();
        expect((await storage.documents.listDeleted()).length, 2);
        await controller.restoreResult();
        await controller.restoreResult();
        expect(await listed(), 3);
      },
    );

    test('with no result there is nothing to delete', () async {
      await controller.discardResult();
      await controller.restoreResult();
      expect(await listed(), 1);
    });

    test(
      'a new run or the way back to the options forgets the state',
      () async {
        await controller.start(makes(2), [inputId]);
        await controller.discardResult();
        controller.backToOptions();
        expect(controller.resultDiscarded, isFalse);
        expect(controller.result, isNull);
        await controller.start(makes(1), [inputId]);
        await controller.discardResult();
        await controller.retry();
        expect(controller.resultDiscarded, isFalse);
      },
    );

    test('listeners hear about both', () async {
      await controller.start(makes(1), [inputId]);
      var heard = 0;
      controller.addListener(() => heard++);
      await controller.discardResult();
      await controller.restoreResult();
      expect(heard, 2);
    });
  });

  group('the staggered times of several outputs', () {
    test('the first output is the newest', () async {
      await controller.start(makes(4), [inputId]);
      final times = [for (final d in controller.result!.documents) d.createdAt];
      for (var i = 0; i < times.length - 1; i++) {
        expect(times[i].isAfter(times[i + 1]), isTrue);
      }
    });

    test('a single output keeps its time as it was made', () async {
      final before = DateTime.now().toUtc();
      await controller.start(makes(1), [inputId]);
      final made = controller.result!.documents.single;
      expect(made.createdAt.difference(before).inSeconds.abs(), lessThan(5));
    });
  });
}
