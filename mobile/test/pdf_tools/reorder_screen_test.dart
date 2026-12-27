// The reorder screen (P8-T6b, features/pdf_tools/presentation/reorder_screen.dart):
// the pages as a list moved by the arrows or by dragging, undo, redo and reset,
// why Save is off, the warning for a signed file, the progress, the result with
// the delete of the new file and its Undo, and the errors with Retry, in three
// languages and with large text on a small screen. The run is a fake the test
// drives; the tool itself is tested in reorder_operation_test.dart.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/reorder_operation.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/presentation/reorder_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/reorder_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_merge.dart';
import '../support/fake_rotate.dart';
import '../support/merge_kit.dart';

class _Rig {
  _Rig(this.reorder, this.run, this.world, this.document);

  final ReorderController reorder;
  final FakeRunController run;
  final FakeRotateWorld world;
  final Document document;
  final List<Document> opened = [];
  final List<Document> shared = [];
}

const _path = '/library/report.pdf';

Future<_Rig> _pump(
  WidgetTester tester, {
  FakeRotateFile? file,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size screen = const Size(360, 780),
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = screen * 3;
  addTearDown(tester.view.reset);
  final world = FakeRotateWorld(Uint8List(0))
    ..files[_path] = file ?? FakeRotateFile(pages: 6);
  final resources = FakeResources();
  final document = makeDoc('Report', size: 3 * 1024 * 1024);
  final reorder = ReorderController(
    document: document,
    file: File(_path),
    opener: world,
    resources: resources,
    resourcePath: '/library',
    signatures: world,
  );
  final run = FakeRunController();
  addTearDown(reorder.dispose);
  addTearDown(run.dispose);
  final rig = _Rig(reorder, run, world, document);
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
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const Scaffold(body: Text('before the reordering')),
    ),
  );
  unawaited(
    Navigator.of(tester.element(find.text('before the reordering'))).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReorderScreen(
          reorder: reorder,
          run: run,
          thumbnails: const FakePageThumbnails(),
          createOperation: (title, order, source, signed) =>
              PdfReorderOperation(
                title: title,
                order: order,
                opener: world,
                assembler: world,
                resources: resources,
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

Finder get _save => find.widgetWithText(FilledButton, 'Save order');

bool _saveOn(WidgetTester tester) =>
    tester.widget<FilledButton>(_save).onPressed != null;

void main() {
  late SemanticsHandle semantics;

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    semantics = binding.ensureSemantics();
  });

  tearDown(() => semantics.dispose());

  group('the pages', () {
    testWidgets('the pages are listed in their order and Save is off', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Report'), findsOneWidget);
      expect(find.text('thumb 1'), findsOneWidget);
      expect(find.text('Place 1 of 6'), findsOneWidget);
      expect(find.text('Move at least one page.'), findsOneWidget);
      expect(_saveOn(tester), isFalse);
    });

    testWidgets('an arrow moves a page, says so, and turns Save on', (
      tester,
    ) async {
      final rig = await _pump(tester);
      await tester.tap(find.byTooltip('Move page 1 down'));
      await tester.pumpAndSettle();
      expect(rig.reorder.order, [2, 1, 3, 4, 5, 6]);
      expect(find.text('2 pages changed place'), findsOneWidget);
      expect(_saveOn(tester), isTrue);
    });

    testWidgets('a long press on a row, then a drag, moves the page', (
      tester,
    ) async {
      final rig = await _pump(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Page 1')),
      );
      await tester.pump(const Duration(milliseconds: 800));
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, 40));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(rig.reorder.order.first, isNot(1));
      expect([...rig.reorder.order]..sort(), [1, 2, 3, 4, 5, 6]);
    });

    testWidgets('Undo, Redo and Reset', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.byTooltip('Move page 1 down'));
      await tester.pump();
      rig.reorder.moveDown(
        2,
      ); // the row may be below the visible part of the list
      await tester.pump();
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(rig.reorder.order, [2, 1, 3, 4, 5, 6]);
      await tester.tap(find.text('Redo'));
      await tester.pump();
      expect(rig.reorder.order, [2, 1, 4, 3, 5, 6]);
      await tester.tap(find.text('Reset'));
      await tester.pump();
      expect(rig.reorder.order, [1, 2, 3, 4, 5, 6]);
      expect(_saveOn(tester), isFalse);
    });

    testWidgets(
      'a protected file says so at once, asks for no password, offers no save',
      (tester) async {
        final rig = await _pump(
          tester,
          file: FakeRotateFile(pages: 3, password: 'sesame'),
        );
        expect(
          find.textContaining(
            'This PDF is protected. The new file cannot keep',
          ),
          findsOneWidget,
        );
        expect(
          find.byType(TextField),
          findsNothing,
          reason: 'no password asked',
        );
        expect(find.text('Save order'), findsNothing);
        expect(find.text('thumb 1'), findsNothing);
        expect(rig.world.opens.single.$2, isNull);
      },
    );

    testWidgets('the note says what the new file does not keep', (
      tester,
    ) async {
      await _pump(tester);
      expect(
        find.text(
          'The new file keeps the pages and their content. It does not keep the bookmarks, page labels or form fields of the original.',
        ),
        findsOneWidget,
      );
    });
  });

  group('saving', () {
    testWidgets('Save hands the order and the open document to the tool', (
      tester,
    ) async {
      final rig = await _pump(tester);
      await tester.tap(find.byTooltip('Move page 1 down'));
      await tester.pump();
      await tester.tap(_save);
      await tester.pump();
      final started = rig.run.startedWith as PdfReorderOperation;
      expect(started.order, [2, 1, 3, 4, 5, 6]);
      expect(started.title, 'Report - Reordered');
      expect(rig.run.startedIds, [rig.document.id]);
      expect(rig.reorder.phase, RotatePhase.inUse);
    });

    testWidgets('a signed file says so and must be agreed to', (tester) async {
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
        find.textContaining('Changing the order of the pages'),
        findsOneWidget,
      );
      await tester.tap(find.text('Make a new copy'));
      await tester.pumpAndSettle();
      expect(rig.run.confirms, [true]);
    });

    testWidgets('Cancel gives the pages and the order back', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.byTooltip('Move page 2 down'));
      await tester.pump();
      await tester.tap(_save);
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(rig.run.cancels, 1);
      expect(
        find.text('Reordering cancelled. Nothing was saved.'),
        findsOneWidget,
      );
      expect(rig.reorder.phase, RotatePhase.ready);
      expect(rig.reorder.order, [1, 3, 2, 4, 5, 6]);
      expect(rig.world.opened, hasLength(1), reason: 'not opened again');
      expect(_saveOn(tester), isTrue);
    });

    testWidgets('Back is refused while it runs', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.byTooltip('Move page 1 down'));
      await tester.pump();
      await tester.tap(_save);
      await tester.pump();
      expect(rig.run.phase, ToolPhase.running);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Cancel the reordering first.'), findsOneWidget);
    });
  });

  group('the end', () {
    Future<_Rig> done(WidgetTester tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.byTooltip('Move page 1 down'));
      await tester.pump();
      await tester.tap(_save);
      await tester.pump();
      rig.run.set(
        phase: ToolPhase.done,
        result: ToolResult(
          documents: [
            makeDoc('Report - Reordered', size: 3 * 1024 * 1024, pages: 6),
          ],
        ),
      );
      await tester.pumpAndSettle();
      return rig;
    }

    testWidgets('the result says what moved and offers Open and Share', (
      tester,
    ) async {
      final rig = await done(tester);
      expect(find.text('Pages reordered'), findsOneWidget);
      expect(find.text('Report - Reordered'), findsOneWidget);
      expect(find.text('Pages that changed place: 2 of 6'), findsOneWidget);
      await tester.tap(find.text('Open the PDF'));
      await tester.tap(find.text('Share'));
      await tester.pump();
      expect(rig.opened, hasLength(1));
      expect(rig.shared, hasLength(1));
    });

    testWidgets(
      'Delete the new file moves it to the trash and Undo brings it back',
      (tester) async {
        final rig = await done(tester);
        await tester.tap(find.text('Delete the new file'));
        await tester.pumpAndSettle();
        expect(rig.run.discards, 1);
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(rig.run.restores, 1);
        expect(find.text('Delete the new file'), findsOneWidget);
      },
    );

    testWidgets(
      'the errors are said in words and the way back keeps the order',
      (tester) async {
        final rig = await _pump(tester);
        rig.reorder.moveDown(
          2,
        ); // the row may be below the visible part of the list
        await tester.pump();
        await tester.tap(_save);
        await tester.pump();
        rig.run.set(
          phase: ToolPhase.failed,
          error: ToolErrorCode.outputInvalid,
        );
        await tester.pumpAndSettle();
        expect(find.text('Could not reorder'), findsOneWidget);
        expect(find.textContaining('did not pass its check'), findsOneWidget);
        rig.run.set(phase: ToolPhase.failed, error: ToolErrorCode.writeFailed);
        await tester.pumpAndSettle();
        expect(
          find.text('The reordering failed. Nothing was saved.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Retry'));
        expect(rig.run.retries, 1);
        await tester.tap(find.text('Reorder pages').last);
        await tester.pumpAndSettle();
        expect(rig.run.backs, 1);
        expect(rig.reorder.order, [1, 2, 4, 3, 5, 6]);
      },
    );
  });

  group('languages and sizes', () {
    for (final locale in const [Locale('en'), Locale('tr'), Locale('ar')]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets(
          'the list, the panel, the warning and the result in ${locale.languageCode} at ${scale}x on a small screen',
          (tester) async {
            final rig = await _pump(
              tester,
              file: FakeRotateFile(pages: 30, signed: true),
              locale: locale,
              textScale: scale,
              screen: const Size(320, 640),
            );
            expect(tester.takeException(), isNull);
            rig.reorder.moveDown(0);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            await tester.drag(
              find.byType(ReorderableListView),
              const Offset(0, -200),
            );
            await tester.pump();
            expect(tester.takeException(), isNull);
            rig.run.set(phase: ToolPhase.running);
            await tester.pump();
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
      expect(find.text('ترتيب الصفحات'), findsOneWidget);
      expect(
        tester.getTopRight(find.text('ترتيب الصفحات')).dx,
        greaterThan(180),
        reason: 'the title is on the right',
      );
      // The handle is at the right of a row, the arrows at the left.
      expect(
        tester.getCenter(find.bySemanticsLabel('اسحب الصفحة 1')).dx,
        greaterThan(
          tester.getCenter(find.byTooltip('انقل الصفحة 1 إلى الأسفل')).dx,
        ),
      );
    });
  });
}
