// The state of a tool screen (P8, features/pdf_tools/presentation/
// tool_run_controller.dart): progress, Cancel that gives the screen back at once
// while the work finishes in the background, a next run that waits for it, the
// error with Retry, and the password question. Real storage and a fake tool.
import 'dart:async';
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
    final dir = Directory.systemTemp.createTempSync('doxora_toolctl_');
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

  FakeTool tool({
    Completer<void>? gate,
    Object? failWith,
    void Function()? onRun,
    void Function(ToolContext c)? during,
  }) => FakeTool((c) async {
    onRun?.call();
    during?.call(c);
    c.report(1, 2);
    if (gate != null) await gate.future;
    c.throwIfCancelled();
    if (failWith != null) throw failWith;
    final file = c.newFile('o.pdf')..writeAsBytesSync(pdf);
    c.report(2, 2);
    return [ToolOutputFile(file: file, title: 'Made', pageCount: 1)];
  });

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(done(), isTrue, reason: 'it did not happen');
  }

  test('a run reports its progress and ends with the result', () async {
    final seen = <double>[];
    controller.addListener(() {
      final p = controller.progress;
      if (p != null) seen.add(p.fraction);
    });
    await controller.start(tool(), [inputId]);
    expect(controller.phase, ToolPhase.done);
    expect(controller.result!.documents.single.title, 'Made');
    expect(seen, isNotEmpty);
    expect(seen.last, 1);
    expect(controller.error, isNull);
    expect(await storage.documents.list(), hasLength(2));
  });

  test('a failure shows its code and the document it is about; Retry runs the same again', () async {
    var calls = 0;
    final flaky = FakeTool((c) async {
      calls++;
      if (calls == 1) {
        throw const ToolException(ToolErrorCode.inputUnreadable, 'x', 0);
      }
      final file = c.newFile('o.pdf')..writeAsBytesSync(pdf);
      return [ToolOutputFile(file: file, title: 'Made')];
    });
    await controller.start(flaky, [inputId]);
    expect(controller.phase, ToolPhase.failed);
    expect(controller.error, ToolErrorCode.inputUnreadable);
    expect(controller.errorInput, 0);
    expect(await storage.documents.list(), hasLength(1));
    await controller.retry();
    expect(controller.phase, ToolPhase.done);
    expect(calls, 2);
    expect(await storage.documents.list(), hasLength(2));
  });

  test(
    'an error that is not ours is "unknown"; back to options clears it',
    () async {
      await controller.start(tool(failWith: StateError('x')), [inputId]);
      expect(controller.phase, ToolPhase.failed);
      expect(controller.error, ToolErrorCode.unknown);
      controller.backToOptions();
      expect(controller.phase, ToolPhase.idle);
      expect(controller.error, isNull);
    },
  );

  test('Cancel gives the screen back at once while the work is still going; nothing is kept', () async {
    final gate = Completer<void>();
    final running = controller.start(tool(gate: gate), [inputId]);
    await until(() => controller.progress != null);
    expect(controller.phase, ToolPhase.running);
    controller.cancel();
    // At once: no waiting for the tool.
    expect(controller.phase, ToolPhase.idle);
    expect(controller.notice, ToolNotice.cancelled);
    expect(controller.progress, isNull);
    gate.complete();
    await running;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(controller.phase, ToolPhase.idle);
    expect(await storage.documents.list(), hasLength(1));
    expect(Directory('${lib.directory.path}/exports').listSync(), isEmpty);
  });

  test(
    'the next run waits for the cancelled one to finish; two never overlap',
    () async {
      final gate = Completer<void>();
      var running = 0;
      var most = 0;
      void enter() {
        running++;
        if (running > most) most = running;
      }

      final slow = FakeTool((c) async {
        enter();
        try {
          await gate.future;
          c.throwIfCancelled();
          return [];
        } finally {
          running--;
        }
      });
      final first = controller.start(slow, [inputId]);
      await until(() => running == 1);
      controller.cancel();
      final second = controller.start(tool(onRun: enter), [inputId]);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(running, 1, reason: 'the second has not started');
      gate.complete();
      await Future.wait([first, second]);
      expect(most, 1);
      expect(controller.phase, ToolPhase.done);
    },
  );

  test('start while running does nothing', () async {
    final gate = Completer<void>();
    var runs = 0;
    final running = controller.start(tool(gate: gate, onRun: () => runs++), [
      inputId,
    ]);
    await until(() => controller.progress != null);
    await controller.start(tool(onRun: () => runs++), [inputId]);
    expect(runs, 1);
    gate.complete();
    await running;
    expect(controller.phase, ToolPhase.done);
  });

  group('the password question', () {
    FakeTool asking(List<String> got) => FakeTool((c) async {
      got.add(await c.requestPassword(0));
      got.add(await c.requestPassword(0, wrong: true));
      final file = c.newFile('o.pdf')..writeAsBytesSync(pdf);
      return [ToolOutputFile(file: file, title: 'Unlocked')];
    });

    test('the screen is asked, the answer goes to the tool, and the controller keeps nothing of it', () async {
      final got = <String>[];
      final running = controller.start(asking(got), [inputId]);
      await until(() => controller.passwordRequest != null);
      expect(controller.passwordRequest!.title, 'Source');
      expect(controller.passwordRequest!.wrong, isFalse);
      controller.submitPassword('first');
      await until(() => controller.passwordRequest?.wrong == true);
      controller.submitPassword('second');
      await running;
      expect(got, ['first', 'second']);
      expect(controller.passwordRequest, isNull);
      expect(controller.phase, ToolPhase.done);
      expect(
        '${controller.progress}${controller.result}${controller.error}'
            .contains('second'),
        isFalse,
      );
    });

    test(
      'giving up the question stops the run as a cancel with nothing kept',
      () async {
        final running = controller.start(asking([]), [inputId]);
        await until(() => controller.passwordRequest != null);
        controller.cancelPassword();
        await running;
        expect(controller.phase, ToolPhase.idle);
        expect(controller.notice, ToolNotice.cancelled);
        expect(controller.passwordRequest, isNull);
        expect(await storage.documents.list(), hasLength(1));
      },
    );

    test('Cancel while the question is open closes it', () async {
      final running = controller.start(asking([]), [inputId]);
      await until(() => controller.passwordRequest != null);
      controller.cancel();
      expect(controller.passwordRequest, isNull);
      await running;
      expect(controller.phase, ToolPhase.idle);
    });
  });

  test('disposing stops a run that is going', () async {
    final gate = Completer<void>();
    final running = controller.start(tool(gate: gate), [inputId]);
    await until(() => controller.progress != null);
    controller.dispose();
    gate.complete();
    await running;
    expect(await storage.documents.list(), hasLength(1));
    // The tearDown disposes it again: harmless.
    controller = ToolRunController(runner: PdfToolRunner(storage: storage));
  });
}
