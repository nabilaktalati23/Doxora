// The state of the extract or delete screen before it runs (P8-T7,
// features/pdf_tools/presentation/extract_controller.dart): opening the file
// (and not opening a protected one), the choice of pages and its undo and redo,
// Extract against Delete, why Make new file is off, the name that follows the
// mode, and the hand-over of the open document to the tool and back.
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/pdf_tools/presentation/extract_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_merge.dart';
import '../support/fake_rotate.dart';
import '../support/merge_kit.dart';

void main() {
  late FakeRotateWorld world;
  late FakeResources resources;

  const path = '/library/report.pdf';

  ExtractController make({FakeRotateFile? file, int size = 1024 * 1024}) {
    world.files[path] = file ?? FakeRotateFile(pages: 6);
    resources = FakeResources();
    final c = ExtractController(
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

  Future<ExtractController> opened({FakeRotateFile? file}) async {
    final c = make(file: file);
    await c.open();
    await pumpEventQueue();
    return c;
  }

  setUp(() => world = FakeRotateWorld(Uint8List(0)));

  test(
    'opens the file with nothing chosen and reads it for a signature',
    () async {
      final c = await opened();
      expect(c.phase, RotatePhase.ready);
      expect(c.pageCount, 6);
      expect(c.signed, isFalse);
      expect(c.selected, isEmpty);
      expect(c.mode, ExtractMode.extract);
      expect(c.selection, ExtractSelection.none);
      expect(c.block, RotateBlock.noChange);
      expect(c.canSave, isFalse);
      expect(c.title, 'Report - Extracted');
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

  group('the choice', () {
    test('Extract keeps the chosen pages, in the order of the file', () async {
      final c = await opened();
      c.toggle(5);
      c.toggle(2);
      expect(c.selected, {2, 5});
      expect(c.keep, [2, 5]);
      expect(c.selection, ExtractSelection.ok);
      expect(c.canSave, isTrue);
    });

    test('Delete keeps every page that is not chosen', () async {
      final c = await opened();
      c.setMode(ExtractMode.delete);
      c.toggle(2);
      c.toggle(5);
      expect(c.keep, [1, 3, 4, 6]);
      expect(c.canSave, isTrue);
    });

    test(
      'every page chosen: Extract would copy the file, Delete would empty it',
      () async {
        final c = await opened();
        c.selectAll();
        expect(c.selection, ExtractSelection.all);
        expect(c.canSave, isFalse);
        c.setMode(ExtractMode.delete);
        expect(c.selection, ExtractSelection.all);
        expect(c.canSave, isFalse);
        expect(c.allSelected, isTrue);
        c.clearSelection();
        expect(c.selection, ExtractSelection.none);
      },
    );

    test('a page that is not there is ignored', () async {
      final c = await opened();
      c.toggle(0);
      c.toggle(7);
      expect(c.selected, isEmpty);
      expect(c.canUndo, isFalse);
    });

    test('undo and redo', () async {
      final c = await opened();
      c.toggle(1);
      c.toggle(2);
      c.undo();
      expect(c.selected, {1});
      c.redo();
      expect(c.selected, {1, 2});
      c.undo();
      c.toggle(4);
      expect(c.canRedo, isFalse, reason: 'a new choice ends the redo');
      expect(c.selected, {1, 4});
    });

    test('choosing the same again changes nothing and is not a step', () async {
      final c = await opened();
      c.clearSelection();
      expect(c.canUndo, isFalse);
      c.selectAll();
      c.selectAll();
      c.undo();
      expect(c.selected, isEmpty);
      expect(c.canUndo, isFalse);
    });

    test('the history is limited', () async {
      final c = await opened();
      for (var i = 0; i < ExtractController.maxHistory + 20; i++) {
        c.toggle(1);
      }
      var steps = 0;
      while (c.canUndo) {
        c.undo();
        steps++;
      }
      expect(steps, ExtractController.maxHistory);
    });
  });

  group('the name', () {
    test('follows the mode until the person writes their own', () async {
      final c = await opened();
      expect(c.name, 'Report - Extracted');
      c.setMode(ExtractMode.delete);
      expect(c.name, 'Report - Pages removed');
      c.setMode(ExtractMode.extract);
      expect(c.name, 'Report - Extracted');
      c.setName('Mine');
      c.setMode(ExtractMode.delete);
      expect(c.name, 'Mine');
    });

    test('a bad name turns the button off', () async {
      final c = await opened();
      c.toggle(1);
      c.setName('a/b');
      expect(c.block, RotateBlock.badName);
    });
  });

  group('why it is off', () {
    test(
      'not enough space or memory, from the same guard as the tool',
      () async {
        final c = make();
        resources.freeBytes = 10;
        await c.open();
        await pumpEventQueue();
        c.toggle(1);
        expect(c.block, RotateBlock.notEnoughSpace);
        resources.freeBytes = 1 << 40;
        resources.availableMemoryBytes = 10;
        await c.refreshResources();
        expect(c.block, RotateBlock.notEnoughMemory);
      },
    );

    test('the phone could not be asked', () async {
      final c = make();
      resources.failWith = StateError('no');
      await c.open();
      await pumpEventQueue();
      c.toggle(1);
      expect(c.block, RotateBlock.resourcesUnknown);
    });
  });

  group('the hand-over', () {
    test(
      'the tool takes the open document and the choice survives a resume',
      () async {
        final c = await opened();
        c.toggle(2);
        c.setMode(ExtractMode.delete);
        final taken = c.takeSource();
        expect(taken, isNotNull);
        expect(c.phase, RotatePhase.inUse);
        expect(c.pdf, isNull);
        await c.resume(null); // the file is opened again
        await pumpEventQueue();
        expect(c.phase, RotatePhase.ready);
        expect(c.selected, {2});
        expect(c.mode, ExtractMode.delete);
      },
    );

    test('a document the tool did not use is given back as it was', () async {
      final c = await opened();
      c.toggle(2);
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
