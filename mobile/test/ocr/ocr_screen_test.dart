// The text screen (features/ocr/presentation/ocr_screen.dart) and the search of
// the Files list in the text read from documents: the setup, the read with a
// fake engine, the three scripts with their own direction in all three
// interface languages, the find, and the content search of the Files list.
import 'dart:typed_data';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/presentation/files_controller.dart';
import 'package:document_app/features/ocr/data/ocr_language_store.dart';
import 'package:document_app/features/ocr/data/ocr_text_exporter.dart';
import 'package:document_app/features/ocr/domain/ocr_page_source.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:document_app/features/ocr/presentation/ocr_controller.dart';
import 'package:document_app/features/ocr/presentation/ocr_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../support/document_test_kit.dart';
import '../support/fake_pdf_viewer.dart' show settle;

const _arabic = 'عقد الإيجار السنوي بين الطرفين';
const _turkish = 'KİRA SÖZLEŞMESİ ışık ğüşiöç';
const _english = 'Rental agreement 2026';

class _Store implements OcrLanguageStore {
  @override
  Future<Set<OcrLanguage>?> load() async => null;

  @override
  Future<void> save(Set<OcrLanguage> languages) async {}
}

class _Engine implements OcrEngine {
  _Engine(this.texts);

  final List<String> texts;
  int calls = 0;

  @override
  Future<OcrPageResult> recognize(
    OcrImage image,
    Set<OcrLanguage> languages,
  ) async => OcrPageResult(text: texts[calls++], confidence: 90);

  @override
  Future<void> cancel() async {}

  @override
  Future<void> close() async {}

  @override
  Future<void> keepAwake(bool on) async {}
}

class _Sources implements OcrPageSourceFactory {
  _Sources(this.count);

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

Future<(TestLibrary, Document, OcrController, List<ShareParams>)> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  List<String> engineTexts = const [],
  List<OcrPage> existing = const [],
  String query = '',
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(360, 780) * 3;
  addTearDown(tester.view.reset);
  final lib = (await tester.runAsync(TestLibrary.open))!;
  addTearDown(() => tester.runAsync(lib.dispose));
  final document = (await tester.runAsync(() => lib.add(title: 'Lease')))!;
  if (existing.isNotEmpty) {
    await tester.runAsync(
      () => lib.storage.ocrText.replaceDocument(document.id, [
        for (final p in existing)
          OcrPage(
            documentId: document.id,
            pageNumber: p.pageNumber,
            language: p.language,
            text: p.text,
            confidence: p.confidence,
          ),
      ]),
    );
  }
  final controller = OcrController(
    document: document,
    engine: _Engine(engineTexts),
    sources: _Sources(engineTexts.length),
    texts: lib.storage.ocrText,
    documents: lib.storage.documents,
    languageStore: _Store(),
    defaultLanguages: {OcrLanguage.english},
    initialQuery: query,
  );
  addTearDown(controller.dispose);
  await tester.runAsync(controller.load);
  final shared = <ShareParams>[];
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
          send: (params) async => shared.add(params),
        ),
      ),
    ),
  );
  await settle(tester);
  return (lib, document, controller, shared);
}

OcrPage _page(int n, String text) => OcrPage(
  documentId: '',
  pageNumber: n,
  language: 'ara+tur+eng',
  text: text,
  confidence: 90,
);

TextDirection _directionOf(WidgetTester tester, String text) =>
    Directionality.of(
      tester.element(find.text(text, findRichText: true).first),
    );

