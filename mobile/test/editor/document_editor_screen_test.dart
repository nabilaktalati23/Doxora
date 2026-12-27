// The document editor on screen (presentation/document_editor_screen.dart): the
// pages and their strip, the crop with its tools, rotating, closing, three
// languages, both themes, a small screen at double text, and the way in from
// Done in the scanner.
import 'dart:async';
import 'dart:io';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/editor/presentation/crop_frame.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/editor/presentation/document_editor_screen.dart';
import 'package:document_app/features/editor/presentation/page_strip.dart';
import 'package:document_app/features/scanner/data/storage_scan_session.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/presentation/scanner_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../support/document_test_kit.dart';
import '../support/fake_camera.dart';
import '../support/fake_editor_processor.dart';

Quad _auto() => Quad((0.1, 0.12), (0.9, 0.1), (0.88, 0.9), (0.12, 0.92));

Future<Document> _makeScan(TestLibrary kit, {int count = 3}) async {
  final cache = Directory.systemTemp.createTempSync('doxora_editor_ui_');
  try {
    final session = StorageScanSession(
      openStorage: () async => kit.storage,
      title: (_) => 'Scan',
    );
    for (var i = 0; i < count; i++) {
      final image = img.Image(width: 40, height: 30);
      img.fill(image, color: img.ColorRgb8(30 + 40 * i, 80, 160));
      final bytes = img.encodeJpg(image);
      final file = File('${cache.path}/p$i.jpg')..writeAsBytesSync(bytes);
      await session.save(
        CapturedPhoto(
          path: file.path,
          bytes: bytes.length,
          took: Duration.zero,
        ),
      );
    }
    return (await kit.storage.documents.get(session.documentId!))!;
  } finally {
    cache.deleteSync(recursive: true);
  }
}

class _Editor {
  _Editor(this.kit, this.document, this.processor, this.controller);

  final TestLibrary kit;
  final Document document;
  final FakeEditorProcessor processor;
  final DocumentEditorController controller;
}

