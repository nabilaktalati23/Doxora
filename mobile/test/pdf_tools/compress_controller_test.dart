// The state of the compress screen before it runs (P8-T8,
// features/pdf_tools/presentation/compress_controller.dart): reading the file
// (and not taking a protected one), the level, the name, why Compress is off,
// and that no document is kept open.
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/features/pdf_tools/domain/compress_level.dart';
import 'package:document_app/features/pdf_tools/presentation/compress_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_controller.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_merge.dart';
import '../support/fake_rotate.dart';
import '../support/merge_kit.dart';

void main() {
  late FakeRotateWorld world;
  late FakeResources resources;

  const path = '/library/report.pdf';

  CompressController make({FakeRotateFile? file, int size = 1024 * 1024}) {
    world.files[path] = file ?? FakeRotateFile(pages: 6);
    resources = FakeResources();
    final c = CompressController(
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

  Future<CompressController> opened({
    FakeRotateFile? file,
    int size = 1024 * 1024,
  }) async {
    final c = make(file: file, size: size);
    await c.open();
    await pumpEventQueue();
    return c;
  }

  setUp(() => world = FakeRotateWorld(Uint8List(0)));

  test(
    'reads the file, lets go of it at once and asks about the signature',
    () async {
      final c = await opened();
      expect(c.phase, RotatePhase.ready);
      expect(c.pageCount, 6);
      expect(c.signed, isFalse);
      expect(c.level, CompressLevel.balanced, reason: 'the default');
      expect(c.title, 'Report - Compressed');
      expect(c.sizeBytes, 1024 * 1024);
      expect(
        world.opened.single.disposed,
        isTrue,
        reason: 'nothing stays open',
      );
      expect(world.signatureChecks, [path]);
      expect(c.block, CompressBlock.none);
      expect(c.canCompress, isTrue);
    },
  );

  test('a signed file is known before Compress can be pressed', () async {
    final c = make(file: FakeRotateFile(pages: 3, signed: true));
    expect(c.block, CompressBlock.notReady);
    await c.open();
    await pumpEventQueue();
    expect(c.signed, isTrue);
  });

  test('a protected file is not taken: no password is asked', () async {
    final c = make(file: FakeRotateFile(pages: 3, password: 'sesame'));
    await c.open();
    await pumpEventQueue();
    expect(c.phase, RotatePhase.failed);
    expect(c.isProtected, isTrue);
    expect(c.canCompress, isFalse);
    expect(world.opens.single.$2, isNull, reason: 'no password was tried');
    expect(world.signatureChecks, isEmpty);
  });

  test('a file that cannot be opened says so and can be tried again', () async {
    final c = make(file: FakeRotateFile(failWith: PdfOpenErrorCode.damaged));
    await c.open();
    await pumpEventQueue();
    expect(c.phase, RotatePhase.failed);
    expect(c.failure, PdfOpenErrorCode.damaged);
    expect(c.isProtected, isFalse);
    expect(c.canCompress, isFalse);
    world.files[path] = FakeRotateFile(pages: 3);
    await c.retry();
    await pumpEventQueue();
    expect(c.phase, RotatePhase.ready);
    expect(c.pageCount, 3);
  });

  test(
    'the level can be changed and the name is theirs once written',
    () async {
      final c = await opened();
      c.setLevel(CompressLevel.strong);
      expect(c.level, CompressLevel.strong);
      c.setName('Mine');
      expect(c.title, 'Mine');
      c.setName('a/b');
      expect(c.block, CompressBlock.badName);
      expect(c.canCompress, isFalse);
    },
  );

  group('why it is off', () {
    test('a file above the largest the tool takes', () async {
      final c = await opened(size: CompressLimits.maxSourceBytes + 1);
      expect(c.block, CompressBlock.tooLarge);
      expect(c.canCompress, isFalse);
    });

    test(
      'not enough space or memory, from the same guard as the tool',
      () async {
        final c = make(size: 100 * 1024 * 1024);
        resources.freeBytes = 10;
        await c.open();
        await pumpEventQueue();
        expect(c.block, CompressBlock.notEnoughSpace);
        expect(c.verdict!.needed, CompressLimits.diskNeeded(100 * 1024 * 1024));
        resources.freeBytes = 1 << 40;
        resources.availableMemoryBytes = 10;
        await c.refreshResources();
        expect(c.block, CompressBlock.notEnoughMemory);
      },
    );

    test('the phone could not be asked', () async {
      final c = make();
      resources.failWith = StateError('no');
      await c.open();
      await pumpEventQueue();
      expect(c.block, CompressBlock.resourcesUnknown);
    });
  });

  test('dispose is safe twice and after a read still going', () async {
    final c = make();
    final reading = c.open();
    c.dispose();
    c.dispose();
    await reading;
  });
}
