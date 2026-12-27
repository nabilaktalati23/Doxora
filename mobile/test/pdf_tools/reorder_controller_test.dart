// The state of the reorder screen before it runs (P8-T6b,
// features/pdf_tools/presentation/reorder_controller.dart): opening the file
// with or without a password, the moves by drag and by arrows, undo, redo and
// reset, why Save is off, and the hand-over of the open document to the tool
// and back.
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/pdf_tools/presentation/reorder_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_merge.dart';
import '../support/fake_rotate.dart';
import '../support/merge_kit.dart';

void main() {
  late FakeRotateWorld world;
  late FakeResources resources;

  const path = '/library/report.pdf';

  ReorderController make({FakeRotateFile? file, int size = 1024 * 1024}) {
    world.files[path] = file ?? FakeRotateFile(pages: 6);
    resources = FakeResources();
    final c = ReorderController(
      document: makeDoc('Report', size: size),
      file: File(path),
      opener: world,
      resources: resources,
      resourcePath: '/library',
      signatures: world,
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<ReorderController> opened({FakeRotateFile? file}) async {
    final c = make(file: file);
    await c.open();
    await pumpEventQueue();
    return c;
  }

  setUp(() => world = FakeRotateWorld(Uint8List(0)));

  test(
    'opens the file in its own order and reads it for a signature',
    () async {
      final c = await opened();
      expect(c.phase, RotatePhase.ready);
      expect(c.order, [1, 2, 3, 4, 5, 6]);
      expect(c.signed, isFalse);
      expect(c.changedCount, 0);
      expect(c.block, RotateBlock.noChange);
      expect(c.title, 'Report - Reordered');
    },
  );

  test('a protected file is not opened: no password is asked', () async {
    final c = make(file: FakeRotateFile(pages: 3, password: 'sesame'));
    await c.open();
    await pumpEventQueue();
    expect(c.phase, RotatePhase.failed);
    expect(c.isProtected, isTrue);
    expect(c.pdf, isNull);
    expect(c.canSave, isFalse);
    expect(world.opens.single.$2, isNull, reason: 'no password was tried');
    expect(world.signatureChecks, isEmpty);
  });

  group('the moves', () {
    test('dragging puts a page where it is dropped', () async {
      final c = await opened();
      c.move(0, 3); // the index once the page has been taken out
      expect(c.order, [2, 3, 4, 1, 5, 6]);
      expect(c.changedCount, 4);
      expect(c.block, RotateBlock.none);
      expect(c.canSave, isTrue);
    });

    test('the arrows move a page one place; the ends do nothing', () async {
      final c = await opened();
      c.moveUp(0);
      c.moveDown(5);
      expect(c.order, [1, 2, 3, 4, 5, 6]);
      expect(c.canUndo, isFalse);
      c.moveDown(1);
      expect(c.order, [1, 3, 2, 4, 5, 6]);
      c.moveUp(2);
      expect(c.order, [1, 2, 3, 4, 5, 6], reason: 'moved back');
      expect(c.changedCount, 0);
      expect(c.block, RotateBlock.noChange);
    });

    test('the order is always every page once', () async {
      final c = await opened();
      c.move(0, 5);
      c.move(2, 0);
      c.moveDown(3);
      c.move(9, 1); // not a place: ignored
      expect([...c.order]..sort(), [1, 2, 3, 4, 5, 6]);
    });

    test('undo, redo and reset', () async {
      final c = await opened();
      c.moveDown(0);
      c.moveDown(1);
      expect(c.order, [2, 3, 1, 4, 5, 6]);
      c.undo();
      expect(c.order, [2, 1, 3, 4, 5, 6]);
      c.redo();
      expect(c.order, [2, 3, 1, 4, 5, 6]);
      c.reset();
      expect(c.order, [1, 2, 3, 4, 5, 6]);
      expect(c.canUndo, isTrue, reason: 'a reset can itself be undone');
      c.undo();
      expect(c.order, [2, 3, 1, 4, 5, 6]);
      c.moveUp(1);
      expect(c.canRedo, isFalse, reason: 'a new move ends the redo');
    });

    test('the history is limited', () async {
      final c = await opened();
      for (var i = 0; i < ReorderController.maxHistory + 20; i++) {
        c.move(0, 1);
      }
      var steps = 0;
      while (c.canUndo) {
        c.undo();
        steps++;
      }
      expect(steps, ReorderController.maxHistory);
    });
  });

  group('why Save is off', () {
    test('a bad name', () async {
      final c = await opened();
      c.moveDown(0);
      c.setName('a/b');
      expect(c.block, RotateBlock.badName);
    });

    test(
      'not enough space or memory, from the same guard as the tool',
      () async {
        final c = make();
        resources.freeBytes = 10;
        await c.open();
        await pumpEventQueue();
        c.moveDown(0);
        expect(c.block, RotateBlock.notEnoughSpace);
        resources.freeBytes = 1 << 40;
        resources.availableMemoryBytes = 10;
        await c.refreshResources();
        expect(c.block, RotateBlock.notEnoughMemory);
      },
    );
  });

  group('the hand-over', () {
    test(
      'the tool takes the open document and the order survives a resume',
      () async {
        final c = await opened();
        c.move(0, 2);
        final taken = c.takeSource();
        expect(taken, isNotNull);
        expect(c.phase, RotatePhase.inUse);
        expect(c.pdf, isNull);
        await c.resume(null); // the file is opened again
        await pumpEventQueue();
        expect(c.phase, RotatePhase.ready);
        expect(c.order, [2, 3, 1, 4, 5, 6]);
      },
    );

    test('a document the tool did not use is given back as it was', () async {
      final c = await opened();
      c.moveDown(0);
      final taken = c.takeSource()!;
      final opens = world.opens.length;
      await c.resume(taken);
      expect(c.pdf, same(taken));
      expect(world.opens.length, opens, reason: 'not opened again');
    });
  });

  test('dispose lets go of the document, twice is fine', () async {
    final c = await opened();
    final pdf = world.opened.single;
    c.dispose();
    c.dispose();
    expect(pdf.disposed, isTrue);
  });
}
