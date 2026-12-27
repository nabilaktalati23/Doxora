// The merge screen (P8-T4, features/pdf_tools/presentation/merge_screen.dart):
// the list and its order (drag and drop, Move up, Move down, Remove), the name,
// why Merge is off, the progress, the result, the errors with Retry, the
// password sheet and the question about an unprotected result, in three
// languages, with large text on a small screen. The run is a fake the test
// drives; the tool itself is tested in merge_operation_test.dart.
import 'dart:async';
import 'dart:typed_data';

import 'package:document_app/core/design/components/doxora_progress.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/merge_operation.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/presentation/merge_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/merge_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_merge.dart';
import '../support/merge_kit.dart';

class _Rig {
  _Rig(this.merge, this.run, this.resources);

  final MergeController merge;
  final FakeRunController run;
  final FakeResources resources;
  final List<Document> opened = [];
  final List<Document> shared = [];
}

Future<_Rig> _pump(
  WidgetTester tester, {
  List<Document> initial = const [],
  List<Document> library = const [],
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
  final merge = MergeController(
    resources: fakeResources,
    resourcePath: '/library',
    loadLibrary: () async => library,
    initial: initial,
  );
  final run = FakeRunController();
  addTearDown(merge.dispose);
  addTearDown(run.dispose);
  final rig = _Rig(merge, run, fakeResources);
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
      home: const Scaffold(body: Text('before the merge')),
    ),
  );
  unawaited(
    Navigator.of(tester.element(find.text('before the merge'))).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MergeScreen(
          merge: merge,
          run: run,
          pickAtStart: pickAtStart,
          createOperation: (title) => PdfMergeOperation(
            title: title,
            opener: FakeMergeOpener({}),
            assembler: FakeAssembler(Uint8List(0)),
            resources: fakeResources,
            resourcePath: '/library',
          ),
          onOpenResult: rig.opened.add,
          onShareResult: (d) async => rig.shared.add(d),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return rig;
}

List<String> _titles(MergeController c) => [for (final d in c.items) d.title];

void main() {
  late SemanticsHandle semantics;

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    semantics = binding.ensureSemantics();
  });

  tearDown(() => semantics.dispose());

  group('before the merge', () {
    testWidgets(
      'with nothing chosen it says what to do and the picker opens at once from Tools',
      (tester) async {
        final a = makeDoc('Alpha', size: 2 * 1024 * 1024);
        final b = makeDoc('Beta', size: 3 * 1024 * 1024);
        final word = makeDoc('Gamma', kind: DocumentKind.word);
        await _pump(tester, library: [a, b, word], pickAtStart: true);
        expect(find.text('Choose PDFs'), findsOneWidget);
        expect(find.text('Alpha'), findsOneWidget);
        expect(find.text('Beta'), findsOneWidget);
        expect(find.text('Gamma'), findsNothing, reason: 'only PDFs');
      },
    );

    testWidgets('the picker adds what is chosen, in the order it was chosen', (
      tester,
    ) async {
      final a = makeDoc('Alpha');
      final b = makeDoc('Beta');
      final rig = await _pump(tester, library: [a, b], pickAtStart: true);
      await tester.tap(find.text('Beta'));
      await tester.pump();
      await tester.tap(find.text('Alpha'));
      await tester.pump();
      expect(find.text('Add 2 files'), findsOneWidget);
      await tester.tap(find.text('Add 2 files'));
      await tester.pumpAndSettle();
      expect(_titles(rig.merge), ['Beta', 'Alpha']);
      expect(find.text('Beta - Merged'), findsOneWidget);
    });

    testWidgets(
      'the picker does not offer what is already in the list and says when nothing is left',
      (tester) async {
        final a = makeDoc('Alpha');
        await _pump(tester, initial: [a], library: [a]);
        await tester.tap(find.text('Add PDFs'));
        await tester.pumpAndSettle();
        expect(
          find.text('There are no other PDFs in your library to add.'),
          findsOneWidget,
        );
      },
    );

    testWidgets('Move down, Move up and Remove change the list', (
      tester,
    ) async {
      final docs = [makeDoc('Alpha'), makeDoc('Beta'), makeDoc('Gamma')];
      final rig = await _pump(tester, initial: docs);
      await tester.tap(find.byTooltip('Move Alpha down'));
      await tester.pump();
      expect(_titles(rig.merge), ['Beta', 'Alpha', 'Gamma']);
      await tester.tap(find.byTooltip('Move Gamma up'));
      await tester.pump();
      expect(_titles(rig.merge), ['Beta', 'Gamma', 'Alpha']);
      await tester.tap(find.byTooltip('Remove Gamma from the list'));
      await tester.pump();
      expect(_titles(rig.merge), ['Beta', 'Alpha']);
    });

    testWidgets('the first cannot move up and the last cannot move down', (
      tester,
    ) async {
      final docs = [makeDoc('Alpha'), makeDoc('Beta')];
      final rig = await _pump(tester, initial: docs);
      await tester.tap(find.byTooltip('Move Alpha up'));
      await tester.tap(find.byTooltip('Move Beta down'));
      await tester.pump();
      expect(_titles(rig.merge), ['Alpha', 'Beta']);
    });

    testWidgets('a long press on a row, then a drag, moves the file', (
      tester,
    ) async {
      final docs = [makeDoc('Alpha'), makeDoc('Beta'), makeDoc('Gamma')];
      final rig = await _pump(tester, initial: docs);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Alpha')),
      );
      await tester.pump(const Duration(milliseconds: 800));
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, 40));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_titles(rig.merge), ['Beta', 'Gamma', 'Alpha']);
    });

    testWidgets(
      'the list reports a drop as the new place once the file is out',
      (tester) async {
        final docs = [makeDoc('Alpha'), makeDoc('Beta'), makeDoc('Gamma')];
        final rig = await _pump(tester, initial: docs);
        final list = tester.widget<ReorderableListView>(
          find.byType(ReorderableListView),
        );
        list.onReorderItem!(0, 2);
        await tester.pump();
        expect(_titles(rig.merge), ['Beta', 'Gamma', 'Alpha']);
      },
    );

    testWidgets('Merge is off with one file and says why, then on with two', (
      tester,
    ) async {
      final a = makeDoc('Alpha');
      final rig = await _pump(tester, initial: [a]);
      expect(find.text('Add at least two PDFs to merge.'), findsOneWidget);
      final merge = find.widgetWithText(FilledButton, 'Merge');
      expect(tester.widget<FilledButton>(merge).onPressed, isNull);
      rig.merge.add([makeDoc('Beta')]);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(merge).onPressed, isNotNull);
      expect(find.text('Add at least two PDFs to merge.'), findsNothing);
    });

    testWidgets(
      'Merge starts the tool with the title in the field and the files in the list order',
      (tester) async {
        final docs = [makeDoc('Alpha'), makeDoc('Beta')];
        final rig = await _pump(tester, initial: docs);
        await tester.enterText(find.byType(TextField), 'Contract');
        await tester.pump();
        await tester.tap(find.text('Merge'));
        await tester.pump();
        expect(rig.run.startedIds, [docs[0].id, docs[1].id]);
        final operation = rig.run.startedWith! as PdfMergeOperation;
        expect(operation.title, 'Contract');
        expect(operation.minInputs, 2);
        expect(operation.maxInputs, 20);
      },
    );

    testWidgets('a name that cannot be used says so and Merge stays off', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        initial: [makeDoc('Alpha'), makeDoc('Beta')],
      );
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      expect(find.text('Enter a name'), findsOneWidget);
      expect(rig.merge.canMerge, isFalse);
    });

    testWidgets(
      'not enough space is said with the numbers and Merge stays off',
      (tester) async {
        final resources = FakeResources(freeBytes: 1024);
        final rig = await _pump(
          tester,
          initial: [makeDoc('Alpha'), makeDoc('Beta')],
          resources: resources,
        );
        expect(find.textContaining('Not enough free space'), findsOneWidget);
        expect(rig.merge.canMerge, isFalse);
      },
    );

    testWidgets('not enough memory is said and Merge stays off', (
      tester,
    ) async {
      final resources = FakeResources(availableMemoryBytes: 1024);
      final rig = await _pump(
        tester,
        initial: [makeDoc('Alpha'), makeDoc('Beta')],
        resources: resources,
      );
      expect(find.textContaining('Not enough memory'), findsOneWidget);
      expect(rig.merge.canMerge, isFalse);
    });

    testWidgets('a phone that cannot be asked does not start the merge', (
      tester,
    ) async {
      final resources = FakeResources()..failWith = StateError('x');
      final rig = await _pump(
        tester,
        initial: [makeDoc('Alpha'), makeDoc('Beta')],
        resources: resources,
      );
      expect(find.textContaining('could not be checked'), findsOneWidget);
      expect(rig.merge.canMerge, isFalse);
    });

    testWidgets('with twenty files it says so and Add PDFs is off', (
      tester,
    ) async {
      final docs = [for (var i = 0; i < 20; i++) makeDoc('D$i')];
      await _pump(tester, initial: docs, size: const Size(360, 1800));
      expect(
        find.text('You can merge up to 20 files at a time.'),
        findsOneWidget,
      );
      final add = find.widgetWithText(FilledButton, 'Add PDFs');
      expect(tester.widget<FilledButton>(add).onPressed, isNull);
      expect(MergeLimits.maxFiles, 20);
    });
  });

  group('while it runs', () {
    testWidgets('opening, then the wait with no percentage, then the writing', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        initial: [makeDoc('Alpha'), makeDoc('Beta')],
      );
      rig.run.set(
        phase: ToolPhase.running,
        progress: const ToolProgress(
          stage: ToolStage.working,
          done: 0,
          total: 1000,
          fraction: 0.05,
        ),
      );
      await tester.pump();
      expect(find.text('Opening file 1 of 2'), findsOneWidget);
      rig.run.set(
        progress: const ToolProgress(
          stage: ToolStage.working,
          done: 100,
          total: 1000,
          fraction: 0.13,
          indeterminate: true,
        ),
      );
      await tester.pump();
      expect(find.text('Putting the pages together…'), findsOneWidget);
      // A bar of unknown length: no percentage is spoken.
      expect(find.byType(DoxoraProgress), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      rig.run.set(
        progress: const ToolProgress(
          stage: ToolStage.working,
          done: 600,
          total: 1000,
          fraction: 0.5,
        ),
      );
      await tester.pump();
      expect(find.text('Writing the merged PDF'), findsOneWidget);
      rig.run.set(
        progress: const ToolProgress(
          stage: ToolStage.checking,
          done: 1,
          total: 1,
          fraction: 0.9,
        ),
      );
      await tester.pump();
      expect(find.text('Checking the merged PDF'), findsOneWidget);
    });

    testWidgets('Cancel stops it and says nothing was saved', (tester) async {
      final rig = await _pump(
        tester,
        initial: [makeDoc('Alpha'), makeDoc('Beta')],
      );
      rig.run.set(phase: ToolPhase.running);
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump();
      expect(rig.run.cancels, 1);
      expect(find.text('Merge cancelled. Nothing was saved.'), findsOneWidget);
      expect(find.text('Merge'), findsWidgets);
    });

    testWidgets('Back is refused while it runs', (tester) async {
      final rig = await _pump(
        tester,
        initial: [makeDoc('Alpha'), makeDoc('Beta')],
      );
      rig.run.set(phase: ToolPhase.running);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Cancel the merge first.'), findsOneWidget);
      expect(find.text('Merge PDFs'), findsOneWidget);
    });
  });

  group('the questions', () {
    testWidgets('a password is typed in the sheet and goes to the run', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        initial: [makeDoc('Alpha'), makeDoc('Beta')],
      );
      rig.run.set(phase: ToolPhase.running);
      rig.run.set(
        passwordRequest: const ToolPasswordRequest(
          title: 'Alpha',
          wrong: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Alpha'), findsWidgets);
      await tester.enterText(find.byType(TextField).last, 'sesame');
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(rig.run.passwords, ['sesame']);
    });

    testWidgets('closing the password sheet gives up', (tester) async {
      final rig = await _pump(
        tester,
        initial: [makeDoc('Alpha'), makeDoc('Beta')],
      );
      rig.run.set(phase: ToolPhase.running);
      rig.run.set(
        passwordRequest: const ToolPasswordRequest(title: 'Alpha', wrong: true),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('That password didn\'t work. Try again.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(rig.run.passwords, [null]);
    });

    testWidgets('the unprotected result must be agreed to; Continue says yes', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        initial: [makeDoc('Alpha'), makeDoc('Beta')],
      );
      rig.run.set(phase: ToolPhase.running);
      rig.run.set(
        confirmRequest: const ToolConfirmRequest(
          ToolConfirmKind.unprotectedResult,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('The merged PDF will not be protected'), findsOneWidget);
      expect(rig.run.confirms, isEmpty, reason: 'nothing is decided yet');
      await tester.tap(find.text('Merge without protection'));
      await tester.pumpAndSettle();
      expect(rig.run.confirms, [true]);
    });

    testWidgets('Cancel, and a tap outside the sheet, say no', (tester) async {
      final rig = await _pump(
        tester,
        initial: [makeDoc('Alpha'), makeDoc('Beta')],
      );
      for (var i = 0; i < 2; i++) {
        rig.run.set(phase: ToolPhase.running);
        rig.run.set(
          confirmRequest: const ToolConfirmRequest(
            ToolConfirmKind.unprotectedResult,
          ),
        );
        await tester.pumpAndSettle();
        if (i == 0) {
          await tester.tap(find.text('Cancel').last);
        } else {
          await tester.tapAt(const Offset(180, 20));
        }
        await tester.pumpAndSettle();
      }
      expect(rig.run.confirms, [false, false]);
    });
  });

  group('the end', () {
    testWidgets('the result says what was made and offers Open and Share', (
      tester,
    ) async {
      final docs = [makeDoc('Alpha'), makeDoc('Beta')];
      final rig = await _pump(tester, initial: docs);
      final made = makeDoc('Alpha - Merged', size: 2 * 1024 * 1024, pages: 7);
      rig.run.set(
        phase: ToolPhase.done,
        result: ToolResult(documents: [made]),
      );
      await tester.pumpAndSettle();
      expect(find.text('PDFs merged'), findsOneWidget);
      expect(find.text('Alpha - Merged'), findsOneWidget);
      expect(find.textContaining('7 pages from 2 files'), findsOneWidget);
      await tester.tap(find.text('Open the PDF'));
      await tester.tap(find.text('Share'));
      await tester.pump();
      expect(rig.opened, [made]);
      expect(rig.shared, [made]);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('before the merge'), findsOneWidget);
    });

    testWidgets(
      'each error is said in words, with the file named when it is about one',
      (tester) async {
        final docs = [makeDoc('Alpha'), makeDoc('Beta')];
        final rig = await _pump(tester, initial: docs);
        Future<void> shows(
          ToolErrorCode code,
          String text, {
          int? input,
          int? needed,
          int? available,
        }) async {
          rig.run.set(
            phase: ToolPhase.failed,
            error: code,
            errorInput: input,
            errorNeeded: needed,
            errorAvailable: available,
          );
          await tester.pumpAndSettle();
          expect(find.text('Could not merge'), findsOneWidget);
          expect(find.textContaining(text), findsOneWidget, reason: code.name);
        }

        await shows(
          ToolErrorCode.inputUnreadable,
          'Beta could not be read',
          input: 1,
        );
        await shows(
          ToolErrorCode.inputMissing,
          'Alpha is no longer in your library',
          input: 0,
        );
        await shows(ToolErrorCode.inputKind, 'Only PDF files can be merged');
        await shows(ToolErrorCode.passwordRequired, 'needs its password');
        await shows(ToolErrorCode.inputChanged, 'changed while merging');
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
        await shows(ToolErrorCode.writeFailed, 'The merge failed');
        await shows(ToolErrorCode.wrongInputCount, 'between 2 and 20');
      },
    );

    testWidgets('Retry runs it again and the way back leads to the list', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        initial: [makeDoc('Alpha'), makeDoc('Beta')],
      );
      rig.run.set(phase: ToolPhase.failed, error: ToolErrorCode.writeFailed);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      expect(rig.run.retries, 1);
      await tester.tap(find.text('Merge PDFs').last);
      await tester.pumpAndSettle();
      expect(rig.run.backs, 1);
      expect(find.text('Merge'), findsWidgets);
    });
  });

  group('languages and sizes', () {
    for (final locale in const [Locale('en'), Locale('tr'), Locale('ar')]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets(
          'the list, the options and the result in ${locale.languageCode} at ${scale}x on a small screen',
          (tester) async {
            final docs = [
              makeDoc('Rental agreement with a long long title'),
              makeDoc('Beta'),
              makeDoc('Gamma'),
            ];
            final rig = await _pump(
              tester,
              initial: docs,
              locale: locale,
              textScale: scale,
              size: const Size(320, 640),
              mode: locale.languageCode == 'ar'
                  ? Brightness.dark
                  : Brightness.light,
            );
            expect(tester.takeException(), isNull);
            rig.run.set(phase: ToolPhase.running);
            await tester.pump();
            expect(tester.takeException(), isNull);
            rig.run.set(
              phase: ToolPhase.done,
              result: ToolResult(documents: [makeDoc('M', pages: 3)]),
            );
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
        initial: [makeDoc('Alpha'), makeDoc('Beta')],
        locale: const Locale('ar'),
      );
      expect(find.text('دمج ملفات PDF'), findsOneWidget);
      final title = tester.getTopRight(find.text('دمج ملفات PDF')).dx;
      expect(title, greaterThan(180), reason: 'the title is on the right');
    });
  });
}
