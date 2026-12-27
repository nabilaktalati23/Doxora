// The compress screen (P8-T8, features/pdf_tools/presentation/compress_screen.dart):
// the file and the choice of level, what is and is not changed, why Compress is
// off, a protected file, the warning for a signed file, the progress, the result
// with the sizes before and after and what was saved, the delete of the new file
// and its Undo, and the errors with Retry, in three languages and with large
// text on a small screen. The run is a fake the test drives; the tool itself is
// tested in compress_operation_test.dart.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/compress_operation.dart';
import 'package:document_app/features/pdf_tools/domain/compress_level.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_tools/presentation/compress_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/compress_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_compress.dart';
import '../support/fake_merge.dart';
import '../support/fake_rotate.dart';
import '../support/merge_kit.dart';

class _Rig {
  _Rig(this.compress, this.run, this.world, this.document);

  final CompressController compress;
  final FakeRunController run;
  final FakeRotateWorld world;
  final Document document;
  final List<Document> opened = [];
  final List<Document> shared = [];
}

const _path = '/library/report.pdf';
const _mb = 1024 * 1024;

Future<_Rig> _pump(
  WidgetTester tester, {
  FakeRotateFile? file,
  int size = 24 * _mb,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size screen = const Size(360, 780),
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = screen * 3;
  addTearDown(tester.view.reset);
  final world = FakeRotateWorld(Uint8List(0))
    ..files[_path] = file ?? FakeRotateFile(pages: 12);
  final resources = FakeResources();
  final document = makeDoc('Report', size: size);
  final compress = CompressController(
    document: document,
    file: File(_path),
    opener: world,
    resources: resources,
    resourcePath: '/library',
    signatures: world,
  );
  final run = FakeRunController();
  addTearDown(compress.dispose);
  addTearDown(run.dispose);
  final rig = _Rig(compress, run, world, document);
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
      home: const Scaffold(body: Text('before the compression')),
    ),
  );
  unawaited(
    Navigator.of(tester.element(find.text('before the compression')))
        .push<void>(
          MaterialPageRoute<void>(
            builder: (_) => CompressScreen(
              compress: compress,
              run: run,
              createOperation: (title, level, signed) => PdfCompressOperation(
                title: title,
                level: level,
                opener: world,
                assembler: world,
                compressor: FakeCompressor(),
                resources: resources,
                resourcePath: '/library',
                signatures: world,
                signed: signed,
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

Finder get _compressButton => find.widgetWithText(FilledButton, 'Compress');

bool _compressOn(WidgetTester tester) =>
    tester.widget<FilledButton>(_compressButton).onPressed != null;

void main() {
  late SemanticsHandle semantics;

  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    semantics = binding.ensureSemantics();
  });

  tearDown(() => semantics.dispose());

  group('the choice', () {
    testWidgets('the file, its size and the three levels, Balanced chosen', (
      tester,
    ) async {
      final rig = await _pump(tester);
      expect(find.text('Report'), findsOneWidget);
      expect(find.textContaining('12 pages'), findsOneWidget);
      expect(find.textContaining('24 MB'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Balanced'), findsOneWidget);
      expect(find.text('Strong'), findsOneWidget);
      expect(rig.compress.level, CompressLevel.balanced);
      expect(
        find.text('Pictures up to 150 dpi, JPEG quality 70'),
        findsOneWidget,
      );
      expect(_compressOn(tester), isTrue);
    });

    testWidgets('each level says what it does', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(rig.compress.level, CompressLevel.light);
      expect(
        find.text('Pictures up to 220 dpi, JPEG quality 85'),
        findsOneWidget,
      );
      await tester.tap(find.text('Strong'));
      await tester.pumpAndSettle();
      expect(rig.compress.level, CompressLevel.strong);
      expect(
        find.text('Pictures up to 110 dpi, JPEG quality 50'),
        findsOneWidget,
      );
    });

    testWidgets('it says what is and is not changed', (tester) async {
      await _pump(tester);
      expect(
        find.textContaining('Only the pictures are made smaller'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'bookmarks, links, page labels, forms and file details stay as they are',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('then no new file is made'), findsOneWidget);
    });

    testWidgets('a protected file says so at once, asks for no password', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        file: FakeRotateFile(pages: 3, password: 'sesame'),
      );
      expect(
        find.textContaining('This PDF is protected. Compressing it'),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Compress'), findsNothing);
      expect(rig.world.opens.single.$2, isNull);
    });

    testWidgets('a file above the largest the tool takes says why it is off', (
      tester,
    ) async {
      await _pump(tester, size: 300 * _mb);
      expect(
        find.textContaining('is bigger than the largest this tool takes'),
        findsOneWidget,
      );
      expect(_compressOn(tester), isFalse);
    });

    testWidgets('a bad name turns the button off', (tester) async {
      await _pump(tester);
      await tester.enterText(find.byType(TextField), 'a/b');
      await tester.pump();
      expect(_compressOn(tester), isFalse);
    });
  });

  group('compressing', () {
    testWidgets('hands the title, the level and the signature to the tool', (
      tester,
    ) async {
      final rig = await _pump(tester);
      await tester.tap(find.text('Strong'));
      await tester.pumpAndSettle();
      await tester.tap(_compressButton);
      await tester.pump();
      final started = rig.run.startedWith as PdfCompressOperation;
      expect(started.level, CompressLevel.strong);
      expect(started.title, 'Report - Compressed');
      expect(started.signed, isFalse);
      expect(rig.run.startedIds, [rig.document.id]);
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
        find.textContaining('Compressing writes the whole file again'),
        findsOneWidget,
      );
      await tester.tap(find.text('Make a new copy'));
      await tester.pumpAndSettle();
      expect(rig.run.confirms, [true]);
    });

    testWidgets('Cancel gives the screen back, with its choices', (
      tester,
    ) async {
      final rig = await _pump(tester);
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      await tester.tap(_compressButton);
      await tester.pump();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(rig.run.cancels, 1);
      expect(
        find.text('Compression cancelled. Nothing was saved.'),
        findsOneWidget,
      );
      expect(rig.compress.level, CompressLevel.light);
      expect(_compressOn(tester), isTrue);
    });

    testWidgets('Back is refused while it runs', (tester) async {
      final rig = await _pump(tester);
      await tester.tap(_compressButton);
      await tester.pump();
      expect(rig.run.phase, ToolPhase.running);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Cancel the compression first.'), findsOneWidget);
    });
  });

  group('the end', () {
    Future<_Rig> done(WidgetTester tester, {int after = 10 * _mb}) async {
      final rig = await _pump(tester);
      await tester.tap(_compressButton);
      await tester.pump();
      rig.run.set(
        phase: ToolPhase.done,
        result: ToolResult(
          documents: [makeDoc('Report - Compressed', size: after, pages: 12)],
        ),
      );
      await tester.pumpAndSettle();
      return rig;
    }

    testWidgets(
      'the result shows the size before and after and what was saved',
      (tester) async {
        final rig = await done(tester);
        expect(find.text('File compressed'), findsOneWidget);
        expect(find.text('Report - Compressed'), findsOneWidget);
        expect(find.text('Before: 24 MB · After: 10 MB'), findsOneWidget);
        expect(find.text('Saved 58%'), findsOneWidget);
        expect(
          find.text('The original was not changed. The new file is in Files.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Open the PDF'));
        await tester.tap(find.text('Share'));
        await tester.pump();
        expect(rig.opened, hasLength(1));
        expect(rig.shared, hasLength(1));
      },
    );

    testWidgets('a signed file says its signature does not apply', (
      tester,
    ) async {
      final rig = await _pump(tester, file: FakeRotateFile(signed: true));
      await tester.tap(_compressButton);
      await tester.pump();
      rig.run.set(
        phase: ToolPhase.done,
        result: ToolResult(
          documents: [makeDoc('Report - Compressed', size: 5 * _mb, pages: 12)],
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'The original keeps its signature. That signature does not apply to the new file.',
        ),
        findsOneWidget,
      );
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
      'each error is said in words and the way back keeps the choice',
      (tester) async {
        final rig = await _pump(tester);
        await tester.tap(find.text('Strong'));
        await tester.pumpAndSettle();
        await tester.tap(_compressButton);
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
          expect(find.text('Could not compress'), findsOneWidget);
          expect(find.textContaining(text), findsOneWidget, reason: code.name);
        }

        await shows(
          ToolErrorCode.nothingSmaller,
          'could not be made noticeably smaller',
        );
        await shows(
          ToolErrorCode.tooLarge,
          'is bigger than the largest this tool takes',
          needed: 300 * _mb,
          available: 250 * _mb,
        );
        await shows(ToolErrorCode.outputInvalid, 'did not pass its check');
        await shows(ToolErrorCode.inputUnreadable, 'Report could not be read');
        await shows(ToolErrorCode.noSpace, 'ran out of space');
        await shows(
          ToolErrorCode.notEnoughSpace,
          'Not enough free space',
          needed: 500 * _mb,
          available: 100 * _mb,
        );
        await shows(
          ToolErrorCode.notEnoughMemory,
          'Not enough memory',
          needed: 500 * _mb,
          available: 100 * _mb,
        );
        await shows(ToolErrorCode.resourcesUnknown, 'could not be checked');
        await shows(ToolErrorCode.writeFailed, 'The compression failed');
        await tester.tap(find.text('Retry'));
        expect(rig.run.retries, 1);
        await tester.tap(find.text('Compress PDF').last);
        await tester.pumpAndSettle();
        expect(rig.run.backs, 1);
        expect(rig.compress.level, CompressLevel.strong);
      },
    );
  });

  group('languages and sizes', () {
    for (final locale in const [Locale('en'), Locale('tr'), Locale('ar')]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets(
          'the choice, the warning, the result and the errors in ${locale.languageCode} at ${scale}x on a small screen',
          (tester) async {
            final rig = await _pump(
              tester,
              file: FakeRotateFile(pages: 30, signed: true),
              locale: locale,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
            rig.compress.setLevel(CompressLevel.strong);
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
              result: ToolResult(
                documents: [makeDoc('M', size: 6 * _mb, pages: 30)],
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            await rig.run.discardResult();
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            rig.run.set(
              phase: ToolPhase.failed,
              error: ToolErrorCode.tooLarge,
              errorNeeded: 300 * _mb,
              errorAvailable: 250 * _mb,
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('in Arabic the screen reads right to left', (tester) async {
      await _pump(tester, locale: const Locale('ar'));
      expect(find.text('ضغط PDF'), findsOneWidget);
      expect(
        tester.getTopRight(find.text('ضغط PDF')).dx,
        greaterThan(180),
        reason: 'the title is on the right',
      );
    });

    testWidgets('the levels are reachable by a screen reader', (tester) async {
      await _pump(tester);
      expect(find.bySemanticsLabel('Balanced'), findsWidgets);
      expect(find.bySemanticsLabel('Strong'), findsWidgets);
    });
  });
}
