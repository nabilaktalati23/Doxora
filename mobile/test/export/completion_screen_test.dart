// The completion and export screen (P8-T2, features/export/presentation): it
// opens from Done in the editor and exports nothing by itself; the name, the
// quality, the page size and the pages for images; Save as PDF, Share PDF and
// Export as images with progress, Cancel and errors with Retry; the result; and
// Continue editing. Three languages, both themes, a small screen at double text.
// The last group is the five-interaction path of P8-AC8 through the real wiring.
import 'dart:async';
import 'dart:io';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:document_app/features/editor/data/storage_thumbnail_store.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/editor/presentation/document_editor_screen.dart';
import 'package:document_app/features/editor/presentation/pages_screen.dart';
import 'package:document_app/features/export/domain/export_models.dart';
import 'package:document_app/features/export/presentation/completion_screen.dart';
import 'package:document_app/features/export/presentation/export_controller.dart';
import 'package:document_app/features/export/presentation/open_completion.dart';
import 'package:document_app/features/pdf_viewer/presentation/pdf_viewer_screen.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/presentation/scanner_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../support/document_test_kit.dart';
import '../support/fake_camera.dart';
import '../support/fake_pdf_viewer.dart' show FakePdfOpener, FakeReadingView;
import '../support/fake_editor_processor.dart';
import '../support/pdf_reader.dart';
import '../support/scan_kit.dart';

Quad _auto() => Quad((0.1, 0.12), (0.9, 0.1), (0.88, 0.9), (0.12, 0.92));

/// A service the test drives: it records the requests, can be held, and can
/// fail.
class _Service implements ExportService {
  final List<ExportRequest> requests = [];
  Completer<void>? gate;
  Object? failWith;
  List<ExportProgress> script = const [];
  int running = 0;
  int maxRunning = 0;

  @override
  Future<ExportResult> export(
    ExportRequest request, {
    void Function(ExportProgress progress)? onProgress,
    CancelToken? cancel,
  }) async {
    requests.add(request);
    running++;
    if (running > maxRunning) maxRunning = running;
    try {
      for (final p in script) {
        onProgress?.call(p);
      }
      final held = gate;
      if (held != null) await held.future;
      if (cancel?.isCancelled ?? false) throw const ExportCancelled();
      final error = failWith;
      if (error != null) {
        failWith = null;
        throw error;
      }
      return ExportResult(
        kind: request.kind,
        name: request.name,
        pageCount: request.pageIds?.length ?? 4,
        sizeBytes: request.kind == ExportKind.images ? null : 1536 * 1024,
      );
    } finally {
      running--;
    }
  }
}

class _Saver implements PhoneFileSaver {
  final List<String> names = [];
  final List<int> sizes = [];
  bool result = true;
  Object? failWith;

  @override
  Future<bool> savePdf({
    required String fileName,
    required Stream<List<int>> data,
  }) async {
    names.add(fileName);
    var n = 0;
    await for (final chunk in data) {
      n += chunk.length;
    }
    sizes.add(n);
    if (failWith != null) throw failWith!;
    return result;
  }
}

class _Sharer implements DocumentSharer {
  final List<List<Document>> shared = [];

  @override
  Future<void> share(List<Document> documents) async => shared.add(documents);
}

class _Rig {
  _Rig({
    required this.lib,
    required this.documentId,
    required this.editor,
    required this.export,
    required this.service,
    required this.saver,
    required this.sharer,
  });

  final TestLibrary lib;
  final String documentId;
  final DocumentEditorController editor;
  final ExportController export;
  final _Service service;
  final _Saver saver;
  final _Sharer sharer;
}

