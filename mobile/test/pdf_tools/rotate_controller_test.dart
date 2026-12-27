// The state of the rotate screen before it runs (P8-T6,
// features/pdf_tools/presentation/rotate_controller.dart): opening the file with
// or without a password, reading it for a signature, the selection, the turns
// and their undo and redo, why Rotate is off, and the hand-over of the open
// document to the tool and back.
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/pdf_tools/domain/rotate_limits.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_controller.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_merge.dart';
import '../support/fake_rotate.dart';
import '../support/merge_kit.dart';

void main() {
  late FakeRotateWorld world;
  late FakeResources resources;
  late RotateController controller;

  const path = '/library/report.pdf';

  RotateController make({
    FakeRotateFile? file,
    int size = 1024 * 1024,
    String title = 'Report',
  }) {
    world.files[path] = file ?? FakeRotateFile(pages: 12);
    resources = FakeResources();
    controller = RotateController(
      document: makeDoc(title, size: size),
      file: File(path),
      opener: world,
      resources: resources,
      resourcePath: '/library',
      signatures: world,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  Future<RotateController> opened({
    FakeRotateFile? file,
    int size = 1024 * 1024,
  }) async {
    final c = make(file: file, size: size);
    await c.open();
    await pumpEventQueue();
    return c;
  }

  setUp(() => world = FakeRotateWorld(Uint8List(0)));

  group('opening', () {
    test(
      'opens the file, counts its pages, reads it for a signature',
      () async {
        final c = await opened();
        expect(c.phase, RotatePhase.ready);
        expect(c.pageCount, 12);
        expect(c.signed, isFalse);
        expect(c.pdf, isNotNull);
        expect(world.signatureChecks, [path]);
        expect(c.quarterTurns, List.filled(12, 0));
      },
    );

    test('a signed file is known before Rotate can be pressed', () async {
      final c = make(file: FakeRotateFile(pages: 4, signed: true));
      expect(c.block, RotateBlock.notReady);
      await c.open();
      await pumpEventQueue();
      expect(c.signed, isTrue);
    });

    test(
      'a protected file waits for the password and never keeps it',
      () async {
        final c = make(file: FakeRotateFile(pages: 3, password: 'sesame'));
        await c.open();
        expect(c.phase, RotatePhase.needsPassword);
        expect(c.wrongPassword, isFalse);
        await c.submitPassword('nope');
        expect(c.phase, RotatePhase.needsPassword);
        expect(c.wrongPassword, isTrue);
        await c.submitPassword('sesame');
        await pumpEventQueue();
        expect(c.phase, RotatePhase.ready);
        expect(c.wrongPassword, isFalse);
        expect(c.pageCount, 3);
        expect(c.toString(), isNot(contains('sesame')));
      },
    );

    test(
      'closing the password question gives up; asking again brings it back',
      () async {
        final c = make(file: FakeRotateFile(password: 'x'));
        await c.open();
        c.cancelPassword();
        expect(c.gaveUp, isTrue);
        c.askPasswordAgain();
        expect(c.gaveUp, isFalse);
        expect(c.phase, RotatePhase.needsPassword);
      },
    );

    test('a damaged file fails, and Retry opens it again', () async {
      final c = make(file: FakeRotateFile(failWith: PdfOpenErrorCode.damaged));
      await c.open();
      expect(c.phase, RotatePhase.failed);
      expect(c.failure, PdfOpenErrorCode.damaged);
      world.files[path] = FakeRotateFile(pages: 2);
      await c.retry();
      await pumpEventQueue();
      expect(c.phase, RotatePhase.ready);
    });

    test('a file that cannot be read for a signature does not open', () async {
      final c = make();
      final failing = _ThrowingDetector();
      final again = RotateController(
        document: makeDoc('X'),
        file: File(path),
        opener: world,
        resources: FakeResources(),
        resourcePath: '/library',
        signatures: failing,
      );
      addTearDown(again.dispose);
      await again.open();
      expect(again.phase, RotatePhase.failed);
      expect(again.pdf, isNull);
      expect(world.opened.last.disposed, isTrue);
      expect(c.phase, RotatePhase.opening);
    });

    test(
      'an open that finishes after the screen is gone lets go of the file',
      () async {
        final c = make();
        final pending = c.open();
        c.dispose();
        await pending;
        expect(world.opened.single.disposed, isTrue);
      },
    );

    test('the default name follows the file', () {
      expect(make(title: 'Report').name, 'Report - Rotated');
      expect(make(title: 'Report').title, 'Report - Rotated');
    });
  });

  group('the pages', () {
    test('select, select all, clear', () async {
      final c = await opened();
      c.toggle(2);
      c.toggle(5);
      expect(c.selected, {2, 5});
      c.toggle(2);
      expect(c.selected, {5});
      c.selectAll();
      expect(c.selected.length, 12);
      expect(c.allSelected, isTrue);
      c.clearSelection();
      expect(c.selected, isEmpty);
      c.toggle(0);
      c.toggle(13);
      expect(c.selected, isEmpty, reason: 'there is no page 0 or 13');
    });

    test('turning the selected pages right, left and 180', () async {
      final c = await opened();
      c.toggle(1);
      c.toggle(3);
      c.turnSelected(1);
      expect(c.quarterTurns.take(4), [1, 0, 1, 0]);
      expect(c.changedCount, 2);
      c.turnSelected(1);
      expect(c.quarterTurns.take(3), [2, 0, 2]);
      c.turnSelected(-1);
      c.turnSelected(-1);
      c.turnSelected(-1);
      expect(c.quarterTurns.take(3), [3, 0, 3], reason: 'two left are 270');
      c.turnSelected(1);
      expect(c.quarterTurns.take(3), [0, 0, 0]);
      expect(c.changedCount, 0, reason: 'four turns are no turn at all');
    });

    test(
      'the drawing keeps counting where the tool counts modulo four',
      () async {
        final c = await opened();
        c.toggle(1);
        c.turnSelected(1);
        c.turnSelected(1);
        c.turnSelected(1);
        c.turnSelected(1);
        expect(c.spin.first, 4);
        expect(c.quarterTurns.first, 0);
        c.turnSelected(-1);
        expect(c.spin.first, 3);
        expect(c.quarterTurns.first, 3);
        c.turnSelected(-4);
        expect(c.spin.first, -1);
        expect(c.quarterTurns.first, 3, reason: 'minus one is three');
      },
    );

    test('one page can be turned without being selected', () async {
      final c = await opened();
      c.turnPage(7, 1);
      expect(c.quarterTurns[6], 1);
      expect(c.selected, isEmpty);
      c.turnPage(99, 1);
      expect(c.changedCount, 1);
    });

    test(
      'turning with nothing selected changes nothing and leaves no step',
      () async {
        final c = await opened();
        c.turnSelected(1);
        expect(c.changedCount, 0);
        expect(c.canUndo, isFalse);
      },
    );
  });

  group('undo, redo and reset', () {
    test('each turn can be undone and done again, in order', () async {
      final c = await opened();
      c.turnPage(1, 1);
      c.turnPage(2, 1);
      c.turnPage(3, 2);
      expect(c.canUndo, isTrue);
      c.undo();
      expect(c.quarterTurns.take(3), [1, 1, 0]);
      c.undo();
      expect(c.quarterTurns.take(3), [1, 0, 0]);
      expect(c.canRedo, isTrue);
      c.redo();
      expect(c.quarterTurns.take(3), [1, 1, 0]);
      c.redo();
      expect(c.quarterTurns.take(3), [1, 1, 2]);
      expect(c.canRedo, isFalse);
      c.undo();
      c.undo();
      c.undo();
      expect(c.canUndo, isFalse);
      expect(c.changedCount, 0);
      c.undo();
      expect(c.changedCount, 0, reason: 'nothing more to undo');
    });

    test('a new turn after an undo drops what could be done again', () async {
      final c = await opened();
      c.turnPage(1, 1);
      c.turnPage(2, 1);
      c.undo();
      c.turnPage(3, 1);
      expect(c.canRedo, isFalse);
    });

    test(
      'Reset puts every page back, and is itself one step to undo',
      () async {
        final c = await opened();
        c.toggle(1);
        c.toggle(2);
        c.turnSelected(1);
        c.turnPage(5, 3);
        c.reset();
        expect(c.changedCount, 0);
        expect(c.spin.every((s) => s == 0), isTrue);
        c.undo();
        expect(c.quarterTurns[0], 1);
        expect(c.quarterTurns[4], 3);
      },
    );

    test('Reset with nothing to reset makes no step', () async {
      final c = await opened();
      c.reset();
      expect(c.canUndo, isFalse);
    });

    test('the history has a limit and forgets the oldest', () async {
      final c = await opened();
      for (var i = 0; i < RotateController.maxHistory + 20; i++) {
        c.turnPage(1, 1);
      }
      var steps = 0;
      while (c.canUndo) {
        c.undo();
        steps++;
      }
      expect(steps, RotateController.maxHistory);
    });

    test('the selection is not part of the history', () async {
      final c = await opened();
      c.toggle(1);
      c.turnSelected(1);
      c.toggle(2);
      c.undo();
      expect(c.selected, {1, 2});
    });
  });

  group('why Rotate is off', () {
    test('not before the file is open and read', () {
      expect(make().block, RotateBlock.notReady);
    });

    test(
      'no page turned, then a bad name, then the phone, then ready',
      () async {
        final c = await opened();
        expect(c.block, RotateBlock.noChange);
        c.turnPage(1, 1);
        expect(c.block, RotateBlock.none);
        expect(c.canRotate, isTrue);
        c.setName('');
        expect(c.block, RotateBlock.badName);
        c.setName('A name');
        expect(c.title, 'A name');
        expect(c.canRotate, isTrue);
        c.turnPage(1, 3);
        expect(c.block, RotateBlock.noChange);
      },
    );

    test('not enough space or memory, or an unreadable phone', () async {
      final c = make(size: 100 * 1024 * 1024);
      resources.freeBytes = RotateLimits.diskNeeded(100 * 1024 * 1024) - 1;
      await c.open();
      await pumpEventQueue();
      c.turnPage(1, 1);
      expect(c.block, RotateBlock.notEnoughSpace);
      expect(c.verdict!.needed, RotateLimits.diskNeeded(100 * 1024 * 1024));
      resources
        ..freeBytes = 1 << 40
        ..availableMemoryBytes = 1024;
      await c.refreshResources();
      expect(c.block, RotateBlock.notEnoughMemory);
      resources
        ..availableMemoryBytes = 1 << 40
        ..failWith = StateError('x');
      await c.refreshResources();
      expect(c.block, RotateBlock.resourcesUnknown);
      resources.failWith = null;
      await c.refreshResources();
      expect(c.block, RotateBlock.none);
    });

    test('a signed file is judged on the larger disk', () async {
      final size = 100 * 1024 * 1024;
      final c = make(file: FakeRotateFile(signed: true), size: size);
      resources.freeBytes = RotateLimits.diskNeeded(size);
      await c.open();
      await pumpEventQueue();
      c.turnPage(1, 1);
      expect(c.block, RotateBlock.notEnoughSpace);
      expect(c.verdict!.needed, RotateLimits.diskNeeded(size, signed: true));
    });
  });

  group('handing the document to the tool', () {
    test('the tool takes it, and the screen stops using it', () async {
      final c = await opened();
      final pdf = c.pdf;
      final taken = c.takeSource();
      expect(taken, same(pdf));
      expect(c.pdf, isNull);
      expect(c.phase, RotatePhase.inUse);
      expect(c.block, RotateBlock.notReady);
    });

    test(
      'a document the tool did not use comes back, and the choices stay',
      () async {
        final c = await opened();
        c.toggle(2);
        c.turnSelected(1);
        final taken = c.takeSource();
        await c.resume(taken);
        expect(c.phase, RotatePhase.ready);
        expect(c.pdf, same(taken));
        expect(c.quarterTurns[1], 1);
        expect(c.selected, {2});
        expect(c.canUndo, isTrue);
        expect(world.opened, hasLength(1), reason: 'not opened a second time');
      },
    );

    test(
      'with none to give back the file is opened again and the choices stay',
      () async {
        final c = await opened();
        c.turnPage(4, 2);
        c.takeSource()!.dispose();
        await c.resume(null);
        await pumpEventQueue();
        expect(c.phase, RotatePhase.ready);
        expect(c.quarterTurns[3], 2);
        expect(world.opened, hasLength(2));
        expect(world.signatureChecks, hasLength(1), reason: 'read once');
      },
    );

    test(
      'a protected file asks for its password again when reopened',
      () async {
        final c = make(file: FakeRotateFile(password: 'sesame', pages: 3));
        await c.open();
        await c.submitPassword('sesame');
        await pumpEventQueue();
        c.turnPage(1, 1);
        c.takeSource()!.dispose();
        await c.resume(null);
        expect(c.phase, RotatePhase.needsPassword);
        await c.submitPassword('sesame');
        await pumpEventQueue();
        expect(c.phase, RotatePhase.ready);
        expect(c.quarterTurns.first, 1);
      },
    );

    test(
      'a document that comes back when it was not handed over is let go of',
      () async {
        final c = await opened();
        final stray = await world.open(path) as FakeRotateOpened;
        await c.resume(stray);
        expect(stray.disposed, isTrue);
      },
    );

    test('the open document is let go of when the screen is', () async {
      final c = await opened();
      final pdf = c.pdf as FakeRotateOpened;
      c.dispose();
      expect(pdf.disposed, isTrue);
    });

    test('a file with another number of pages starts over', () async {
      final c = await opened();
      c.turnPage(1, 1);
      c.takeSource()!.dispose();
      world.files[path] = FakeRotateFile(pages: 5);
      await c.resume(null);
      await pumpEventQueue();
      expect(c.pageCount, 5);
      expect(c.changedCount, 0);
      expect(c.canUndo, isFalse);
    });
  });
}

class _ThrowingDetector extends FakeRotateWorld {
  _ThrowingDetector() : super(Uint8List(0));

  @override
  Future<bool> isSigned(File file) => throw const FileSystemException('gone');
}
