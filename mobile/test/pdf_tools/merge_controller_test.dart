// The list of a merge before it runs (P8-T4, features/pdf_tools/presentation/
// merge_controller.dart): which PDFs, never twice, never more than twenty, the
// order, the name, and why Merge is off.
import 'dart:async';

import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/presentation/merge_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_merge.dart';
import '../support/merge_kit.dart';

void main() {
  late FakeResources resources;
  late List<Document> library;

  MergeController controller({List<Document> initial = const []}) =>
      MergeController(
        resources: resources,
        resourcePath: '/library',
        loadLibrary: () async => library,
        initial: initial,
      );

  setUp(() {
    resources = FakeResources();
    library = [];
  });

  group('the list', () {
    test('only PDFs that have a file, each once', () {
      final a = makeDoc('A');
      final word = makeDoc('W', kind: DocumentKind.word);
      final scanWithoutPdf = makeDoc('S', size: 0, source: DocumentSource.scan);
      final scanWithPdf = makeDoc('P', source: DocumentSource.scan);
      final c = controller();
      expect(c.add([a, word, scanWithoutPdf, scanWithPdf, a]), 2);
      expect(c.items, [a, scanWithPdf]);
      expect(c.add([a]), 0);
      expect(c.contains(a.id), isTrue);
      c.dispose();
    });

    test('at most twenty; the twenty-first is not added', () {
      final docs = [for (var i = 0; i < 25; i++) makeDoc('D$i')];
      final c = controller();
      expect(c.add(docs), 20);
      expect(c.count, MergeLimits.maxFiles);
      expect(c.isFull, isTrue);
      expect(c.room, 0);
      expect(c.add([makeDoc('late')]), 0);
      c.remove(docs.first.id);
      expect(c.room, 1);
      expect(c.add([makeDoc('late')]), 1);
      c.dispose();
    });

    test('the order is the one it was given, and can be changed by Move up and Move down', () {
      final docs = [
        for (final t in ['A', 'B', 'C']) makeDoc(t),
      ];
      final c = controller(initial: docs);
      expect(c.items.map((d) => d.title), ['A', 'B', 'C']);
      c.moveUp(docs[2].id);
      expect(c.items.map((d) => d.title), ['A', 'C', 'B']);
      c.moveDown(docs[0].id);
      expect(c.items.map((d) => d.title), ['C', 'A', 'B']);
      c.moveUp(docs[1].id);
      c.moveUp(docs[1].id);
      c.moveUp(docs[1].id);
      expect(c.items.map((d) => d.title), [
        'B',
        'C',
        'A',
      ], reason: 'the first stays first, the last stays last');
      c.moveDown(docs[0].id);
      expect(c.items.map((d) => d.title), ['B', 'C', 'A']);
      expect(c.ids, [for (final d in c.items) d.id]);
      c.dispose();
    });

    test(
      'drag and drop: the new index is the place once the file is taken out',
      () {
        final docs = [
          for (final t in ['A', 'B', 'C', 'D']) makeDoc(t),
        ];
        final c = controller(initial: docs);
        c.reorder(0, 2);
        expect(c.items.map((d) => d.title), ['B', 'C', 'A', 'D']);
        c.reorder(3, 0);
        expect(c.items.map((d) => d.title), ['D', 'B', 'C', 'A']);
        c.reorder(1, 1);
        c.reorder(9, 0);
        c.reorder(0, 9);
        expect(c.items.map((d) => d.title), ['D', 'B', 'C', 'A']);
        c.dispose();
      },
    );

    test('a file can be taken out', () {
      final docs = [
        for (final t in ['A', 'B']) makeDoc(t),
      ];
      final c = controller(initial: docs);
      c.remove(docs[0].id);
      expect(c.items, [docs[1]]);
      c.remove('not there');
      expect(c.count, 1);
      c.dispose();
    });

    test('the sizes add up', () {
      final c = controller(
        initial: [makeDoc('A', size: 100), makeDoc('B', size: 250)],
      );
      expect(c.sumBytes, 350);
      c.dispose();
    });

    test(
      'the candidates are the PDFs of the library that are not in the list',
      () async {
        final a = makeDoc('A');
        final b = makeDoc('B');
        final word = makeDoc('W', kind: DocumentKind.word);
        library = [a, b, word];
        final c = controller(initial: [a]);
        expect(await c.candidates(), [b]);
        c.dispose();
      },
    );
  });

  group('the name', () {
    test(
      'starts as the first title and " - Merged" and follows the first file',
      () {
        final a = makeDoc('Report');
        final b = makeDoc('Notes');
        final c = controller(initial: [a, b]);
        expect(c.name, 'Report - Merged');
        c.moveUp(b.id);
        expect(c.name, 'Notes - Merged');
        c.dispose();
      },
    );

    test('characters a file cannot have are replaced', () {
      final c = controller(initial: [makeDoc('Bill: 12:30'), makeDoc('B')]);
      expect(c.name, 'Bill. 12.30 - Merged');
      expect(c.nameProblem, isNull);
      c.dispose();
    });

    test('once the person types a name it stays theirs', () {
      final a = makeDoc('A');
      final b = makeDoc('B');
      final c = controller(initial: [a, b]);
      c.setName('My file');
      c.moveUp(b.id);
      expect(c.name, 'My file');
      expect(c.title, 'My file');
      c.dispose();
    });

    test('a name that cannot be used stops Merge', () async {
      final c = controller(initial: [makeDoc('A'), makeDoc('B')]);
      await c.refreshResources();
      expect(c.canMerge, isTrue);
      c.setName('   ');
      expect(c.block, MergeBlock.badName);
      c.setName('a/b');
      expect(c.block, MergeBlock.badName);
      c.setName('fine');
      expect(c.canMerge, isTrue);
      c.dispose();
    });
  });

  group('why Merge is off', () {
    test('fewer than two files', () async {
      final c = controller(initial: [makeDoc('A')]);
      await c.refreshResources();
      expect(c.block, MergeBlock.needTwo);
      expect(c.canMerge, isFalse);
      c.dispose();
    });

    test('the phone is asked again whenever the list changes', () async {
      final c = controller(
        initial: [makeDoc('A', size: 10), makeDoc('B', size: 10)],
      );
      await c.refreshResources();
      final reads = resources.paths.length;
      c.add([makeDoc('C')]);
      await c.refreshResources();
      expect(resources.paths.length, greaterThan(reads));
      expect(resources.paths.toSet(), {'/library'});
      c.dispose();
    });

    test('not enough space, with the numbers', () async {
      final a = makeDoc('A', size: 100 * 1024 * 1024);
      final b = makeDoc('B', size: 100 * 1024 * 1024);
      resources.freeBytes = 10;
      final c = controller(initial: [a, b]);
      await c.refreshResources();
      expect(c.block, MergeBlock.notEnoughSpace);
      expect(c.verdict!.needed, MergeLimits.diskNeeded(200 * 1024 * 1024));
      expect(c.verdict!.available, 10);
      c.dispose();
    });

    test('not enough memory', () async {
      final a = makeDoc('A', size: 100 * 1024 * 1024);
      final b = makeDoc('B', size: 100 * 1024 * 1024);
      resources.availableMemoryBytes = 1000;
      final c = controller(initial: [a, b]);
      await c.refreshResources();
      expect(c.block, MergeBlock.notEnoughMemory);
      c.dispose();
    });

    test('a phone that cannot be asked', () async {
      resources.failWith = StateError('no channel');
      final c = controller(initial: [makeDoc('A'), makeDoc('B')]);
      await c.refreshResources();
      expect(c.block, MergeBlock.resourcesUnknown);
      expect(c.canMerge, isFalse);
      c.dispose();
    });

    test('while the phone is being asked Merge waits', () async {
      final gate = Completer<void>();
      final slow = _SlowResources(gate.future);
      final c = MergeController(
        resources: slow,
        resourcePath: '/library',
        loadLibrary: () async => library,
        initial: [makeDoc('A'), makeDoc('B')],
      );
      expect(c.block, MergeBlock.checking);
      gate.complete();
      await c.refreshResources();
      await Future<void>.delayed(Duration.zero);
      expect(c.block, MergeBlock.none);
      c.dispose();
    });

    test('an old answer never replaces a newer one', () async {
      final first = Completer<void>();
      final second = Completer<void>();
      final slow = _SlowResources.sequence(
        [first.future, second.future],
        [
          const ResourceSnapshot(
            freeBytes: 0,
            availableMemoryBytes: 0,
            memoryThresholdBytes: 0,
            lowMemory: false,
          ),
          ResourceSnapshot(
            freeBytes: 1 << 40,
            availableMemoryBytes: 1 << 40,
            memoryThresholdBytes: 0,
            lowMemory: false,
          ),
        ],
      );
      final c = MergeController(
        resources: slow,
        resourcePath: '/library',
        loadLibrary: () async => library,
        initial: [makeDoc('A'), makeDoc('B')],
      );
      final newer = c.refreshResources();
      second.complete();
      await newer;
      first.complete();
      await Future<void>.delayed(Duration.zero);
      expect(
        c.block,
        MergeBlock.none,
        reason: 'the first answer came late and is ignored',
      );
      c.dispose();
    });
  });
}

class _SlowResources implements DeviceResources {
  _SlowResources(Future<void> gate)
    : _gates = [gate],
      _answers = [
        ResourceSnapshot(
          freeBytes: 1 << 40,
          availableMemoryBytes: 1 << 40,
          memoryThresholdBytes: 0,
          lowMemory: false,
        ),
      ];

  _SlowResources.sequence(this._gates, this._answers);

  final List<Future<void>> _gates;
  final List<ResourceSnapshot> _answers;
  int _next = 0;

  @override
  Future<ResourceSnapshot> read(String path) async {
    final i = _next < _gates.length ? _next : _gates.length - 1;
    _next++;
    await _gates[i];
    return _answers[i];
  }
}
