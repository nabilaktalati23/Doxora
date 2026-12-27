// The organised text of a page and the corrections made to it (roadmap P9B): what
// is stored next to the text as read (the layout, the person's correction), what
// the controller does with it (organised or original, edit, restore, the exports),
// and what the screen shows. The text as the engine read it is never lost.

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/ocr/ocr_layout.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/presentation/document_search.dart';
import 'package:document_app/features/ocr/data/ocr_language_store.dart';
import 'package:document_app/features/ocr/data/ocr_text_exporter.dart';
import 'package:document_app/features/ocr/domain/ocr_page_source.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:document_app/features/ocr/presentation/ocr_controller.dart';
import 'package:document_app/features/ocr/presentation/ocr_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/document_test_kit.dart';
import '../support/fake_pdf_viewer.dart' show settle;

const _w = 1654;
const _h = 2339;

OcrLine _line(String text, int left, int top, {int size = 30, int h = 36}) {
  final words = text.split(' ');
  final boxes = <OcrBox>[];
  var x = left;
  for (final word in words) {
    final width = word.length * 18;
    boxes.add(OcrBox(x, top, x + width, top + h));
    x += width + 10;
  }
  return OcrLine(
    words: [
      for (var i = 0; i < words.length; i++) OcrWord(words[i], boxes[i], 92),
    ],
    box: OcrBox(left, top, x - 10, top + h),
    size: size,
  );
}

/// A page with a heading, a paragraph of two lines, a list of two items, a
/// header, a footer and a page number.
OcrLayout _sampleLayout() {
  final paragraphs = <List<OcrLine>>[
    [_line('Acme Corp - Annual Review', 140, 60, size: 22, h: 28)],
    [_line('Operations Summary', 140, 200, size: 52, h: 60)],
    [
      _line(
        'Deliveries grew by fourteen percent during the whole year',
        140,
        400,
      ),
      _line('and the complaints fell to a record low in autumn', 140, 442),
    ],
    [_line('- Expand the cold chain fleet by twenty vehicles', 140, 600)],
    [_line('- Reduce fuel use per parcel by five percent', 140, 652)],
    [_line('Confidential - not for distribution', 140, 2200, size: 22, h: 28)],
    [_line('7', 820, 2260, size: 22, h: 28)],
  ];
  return OcrLayout(
    width: _w,
    height: _h,
    blocks: [
      for (final p in paragraphs)
        OcrBlockLayout(
          box: p.map((l) => l.box).reduce((a, b) => a.union(b)),
          paragraphs: [
            OcrParagraphLayout(
              lines: p,
              box: p.map((l) => l.box).reduce((a, b) => a.union(b)),
            ),
          ],
        ),
    ],
  );
}

const _raw =
    'Acme Corp - Annual Review\n\nOperations Summary\n\n'
    'Deliveries grew by fourteen percent during the whole year '
    'and the complaints fell to a record low in autumn\n\n'
    '- Expand the cold chain fleet by twenty vehicles\n\n'
    '- Reduce fuel use per parcel by five percent\n\n'
    'Confidential - not for distribution\n\n7';

class _Store implements OcrLanguageStore {
  @override
  Future<Set<OcrLanguage>?> load() async => null;

  @override
  Future<void> save(Set<OcrLanguage> languages) async {}
}

class _Engine implements OcrEngine {
  @override
  Future<OcrPageResult> recognize(
    OcrImage image,
    Set<OcrLanguage> languages,
  ) async => OcrPageResult(text: _raw, confidence: 90, layout: _sampleLayout());

  @override
  Future<void> cancel() async {}

  @override
  Future<void> close() async {}

  @override
  Future<void> keepAwake(bool on) async {}
}

class _Sources implements OcrPageSourceFactory {
  _Sources([this.count = 1]);

  final int count;

  @override
  Future<OcrPageSource> open(Document document) async => _Source(count);
}

class _Source implements OcrPageSource {
  _Source(this.pageCount);

  @override
  final int pageCount;

  @override
  Future<OcrImage> imageOf(int index) async =>
      OcrImage(gray: Uint8List(4), width: 2, height: 2);

  @override
  Future<void> dispose() async {}
}