Future<_Editor> _pump(
  WidgetTester tester, {
  int pages = 3,
  Locale locale = const Locale('en'),
  Brightness mode = Brightness.light,
  double textScale = 1,
  Size size = const Size(360, 780),
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  addTearDown(tester.view.reset);
  final kit = (await tester.runAsync(TestLibrary.open))!;
  addTearDown(() => tester.runAsync(kit.dispose));
  final document = (await tester.runAsync(() => _makeScan(kit, count: pages)))!;
  final processor = FakeEditorProcessor(detection: pageAt(_auto()));
  final controller = DocumentEditorController(
    documentId: document.id,
    repository: kit.storage.pages,
    originalFile: (p) => kit.storage.storage.resolve(p.originalPath),
    processor: processor,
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
  // The editor is pushed over another screen, as the app opens it.
  unawaited(
    Navigator.of(tester.element(find.text('before the editor'))).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => DocumentEditorScreen(controller: controller),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  final editor = _Editor(kit, document, processor, controller);
  await _until(
    tester,
    () =>
        controller.status == EditorStatus.ready &&
        controller.pages.every((p) => p.parameters.corners != null) &&
        controller.pages.every((p) => controller.thumbOf(p.id) != null),
  );
  return editor;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 200 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(done(), isTrue, reason: 'the work did not finish');
  await _settle(tester);
}

void main() {
  group('the editor', () {
    screenTest('shows the title, the page, the tools and the strip of pages', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.text('Edit scan'), findsOneWidget);
      expect(find.text('Page 1 of 3'), findsOneWidget);
      expect(find.text('Crop'), findsOneWidget);
      expect(find.text('Rotate'), findsOneWidget);
      expect(find.byType(PageStrip), findsOneWidget);
      expect(find.text('Filter'), findsOneWidget);
      expect(find.text('Adjust'), findsOneWidget);
      // What is not built yet is not offered.
      expect(find.text('Export'), findsNothing);
    });

    screenTest('pressing a page in the strip opens it', (tester) async {
      final e = await _pump(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(PageStrip),
          matching: find.bySemanticsLabel('Page 3'),
        ),
      );
      await _settle(tester);
      expect(find.text('Page 3 of 3'), findsOneWidget);
      expect(e.controller.index, 2);
    });

    screenTest('swiping goes to the next page and back', (tester) async {
      final e = await _pump(tester);
      await tester.drag(find.byType(PageView), const Offset(-300, 0));
      await _settle(tester);
      expect(e.controller.index, 1);
      expect(find.text('Page 2 of 3'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(300, 0));
      await _settle(tester);
      expect(e.controller.index, 0);
    });

    screenTest('Rotate turns the open page and saves it', (tester) async {
      final e = await _pump(tester);
      await tester.tap(find.text('Rotate'));
      await _until(
        tester,
        () => e.controller.pages[0].parameters.quarterTurns == 1,
      );
      final stored = await tester.runAsync(
        () => e.kit.storage.pages.get(e.controller.pages[0].id),
      );
      expect(stored!.parameters.quarterTurns, 1);
    });

    screenTest('Close leaves the editor', (tester) async {
      await _pump(tester);
      await tester.tap(find.byTooltip('Close the editor'));
      await _settle(tester);
      expect(find.byType(DocumentEditorScreen), findsNothing);
      expect(find.text('before the editor'), findsOneWidget);
    });
  });

  group('the crop', () {
    Future<_Editor> inCrop(
      WidgetTester tester, {
      Size? size,
      double text = 1,
    }) async {
      final e = await _pump(
        tester,
        size: size ?? const Size(360, 780),
        textScale: text,
      );
      await tester.tap(find.text('Crop'));
      await _until(tester, () => e.controller.cropProxy != null);
      return e;
    }

    screenTest(
      'opens with the frame, the tools and Apply, and without the strip',
      (tester) async {
        await inCrop(tester);
        expect(find.byType(CropFrame), findsOneWidget);
        expect(find.text('Auto-detect'), findsOneWidget);
        expect(find.text('Full page'), findsOneWidget);
        expect(find.text('Reset crop'), findsOneWidget);
        expect(find.text('Apply'), findsOneWidget);
        expect(find.text('Drag the corners to fit the page'), findsOneWidget);
        expect(find.byType(PageStrip), findsNothing);
        expect(
          find.bySemanticsLabel('Preview of the straightened page'),
          findsOneWidget,
        );
      },
    );

    screenTest('dragging a corner moves it, and only that corner', (
      tester,
    ) async {
      final e = await inCrop(tester);
      final frame = find.byType(CropFrame);
      final box = tester.getRect(frame);
      final before = e.controller.draft;
      final corner = Offset(
        box.left + before.topLeft.$1 * box.width,
        box.top + before.topLeft.$2 * box.height,
      );
      await tester.dragFrom(corner, const Offset(30, 24));
      await _settle(tester);
      final after = e.controller.draft;
      expect(after.topLeft.$1, greaterThan(before.topLeft.$1 + 0.02));
      expect(after.topLeft.$2, greaterThan(before.topLeft.$2 + 0.02));
      expect(after.topRight, before.topRight);
      expect(after.bottomRight, before.bottomRight);
      expect(after.bottomLeft, before.bottomLeft);
    });

    screenTest('dragging the middle of an edge pushes the edge', (
      tester,
    ) async {
      final e = await inCrop(tester);
      final box = tester.getRect(find.byType(CropFrame));
      final before = e.controller.draft;
      final mid = Offset(
        box.left + (before.topLeft.$1 + before.topRight.$1) / 2 * box.width,
        box.top + (before.topLeft.$2 + before.topRight.$2) / 2 * box.height,
      );
      await tester.dragFrom(mid, const Offset(0, 40));
      await _settle(tester);
      final after = e.controller.draft;
      expect(after.topLeft.$2, greaterThan(before.topLeft.$2 + 0.02));
      expect(after.topRight.$2, greaterThan(before.topRight.$2 + 0.02));
      expect(after.bottomLeft, before.bottomLeft);
    });

    screenTest(
      'the loupe shows while a finger holds a corner, and goes after',
      (tester) async {
        final e = await inCrop(tester);
        final box = tester.getRect(find.byType(CropFrame));
        final tl = e.controller.draft.topLeft;
        final gesture = await tester.startGesture(
          Offset(box.left + tl.$1 * box.width, box.top + tl.$2 * box.height),
        );
        await gesture.moveBy(const Offset(10, 10));
        await _settle(tester);
        expect(find.byType(CropLoupe), findsOneWidget);
        await gesture.up();
        await _settle(tester);
        expect(find.byType(CropLoupe), findsNothing);
      },
    );

    screenTest('Apply saves the frame and returns to the pages', (
      tester,
    ) async {
      final e = await inCrop(tester);
      await tester.tap(find.text('Full page'));
      await _settle(tester);
      await tester.tap(find.text('Apply'));
      await _until(tester, () => !e.controller.cropping);
      expect(find.byType(PageStrip), findsOneWidget);
      final stored = await tester.runAsync(
        () => e.kit.storage.pages.get(e.controller.pages[0].id),
      );
      expect(Quad.fromList(stored!.parameters.corners!), Quad.full());
    });

    screenTest('the cross cancels: nothing is saved', (tester) async {
      final e = await inCrop(tester);
      await tester.tap(find.text('Full page'));
      await _settle(tester);
      await tester.tap(find.byTooltip('Cancel'));
      await _settle(tester);
      expect(e.controller.cropping, isFalse);
      final stored = await tester.runAsync(
        () => e.kit.storage.pages.get(e.controller.pages[0].id),
      );
      expect(
        Quad.fromList(stored!.parameters.corners!).topLeft.$1,
        closeTo(0.1, 1e-6),
      );
      expect(find.byType(DocumentEditorScreen), findsOneWidget);
    });

    screenTest('Back cancels the crop first, then leaves the editor', (
      tester,
    ) async {
      final e = await inCrop(tester);
      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(e.controller.cropping, isFalse);
      expect(find.byType(DocumentEditorScreen), findsOneWidget);
    });

    screenTest('Rotate in the crop turns the small result, not the frame', (
      tester,
    ) async {
      final e = await inCrop(tester);
      final frame = e.controller.draft;
      await tester.tap(find.text('Rotate'));
      await _settle(tester);
      expect(e.controller.draftTurns, 1);
      expect(e.controller.draft, frame);
    });

    screenTest(
      'Auto-detect shows as chosen when the frame is the automatic one',
      (tester) async {
        final e = await inCrop(tester);
        expect(e.controller.draftIsAuto, isTrue);
        await tester.tap(find.text('Full page'));
        await _settle(tester);
        expect(e.controller.draftIsAuto, isFalse);
        await tester.tap(find.text('Auto-detect'));
        await _until(tester, () => e.controller.draftIsAuto);
      },
    );

    screenTest('holds on a small screen at double text', (tester) async {
      await inCrop(tester, size: const Size(320, 568), text: 2);
      expect(find.byType(CropFrame), findsOneWidget);
      expect(find.text('Apply'), findsOneWidget);
    });
  });

  group('languages and themes', () {
    for (final locale in AppLocalizations.supportedLocales) {
      screenTest('reads in ${locale.languageCode}', (tester) async {
        await _pump(tester, locale: locale);
        final l10n = await AppLocalizations.delegate.load(locale);
        expect(find.text(l10n.editorTitle), findsOneWidget);
        expect(find.text(l10n.scanViewPageOf(1, 3)), findsOneWidget);
        expect(find.text(l10n.editorCrop), findsOneWidget);
        expect(find.text(l10n.editorRotate), findsOneWidget);
        await tester.tap(find.text(l10n.editorCrop));
        await _settle(tester);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text(l10n.editorAutoDetect), findsOneWidget);
        expect(find.text(l10n.editorFullPage), findsOneWidget);
        expect(find.text(l10n.editorResetCrop), findsOneWidget);
        expect(find.text(l10n.editorApply), findsOneWidget);
      });
    }

    screenTest('in Arabic the first page is at the right of the strip', (
      tester,
    ) async {
      await _pump(tester, locale: const Locale('ar'));
      final l10n = await AppLocalizations.delegate.load(const Locale('ar'));
      Finder tile(int n) => find.descendant(
        of: find.byType(PageStrip),
        matching: find.bySemanticsLabel(l10n.scanViewPageNumber(n)),
      );
      final first = tester.getCenter(tile(1).first);
      final second = tester.getCenter(tile(2).first);
      expect(first.dx, greaterThan(second.dx));
    });

    screenTest('in English the first page is at the left of the strip', (
      tester,
    ) async {
      await _pump(tester);
      Finder tile(int n) => find.descendant(
        of: find.byType(PageStrip),
        matching: find.bySemanticsLabel('Page $n'),
      );
      final first = tester.getCenter(tile(1));
      final second = tester.getCenter(tile(2));
      expect(first.dx, lessThan(second.dx));
    });

    for (final mode in Brightness.values) {
      screenTest('draws in the ${mode.name} theme, page and crop', (
        tester,
      ) async {
        final e = await _pump(tester, mode: mode);
        await tester.tap(find.text('Crop'));
        await _until(tester, () => e.controller.cropProxy != null);
        expect(find.byType(CropFrame), findsOneWidget);
      });
    }
  });

  group('when there is nothing to edit', () {
    screenTest('a scan with no pages says so', (tester) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(360, 780) * 3;
      addTearDown(tester.view.reset);
      final kit = (await tester.runAsync(TestLibrary.open))!;
      addTearDown(() => tester.runAsync(kit.dispose));
      final controller = DocumentEditorController(
        documentId: '00000000-0000-4000-8000-000000000000',
        repository: kit.storage.pages,
        originalFile: (p) => File(p.originalPath),
        processor: FakeEditorProcessor(),
      );
      await tester.pumpWidget(
        MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: DoxoraTheme.light(const Locale('en')),
          home: DocumentEditorScreen(controller: controller),
        ),
      );
      await _until(tester, () => controller.status == EditorStatus.empty);
      expect(find.text('This scan has no pages.'), findsOneWidget);
      expect(find.text('Crop'), findsNothing);
    });
  });

  group('from Done in the scanner', () {
    screenTest('Done opens the editor on the scan at once', (tester) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(360, 780) * 3;
      addTearDown(tester.view.reset);
      final kit = (await tester.runAsync(TestLibrary.open))!;
      addTearDown(() => tester.runAsync(kit.dispose));
      final cache = Directory.systemTemp.createTempSync('doxora_done_cam_');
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
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      for (final taken in ['1 picture taken', '2 pictures taken']) {
        await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
        await _until(
          tester,
          () => find.bySemanticsLabel(taken).evaluate().isNotEmpty,
        );
      }
      await tester.tap(find.text('Done'));
      await _until(
        tester,
        () => find.byType(DocumentEditorScreen).evaluate().isNotEmpty,
      );
      // The editor, not Files and not the pages grid, and no message to press.
      expect(find.text('Edit scan'), findsOneWidget);
      expect(find.text('View'), findsNothing);
      await _until(
        tester,
        () => find.text('Page 1 of 2').evaluate().isNotEmpty,
      );
      // Leaving it returns to where the scan was started.
      await tester.tap(find.byTooltip('Close the editor'));
      await _settle(tester);
      expect(find.text('open'), findsOneWidget);
    });

    screenTest('Close, not Done, still keeps the pages and offers View', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(360, 780) * 3;
      addTearDown(tester.view.reset);
      final kit = (await tester.runAsync(TestLibrary.open))!;
      addTearDown(() => tester.runAsync(kit.dispose));
      final cache = Directory.systemTemp.createTempSync('doxora_close_cam_');
      addTearDown(() {
        if (cache.existsSync()) cache.deleteSync(recursive: true);
      });
      await tester.pumpWidget(
        MaterialApp(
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
                  createCamera: () => _JpegCamera(cache),
                  createFinder: () async => FakeLiveFinder([nothing]),
                  library: kit.library,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.bySemanticsLabel('Take a picture of the page'));
      await _until(tester, () => find.text('Done').evaluate().isNotEmpty);
      await tester.tap(find.byTooltip('Close the scanner'));
      await _settle(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(DocumentEditorScreen), findsNothing);
      expect(find.text('1 page saved'), findsOneWidget);
      expect(find.text('View'), findsOneWidget);
    });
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
