// The rotate screen (P8-T6, features/pdf_tools/presentation/rotate_screen.dart):
// the pages and their selection, the turns and their undo, redo and reset, why
// Rotate is off, the password of a protected file, the warning for a signed
// file, the progress, the result with the delete of the new file and its Undo,
// and the errors with Retry, in three languages, both themes and with large
// text on a small screen. The run is a fake the test drives; the tool itself is
// tested in rotate_operation_test.dart.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/rotate_operation.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_merge.dart';
import '../support/fake_rotate.dart';
import '../support/merge_kit.dart';

class _Rig {
  _Rig(this.rotate, this.run, this.world, this.resources, this.document);

  final RotateController rotate;
  final FakeRunController run;
  final FakeRotateWorld world;
  final FakeResources resources;
  final Document document;
  final List<Document> opened = [];
  final List<Document> shared = [];
}

const _path = '/library/report.pdf';

Future<_Rig> _pump(
  WidgetTester tester, {
  FakeRotateFile? file,
  int size = 3 * 1024 * 1024,
  FakeResources? resources,
  Locale locale = const Locale('en'),
  Brightness mode = Brightness.light,
  double textScale = 1,
  Size screen = const Size(360, 780),
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = screen * 3;
  addTearDown(tester.view.reset);
  final world = FakeRotateWorld(Uint8List(0))
    ..files[_path] = file ?? FakeRotateFile(pages: 12);
  final fakeResources = resources ?? FakeResources();
  final document = makeDoc('Report', size: size);
  final rotate = RotateController(
    document: document,
    file: File(_path),
    opener: world,
    resources: fakeResources,
    resourcePath: '/library',
    signatures: world,
  );
  final run = FakeRunController();
  addTearDown(rotate.dispose);
  addTearDown(run.dispose);
  final rig = _Rig(rotate, run, world, fakeResources, document);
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
      home: const Scaffold(body: Text('before the rotation')),
    ),
  );
  unawaited(
    Navigator.of(tester.element(find.text('before the rotation'))).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => RotateScreen(
          rotate: rotate,
          run: run,
          thumbnails: const FakePageThumbnails(),
          createOperation: (title, turns, source, signed) => PdfRotateOperation(
            title: title,
            quarterTurns: turns,
            opener: world,
            assembler: world,
            resources: fakeResources,
            resourcePath: '/library',
            signatures: world,
            signed: signed,
            source: source,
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

Finder get _rotateButton => find.widgetWithText(FilledButton, 'Rotate');

bool _rotateOn(WidgetTester tester) =>
    tester.widget<FilledButton>(_rotateButton).onPressed != null;

/// The tile of a page: the text of its number under the picture.
Finder _tile(int page) => find.text('thumb $page');

void main() {
  late SemanticsHandle semantics;

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    semantics = binding.ensureSemantics();
  });

  tearDown(() => semantics.dispose());

  group('the pages', () {
    testWidgets(
      'the file is opened, its pages are drawn and nothing is turned',
      (tester) async {
        final rig = await _pump(tester);
        expect(find.text('Rotate pages'), findsOneWidget);
        expect(find.text('Report'), findsWidgets);
        expect(find.text('12 pages, 3.0 MB'), findsOneWidget);
        expect(_tile(1), findsOneWidget);
        expect(_tile(6), findsOneWidget);
        expect(find.text('No page selected'), findsOneWidget);
        expect(find.text('Turn at least one page.'), findsOneWidget);
        expect(_rotateOn(tester), isFalse);
        expect(rig.world.opened, hasLength(1));
      },
    );

    testWidgets('a tap selects a page, a second tap clears it', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(_tile(2));
      await tester.pump();
      expect(find.text('1 page selected'), findsOneWidget);
      expect(rig.rotate.selected, {2});
      await tester.tap(_tile(3));
      await tester.pump();
      expect(find.text('2 pages selected'), findsOneWidget);
      await tester.tap(_tile(2));
      await tester.pump();
      expect(rig.rotate.selected, {3});
    });

    testWidgets('Select all and Clear selection', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.text('Select all'));
      await tester.pump();
      expect(rig.rotate.selected.length, 12);
      expect(find.text('12 pages selected'), findsOneWidget);
      expect(find.text('Clear selection'), findsOneWidget);
      await tester.tap(find.text('Clear selection'));
      await tester.pump();
      expect(rig.rotate.selected, isEmpty);
    });

    testWidgets('the turn buttons are off until a page is selected', (
      tester,
    ) async {
      await _pump(tester);
      Finder button(String label) => find.widgetWithText(FilledButton, label);
      expect(
        tester.widget<FilledButton>(button('Turn right')).onPressed,
        isNull,
      );
      expect(
        tester.widget<FilledButton>(button('Turn left')).onPressed,
        isNull,
      );
      await tester.tap(_tile(1));
      await tester.pump();
      expect(
        tester.widget<FilledButton>(button('Turn right')).onPressed,
        isNotNull,
      );
    });
  });

  group('turning', () {
    testWidgets(
      'Turn right and Turn left change the selected pages and say so',
      (tester) async {
        final rig = await _pump(tester);
        await tester.tap(_tile(1));
        await tester.tap(_tile(2));
        await tester.pump();
        await tester.tap(find.text('Turn right'));
        await tester.pump();
        expect(rig.rotate.quarterTurns.take(3), [1, 1, 0]);
        expect(find.text('1 · 90°'), findsOneWidget);
        expect(find.text('2 · 90°'), findsOneWidget);
        expect(find.text('2 pages will be turned'), findsOneWidget);
        await tester.tap(find.text('Turn left'));
        await tester.tap(find.text('Turn left'));
        await tester.pumpAndSettle();
        expect(rig.rotate.quarterTurns.take(2), [3, 3]);
        expect(find.text('1 · 270°'), findsOneWidget);
      },
    );

    testWidgets('the button on a page turns only that page', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.byTooltip('Turn page 4 right'));
      await tester.pump();
      expect(rig.rotate.quarterTurns[3], 1);
      expect(rig.rotate.selected, isEmpty);
      expect(find.text('1 page will be turned'), findsOneWidget);
    });

    testWidgets('the picture of a turned page is drawn turned', (tester) async {
      await _pump(tester);
      await tester.tap(find.byTooltip('Turn page 1 right'));
      await tester.pumpAndSettle();
      final rotation = tester.widget<AnimatedRotation>(
        find
            .ancestor(of: _tile(1), matching: find.byType(AnimatedRotation))
            .first,
      );
      expect(rotation.turns, 0.25);
    });

    testWidgets('Undo, Redo and Reset', (tester) async {
      final rig = await _pump(tester);
      Finder button(String label) => find.widgetWithText(FilledButton, label);
      expect(find.text('Undo'), findsOneWidget);
      await tester.tap(find.byTooltip('Turn page 1 right'));
      await tester.tap(find.byTooltip('Turn page 2 right'));
      await tester.pump();
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(rig.rotate.quarterTurns.take(2), [1, 0]);
      await tester.tap(find.text('Redo'));
      await tester.pump();
      expect(rig.rotate.quarterTurns.take(2), [1, 1]);
      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(rig.rotate.changedCount, 0);
      expect(button('Rotate'), findsOneWidget);
      expect(_rotateOn(tester), isFalse);
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(rig.rotate.changedCount, 2, reason: 'Reset can be undone');
    });
  });

  group('Rotate', () {
    testWidgets(
      'starts the tool with the turns, the name and the open document',
      (tester) async {
        final rig = await _pump(tester);
        final pdf = rig.rotate.pdf;
        await tester.tap(find.byTooltip('Turn page 2 right'));
        await tester.tap(find.byTooltip('Turn page 5 right'));
        await tester.tap(find.byTooltip('Turn page 5 right'));
        await tester.pump();
        await tester.enterText(find.byType(TextField), 'Fixed');
        await tester.pump();
        expect(_rotateOn(tester), isTrue);
        await tester.tap(_rotateButton);
        await tester.pump();
        expect(rig.run.startedIds, [rig.document.id]);
        final op = rig.run.startedWith! as PdfRotateOperation;
        expect(op.title, 'Fixed');
        expect(op.quarterTurns, [0, 1, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0]);
        expect(op.minInputs, 1);
        expect(op.maxInputs, 1);
        expect(
          op.reclaim(),
          same(pdf),
          reason: 'the open document was handed over',
        );
        expect(rig.rotate.phase, RotatePhase.inUse);
      },
    );

    testWidgets('a name that cannot be used says so and keeps Rotate off', (
      tester,
    ) async {
      final rig = await _pump(tester);
      await tester.tap(find.byTooltip('Turn page 1 right'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      expect(find.text('Enter a name'), findsOneWidget);
      expect(rig.rotate.canRotate, isFalse);
    });

    testWidgets(
      'not enough space, not enough memory, a phone that cannot be asked',
      (tester) async {
        var rig = await _pump(
          tester,
          resources: FakeResources(freeBytes: 1024),
        );
        await tester.tap(find.byTooltip('Turn page 1 right'));
        await tester.pump();
        expect(find.textContaining('Not enough free space'), findsOneWidget);
        expect(_rotateOn(tester), isFalse);
        expect(rig.rotate.canRotate, isFalse);
      },
    );

    testWidgets('not enough memory', (tester) async {
      final rig = await _pump(
        tester,
        resources: FakeResources(availableMemoryBytes: 1024),
      );
      await tester.tap(find.byTooltip('Turn page 1 right'));
      await tester.pump();
      expect(find.textContaining('Not enough memory'), findsOneWidget);
      expect(rig.rotate.canRotate, isFalse);
    });

    testWidgets('a phone that cannot be asked does not start it', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        resources: FakeResources()..failWith = StateError('x'),
      );
      await tester.tap(find.byTooltip('Turn page 1 right'));
      await tester.pump();
      expect(find.textContaining('could not be checked'), findsOneWidget);
      expect(rig.rotate.canRotate, isFalse);
    });
  });

  group('a protected file', () {
    testWidgets('the password is typed in the sheet and opens the pages', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        file: FakeRotateFile(pages: 4, password: 'sesame'),
      );
      expect(rig.rotate.phase, RotatePhase.needsPassword);
      await tester.enterText(find.byType(TextField).last, 'sesame');
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(rig.rotate.phase, RotatePhase.ready);
      expect(_tile(1), findsOneWidget);
    });

    testWidgets('a wrong password is said and asked again', (tester) async {
      await _pump(tester, file: FakeRotateFile(pages: 4, password: 'sesame'));
      await tester.enterText(find.byType(TextField).last, 'nope');
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(
        find.text("That password didn't work. Try again."),
        findsOneWidget,
      );
    });

    testWidgets('closing the sheet gives up and offers to ask again', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        file: FakeRotateFile(pages: 4, password: 'sesame'),
      );
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(rig.rotate.gaveUp, isTrue);
      expect(
        find.text(
          'A protected file needs its password before its pages can be shown.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Enter the password'));
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
    });
  });

  group('a file that cannot be opened', () {
    testWidgets('it says so and Try again opens it', (tester) async {
      final rig = await _pump(
        tester,
        file: FakeRotateFile(failWith: PdfOpenErrorCode.damaged),
      );
      expect(
        find.text('This file could not be opened. It may be damaged.'),
        findsOneWidget,
      );
      rig.world.files[_path] = FakeRotateFile(pages: 3);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(_tile(3), findsOneWidget);
    });
  });

  group('a signed file', () {
    testWidgets('says so on the pages, and asks before anything is made', (
      tester,
    ) async {
      final rig = await _pump(tester, file: FakeRotateFile(signed: true));
      expect(
        find.text(
          'This file is digitally signed. The new file will not be the signed document.',
        ),
        findsOneWidget,
      );
      rig.run.set(phase: ToolPhase.running);
      rig.run.set(
        confirmRequest: const ToolConfirmRequest(
          ToolConfirmKind.signedDocument,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('This file is digitally signed'), findsOneWidget);
      expect(
        find.textContaining('must not be relied on as valid'),
        findsOneWidget,
      );
      expect(find.textContaining('keeps its signature'), findsOneWidget);
      expect(rig.run.confirms, isEmpty, reason: 'nothing is decided yet');
      await tester.tap(find.text('Make a new copy'));
      await tester.pumpAndSettle();
      expect(rig.run.confirms, [true]);
    });

    testWidgets('Cancel says no', (tester) async {
      final rig = await _pump(tester, file: FakeRotateFile(signed: true));
      rig.run.set(phase: ToolPhase.running);
      rig.run.set(
        confirmRequest: const ToolConfirmRequest(
          ToolConfirmKind.signedDocument,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(rig.run.confirms, [false]);
    });

    testWidgets('an unsigned file shows no such note', (tester) async {
      await _pump(tester);
      expect(find.textContaining('digitally signed'), findsNothing);
    });
  });

  group('while it runs', () {
    testWidgets('turning, writing, checking, saving', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.byTooltip('Turn page 1 right'));
      await tester.pump();
      await tester.tap(_rotateButton);
      await tester.pump();
      expect(find.text('Turning the pages…'), findsOneWidget);
      rig.run.set(
        progress: const ToolProgress(
          stage: ToolStage.working,
          done: 0,
          total: 1000,
          fraction: 0,
          indeterminate: true,
        ),
      );
      await tester.pump();
      expect(find.text('Turning the pages…'), findsOneWidget);
      rig.run.set(
        progress: const ToolProgress(
          stage: ToolStage.working,
          done: 500,
          total: 1000,
          fraction: 0.5,
        ),
      );
      await tester.pump();
      expect(find.text('Writing the new file'), findsOneWidget);
      rig.run.set(
        progress: const ToolProgress(
          stage: ToolStage.checking,
          done: 1,
          total: 1,
          fraction: 0.9,
        ),
      );
      await tester.pump();
      expect(find.text('Checking the new file'), findsOneWidget);
      rig.run.set(
        progress: const ToolProgress(
          stage: ToolStage.saving,
          done: 1,
          total: 1,
          fraction: 0.97,
        ),
      );
      await tester.pump();
      expect(find.text('Saving the new file'), findsOneWidget);
    });

    testWidgets(
      'Cancel stops it, says nothing was saved, and gives the pages back with the choices',
      (tester) async {
        final rig = await _pump(tester);
        await tester.tap(_tile(2));
        await tester.pump();
        await tester.tap(find.text('Turn right'));
        await tester.pump();
        await tester.tap(_rotateButton);
        await tester.pump();
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(rig.run.cancels, 1);
        expect(
          find.text('Rotation cancelled. Nothing was saved.'),
          findsOneWidget,
        );
        expect(
          rig.rotate.phase,
          RotatePhase.ready,
          reason: 'the untouched document came back',
        );
        expect(rig.world.opened, hasLength(1), reason: 'not opened again');
        expect(rig.rotate.quarterTurns[1], 1);
        expect(find.text('2 · 90°'), findsOneWidget);
        expect(_rotateOn(tester), isTrue);
      },
    );

    testWidgets('Back is refused while it runs', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.byTooltip('Turn page 1 right'));
      await tester.pump();
      await tester.tap(_rotateButton);
      await tester.pump();
      expect(rig.run.phase, ToolPhase.running);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Cancel the rotation first.'), findsOneWidget);
    });
  });

  group('the end', () {
    Future<_Rig> done(WidgetTester tester, {FakeRotateFile? file}) async {
      final rig = await _pump(tester, file: file);
      await tester.tap(find.byTooltip('Turn page 1 right'));
      await tester.tap(find.byTooltip('Turn page 2 right'));
      await tester.pump();
      await tester.tap(_rotateButton);
      await tester.pump();
      rig.run.set(
        phase: ToolPhase.done,
        result: ToolResult(
          documents: [
            makeDoc('Report - Rotated', size: 3 * 1024 * 1024, pages: 12),
          ],
        ),
      );
      await tester.pumpAndSettle();
      return rig;
    }

    testWidgets('the result says what was turned and offers Open and Share', (
      tester,
    ) async {
      final rig = await done(tester);
      expect(find.text('Pages turned'), findsOneWidget);
      expect(find.text('Report - Rotated'), findsOneWidget);
      expect(find.text('Pages turned: 2 of 12'), findsOneWidget);
      expect(
        find.text('The original was not changed. The new file is in Files.'),
        findsOneWidget,
      );
      expect(find.textContaining('signature'), findsNothing);
      await tester.tap(find.text('Open the PDF'));
      await tester.tap(find.text('Share'));
      await tester.pump();
      expect(rig.opened, hasLength(1));
      expect(rig.shared, hasLength(1));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('before the rotation'), findsOneWidget);
    });

    testWidgets(
      'a signed file says its signature does not apply to the new file',
      (tester) async {
        await done(tester, file: FakeRotateFile(signed: true));
        expect(
          find.text(
            'The original keeps its signature. That signature does not apply to the new file.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Delete the new file moves it to the trash and Undo brings it back',
      (tester) async {
        final rig = await done(tester);
        await tester.tap(find.text('Delete the new file'));
        await tester.pumpAndSettle();
        expect(rig.run.discards, 1);
        expect(
          find.text('The new file was moved to the trash.'),
          findsOneWidget,
        );
        expect(find.text('Open the PDF'), findsNothing);
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(rig.run.restores, 1);
        expect(find.text('Delete the new file'), findsOneWidget);
      },
    );

    testWidgets('a delete that cannot be done says so and changes nothing', (
      tester,
    ) async {
      final rig = await done(tester);
      rig.run.discardFailure = StateError('db');
      await tester.tap(find.text('Delete the new file'));
      await tester.pumpAndSettle();
      expect(find.text('Delete the new file'), findsOneWidget);
      expect(find.byType(SnackBar), findsWidgets);
    });

    testWidgets('each error is said in words', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.byTooltip('Turn page 1 right'));
      await tester.pump();
      await tester.tap(_rotateButton);
      await tester.pump();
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
        expect(find.text('Could not rotate'), findsOneWidget);
        expect(find.textContaining(text), findsOneWidget, reason: code.name);
      }

      await shows(ToolErrorCode.inputUnreadable, 'Report could not be read');
      await shows(ToolErrorCode.inputMissing, 'no longer in your library');
      await shows(ToolErrorCode.passwordRequired, 'needs its password');
      await shows(ToolErrorCode.inputChanged, 'not the one that was shown');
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
      await shows(ToolErrorCode.writeFailed, 'The rotation failed');
    });

    testWidgets('Retry runs it again and the way back gives the pages back', (
      tester,
    ) async {
      final rig = await _pump(tester);
      await tester.tap(find.byTooltip('Turn page 3 right'));
      await tester.pump();
      await tester.tap(_rotateButton);
      await tester.pump();
      rig.run.set(phase: ToolPhase.failed, error: ToolErrorCode.writeFailed);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      expect(rig.run.retries, 1);
      await tester.tap(find.text('Rotate pages').last);
      await tester.pumpAndSettle();
      expect(rig.run.backs, 1);
      expect(rig.rotate.phase, RotatePhase.ready);
      expect(find.text('3 · 90°'), findsOneWidget);
    });
  });

  group('languages and sizes', () {
    for (final locale in const [Locale('en'), Locale('tr'), Locale('ar')]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets(
          'the pages, the panel, the warning and the result in ${locale.languageCode} at ${scale}x on a small screen',
          (tester) async {
            final rig = await _pump(
              tester,
              file: FakeRotateFile(pages: 30, signed: true),
              locale: locale,
              textScale: scale,
              screen: const Size(320, 640),
              mode: locale.languageCode == 'ar'
                  ? Brightness.dark
                  : Brightness.light,
            );
            expect(tester.takeException(), isNull);
            await tester.tap(_tile(1));
            await tester.pump();
            rig.rotate.turnSelected(1);
            await tester.pump();
            await tester.drag(find.byType(GridView), const Offset(0, -300));
            await tester.pump();
            expect(tester.takeException(), isNull);
            rig.rotate.selectAll();
            rig.rotate.turnSelected(-1);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            rig.run.set(phase: ToolPhase.running);
            await tester.pump();
            expect(tester.takeException(), isNull);
            rig.run.set(
              confirmRequest: const ToolConfirmRequest(
                ToolConfirmKind.signedDocument,
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            rig.run.answerConfirm(true);
            await tester.pumpAndSettle();
            rig.run.set(
              phase: ToolPhase.done,
              result: ToolResult(documents: [makeDoc('M', pages: 30)]),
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
      await _pump(tester, locale: const Locale('ar'));
      expect(find.text('تدوير الصفحات'), findsOneWidget);
      final title = tester.getTopRight(find.text('تدوير الصفحات')).dx;
      expect(title, greaterThan(180), reason: 'the title is on the right');
      // The first page is at the right of the grid.
      expect(
        tester.getCenter(_tile(1)).dx,
        greaterThan(tester.getCenter(_tile(2)).dx),
      );
    });

    testWidgets('the pages are reachable by a screen reader with their state', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byTooltip('Turn page 2 right'));
      await tester.tap(_tile(2));
      await tester.pump();
      expect(
        find.bySemanticsLabel('Page 2, turned 90 degrees clockwise'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Page 1'), findsOneWidget);
    });
  });
}