void main() {
  group('stored next to the text as read', () {
    late TestLibrary lib;
    late Document doc;
    late OcrTextRepository repository;

    setUp(() async {
      lib = await TestLibrary.open();
      doc = await lib.add(title: 'Review');
      repository = lib.storage.ocrText;
    });

    tearDown(() => lib.dispose());

    OcrPage page({OcrLayout? layout, String? edited}) => OcrPage(
      documentId: doc.id,
      pageNumber: 1,
      language: 'eng',
      text: 'Raw Text',
      confidence: 80,
      layout: layout,
      editedText: edited,
    );

    test('the layout comes back as it went in', () async {
      final layout = _sampleLayout();
      await repository.replaceDocument(doc.id, [page(layout: layout)]);
      final back = (await repository.pagesOf(doc.id)).single;
      expect(back.layout!.toJsonString(), layout.toJsonString());
      expect(back.editedText, isNull);
      expect(back.text, 'Raw Text');
    });

    test(
      'a correction is kept apart, and the text as read does not change',
      () async {
        await repository.replaceDocument(doc.id, [page()]);
        await repository.saveEditedText(doc.id, 1, 'Corrected Text');
        final back = (await repository.pagesOf(doc.id)).single;
        expect(back.text, 'Raw Text');
        expect(back.editedText, 'Corrected Text');
        expect(back.currentText, 'Corrected Text');
        expect(back.isEdited, isTrue);
      },
    );

    test('the search follows the correction, and goes back with it', () async {
      await repository.replaceDocument(doc.id, [page()]);
      await repository.saveEditedText(doc.id, 1, 'Corrected Text');
      expect(await repository.search(searchTerms('corrected')), hasLength(1));
      expect(await repository.search(searchTerms('raw')), isEmpty);
      await repository.saveEditedText(doc.id, 1, null);
      expect(await repository.search(searchTerms('corrected')), isEmpty);
      expect(await repository.search(searchTerms('raw')), hasLength(1));
      expect((await repository.pagesOf(doc.id)).single.editedText, isNull);
    });

    test(
      'a correction of a page that does not exist changes nothing',
      () async {
        await repository.replaceDocument(doc.id, [page()]);
        await repository.saveEditedText(doc.id, 9, 'nothing');
        expect((await repository.pagesOf(doc.id)).single.editedText, isNull);
      },
    );
  });

  group('the controller', () {
    late TestLibrary lib;
    late Document doc;
    late OcrController controller;

    setUp(() async {
      lib = await TestLibrary.open();
      doc = await lib.add(title: 'Review');
      controller = OcrController(
        document: doc,
        engine: _Engine(),
        sources: _Sources(),
        texts: lib.storage.ocrText,
        documents: lib.storage.documents,
        languageStore: _Store(),
        defaultLanguages: {OcrLanguage.english},
      );
      await controller.load();
      await controller.start();
    });

    tearDown(() async {
      controller.dispose();
      await lib.dispose();
    });

    test('keeps the layout with the text of the page it read', () async {
      expect(controller.state, OcrScreenState.done);
      expect(controller.pages.single.layout, isNotNull);
      final stored = (await lib.storage.ocrText.pagesOf(doc.id)).single;
      expect(stored.layout, isNotNull);
      expect(stored.text, _raw.trim());
    });

    test(
      'the organised text has the structure and leaves out header and footer',
      () {
        final text = controller.organisedTextOf(0);
        expect(text, contains('Operations Summary'));
        expect(
          text,
          contains('- Expand the cold chain fleet by twenty vehicles'),
        );
        expect(text, isNot(contains('Acme Corp')));
        expect(text, isNot(contains('Confidential')));
        // The words of the paragraph are in one piece, not one line each.
        expect(
          text,
          contains(
            'Deliveries grew by fourteen percent during the whole year '
            'and the complaints fell to a record low in autumn',
          ),
        );
      },
    );

    test(
      'a file of several pages names each page, one page needs no name',
      () async {
        String label(int n) => 'Page $n';
        expect(
          controller.exportText(organised: true, pageLabel: label),
          isNot(contains('---')),
        );

        final two = OcrController(
          document: doc,
          engine: _Engine(),
          sources: _Sources(2),
          texts: lib.storage.ocrText,
          documents: lib.storage.documents,
          languageStore: _Store(),
          defaultLanguages: {OcrLanguage.english},
        );
        addTearDown(two.dispose);
        await two.load();
        await two.start();
        final text = two.exportText(organised: false, pageLabel: label);
        expect(text, startsWith('--- Page 1 ---\n\nAcme Corp'));
        expect(text, contains('\n\n--- Page 2 ---\n\nAcme Corp'));
        // Without a label (copy) the pages are only apart by a blank line.
        expect(two.exportText(organised: false), isNot(contains('---')));
      },
    );

    test('the original text keeps everything exactly as read', () {
      expect(controller.originalFullText, _raw.trim());
      controller.setView(OcrTextView.original);
      expect(controller.shownTextOf(0), _raw.trim());
      expect(controller.fullText, _raw.trim());
    });

    test(
      'a correction replaces the organised text, never the original',
      () async {
        expect(await controller.saveEdit(0, 'My own text'), isTrue);
        expect(controller.pages.single.editedText, 'My own text');
        expect(controller.organisedTextOf(0), 'My own text');
        expect(controller.organisedFullText, 'My own text');
        expect(controller.originalFullText, _raw.trim());
        // And it is stored.
        final stored = (await lib.storage.ocrText.pagesOf(doc.id)).single;
        expect(stored.editedText, 'My own text');
        expect(stored.text, _raw.trim());
      },
    );

    test('text equal to the organised text is not a correction', () async {
      await controller.saveEdit(0, '${controller.computedTextOf(0)}\n');
      expect(controller.pages.single.isEdited, isFalse);
    });

    test('restoring goes back to the organised text', () async {
      await controller.saveEdit(0, 'My own text');
      expect(await controller.restoreOrganised(0), isTrue);
      expect(controller.pages.single.isEdited, isFalse);
      expect(controller.organisedTextOf(0), controller.computedTextOf(0));
      expect(
        (await lib.storage.ocrText.pagesOf(doc.id)).single.editedText,
        isNull,
      );
    });

    test('the find looks in the text that is shown', () async {
      controller.setQuery('fuel');
      expect(controller.finds, hasLength(1));
      controller.setView(OcrTextView.original);
      expect(controller.finds, hasLength(1));
      // The header is only in the original text.
      controller.setQuery('acme');
      expect(controller.finds, hasLength(1));
      controller.setView(OcrTextView.organised);
      expect(controller.finds, isEmpty);
    });

    test(
      'a read again replaces a correction (the person asked for a new read)',
      () async {
        await controller.saveEdit(0, 'My own text');
        controller.readAgain();
        await controller.start();
        expect(controller.pages.single.isEdited, isFalse);
      },
    );
  });

  group('the screen', () {
    Future<(TestLibrary, OcrController, List<String>)> pump(
      WidgetTester tester, {
      Locale locale = const Locale('en'),
    }) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(360, 900) * 3;
      addTearDown(tester.view.reset);
      final lib = (await tester.runAsync(TestLibrary.open))!;
      addTearDown(() => tester.runAsync(lib.dispose));
      final doc = (await tester.runAsync(() => lib.add(title: 'Review')))!;
      final controller = OcrController(
        document: doc,
        engine: _Engine(),
        sources: _Sources(),
        texts: lib.storage.ocrText,
        documents: lib.storage.documents,
        languageStore: _Store(),
        defaultLanguages: {OcrLanguage.english},
      );
      addTearDown(controller.dispose);
      await tester.runAsync(() async {
        await controller.load();
        await controller.start();
      });
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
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
          home: OcrScreen(
            controller: controller,
            exporter: OcrTextExporter(
              storage: lib.storage.storage,
              send: (params) async {},
            ),
          ),
        ),
      );
      await settle(tester);
      return (lib, controller, copied);
    }

    testWidgets(
      'shows the organised page: the heading and the list, not the header',
      (tester) async {
        await pump(tester);
        expect(find.text('Operations Summary'), findsOneWidget);
        expect(
          find.text('Expand the cold chain fleet by twenty vehicles'),
          findsOneWidget,
        );
        // The header, the footer and the number are there, dim and named.
        expect(find.textContaining('Page header'), findsOneWidget);
        expect(find.textContaining('Page footer'), findsOneWidget);
        expect(find.textContaining('Page number'), findsOneWidget);
      },
    );

    testWidgets('the original view shows the text exactly as read', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.text('Original'));
      await settle(tester);
      expect(
        find.textContaining('- Expand the cold chain fleet'),
        findsOneWidget,
      );
      expect(find.textContaining('Page header'), findsNothing);
      await tester.tap(find.text('Organised'));
      await settle(tester);
      expect(find.textContaining('Page header'), findsOneWidget);
    });

    testWidgets('a correction is typed, saved, tagged, and can be restored', (
      tester,
    ) async {
      final (_, controller, _) = await pump(tester);
      await tester.tap(find.byTooltip('Edit text'));
      await settle(tester);
      expect(find.text('Edit page 1'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Typed by hand');
      await tester.tap(find.text('Save'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await settle(tester);
      expect(controller.pages.single.editedText, 'Typed by hand');
      expect(find.text('Typed by hand'), findsOneWidget);
      expect(find.text('Edited by you'), findsOneWidget);
      // The original is still the text as read.
      await tester.tap(find.text('Original'));
      await settle(tester);
      expect(find.textContaining('Operations Summary'), findsOneWidget);
      await tester.tap(find.text('Organised'));
      await settle(tester);
      await tester.tap(find.text('Restore organised text'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await settle(tester);
      expect(controller.pages.single.isEdited, isFalse);
      expect(find.text('Typed by hand'), findsNothing);
      expect(find.text('Operations Summary'), findsOneWidget);
    });

    testWidgets('reading again asks first when there are corrections to lose', (
      tester,
    ) async {
      final (_, controller, _) = await pump(tester);
      final l10n = AppLocalizations.of(tester.element(find.byType(OcrScreen)));
      Future<void> readAgain() async {
        await tester.tap(find.byTooltip(l10n.filesMoreOptions));
        await settle(tester);
        await tester.tap(find.text(l10n.ocrReadAgain));
        await settle(tester);
      }

      await tester.runAsync(() => controller.saveEdit(0, 'Typed by hand'));
      await settle(tester);
      await readAgain();
      expect(find.text(l10n.ocrReadAgainEditedTitle), findsOneWidget);
      await tester.tap(find.text(l10n.actionCancel));
      await settle(tester);
      expect(controller.state, OcrScreenState.done);
      expect(controller.pages.single.editedText, 'Typed by hand');

      await readAgain();
      await tester.tap(find.text(l10n.ocrReadAgain));
      await settle(tester);
      expect(controller.state, OcrScreenState.setup);
    });

    testWidgets('reading again does not ask when nothing was corrected', (
      tester,
    ) async {
      final (_, controller, _) = await pump(tester);
      final l10n = AppLocalizations.of(tester.element(find.byType(OcrScreen)));
      await tester.tap(find.byTooltip(l10n.filesMoreOptions));
      await settle(tester);
      await tester.tap(find.text(l10n.ocrReadAgain));
      await settle(tester);
      expect(find.text(l10n.ocrReadAgainEditedTitle), findsNothing);
      expect(controller.state, OcrScreenState.setup);
    });

    testWidgets(
      'a page read before the layout was kept says so, and still shows its text',
      (tester) async {
        final (lib, controller, _) = await pump(tester);
        // Replace what is stored by a page without a layout, as an old read left it.
        await tester.runAsync(() async {
          await lib.storage.ocrText.replaceDocument(controller.document.id, [
            OcrPage(
              documentId: controller.document.id,
              pageNumber: 1,
              language: 'eng',
              text: 'Old page text',
              confidence: 70,
            ),
          ]);
          await controller.load();
        });
        await settle(tester);
        expect(find.text('Old page text'), findsOneWidget);
        expect(
          find.textContaining('read before the organised view existed'),
          findsOneWidget,
        );
      },
    );

    for (final locale in const ['ar', 'tr']) {
      testWidgets('the new texts exist in $locale', (tester) async {
        await pump(tester, locale: Locale(locale));
        final l10n = AppLocalizations.of(
          tester.element(find.byType(OcrScreen)),
        );
        expect(l10n.ocrViewOrganised, isNot('Organised'));
        expect(l10n.ocrViewOriginal, isNot('Original'));
        expect(l10n.ocrEditPage, isNot('Edit text'));
        expect(
          l10n.ocrReadAgainEditedTitle,
          isNot('Replace your corrections?'),
        );
        expect(find.text(l10n.ocrViewOrganised), findsOneWidget);
      });
    }
  });
}
