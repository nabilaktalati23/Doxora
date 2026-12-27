// The filters and adjustments on screen (P7-T3): the tools, the filter tiles and
// the shadow switch, the sliders and the reset, Apply and Cancel, one tool at a
// time, three languages, both themes and a small screen at double text.
import 'dart:async';
import 'dart:io';

import 'package:document_app/core/design/components/doxora_switch.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/editor/presentation/document_editor_screen.dart';
import 'package:document_app/features/editor/presentation/page_strip.dart';
import 'package:document_app/features/scanner/data/storage_scan_session.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../support/document_test_kit.dart';
import '../support/fake_editor_processor.dart';

Quad _auto() => Quad((0.1, 0.12), (0.9, 0.1), (0.88, 0.9), (0.12, 0.92));

class _Editor {
  _Editor(this.kit, this.processor, this.controller);

  final TestLibrary kit;
  final FakeEditorProcessor processor;
  final DocumentEditorController controller;
}

Future<_Editor> _pump(
  WidgetTester tester, {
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
  final cache = Directory.systemTemp.createTempSync('doxora_look_ui_');
  addTearDown(() {
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  });
  final documentId = (await tester.runAsync(() async {
    final session = StorageScanSession(
      openStorage: () async => kit.storage,
      title: (_) => 'Scan',
    );
    for (var i = 0; i < 2; i++) {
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
    return session.documentId!;
  }))!;
  final processor = FakeEditorProcessor(detection: pageAt(_auto()));
  final controller = DocumentEditorController(
    documentId: documentId,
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
  final editor = _Editor(kit, processor, controller);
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

Future<_Editor> _inLook(
  WidgetTester tester, {
  LookTab tab = LookTab.filter,
  Locale locale = const Locale('en'),
  Brightness mode = Brightness.light,
  double textScale = 1,
  Size size = const Size(360, 780),
}) async {
  final e = await _pump(
    tester,
    locale: locale,
    mode: mode,
    textScale: textScale,
    size: size,
  );
  final l10n = await AppLocalizations.delegate.load(locale);
  await tester.tap(
    find.text(tab == LookTab.filter ? l10n.editorFilter : l10n.editorAdjust),
  );
  await _until(
    tester,
    () =>
        e.controller.looking &&
        e.controller.lookPreview != null &&
        PageFilter.values.every((f) => e.controller.tileOf(f) != null),
  );
  return e;
}

void main() {
  group('the tools', () {
    screenTest('the toolbar has Crop, Filter, Adjust and Rotate', (
      tester,
    ) async {
      await _pump(tester);
      for (final name in ['Crop', 'Filter', 'Adjust', 'Rotate']) {
        expect(find.text(name), findsOneWidget);
      }
    });

    screenTest(
      'Filter opens the tiles, the switch, Apply and Cancel, and hides the strip',
      (tester) async {
        await _inLook(tester);
        for (final name in [
          'Original',
          'Auto',
          'Grayscale',
          'Black and white',
          'Magic Color',
        ]) {
          expect(find.text(name), findsOneWidget, reason: name);
        }
        expect(find.text('Remove shadows'), findsOneWidget);
        expect(find.text('Apply'), findsOneWidget);
        expect(find.byTooltip('Cancel'), findsOneWidget);
        expect(find.byType(PageStrip), findsNothing);
      },
    );

    screenTest('Adjust opens the three sliders and the reset', (tester) async {
      await _inLook(tester, tab: LookTab.adjust);
      expect(find.byType(Slider), findsNWidgets(3));
      expect(find.text('Brightness'), findsOneWidget);
      expect(find.text('Contrast'), findsOneWidget);
      expect(find.text('Sharpness'), findsOneWidget);
      expect(find.text('Reset adjustments'), findsOneWidget);
    });

    screenTest(
      'Filter and Adjust switch between one another, keeping what was tried',
      (tester) async {
        final e = await _inLook(tester);
        await tester.tap(find.text('Grayscale'));
        await _settle(tester);
        await tester.tap(find.text('Adjust'));
        await _settle(tester);
        expect(find.byType(Slider), findsNWidgets(3));
        expect(e.controller.lookDraft.filter, PageFilter.grayscale);
        await tester.tap(find.text('Filter'));
        await _settle(tester);
        expect(find.text('Magic Color'), findsOneWidget);
      },
    );
  });

  group('the filters', () {
    screenTest('Original is chosen to begin with, and Magic Color is not', (
      tester,
    ) async {
      final e = await _inLook(tester);
      expect(e.controller.lookDraft.filter, PageFilter.original);
      expect(e.controller.pages[0].parameters.filter, PageFilter.original);
    });

    screenTest(
      'pressing a tile shows that filter on the page, and Apply keeps it',
      (tester) async {
        final e = await _inLook(tester);
        await tester.tap(find.text('Black and white'));
        await _settle(tester);
        expect(e.controller.lookDraft.filter, PageFilter.blackWhite);
        expect(e.controller.pages[0].parameters.filter, PageFilter.original);
        await tester.tap(find.text('Apply'));
        await _until(tester, () => !e.controller.looking);
        final stored = await tester.runAsync(
          () => e.kit.storage.pages.get(e.controller.pages[0].id),
        );
        expect(stored!.parameters.filter, PageFilter.blackWhite);
        expect(find.byType(PageStrip), findsOneWidget);
      },
    );

    screenTest('the cross cancels: nothing is kept', (tester) async {
      final e = await _inLook(tester);
      await tester.tap(find.text('Grayscale'));
      await _settle(tester);
      await tester.tap(find.byTooltip('Cancel'));
      await _settle(tester);
      expect(e.controller.looking, isFalse);
      final stored = await tester.runAsync(
        () => e.kit.storage.pages.get(e.controller.pages[0].id),
      );
      expect(stored!.parameters.filter, PageFilter.original);
    });

    screenTest('Back cancels the filters first, then leaves the editor', (
      tester,
    ) async {
      final e = await _inLook(tester);
      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(e.controller.looking, isFalse);
      expect(find.byType(DocumentEditorScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(find.byType(DocumentEditorScreen), findsNothing);
    });

    screenTest(
      'the shadow switch is off for Original, works for Auto, and is on and fixed for Magic Color',
      (tester) async {
        final e = await _inLook(tester);
        Finder sw() => find.byType(DoxoraSwitch);
        // Original: not used.
        expect(tester.widget<DoxoraSwitch>(sw()).onChanged, isNull);
        await tester.tap(find.text('Auto'));
        await _settle(tester);
        expect(tester.widget<DoxoraSwitch>(sw()).onChanged, isNotNull);
        expect(tester.widget<DoxoraSwitch>(sw()).value, isFalse);
        await tester.tap(sw());
        await _settle(tester);
        expect(e.controller.lookDraft.shadowRemoval, isTrue);
        // Magic Color always does it.
        await tester.ensureVisible(find.text('Magic Color'));
        await _settle(tester);
        await tester.tap(find.text('Magic Color'));
        await _settle(tester);
        expect(tester.widget<DoxoraSwitch>(sw()).value, isTrue);
        expect(tester.widget<DoxoraSwitch>(sw()).onChanged, isNull);
      },
    );
  });

  group('the sliders', () {
    screenTest('start at 0, move with the finger, and show their value', (
      tester,
    ) async {
      final e = await _inLook(tester, tab: LookTab.adjust);
      final sliders = find.byType(Slider);
      expect(tester.widget<Slider>(sliders.at(0)).value, 0);
      await tester.drag(sliders.at(0), const Offset(60, 0));
      await _settle(tester);
      expect(e.controller.lookDraft.brightness, greaterThan(0.05));
      expect(find.textContaining('+'), findsWidgets);
      await tester.drag(sliders.at(1), const Offset(-60, 0));
      await _settle(tester);
      expect(e.controller.lookDraft.contrast, lessThan(-0.05));
      await tester.drag(sliders.at(2), const Offset(60, 0));
      await _settle(tester);
      expect(e.controller.lookDraft.sharpness, greaterThan(0.05));
    });

    screenTest(
      'the preview is small while the finger is down and full when it lifts',
      (tester) async {
        final e = await _inLook(tester, tab: LookTab.adjust);
        final slider = find.byType(Slider).first;
        final gesture = await tester.startGesture(tester.getCenter(slider));
        await gesture.moveBy(const Offset(40, 0));
        await _until(tester, () => e.controller.interacting);
        await _until(tester, () => e.controller.lookPreview?.image.width == 8);
        await gesture.up();
        await _until(tester, () => !e.controller.interacting);
        await _until(tester, () => e.controller.lookPreview?.image.width == 12);
      },
    );

    screenTest(
      'Reset adjustments is for a changed look only, and puts it all back',
      (tester) async {
        final e = await _inLook(tester, tab: LookTab.adjust);
        Finder reset() => find.widgetWithText(TextButton, 'Reset adjustments');
        expect(tester.widget<TextButton>(reset()).onPressed, isNull);
        await tester.drag(find.byType(Slider).first, const Offset(60, 0));
        await _settle(tester);
        expect(tester.widget<TextButton>(reset()).onPressed, isNotNull);
        await tester.tap(reset());
        await _settle(tester);
        expect(e.controller.lookIsDefault, isTrue);
        expect(tester.widget<Slider>(find.byType(Slider).first).value, 0);
      },
    );
  });

  group('one tool at a time', () {
    screenTest('Rotate and Crop do nothing while the filters are open', (
      tester,
    ) async {
      final e = await _inLook(tester);
      await tester.tap(find.text('Rotate'));
      await _settle(tester);
      expect(e.controller.pages[0].parameters.quarterTurns, 0);
      await tester.tap(find.text('Crop'));
      await _settle(tester);
      expect(e.controller.cropping, isFalse);
    });

    screenTest('Filter and Adjust do nothing while the crop is open', (
      tester,
    ) async {
      final e = await _pump(tester);
      await tester.tap(find.text('Crop'));
      await _until(tester, () => e.controller.cropProxy != null);
      await tester.tap(find.text('Filter'));
      await _settle(tester);
      expect(e.controller.looking, isFalse);
    });
  });

  group('languages and themes', () {
    for (final locale in AppLocalizations.supportedLocales) {
      screenTest('reads in ${locale.languageCode}', (tester) async {
        await _inLook(tester, locale: locale);
        final l10n = await AppLocalizations.delegate.load(locale);
        for (final name in [
          l10n.editorFilter,
          l10n.editorAdjust,
          l10n.editorFilterOriginal,
          l10n.editorFilterAuto,
          l10n.editorFilterGrayscale,
          l10n.editorFilterBlackWhite,
          l10n.editorFilterMagic,
          l10n.editorRemoveShadows,
          l10n.editorApply,
        ]) {
          expect(find.text(name), findsOneWidget, reason: name);
        }
        await tester.tap(find.text(l10n.editorAdjust));
        await _settle(tester);
        for (final name in [
          l10n.editorBrightness,
          l10n.editorContrast,
          l10n.editorSharpness,
          l10n.editorResetAdjustments,
        ]) {
          expect(find.text(name), findsOneWidget, reason: name);
        }
      });
    }

    screenTest('in Arabic the first filter is at the right', (tester) async {
      await _inLook(tester, locale: const Locale('ar'));
      final l10n = await AppLocalizations.delegate.load(const Locale('ar'));
      final first = tester.getCenter(find.text(l10n.editorFilterOriginal));
      final second = tester.getCenter(find.text(l10n.editorFilterAuto));
      expect(first.dx, greaterThan(second.dx));
    });

    for (final mode in Brightness.values) {
      screenTest('draws in the ${mode.name} theme, filters and sliders', (
        tester,
      ) async {
        await _inLook(tester, mode: mode);
        expect(find.text('Magic Color'), findsOneWidget);
        await tester.tap(find.text('Adjust'));
        await _settle(tester);
        expect(find.byType(Slider), findsNWidgets(3));
      });
    }

    for (final tab in LookTab.values) {
      screenTest('holds on a small screen at double text: ${tab.name}', (
        tester,
      ) async {
        await _inLook(
          tester,
          tab: tab,
          size: const Size(320, 568),
          textScale: 2,
        );
        expect(find.text('Apply'), findsOneWidget);
      });
    }
  });
}
