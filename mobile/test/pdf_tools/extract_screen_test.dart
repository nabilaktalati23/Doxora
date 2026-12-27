// The extract or delete screen (P8-T7, features/pdf_tools/presentation/extract_screen.dart):
// the pages and their choice, Extract against Delete, why Make new file is off,
// the note of what the new file does not keep, a protected file, the warning for
// a signed file, the progress, the result with the delete of the new file and
// its Undo, and the errors with Retry, in three languages and with large text on
// a small screen. The run is a fake the test drives; the tool itself is tested
// in extract_operation_test.dart.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/extract_operation.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/presentation/extract_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/extract_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_merge.dart';
import '../support/fake_rotate.dart';
import '../support/merge_kit.dart';

class _Rig {
  _Rig(this.extract, this.run, this.world, this.document);

  final ExtractController extract;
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
  final extract = ExtractController(
    document: document,
    file: File(_path),
    opener: world,
    resources: resources,
    resourcePath: '/library',
    signatures: world,
  );
  final run = FakeRunController();
  addTearDown(extract.dispose);
  addTearDown(run.dispose);
  final rig = _Rig(extract, run, world, document);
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
      home: const Scaffold(body: Text('before the extraction')),
    ),
  );
  unawaited(
    Navigator.of(tester.element(find.text('before the extraction'))).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ExtractScreen(
          extract: extract,
          run: run,
          thumbnails: const FakePageThumbnails(),
          createOperation: (title, keep, sourcePages, source, signed) =>
              PdfExtractOperation(
                title: title,
                keep: keep,
                sourcePages: sourcePages,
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

Finder get _make => find.widgetWithText(FilledButton, 'Make new file');

bool _makeOn(WidgetTester tester) =>
    tester.widget<FilledButton>(_make).onPressed != null;

void main() {
  late SemanticsHandle semantics;

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    semantics = binding.ensureSemantics();
  });

  tearDown(() => semantics.dispose());

  group('the pages', () {
    testWidgets('the pages are drawn, nothing is chosen, the button is off', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Report'), findsOneWidget);
      expect(find.text('thumb 1'), findsOneWidget);
      expect(find.text('Choose at least one page to extract.'), findsOneWidget);
      expect(_makeOn(tester), isFalse);
    });

    testWidgets('choosing pages says how many the new file will have', (
      tester,
    ) async {
      final rig = await _pump(tester);
      await tester.tap(find.text('thumb 2'));
      await tester.pump();
      await tester.tap(find.text('thumb 3'));
      await tester.pump();
      expect(rig.extract.selected, {2, 3});
      expect(find.text('2 pages selected'), findsOneWidget);
      expect(find.text('The new file will have 2 of 6 pages'), findsOneWidget);
      expect(_makeOn(tester), isTrue);
    });

    testWidgets('Delete turns the choice around and renames the new file', (
      tester,
    ) async {
      final rig = await _pump(tester);
      await tester.tap(find.text('thumb 2'));
      await tester.pump();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(rig.extract.mode, ExtractMode.delete);
      expect(find.text('The new file will have 5 of 6 pages'), findsOneWidget);
      expect(find.text('Report - Pages removed'), findsOneWidget);
      expect(
        find.textContaining('leave out of the new file'),
        findsOneWidget,
        reason: 'the hint follows the mode',
      );
    });

    testWidgets('every page chosen says why the button is off', (tester) async {
      await _pump(tester);
      await tester.tap(find.text('Select all'));
      await tester.pump();
      expect(find.textContaining('would only copy the file'), findsOneWidget);
      expect(_makeOn(tester), isFalse);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(
        find.text('Every page is chosen. A file must keep at least one page.'),
        findsOneWidget,
      );
      expect(_makeOn(tester), isFalse);
    });

    testWidgets('Undo and Redo', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.text('thumb 1'));
      await tester.pump();
      await tester.tap(find.text('thumb 2'));
      await tester.pump();
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(rig.extract.selected, {1});
      await tester.tap(find.text('Redo'));
      await tester.pump();
      expect(rig.extract.selected, {1, 2});
    });

    testWidgets('the note says what the new file does not keep', (
      tester,
    ) async {
      await _pump(tester);
      expect(
        find.text(
          'The new file keeps the pages and their content, web links and notes. It does not keep the bookmarks, links to pages, page labels, form fields, title, author or accessibility tags of the original.',
        ),
        findsOneWidget,
      );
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
        expect(find.text('Make new file'), findsNothing);
        expect(find.text('thumb 1'), findsNothing);
        expect(rig.world.opens.single.$2, isNull);
      },
    );
  });

  group('making the file', () {
    testWidgets('hands the pages to keep and the open document to the tool', (
      tester,
    ) async {
      final rig = await _pump(tester);
      await tester.tap(find.text('thumb 2'));
      await tester.pump();
      await tester.tap(find.text('thumb 4'));
      await tester.pump();
      await tester.tap(_make);
      await tester.pump();
      final started = rig.run.startedWith as PdfExtractOperation;
      expect(started.keep, [2, 4]);
      expect(started.sourcePages, 6);
      expect(started.title, 'Report - Extracted');
      expect(rig.run.startedIds, [rig.document.id]);
      expect(rig.extract.phase, RotatePhase.inUse);
    });

    testWidgets('in Delete mode it hands the pages that stay', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('thumb 2'));
      await tester.pump();
      await tester.tap(_make);
      await tester.pump();
      final started = rig.run.startedWith as PdfExtractOperation;
      expect(started.keep, [1, 3, 4, 5, 6]);
      expect(started.title, 'Report - Pages removed');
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
        find.textContaining('Making a new file from some pages'),
        findsOneWidget,
      );
      await tester.tap(find.text('Make a new copy'));
      await tester.pumpAndSettle();
      expect(rig.run.confirms, [true]);
    });

    testWidgets('Cancel gives the pages and the choice back', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.text('thumb 2'));
      await tester.pump();
      await tester.tap(_make);
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(rig.run.cancels, 1);
      expect(find.text('Cancelled. Nothing was saved.'), findsOneWidget);
      expect(rig.extract.phase, RotatePhase.ready);
      expect(rig.extract.selected, {2});
      expect(rig.world.opened, hasLength(1), reason: 'not opened again');
      expect(_makeOn(tester), isTrue);
    });

    testWidgets('Back is refused while it runs', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.text('thumb 1'));
      await tester.pump();
      await tester.tap(_make);
      await tester.pump();
      expect(rig.run.phase, ToolPhase.running);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Cancel the new file first.'), findsOneWidget);
    });
  });

  group('the end', () {
    Future<_Rig> done(WidgetTester tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.text('thumb 1'));
      await tester.pump();
      await tester.tap(find.text('thumb 2'));
      await tester.pump();
      await tester.tap(_make);
      await tester.pump();
      rig.run.set(
        phase: ToolPhase.done,
        result: ToolResult(
          documents: [
            makeDoc('Report - Extracted', size: 3 * 1024 * 1024, pages: 2),
          ],
        ),
      );
      await tester.pumpAndSettle();
      return rig;
    }

    testWidgets(
      'the result says how many pages it has and offers Open and Share',
      (tester) async {
        final rig = await done(tester);
        expect(find.text('New file made'), findsOneWidget);
        expect(find.text('Report - Extracted'), findsOneWidget);
        expect(find.text('Pages in the new file: 2 of 6'), findsOneWidget);
        await tester.tap(find.text('Open the PDF'));
        await tester.tap(find.text('Share'));
        await tester.pump();
        expect(rig.opened, hasLength(1));
        expect(rig.shared, hasLength(1));
      },
    );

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
      'the errors are said in words and the way back keeps the choice',
      (tester) async {
        final rig = await _pump(tester);
        await tester.tap(find.text('thumb 3'));
        await tester.pump();
        await tester.tap(_make);
        await tester.pump();
        rig.run.set(
          phase: ToolPhase.failed,
          error: ToolErrorCode.outputInvalid,
        );
        await tester.pumpAndSettle();
        expect(find.text('Could not make the new file'), findsOneWidget);
        expect(find.textContaining('did not pass its check'), findsOneWidget);
        rig.run.set(phase: ToolPhase.failed, error: ToolErrorCode.writeFailed);
        await tester.pumpAndSettle();
        expect(
          find.text('The new file could not be made. Nothing was saved.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Retry'));
        expect(rig.run.retries, 1);
        await tester.tap(find.text('Extract or delete pages').last);
        await tester.pumpAndSettle();
        expect(rig.run.backs, 1);
        expect(rig.extract.selected, {3});
      },
    );
  });

  group('languages and sizes', () {
    for (final locale in const [Locale('en'), Locale('tr'), Locale('ar')]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets(
          'the grid, the panel, the warning and the result in ${locale.languageCode} at ${scale}x on a small screen',
          (tester) async {
            final rig = await _pump(
              tester,
              file: FakeRotateFile(pages: 30, signed: true),
              locale: locale,
              textScale: scale,
              screen: const Size(320, 640),
            );
            expect(tester.takeException(), isNull);
            rig.extract.toggle(1);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            rig.extract.setMode(ExtractMode.delete);
            await tester.pumpAndSettle();
            await tester.drag(find.byType(GridView), const Offset(0, -300));
            await tester.pump();
            expect(tester.takeException(), isNull);
            rig.extract.selectAll();
            await tester.pumpAndSettle();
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
              result: ToolResult(documents: [makeDoc('M', pages: 2)]),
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
      expect(find.text('استخراج الصفحات أو حذفها'), findsOneWidget);
      expect(
        tester.getTopRight(find.text('استخراج الصفحات أو حذفها')).dx,
        greaterThan(180),
        reason: 'the title is on the right',
      );
      // The first page is at the right of the grid.
      expect(
        tester.getCenter(find.text('thumb 1')).dx,
        greaterThan(tester.getCenter(find.text('thumb 2')).dx),
      );
    });

    testWidgets('the pages are reachable by a screen reader with their state', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text('thumb 2'));
      await tester.pump();
      expect(find.bySemanticsLabel('Page 2'), findsOneWidget);
      expect(find.bySemanticsLabel('Page 1'), findsOneWidget);
    });
  });
}