Future<_Rig> _pump(
  WidgetTester tester, {
  int pages = 4,
  Locale locale = const Locale('en'),
  Brightness mode = Brightness.light,
  double textScale = 1,
  Size size = const Size(360, 780),
  String title = 'Scan 2026-12-09 21:14',
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  addTearDown(tester.view.reset);
  final lib = (await tester.runAsync(TestLibrary.open))!;
  addTearDown(() => tester.runAsync(lib.dispose));
  final cache = Directory.systemTemp.createTempSync('doxora_completion_');
  addTearDown(() {
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  });
  final kit = ScanKit(lib.storage, cache);
  final (documentId, _) = (await tester.runAsync(() => kit.scan(pages)))!;
  await tester.runAsync(() => lib.storage.documents.rename(documentId, title));
  final editor = DocumentEditorController(
    documentId: documentId,
    repository: lib.storage.pages,
    originalFile: (p) => lib.storage.storage.resolve(p.originalPath),
    processor: FakeEditorProcessor(detection: pageAt(_auto())),
    documents: lib.storage.documents,
    thumbnails: StorageThumbnailStore(lib.storage),
  );
  final service = _Service();
  final saver = _Saver();
  final sharer = _Sharer();
  await tester.runAsync(editor.open);
  // The controller has the real page ids, as openCompletion gives it.
  final real = ExportController(
    documentId: documentId,
    pageIds: [for (final p in editor.pages) p.id],
    initialName: 'Scan 2026-12-09 21.14',
    service: service,
    documents: lib.storage.documents,
    sharer: sharer,
    phoneSaver: saver,
    openPdf: (d) => lib.storage.storage.openRead(d.relativePath),
  );
  addTearDown(real.dispose);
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
      home: const Scaffold(body: Text('before the editor')),
    ),
  );
  unawaited(
    Navigator.of(tester.element(find.text('before the editor'))).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CompletionScreen(export: real, editor: editor),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await _until(
    tester,
    () => editor.pages.every(
      (p) => editor.thumbFileOf(p) != null || editor.thumbOf(p.id) != null,
    ),
  );
  return _Rig(
    lib: lib,
    documentId: documentId,
    editor: editor,
    export: real,
    service: service,
    saver: saver,
    sharer: sharer,
  );
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 300 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(done(), isTrue, reason: 'the work did not finish');
  await _settle(tester);
}