void main() {
  screenTest('a document never read shows the languages and the button', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('Read text'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('Türkçe'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    // Arabic is a beta: the note appears only when it is chosen.
    expect(find.textContaining('beta'), findsNothing);
    await tester.tap(find.text('العربية'));
    await settle(tester);
    expect(find.textContaining('beta'), findsOneWidget);
  });

  screenTest('reading shows the text, page by page, and keeps it', (
    tester,
  ) async {
    final (lib, document, controller, _) = await _pump(
      tester,
      engineTexts: [_english, _arabic],
    );
    await tester.tap(find.text('Read text'));
    await untilDone(tester, controller);
    expect(find.text(_english), findsOneWidget);
    expect(find.text('Page 1 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Next page'));
    await settle(tester);
    expect(find.text(_arabic), findsOneWidget);
    expect(find.text('Page 2 of 2'), findsOneWidget);
    final saved = (await tester.runAsync(
      () => lib.storage.ocrText.pagesOf(document.id),
    ))!;
    expect(saved.map((p) => p.text), [_english, _arabic]);
  });

  for (final code in ['en', 'tr', 'ar']) {
    screenTest(
      'Arabic, Turkish and English keep their own direction in $code',
      (tester) async {
        await _pump(
          tester,
          locale: Locale(code),
          existing: [_page(1, '$_arabic\n\n$_turkish\n\n$_english')],
        );
        expect(_directionOf(tester, _arabic), TextDirection.rtl);
        expect(_directionOf(tester, _turkish), TextDirection.ltr);
        expect(_directionOf(tester, _english), TextDirection.ltr);
        expect(tester.takeException(), isNull);
      },
    );
  }

  screenTest('find marks the words and walks through the matches', (
    tester,
  ) async {
    final (_, _, controller, _) = await _pump(
      tester,
      existing: [_page(1, 'kira one'), _page(2, 'nothing'), _page(3, 'KİRA')],
    );
    await tester.enterText(find.byType(TextField), 'kira');
    await settle(tester);
    expect(find.text('1 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Next match'));
    await settle(tester);
    expect(find.text('2 of 2'), findsOneWidget);
    expect(controller.pageIndex, 2);
    await tester.enterText(find.byType(TextField), 'absent');
    await settle(tester);
    expect(find.text('No match'), findsOneWidget);
  });

  screenTest('the text is shared as a text file named after the document', (
    tester,
  ) async {
    final (_, _, _, shared) = await _pump(
      tester,
      existing: [_page(1, _english), _page(2, _arabic)],
    );
    await tester.tap(find.byTooltip('More options'));
    await settle(tester);
    await tester.tap(find.text('Share as a text file'));
    await settle(tester);
    for (var i = 0; i < 100 && shared.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await settle(tester);
    expect(shared, hasLength(1));
    expect(shared.single.files!.single.name, 'Lease.txt');
  });

  group('the Files list finds words inside documents', () {
    test(
      'a word in the text finds the document, with page and snippet',
      () async {
        final kit = await TestLibrary.open();
        addTearDown(() async {
          await kit.storage.close();
          await kit.dispose();
        });
        final byName = await kit.add(title: 'Kira notes');
        final byText = await kit.add(title: 'Scan 0042');
        final other = await kit.add(title: 'Unrelated');
        await kit.storage.ocrText.replaceDocument(byText.id, [
          OcrPage(
            documentId: byText.id,
            pageNumber: 1,
            language: 'tur',
            text: 'Nothing here',
            confidence: 90,
          ),
          OcrPage(
            documentId: byText.id,
            pageNumber: 2,
            language: 'tur',
            text: 'Aylık KİRA bedeli 15.000 TL',
            confidence: 90,
          ),
        ]);
        await kit.storage.ocrText.replaceDocument(other.id, [
          OcrPage(
            documentId: other.id,
            pageNumber: 1,
            language: 'eng',
            text: 'invoice',
            confidence: 90,
          ),
        ]);
        final controller = FilesController(library: kit.library);
        addTearDown(controller.dispose);
        for (
          var i = 0;
          i < 100 && controller.status != FilesStatus.ready;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        controller.setQuery('kira');
        for (
          var i = 0;
          i < 100 && controller.contentMatchOf(byText.id) == null;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(controller.visible.map((d) => d.id).toSet(), {
          byName.id,
          byText.id,
        });
        final match = controller.contentMatchOf(byText.id)!;
        expect(match.pageNumber, 2);
        expect(match.snippet, contains('KİRA'));
        final h = match.highlights.single;
        expect(match.snippet.substring(h.start, h.end), 'KİRA');
        expect(controller.contentMatchOf(byName.id), isNull);

        // Clearing the search clears the matches.
        controller.setQuery('');
        expect(controller.contentMatchOf(byText.id), isNull);
        expect(controller.visible, hasLength(3));
      },
    );
  });
}

Future<void> untilDone(WidgetTester tester, OcrController controller) async {
  for (var i = 0; i < 200; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
    if (controller.state == OcrScreenState.done) break;
  }
  await settle(tester);
}
