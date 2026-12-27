// The split screen (P8-T5, features/pdf_tools/presentation/split_screen.dart):
// the file, the two modes, what the typed ranges are and why they are refused,
// why Split is off, the progress, the questions (password, unprotected, much
// larger), the result with the delete of all the new files and its one Undo,
// and the errors with Retry, in three languages, with large text on a small
// screen. The run is a fake the test drives; the tool itself is tested in
// split_operation_test.dart.
import 'dart:async';
import 'dart:typed_data';

import 'package:document_app/core/design/components/doxora_progress.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/split_operation.dart';
import 'package:document_app/features/pdf_tools/domain/page_ranges.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/presentation/split_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/split_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_merge.dart';
import '../support/merge_kit.dart';

class _Rig {
  _Rig(this.split, this.run, this.resources, this.opener, this.assembler);

  final SplitController split;
  final FakeRunController run;
  final FakeResources resources;
  final FakeMergeOpener opener;
  final FakeAssembler assembler;
}

String _pathOf(Document d) => '/library/${d.id}.pdf';

Future<_Rig> _pump(
  WidgetTester tester, {
  Document? initial,
  List<Document> library = const [],
  Map<String, FakeSource> sources = const {},
  FakeResources? resources,
  bool pickAtStart = false,
  Locale locale = const Locale('en'),
  Brightness mode = Brightness.light,
  double textScale = 1,
  Size size = const Size(360, 780),
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  addTearDown(tester.view.reset);
  final fakeResources = resources ?? FakeResources();
  final opener = FakeMergeOpener(Map.of(sources));
  final assembler = FakeAssembler(Uint8List(0));
  final split = SplitController(
    opener: opener,
    resources: fakeResources,
    resourcePath: '/library',
    resolvePath: _pathOf,
    loadLibrary: () async => library,
    initial: initial,
  );
  final run = FakeRunController();
  addTearDown(split.dispose);
  addTearDown(run.dispose);
  final rig = _Rig(split, run, fakeResources, opener, assembler);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: DoxoraTheme.light(locale),
      darkTheme: DoxoraTheme.dark(locale),
      themeMode: mode == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const Scaffold(body: Text('before the split')),
    ),
  );
  unawaited(
    Navigator.of(tester.element(find.text('before the split'))).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SplitScreen(
          split: split,
          run: run,
          pickAtStart: pickAtStart,
          createOperation: (s) => PdfSplitOperation(
            mode: s.mode,
            baseName: s.title,
            ranges: s.ranges,
            opener: opener,
            assembler: assembler,
            resources: fakeResources,
            resourcePath: '/library',
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return rig;
}

Finder get _splitButton => find.widgetWithText(FilledButton, 'Split');
Finder get _rangesField => find.byType(TextField).first;

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(_rangesField, text);
  await tester.pump();
}

bool _splitOn(WidgetTester tester) =>
    tester.widget<FilledButton>(_splitButton).onPressed != null;

void main() {
  late SemanticsHandle semantics;

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    semantics = binding.ensureSemantics();
  });

  tearDown(() => semantics.dispose());

  group('choosing the file', () {
    testWidgets(
      'with nothing chosen it says what to do; from Tools the list of PDFs opens at once, only PDFs, and one tap chooses',
      (tester) async {
        final a = makeDoc('Alpha', pages: 12);
        final b = makeDoc('Beta', pages: 5);
        final word = makeDoc('Gamma', kind: DocumentKind.word);
        final rig = await _pump(
          tester,
          library: [a, b, word],
          pickAtStart: true,
        );
        expect(find.text('Choose a PDF to split'), findsOneWidget);
        expect(find.text('Gamma'), findsNothing);
        expect(find.text('Add 0 files'), findsNothing, reason: 'single choice');
        await tester.tap(find.text('Beta'));
        await tester.pumpAndSettle();
        expect(rig.split.source, b);
        expect(find.text('5 pages · 1.0 MB'), findsOneWidget);
      },
    );

    testWidgets(
      'the empty screen has Choose a PDF, and Change file picks again',
      (tester) async {
        final a = makeDoc('Alpha', pages: 12);
        final b = makeDoc('Beta', pages: 5);
        final rig = await _pump(tester, library: [a, b]);
        expect(find.text('Choose a PDF'), findsOneWidget);
        await tester.tap(find.text('Choose a PDF'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Alpha'));
        await tester.pumpAndSettle();
        expect(rig.split.source, a);
        await tester.tap(find.text('Change file'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Beta'));
        await tester.pumpAndSettle();
        expect(rig.split.source, b);
      },
    );

    testWidgets(
      'a file whose pages the record does not have is counted by opening it',
      (tester) async {
        final d = makeDoc('Alpha');
        final rig = await _pump(
          tester,
          initial: d,
          sources: {_pathOf(d): FakeSource(pages: 7)},
        );
        expect(find.text('7 pages · 1.0 MB'), findsOneWidget);
        expect(rig.opener.opened.single.disposed, isTrue);
      },
    );

    testWidgets(
      'a protected file is not asked about here; its pages are known later',
      (tester) async {
        final d = makeDoc('Secret');
        final rig = await _pump(
          tester,
          initial: d,
          sources: {_pathOf(d): FakeSource(password: 'x')},
        );
        expect(
          find.text(
            'Protected: the pages are counted when the file is opened.',
          ),
          findsOneWidget,
        );
        await _type(tester, '1-300');
        expect(rig.split.block, SplitBlock.none, reason: 'checked by the tool');
        expect(_splitOn(tester), isTrue);
        await tester.tap(find.text('Every page'));
        await tester.pump();
        expect(
          find.text('The number of files is known when the file is opened.'),
          findsOneWidget,
        );
        expect(_splitOn(tester), isTrue);
      },
    );

    testWidgets('a file that cannot be read says so and Split stays off', (
      tester,
    ) async {
      final d = makeDoc('Broken');
      await _pump(
        tester,
        initial: d,
        sources: {_pathOf(d): FakeSource(failWith: PdfOpenErrorCode.damaged)},
      );
      expect(find.textContaining('could not be read'), findsWidgets);
      expect(_splitOn(tester), isFalse);
    });
  });

  group('the ranges', () {
    late Document doc;

    Future<_Rig> open(WidgetTester tester, {int pages = 12}) {
      doc = makeDoc('Report', pages: pages);
      return _pump(tester, initial: doc);
    }

    testWidgets('Split is off until a range is typed, and says what to type', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Type the pages for each file.'), findsNothing);
      expect(_splitOn(tester), isFalse);
      expect(find.text('Each range becomes its own PDF.'), findsOneWidget);
      expect(find.text('For example 1-3, 5, 8-12'), findsOneWidget);
    });

    testWidgets(
      'good ranges say how many files will be made, with Arabic digits and commas too',
      (tester) async {
        final rig = await open(tester);
        await _type(tester, '1-3,5,8-12');
        expect(find.text('3 files will be made'), findsOneWidget);
        expect(_splitOn(tester), isTrue);
        await _type(tester, '١-٣،٥');
        expect(find.text('2 files will be made'), findsOneWidget);
        expect([for (final r in rig.split.ranges) '$r'], ['1-3', '5']);
        await _type(tester, '4');
        expect(find.text('1 file will be made'), findsOneWidget);
      },
    );

    testWidgets('each refusal says why, in words', (tester) async {
      await open(tester);
      final cases = {
        '1-3,,5': 'A range is empty',
        '1,abc': '"abc" is not a page or a range of pages.',
        '0': '"0": the first page is 1.',
        '2,5-3': '"5-3" goes backwards',
        '1-3,11-13': '"11-13": the file has only 12 pages.',
        '2-4,7,2-4': '2-4 is written twice.',
        '1-5,5-8': '1-5 and 5-8 share pages',
      };
      for (final entry in cases.entries) {
        await _type(tester, entry.key);
        expect(
          find.textContaining(entry.value),
          findsOneWidget,
          reason: entry.key,
        );
        expect(_splitOn(tester), isFalse, reason: entry.key);
        expect(find.textContaining('files will be made'), findsNothing);
      }
    });

    testWidgets('a file with one page says "1 page" in the refusal', (
      tester,
    ) async {
      await open(tester, pages: 1);
      await _type(tester, '2');
      expect(find.textContaining('the file has only 1 page.'), findsOneWidget);
    });

    testWidgets('more ranges than one run may make is refused with the limit', (
      tester,
    ) async {
      await open(tester, pages: 500);
      await _type(tester, [for (var i = 1; i <= 201; i++) i].join(','));
      expect(
        find.text(
          'That would make 201 files; at most 200 can be made at a time.',
        ),
        findsOneWidget,
      );
      expect(_splitOn(tester), isFalse);
    });

    testWidgets(
      'Split starts the tool with the mode, the ranges and the name',
      (tester) async {
        final rig = await open(tester);
        await _type(tester, '8-9, 1-3');
        await tester.enterText(find.byType(TextField).last, 'Contract');
        await tester.pump();
        await tester.tap(_splitButton);
        await tester.pump();
        expect(rig.run.startedIds, [doc.id]);
        final op = rig.run.startedWith! as PdfSplitOperation;
        expect(op.mode, SplitMode.ranges);
        expect([for (final r in op.ranges) '$r'], ['8-9', '1-3']);
        expect(op.baseName, 'Contract');
        expect(op.minInputs, 1);
        expect(op.maxInputs, 1);
      },
    );

    testWidgets(
      'the name follows the file until it is typed, and a bad name keeps Split off',
      (tester) async {
        final rig = await open(tester);
        expect(find.text('Report'), findsWidgets);
        await _type(tester, '1');
        await tester.enterText(find.byType(TextField).last, '');
        await tester.pump();
        expect(find.text('Enter a name'), findsOneWidget);
        expect(rig.split.canSplit, isFalse);
      },
    );
  });

  group('every page', () {
    testWidgets(
      'says what it does, how many files, and starts with no ranges',
      (tester) async {
        final doc = makeDoc('Report', pages: 9);
        final rig = await _pump(tester, initial: doc);
        await tester.tap(find.text('Every page'));
        await tester.pump();
        expect(find.text('Each page becomes its own PDF.'), findsOneWidget);
        expect(find.text('9 files will be made'), findsOneWidget);
        expect(find.byType(TextField), findsOneWidget, reason: 'only the name');
        expect(_splitOn(tester), isTrue);
        await tester.tap(_splitButton);
        await tester.pump();
        final op = rig.run.startedWith! as PdfSplitOperation;
        expect(op.mode, SplitMode.everyPage);
        expect(op.ranges, isEmpty);
      },
    );

    testWidgets('more than two hundred pages is refused with the numbers', (
      tester,
    ) async {
      await _pump(tester, initial: makeDoc('Huge', pages: 201));
      await tester.tap(find.text('Every page'));
      await tester.pump();
      expect(
        find.textContaining(
          'This file has 201 pages. Every page makes at most 200 files',
        ),
        findsOneWidget,
      );
      expect(_splitOn(tester), isFalse);
    });

    testWidgets('exactly two hundred is allowed', (tester) async {
      await _pump(tester, initial: makeDoc('Big', pages: 200));
      await tester.tap(find.text('Every page'));
      await tester.pump();
      expect(find.text('200 files will be made'), findsOneWidget);
      expect(_splitOn(tester), isTrue);
    });
  });

  group('the phone', () {
    testWidgets(
      'not enough space is said with the numbers and Split stays off',
      (tester) async {
        final rig = await _pump(
          tester,
          initial: makeDoc('Report', pages: 9),
          resources: FakeResources(freeBytes: 1024),
        );
        await _type(tester, '1-3');
        expect(find.textContaining('Not enough free space'), findsOneWidget);
        expect(rig.split.canSplit, isFalse);
      },
    );

    testWidgets('not enough memory is said and Split stays off', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        initial: makeDoc('Report', pages: 9),
        resources: FakeResources(availableMemoryBytes: 1024),
      );
      await _type(tester, '1-3');
      expect(find.textContaining('Not enough memory'), findsOneWidget);
      expect(rig.split.canSplit, isFalse);
    });

    testWidgets('a phone that cannot be asked does not start the split', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        initial: makeDoc('Report', pages: 9),
        resources: FakeResources()..failWith = StateError('x'),
      );
      await _type(tester, '1-3');
      expect(find.textContaining('could not be checked'), findsOneWidget);
      expect(rig.split.canSplit, isFalse);
    });
  });

  group('while it runs', () {
    testWidgets('opening, then the file being made, then the saving', (
      tester,
    ) async {
      final rig = await _pump(tester, initial: makeDoc('Report', pages: 9));
      rig.run.set(phase: ToolPhase.running);
      await tester.pump();
      expect(find.text('Opening the file'), findsOneWidget);
      rig.run.set(
        progress: const ToolProgress(
          stage: ToolStage.working,
          done: 1,
          total: 3,
          fraction: 0.33,
        ),
      );
      await tester.pump();
      expect(find.text('Making file 2 of 3'), findsOneWidget);
      expect(find.byType(DoxoraProgress), findsOneWidget);
      rig.run.set(
        progress: const ToolProgress(
          stage: ToolStage.checking,
          done: 3,
          total: 3,
          fraction: 0.95,
        ),
      );
      await tester.pump();
      expect(find.text('Saving the new files'), findsOneWidget);
    });

    testWidgets('Cancel stops it and says nothing was saved', (tester) async {
      final rig = await _pump(tester, initial: makeDoc('Report', pages: 9));
      rig.run.set(phase: ToolPhase.running);
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump();
      expect(rig.run.cancels, 1);
      expect(find.text('Split cancelled. Nothing was saved.'), findsOneWidget);
    });

    testWidgets('Back is refused while it runs', (tester) async {
      final rig = await _pump(tester, initial: makeDoc('Report', pages: 9));
      rig.run.set(phase: ToolPhase.running);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Cancel the split first.'), findsOneWidget);
    });
  });

  group('the questions', () {
    testWidgets('a password goes to the run', (tester) async {
      final rig = await _pump(tester, initial: makeDoc('Report', pages: 9));
      rig.run.set(phase: ToolPhase.running);
      rig.run.set(
        passwordRequest: const ToolPasswordRequest(
          title: 'Report',
          wrong: false,
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'sesame');
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(rig.run.passwords, ['sesame']);
    });

    testWidgets(
      'the unprotected outputs must be agreed to; Continue says yes',
      (tester) async {
        final rig = await _pump(tester, initial: makeDoc('Report', pages: 9));
        rig.run.set(phase: ToolPhase.running);
        rig.run.set(
          confirmRequest: const ToolConfirmRequest(
            ToolConfirmKind.unprotectedResult,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('The new files will not be protected'),
          findsOneWidget,
        );
        expect(rig.run.confirms, isEmpty);
        await tester.tap(find.text('Split without protection'));
        await tester.pumpAndSettle();
        expect(rig.run.confirms, [true]);
      },
    );

    testWidgets(
      'much larger outputs are asked about with both sizes; Cancel says no',
      (tester) async {
        final rig = await _pump(
          tester,
          initial: makeDoc('Report', pages: 9, size: 3 * 1024 * 1024),
        );
        rig.run.set(phase: ToolPhase.running);
        rig.run.set(
          confirmRequest: const ToolConfirmRequest(
            ToolConfirmKind.largeResult,
            bytes: 600 * 1024 * 1024,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('The new files will be much larger'), findsOneWidget);
        expect(find.textContaining('600 MB'), findsOneWidget);
        expect(find.textContaining('3.0 MB'), findsWidgets);
        await tester.tap(find.text('Cancel').last);
        await tester.pumpAndSettle();
        expect(rig.run.confirms, [false]);
        rig.run.set(
          confirmRequest: const ToolConfirmRequest(
            ToolConfirmKind.largeResult,
            bytes: 600 * 1024 * 1024,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(rig.run.confirms, [false, true]);
      },
    );
  });

  group('the end', () {
    Future<_Rig> done(WidgetTester tester, {int count = 3}) async {
      final rig = await _pump(tester, initial: makeDoc('Report', pages: 9));
      rig.run.set(
        phase: ToolPhase.done,
        result: ToolResult(
          documents: [
            for (var i = 0; i < count; i++)
              makeDoc('Report_part_00${i + 1}', size: 1024 * 1024, pages: 3),
          ],
        ),
      );
      await tester.pumpAndSettle();
      return rig;
    }

    testWidgets(
      'the result says how many files and that the original is untouched',
      (tester) async {
        await done(tester);
        expect(find.text('PDF split'), findsOneWidget);
        expect(find.text('3 files, 3.0 MB'), findsOneWidget);
        expect(
          find.text(
            'The original was not changed. The new files are in Files.',
          ),
          findsOneWidget,
        );
        expect(find.text('Delete all 3 new files'), findsOneWidget);
      },
    );

    testWidgets(
      'Delete all moves them all at once and Undo brings them all back',
      (tester) async {
        final rig = await done(tester);
        await tester.tap(find.text('Delete all 3 new files'));
        await tester.pumpAndSettle();
        expect(rig.run.discards, 1);
        expect(
          find.text('3 new files were moved to the trash.'),
          findsOneWidget,
        );
        expect(find.text('Delete all 3 new files'), findsNothing);
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(rig.run.restores, 1);
        expect(find.text('Delete all 3 new files'), findsOneWidget);
        expect(find.text('3 new files were moved to the trash.'), findsNothing);
      },
    );

    testWidgets('one file says "the new file"', (tester) async {
      await done(tester, count: 1);
      expect(find.text('Delete the new file'), findsOneWidget);
      await tester.tap(find.text('Delete the new file'));
      await tester.pumpAndSettle();
      expect(find.text('The new file was moved to the trash.'), findsOneWidget);
    });

    testWidgets('a delete that cannot be done says so and changes nothing', (
      tester,
    ) async {
      final rig = await done(tester);
      rig.run.discardFailure = StateError('db');
      await tester.tap(find.text('Delete all 3 new files'));
      await tester.pumpAndSettle();
      expect(find.text('Delete all 3 new files'), findsOneWidget);
      expect(find.byType(SnackBar), findsWidgets);
    });

    testWidgets('Done leaves the screen', (tester) async {
      await done(tester);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('before the split'), findsOneWidget);
    });

    testWidgets('each error is said in words', (tester) async {
      final rig = await _pump(tester, initial: makeDoc('Report', pages: 9));
      Future<void> shows(
        ToolErrorCode code,
        String text, {
        int? needed,
        int? available,
      }) async {
        rig.run.set(
          phase: ToolPhase.failed,
          error: code,
          errorNeeded: needed,
          errorAvailable: available,
        );
        await tester.pumpAndSettle();
        expect(find.text('Could not split'), findsOneWidget);
        expect(find.textContaining(text), findsOneWidget, reason: code.name);
      }

      await shows(ToolErrorCode.inputUnreadable, 'Report could not be read');
      await shows(ToolErrorCode.inputMissing, 'no longer in your library');
      await shows(ToolErrorCode.passwordRequired, 'needs its password');
      await shows(
        ToolErrorCode.inputChanged,
        'changed while it was being split',
      );
      await shows(ToolErrorCode.outputInvalid, 'did not pass its check');
      await shows(ToolErrorCode.noSpace, 'ran out of space');
      await shows(
        ToolErrorCode.notEnoughSpace,
        'Not enough free space',
        needed: 500 * 1024 * 1024,
        available: 100 * 1024 * 1024,
      );
      await shows(
        ToolErrorCode.notEnoughMemory,
        'Not enough memory',
        needed: 500 * 1024 * 1024,
        available: 100 * 1024 * 1024,
      );
      await shows(ToolErrorCode.resourcesUnknown, 'could not be checked');
      await shows(
        ToolErrorCode.pagesOutOfRange,
        'The file has only 10 pages.',
        available: 10,
      );
      await shows(
        ToolErrorCode.tooManyOutputs,
        'That would make 201 files',
        needed: 201,
        available: 200,
      );
      await shows(ToolErrorCode.writeFailed, 'The split failed');
    });

    testWidgets('Retry runs it again and the way back leads to the options', (
      tester,
    ) async {
      final rig = await _pump(tester, initial: makeDoc('Report', pages: 9));
      rig.run.set(phase: ToolPhase.failed, error: ToolErrorCode.writeFailed);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      expect(rig.run.retries, 1);
      await tester.tap(find.text('Split PDF').last);
      await tester.pumpAndSettle();
      expect(rig.run.backs, 1);
      expect(find.text('Every page'), findsOneWidget);
    });
  });

  group('languages and sizes', () {
    for (final locale in const [Locale('en'), Locale('tr'), Locale('ar')]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets(
          'the options, the refusals and the result in ${locale.languageCode} at ${scale}x on a small screen',
          (tester) async {
            final rig = await _pump(
              tester,
              initial: makeDoc(
                'Rental agreement with a long long title',
                pages: 12,
              ),
              locale: locale,
              textScale: scale,
              size: const Size(320, 640),
              mode: locale.languageCode == 'ar'
                  ? Brightness.dark
                  : Brightness.light,
            );
            expect(tester.takeException(), isNull);
            for (final text in [
              '1-3,5',
              '1-5,5-8',
              '2,5-3',
              '1-3,11-13',
              '0',
            ]) {
              await _type(tester, text);
              expect(tester.takeException(), isNull, reason: text);
            }
            rig.split.setMode(SplitMode.everyPage);
            await tester.pump();
            expect(tester.takeException(), isNull);
            rig.split.setMode(SplitMode.ranges);
            await tester.pump();
            rig.run.set(phase: ToolPhase.running);
            await tester.pump();
            expect(tester.takeException(), isNull);
            rig.run.set(
              phase: ToolPhase.done,
              result: ToolResult(
                documents: [
                  for (var i = 0; i < 3; i++) makeDoc('M$i', pages: 3),
                ],
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            await rig.run.discardResult();
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            rig.run.set(
              phase: ToolPhase.failed,
              error: ToolErrorCode.notEnoughSpace,
              errorNeeded: 1 << 30,
              errorAvailable: 1 << 20,
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('in Arabic the screen reads right to left', (tester) async {
      await _pump(
        tester,
        initial: makeDoc('Alpha', pages: 4),
        locale: const Locale('ar'),
      );
      expect(find.text('تقسيم ملف PDF'), findsOneWidget);
      final title = tester.getTopRight(find.text('تقسيم ملف PDF')).dx;
      expect(title, greaterThan(180), reason: 'the title is on the right');
    });
  });
}