/// Taps the widget with [text], scrolling to it first.
Future<void> _tap(WidgetTester tester, String text) async {
  final finder = find.text(text);
  expect(finder, findsOneWidget, reason: text);
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  group('opening', () {
    screenTest(
      'shows the question, the pages, the name, the choices and the actions; nothing is exported',
      (tester) async {
        final r = await _pump(tester);
        expect(find.text('Finish document'), findsOneWidget);
        expect(find.text('Happy with this document?'), findsOneWidget);
        expect(find.textContaining('Nothing is saved or sent'), findsOneWidget);
        expect(find.textContaining('4 pages'), findsOneWidget);
        // The name starts from the document's title, made safe for a file.
        final field = tester.widget<EditableText>(find.byType(EditableText));
        expect(field.controller.text, 'Scan 2026-12-09 21.14');
        expect(find.text('High (200 dpi)'), findsOneWidget);
        expect(find.text('Standard (150 dpi)'), findsOneWidget);
        expect(find.text('Fit to page'), findsOneWidget);
        for (final label in [
          'Save as PDF',
          'Share PDF',
          'Export as images',
          'Preview the complete document',
          'Continue editing',
        ]) {
          await tester.ensureVisible(find.text(label));
          expect(find.text(label), findsOneWidget, reason: label);
        }
        // High and Fit are chosen; no export has happened.
        expect(r.export.quality, ExportQuality.high);
        expect(r.export.paper, PdfPaper.fit);
        expect(r.service.requests, isEmpty);
        expect(r.export.phase, ExportPhase.idle);
      },
    );
  });

  group('the name', () {
    screenTest(
      'an empty name or one with forbidden characters says what is wrong and stops the export; a good one is used',
      (tester) async {
        final r = await _pump(tester);
        final field = find.byType(EditableText);
        await tester.enterText(field, '');
        await _settle(tester);
        expect(find.text('Enter a name'), findsOneWidget);
        expect(r.export.canExport, isFalse);
        await tester.enterText(field, 'a/b');
        await _settle(tester);
        expect(find.textContaining('Remove these characters'), findsOneWidget);
        await tester.enterText(field, 'a' * 101);
        await _settle(tester);
        expect(find.text('Use 100 characters or fewer'), findsOneWidget);
        await tester.enterText(field, 'Fatura İşğü تقرير');
        await _settle(tester);
        expect(find.text('Enter a name'), findsNothing);
        await _tap(tester, 'Save as PDF');
        await _until(tester, () => r.export.phase == ExportPhase.done);
        expect(r.service.requests.single.name, 'Fatura İşğü تقرير');
      },
    );
  });

  group('the choices', () {
    screenTest('Standard and a page size are sent only when chosen', (
      tester,
    ) async {
      final r = await _pump(tester);
      await _tap(tester, 'Save as PDF');
      await _until(tester, () => r.export.phase == ExportPhase.done);
      expect(r.service.requests.single.quality, ExportQuality.high);
      expect(r.service.requests.single.paper, PdfPaper.fit);
      await _tap(tester, 'Back to options');
      expect(
        find.text('Best for printing and reading. Larger file.'),
        findsOneWidget,
      );
      await _tap(tester, 'Standard (150 dpi)');
      expect(
        find.text('A smaller file and less memory. Fine for sharing.'),
        findsOneWidget,
      );
      await _tap(tester, 'Letter');
      expect(find.text('Letter pages with a 10 mm margin.'), findsOneWidget);
      await _tap(tester, 'A4');
      expect(find.text('A4 pages with a 10 mm margin.'), findsOneWidget);
      await _tap(tester, 'Share PDF');
      await _until(tester, () => r.export.phase == ExportPhase.done);
      final request = r.service.requests.last;
      expect(request.kind, ExportKind.sharePdf);
      expect(request.quality, ExportQuality.standard);
      expect(request.paper, PdfPaper.a4);
    });

    screenTest(
      'choosing pages for images: only those are sent, none disables the button, All pages chooses them again',
      (tester) async {
        final r = await _pump(tester);
        await _tap(tester, 'Choose pages');
        expect(find.text('4 pages chosen'), findsOneWidget);
        // Tap the tiles of pages 2 and 4 off, leaving 1 and 3.
        final ids = r.editor.pages.map((p) => p.id).toList();
        Future<void> tile(int i) async {
          await tester.ensureVisible(find.byKey(ValueKey(ids[i])));
          await tester.pump();
          await tester.tap(find.byKey(ValueKey(ids[i])));
          await _settle(tester);
        }

        await tile(1);
        await tile(3);
        expect(find.text('2 pages chosen'), findsOneWidget);
        expect(find.text('Export 2 images'), findsOneWidget);
        await _tap(tester, 'Export 2 images');
        await _until(tester, () => r.export.phase == ExportPhase.done);
        expect(r.service.requests.single.kind, ExportKind.images);
        expect(r.service.requests.single.pageIds, {ids[0], ids[2]});
        await _tap(tester, 'Back to options');
        // None chosen: the button is off.
        await tile(0);
        await tile(2);
        expect(r.export.canExportImages, isFalse);
        await _tap(tester, 'All pages');
        expect(find.text('4 pages chosen'), findsOneWidget);
        expect(r.export.canExportImages, isTrue);
        await _tap(tester, 'Done choosing');
        expect(find.text('Export as images'), findsOneWidget);
      },
    );
  });

  group('progress, Cancel and errors', () {
    screenTest(
      'progress names the page; Back is held; Cancel gives the options back at once and the next export waits for the one that is finishing',
      (tester) async {
        final r = await _pump(tester);
        r.service.gate = Completer<void>();
        r.service.script = const [
          ExportProgress(
            stage: ExportStage.preparing,
            done: 1,
            total: 4,
            fraction: 0.21,
          ),
        ];
        await _tap(tester, 'Save as PDF');
        expect(r.export.phase, ExportPhase.running);
        expect(find.text('Preparing page 2 of 4'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);
        // Back is held while it runs.
        final back = tester.state<NavigatorState>(find.byType(Navigator));
        await back.maybePop();
        await _settle(tester);
        expect(find.text('Cancel the export first.'), findsOneWidget);
        expect(find.text('Finish document'), findsOneWidget);
        // Cancel returns the options within a moment, while the service has not
        // yet stopped.
        await tester.tap(find.text('Cancel'));
        await tester.pump();
        expect(r.export.phase, ExportPhase.idle);
        await _settle(tester);
        expect(find.text('Save as PDF'), findsOneWidget);
        expect(
          find.text('Export cancelled. Nothing was saved.'),
          findsOneWidget,
        );
        expect(r.service.running, 1, reason: 'the page is still finishing');
        // A new export waits: the service is not called again until it ends.
        final second = r.export.sharePdf();
        await tester.pump();
        expect(r.service.requests.length, 1);
        r.service.gate!.complete();
        await tester.runAsync(() => second);
        await _settle(tester);
        expect(r.service.maxRunning, 1, reason: 'two exports never overlap');
      },
    );

    screenTest(
      'an error says what happened, offers Retry and keeps the options; Retry runs it again',
      (tester) async {
        final r = await _pump(tester);
        r.service.failWith = const ExportException(ExportErrorCode.noSpace);
        await _tap(tester, 'Save as PDF');
        await _until(tester, () => r.export.phase == ExportPhase.failed);
        expect(find.text("Export didn't finish"), findsOneWidget);
        expect(
          find.text(
            'Your phone is out of storage space. Free some space and try again.',
          ),
          findsOneWidget,
        );
        expect(find.text('Save as PDF'), findsOneWidget);
        await _tap(tester, 'Retry');
        await _until(tester, () => r.export.phase == ExportPhase.done);
        expect(r.service.requests.length, 2);
        expect(r.service.requests.last.kind, ExportKind.savePdf);
        expect(find.text('PDF saved'), findsOneWidget);
      },
    );

    screenTest('each kind of error has its words, and Dismiss closes it', (
      tester,
    ) async {
      final r = await _pump(tester);
      for (final (code, words) in [
        (
          ExportErrorCode.pageFailed,
          "A page couldn't be prepared. Try again; your scan is unchanged.",
        ),
        (
          ExportErrorCode.writeFailed,
          "The file couldn't be written. Try again.",
        ),
        (
          ExportErrorCode.shareFailed,
          "The share sheet couldn't open. Try again.",
        ),
        (ExportErrorCode.noPages, 'There are no pages to export.'),
        (ExportErrorCode.unknown, 'Something went wrong. Try again.'),
      ]) {
        r.service.failWith = ExportException(code);
        await _tap(tester, 'Share PDF');
        await _until(tester, () => r.export.phase == ExportPhase.failed);
        expect(find.text(words), findsOneWidget, reason: code.name);
        await tester.tap(find.byTooltip('Dismiss'));
        await _settle(tester);
        expect(r.export.phase, ExportPhase.idle);
        expect(find.text(words), findsNothing);
      }
    });
  });

  group('the result', () {
    screenTest(
      'after Save as PDF: the file, its size, Share, a copy to the phone, Return and Continue editing',
      (tester) async {
        final r = await _pump(tester);
        // The real record is what Share is given: make it a saved PDF.
        await tester.runAsync(() async {
          final doc = (await r.lib.storage.documents.get(r.documentId))!;
          r.lib.storage.storage
              .resolve(doc.relativePath)
              .parent
              .createSync(recursive: true);
          r.lib.storage.storage
              .resolve(doc.relativePath)
              .writeAsBytesSync(List.filled(2048, 7));
          await r.lib.storage.documents.update(
            doc.copyWith(sizeBytes: 2048, pageCount: 4),
          );
        });
        await _tap(tester, 'Save as PDF');
        await _until(tester, () => r.export.phase == ExportPhase.done);
        expect(find.text('PDF saved'), findsOneWidget);
        expect(
          find.textContaining('Scan 2026-12-09 21.14.pdf, 1.5 MB'),
          findsOneWidget,
        );
        expect(find.text('4 pages'), findsOneWidget);
        expect(
          find.text('It is in Files, and your scan can still be edited.'),
          findsOneWidget,
        );
        for (final label in [
          'Share',
          'Save a copy to phone',
          'Return to Doxora',
          'Continue editing',
        ]) {
          expect(find.text(label), findsOneWidget, reason: label);
        }
        // Open file is offered only where the screen is given a viewer to open it in.
        expect(find.textContaining('Open'), findsNothing);

        await _tap(tester, 'Share');
        expect(r.sharer.shared.single.single.id, r.documentId);

        await _tap(tester, 'Save a copy to phone');
        await _until(tester, () => r.saver.sizes.isNotEmpty);
        await _settle(tester);
        expect(r.saver.names.single, 'Scan 2026-12-09 21.14.pdf');
        expect(r.saver.sizes.single, 2048);
        expect(find.text('Copy saved to your phone.'), findsOneWidget);

        r.saver.failWith = StateError('no');
        await _tap(tester, 'Save a copy to phone');
        await _until(tester, () => r.saver.sizes.length == 2);
        await _settle(tester);
        expect(find.text('The copy could not be saved.'), findsOneWidget);
      },
    );

    screenTest(
      'after Share PDF and after images: a short result, no Share of its own',
      (tester) async {
        final r = await _pump(tester);
        await _tap(tester, 'Share PDF');
        await _until(tester, () => r.export.phase == ExportPhase.done);
        expect(find.text('PDF shared'), findsOneWidget);
        expect(find.text('Save a copy to phone'), findsNothing);
        expect(find.text('Return to Doxora'), findsOneWidget);
        await _tap(tester, 'Back to options');
        await _tap(tester, 'Export as images');
        await _until(tester, () => r.export.phase == ExportPhase.done);
        expect(find.text('Images shared'), findsOneWidget);
        expect(find.text('4 images went to the share sheet.'), findsOneWidget);
      },
    );

    screenTest(
      'Return to Doxora goes back to the app and Continue editing to the editor',
      (tester) async {
        final r = await _pump(tester);
        await _tap(tester, 'Share PDF');
        await _until(tester, () => r.export.phase == ExportPhase.done);
        await _tap(tester, 'Return to Doxora');
        expect(find.text('before the editor'), findsOneWidget);
        expect(find.text('Finish document'), findsNothing);
      },
    );

    screenTest('Continue editing leaves everything as it is', (tester) async {
      final r = await _pump(tester);
      await _tap(tester, 'Continue editing');
      expect(find.text('before the editor'), findsOneWidget);
      expect(r.service.requests, isEmpty);
    });

    screenTest('Preview opens the pages in their final order', (tester) async {
      await _pump(tester);
      await _tap(tester, 'Preview the complete document');
      expect(find.byType(FinalOrderPreview), findsOneWidget);
      expect(find.text('Final order'), findsOneWidget);
    });
  });

  group('languages, themes and a small screen', () {
    for (final locale in AppLocalizations.supportedLocales) {
      for (final mode in Brightness.values) {
        screenTest(
          '${locale.languageCode}, ${mode.name}: every state draws without overflow',
          (tester) async {
            final r = await _pump(tester, locale: locale, mode: mode);
            expect(tester.takeException(), isNull);
            // Right to left in Arabic.
            final direction = Directionality.of(
              tester.element(find.byType(CompletionScreen)),
            );
            expect(
              direction,
              locale.languageCode == 'ar'
                  ? TextDirection.rtl
                  : TextDirection.ltr,
            );
            // Running.
            r.service.gate = Completer<void>();
            r.service.script = const [
              ExportProgress(
                stage: ExportStage.preparing,
                done: 2,
                total: 4,
                fraction: 0.4,
              ),
            ];
            unawaited(r.export.savePdf());
            await _settle(tester);
            expect(tester.takeException(), isNull);
            r.service.gate!.complete();
            await _until(tester, () => r.export.phase == ExportPhase.done);
            expect(tester.takeException(), isNull);
            r.export.backToOptions();
            // Failed.
            r.service.failWith = const ExportException(ExportErrorCode.noSpace);
            unawaited(r.export.savePdf());
            await _until(tester, () => r.export.phase == ExportPhase.failed);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    screenTest('a 320 dp screen at double text size holds every state', (
      tester,
    ) async {
      final r = await _pump(
        tester,
        size: const Size(320, 640),
        textScale: 2,
        locale: const Locale('ar'),
      );
      expect(tester.takeException(), isNull);
      r.service.gate = Completer<void>();
      unawaited(r.export.savePdf());
      await _settle(tester);
      expect(tester.takeException(), isNull);
      r.service.gate!.complete();
      await _until(tester, () => r.export.phase == ExportPhase.done);
      expect(tester.takeException(), isNull);
      r.export.backToOptions();
      r.service.failWith = const ExportException(ExportErrorCode.pageFailed);
      unawaited(r.export.savePdf());
      await _until(tester, () => r.export.phase == ExportPhase.failed);
      expect(tester.takeException(), isNull);
    });
  });

  group('the whole path with the real service (P8-AC8, P8-AC15, P8-AC16)', () {
    screenTest(
      'Scan, shutter, Done, Done, Save as PDF: five interactions make a PDF of the scan, and nothing was exported before the last',
      (tester) async {
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(360, 780) * 3;
        addTearDown(tester.view.reset);
        final kit = (await tester.runAsync(TestLibrary.open))!;
        addTearDown(() => tester.runAsync(kit.dispose));
        final cache = Directory.systemTemp.createTempSync('doxora_ac8_');
        addTearDown(() {
          if (cache.existsSync()) cache.deleteSync(recursive: true);
        });
        final camera = _JpegCamera(cache);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            theme: DoxoraTheme.light(const Locale('en')),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => openScanner(
                    context,
                    createCamera: () => camera,
                    createFinder: () async => FakeLiveFinder([nothing]),
                    library: kit.library,
                    editorProcessor: FakeEditorProcessor(
                      detection: pageAt(_auto()),
                    ),
                  ),
                  child: const Text('Scan'),
                ),
              ),
            ),
          ),
        );
        var interactions = 0;
        await tester.tap(find.text('Scan'));
        interactions++; // 1: Scan
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
        interactions++; // 2: the shutter
        await _until(
          tester,
          () => find.bySemanticsLabel('1 picture taken').evaluate().isNotEmpty,
        );
        await tester.tap(find.text('Done'));
        interactions++; // 3: Done in the scanner
        await _until(
          tester,
          () => find.byType(DocumentEditorScreen).evaluate().isNotEmpty,
        );
        await _until(
          tester,
          () => find.text('Page 1 of 1').evaluate().isNotEmpty,
        );
        final id = (await tester.runAsync(() => kit.storage.documents.list()))!
            .single
            .id;
        final pdf = kit.storage.storage.resolve('pages/$id/document.pdf');
        final original = (await tester.runAsync(
          () => kit.storage.pages.pagesOf(id),
        ))!.single;
        final before = kit.storage.storage
            .resolve(original.originalPath)
            .readAsBytesSync();

        await tester.tap(find.text('Done'));
        interactions++; // 4: Done in the editor
        await _until(
          tester,
          () => find.text('Happy with this document?').evaluate().isNotEmpty,
        );
        // Nothing exists yet: no PDF, nothing in exports/.
        expect(pdf.existsSync(), isFalse);
        expect(
          Directory('${kit.directory.path}/exports').existsSync()
              ? Directory('${kit.directory.path}/exports').listSync()
              : <FileSystemEntity>[],
          isEmpty,
        );

        await _tap(tester, 'Save as PDF');
        interactions++; // 5: Save as PDF
        await _until(
          tester,
          () => find.text('PDF saved').evaluate().isNotEmpty,
        );
        expect(interactions, 5);

        expect(pdf.existsSync(), isTrue);
        final read = readPdf(pdf.readAsBytesSync());
        expect(read.pages.length, 1);
        final document = (await tester.runAsync(
          () => kit.storage.documents.get(id),
        ))!;
        expect(document.isScanWithoutPdf, isFalse);
        expect(document.pageCount, 1);
        // The scan is as it was: the original photo and its page.
        expect(
          kit.storage.storage.resolve(original.originalPath).readAsBytesSync(),
          before,
        );
        expect(
          (await tester.runAsync(() => kit.storage.pages.pagesOf(id)))!.length,
          1,
        );
      },
    );

    for (final locale in AppLocalizations.supportedLocales) {
      screenTest(
        'the editor with Done holds on a 320 dp screen at double text in ${locale.languageCode}',
        (tester) async {
          tester.view.devicePixelRatio = 3;
          tester.view.physicalSize = const Size(320, 640) * 3;
          addTearDown(tester.view.reset);
          final lib = (await tester.runAsync(TestLibrary.open))!;
          addTearDown(() => tester.runAsync(lib.dispose));
          final cache = Directory.systemTemp.createTempSync('doxora_done_w_');
          addTearDown(() {
            if (cache.existsSync()) cache.deleteSync(recursive: true);
          });
          final (id, _) = (await tester.runAsync(
            () => ScanKit(lib.storage, cache).scan(2),
          ))!;
          final controller = DocumentEditorController(
            documentId: id,
            repository: lib.storage.pages,
            originalFile: (p) => lib.storage.storage.resolve(p.originalPath),
            processor: FakeEditorProcessor(detection: pageAt(_auto())),
          );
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
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: DocumentEditorScreen(
                controller: controller,
                onDone: (_) {},
              ),
            ),
          );
          await _until(tester, () => controller.status == EditorStatus.ready);
          expect(tester.takeException(), isNull);
          expect(
            find.text(
              AppLocalizations.of(
                tester.element(find.byType(DocumentEditorScreen)),
              ).editorDone,
            ),
            findsOneWidget,
          );
        },
      );
    }

    screenTest(
      'Open file after Save as PDF opens the saved PDF in the viewer, and Back returns to the result',
      (tester) async {
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(360, 780) * 3;
        addTearDown(tester.view.reset);
        final lib = (await tester.runAsync(TestLibrary.open))!;
        addTearDown(() => tester.runAsync(lib.dispose));
        final cache = Directory.systemTemp.createTempSync('doxora_openfile_');
        addTearDown(() {
          if (cache.existsSync()) cache.deleteSync(recursive: true);
        });
        final (id, _) = (await tester.runAsync(
          () => ScanKit(lib.storage, cache).scan(2),
        ))!;
        final controller = DocumentEditorController(
          documentId: id,
          repository: lib.storage.pages,
          originalFile: (p) => lib.storage.storage.resolve(p.originalPath),
          processor: FakeEditorProcessor(detection: pageAt(_auto())),
          documents: lib.storage.documents,
          thumbnails: StorageThumbnailStore(lib.storage),
        );
        final opener = FakePdfOpener(pages: 2);
        await tester.pumpWidget(
          MaterialApp(
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            theme: DoxoraTheme.light(const Locale('en')),
            home: Builder(
              builder: (context) => DocumentEditorScreen(
                controller: controller,
                onDone: (c) => openCompletion(
                  c,
                  library: lib.library,
                  editor: controller,
                  pdfOpener: opener,
                  pdfView: FakeReadingView(),
                ),
              ),
            ),
          ),
        );
        await _until(tester, () => controller.status == EditorStatus.ready);
        await tester.tap(find.text('Done'));
        await _settle(tester);
        // No PDF, so no Open file yet.
        expect(find.text('Open file'), findsNothing);
        await _tap(tester, 'Save as PDF');
        await _until(
          tester,
          () => find.text('PDF saved').evaluate().isNotEmpty,
        );
        expect(find.text('Open file'), findsOneWidget);

        await _tap(tester, 'Open file');
        await _until(tester, () => opener.calls.isNotEmpty);
        expect(find.byType(PdfViewerScreen), findsOneWidget);
        // It opened the PDF that was written, and that is a real two-page PDF.
        final path = opener.calls.single.$1;
        expect(
          path.replaceAll('\\', '/').endsWith('pages/$id/document.pdf'),
          isTrue,
        );
        expect(readPdf(File(path).readAsBytesSync()).pages.length, 2);

        await tester.tap(find.byTooltip('Back'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(PdfViewerScreen), findsNothing);
        expect(find.text('PDF saved'), findsOneWidget);
      },
    );

    screenTest(
      'Done in the editor opens the screen, Continue editing returns to the editor with the scan unchanged and no file made',
      (tester) async {
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = const Size(360, 780) * 3;
        addTearDown(tester.view.reset);
        final lib = (await tester.runAsync(TestLibrary.open))!;
        addTearDown(() => tester.runAsync(lib.dispose));
        final cache = Directory.systemTemp.createTempSync('doxora_done_');
        addTearDown(() {
          if (cache.existsSync()) cache.deleteSync(recursive: true);
        });
        final (id, _) = (await tester.runAsync(
          () => ScanKit(lib.storage, cache).scan(2),
        ))!;
        final controller = DocumentEditorController(
          documentId: id,
          repository: lib.storage.pages,
          originalFile: (p) => lib.storage.storage.resolve(p.originalPath),
          processor: FakeEditorProcessor(detection: pageAt(_auto())),
          documents: lib.storage.documents,
          thumbnails: StorageThumbnailStore(lib.storage),
        );
        await tester.pumpWidget(
          MaterialApp(
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            theme: DoxoraTheme.light(const Locale('en')),
            home: Builder(
              builder: (context) => DocumentEditorScreen(
                controller: controller,
                onDone: (c) =>
                    openCompletion(c, library: lib.library, editor: controller),
              ),
            ),
          ),
        );
        await _until(tester, () => controller.status == EditorStatus.ready);
        await tester.tap(find.text('Done'));
        await _settle(tester);
        expect(find.text('Happy with this document?'), findsOneWidget);
        await _tap(tester, 'Continue editing');
        expect(find.text('Edit scan'), findsOneWidget);
        expect(
          lib.storage.storage.resolve('pages/$id/document.pdf').existsSync(),
          isFalse,
        );
      },
    );
  });
}

/// A camera whose shutter leaves a real JPEG in a folder, as the phone does.
class _JpegCamera extends FakeCameraSource {
  _JpegCamera(this.folder);

  final Directory folder;
  int _n = 0;

  @override
  Future<CapturedPhoto> capture() async {
    shutters++;
    final image = img.Image(width: 48, height: 64);
    img.fill(image, color: img.ColorRgb8(120, 130, 140));
    final bytes = img.encodeJpg(image);
    final file = File('${folder.path}/shot_${_n++}.jpg')
      ..writeAsBytesSync(bytes);
    return CapturedPhoto(
      path: file.path,
      bytes: bytes.length,
      took: const Duration(milliseconds: 5),
    );
  }
}
