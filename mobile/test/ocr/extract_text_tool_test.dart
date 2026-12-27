// The Extract text tool (roadmap P9-T4b): the row in the Tools tab, the choice of
// a document, the text screen that opens, and what happens on the way: the text
// of several pages in Arabic, Turkish and English with their own direction,
// copying, the cancel, an error and a protected PDF. The engine and the pages
// are fakes; Tesseract itself is tried on the phone.
import 'dart:async';
import 'dart:io';

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/ocr/data/ocr_language_store.dart';
import 'package:document_app/features/ocr/domain/ocr_page_source.dart';
import 'package:document_app/features/ocr/presentation/open_ocr.dart';
import 'package:document_app/features/ocr/presentation/ocr_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/tools_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/document_test_kit.dart';
import '../support/fake_pdf_viewer.dart' show settle;

const _arabic = 'عقد الإيجار السنوي بين الطرفين 2026';
const _turkish = 'KİRA SÖZLEŞMESİ ışık ğüşiöç 15.000';
const _english = 'Rental agreement 2026';

class _Store implements OcrLanguageStore {
  @override
  Future<Set<OcrLanguage>?> load() async => null;

  @override
  Future<void> save(Set<OcrLanguage> languages) async {}
}

/// Answers page after page with [pages]; [failFirst] makes the first call fail,
/// [hold] makes it wait until it is cancelled.
class _Engine implements OcrEngine {
  _Engine(this.pages, {this.failFirst = false, this.hold = false});

  final List<String> pages;
  final bool failFirst;
  final bool hold;
  int calls = 0;
  int cancels = 0;
  Completer<void>? _held;

  @override
  Future<OcrPageResult> recognize(
    OcrImage image,
    Set<OcrLanguage> languages,
  ) async {
    calls++;
    if (failFirst && calls == 1) throw const OcrException(OcrErrorCode.failed);
    if (hold) {
      _held = Completer<void>();
      await _held!.future;
      throw const OcrException(OcrErrorCode.cancelled);
    }
    return OcrPageResult(
      text: pages[(calls - 1) % pages.length],
      confidence: 90,
    );
  }

  @override
  Future<void> cancel() async {
    cancels++;
    _held?.complete();
  }

  @override
  Future<void> close() async {}

  @override
  Future<void> keepAwake(bool on) async {}
}

class _Sources implements OcrPageSourceFactory {
  _Sources(this.count, {this.error});

  final int count;
  final OcrSourceError? error;
  final opened = <String>[];

  @override
  Future<OcrPageSource> open(Document document) async {
    opened.add(document.title);
    if (error != null) throw OcrSourceException(error!);
    return _Source(count);
  }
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

class _Rig {
  _Rig(this.kit, this.engine, this.sources);

  final TestLibrary kit;
  final _Engine engine;
  final _Sources sources;
}

Future<_Rig> _pump(
  WidgetTester tester, {
  required _Engine engine,
  required _Sources sources,
  Locale locale = const Locale('en'),
  Future<void> Function(TestLibrary kit)? seed,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(360, 780) * 3;
  addTearDown(tester.view.reset);
  final kit = (await tester.runAsync(TestLibrary.open))!;
  addTearDown(() => tester.runAsync(kit.dispose));
  if (seed != null) await tester.runAsync(() => seed(kit));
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
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => pickAndOpenOcr(
                context,
                library: kit.library,
                engine: engine,
                sources: sources,
                languageStore: _Store(),
              ),
              child: const Text('open the tool'),
            ),
          ),
        ),
      ),
    ),
  );
  return _Rig(kit, engine, sources);
}

/// Real files and the database answer on their own time: give them some, then draw.
Future<void> _wait(WidgetTester tester, [int ms = 250]) async {
  await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
  await settle(tester);
}

Future<void> _until(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(done(), isTrue, reason: 'it did not happen');
  await settle(tester);
}

Future<void> _seedMixed(TestLibrary kit) async {
  await kit.add(title: 'Lease', bytes: List.generate(64, (i) => i));
  await kit.add(
    title: 'Photo',
    kind: DocumentKind.image,
    extension: 'jpg',
    bytes: [1, 2, 3],
  );
  await kit.add(
    title: 'Letter',
    kind: DocumentKind.word,
    extension: 'docx',
    bytes: [4],
  );
  await kit.add(
    title: 'Sheet',
    kind: DocumentKind.spreadsheet,
    extension: 'xlsx',
    bytes: [5],
  );
  final gone = await kit.add(title: 'Trashed', bytes: [6]);
  await kit.storage.documents.softDelete(gone.id);
  final id = DocumentId.generate();
  final time = DateTime.utc(2026, 12, 7);
  await kit.storage.documents.create(
    Document(
      id: id,
      title: 'Scan',
      originalFileName: 'scan.pdf',
      kind: DocumentKind.pdf,
      mimeType: 'application/pdf',
      source: DocumentSource.scan,
      sizeBytes: 0,
      pageCount: 2,
      relativePath: 'pages/$id/document.pdf',
      createdAt: time,
      updatedAt: time,
    ),
  );
}

TextDirection _directionOf(WidgetTester tester, String text) =>
    Directionality.of(
      tester.element(find.text(text, findRichText: true).first),
    );

void main() {
  group('the row in the Tools tab', () {
    for (final (code, group, row) in [
      ('en', 'Recognize text', 'Extract text'),
      ('tr', 'Metin tanıma', 'Metin çıkar'),
      ('ar', 'التعرّف على النص', 'استخراج النص'),
    ]) {
      screenTest(
        'is under its own group, in $code, and a press calls the tool',
        (tester) async {
          tester.view.devicePixelRatio = 3;
          tester.view.physicalSize = const Size(360, 900) * 3;
          addTearDown(tester.view.reset);
          var pressed = 0;
          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(code),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              theme: DoxoraTheme.light(Locale(code)),
              home: Scaffold(
                body: ToolsScreen(
                  onSettings: () {},
                  onMerge: () {},
                  onSplit: () {},
                  onRotate: () {},
                  onReorder: () {},
                  onExtract: () {},
                  onCompress: () {},
                  onExtractText: () => pressed++,
                  onAssistant: () {},
                ),
              ),
            ),
          );
          await settle(tester);
          expect(find.text(group), findsOneWidget);
          await tester.tap(find.text(row));
          await settle(tester);
          expect(pressed, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('choosing a document', () {
    screenTest(
      'offers PDFs, pictures and scans, and nothing that cannot be read',
      (tester) async {
        await _pump(
          tester,
          engine: _Engine([_english]),
          sources: _Sources(1),
          seed: _seedMixed,
        );
        await tester.tap(find.text('open the tool'));
        await _wait(tester);
        expect(find.text('Choose a document to read'), findsOneWidget);
        for (final name in ['Lease', 'Photo', 'Scan']) {
          expect(find.text(name), findsOneWidget, reason: name);
        }
        for (final name in ['Letter', 'Sheet', 'Trashed']) {
          expect(
            find.text(name),
            findsNothing,
            reason: '$name cannot be offered',
          );
        }
      },
    );

    screenTest('says so when nothing can be read, and opens nothing', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        engine: _Engine([_english]),
        sources: _Sources(1),
        seed: (kit) async {
          await kit.add(
            title: 'Letter',
            kind: DocumentKind.word,
            extension: 'docx',
            bytes: [4],
          );
        },
      );
      await tester.tap(find.text('open the tool'));
      await _wait(tester);
      expect(
        find.textContaining('There are no documents to read yet'),
        findsOneWidget,
      );
      expect(rig.sources.opened, isEmpty);
    });

    screenTest('closing the list without choosing opens nothing', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        engine: _Engine([_english]),
        sources: _Sources(1),
        seed: _seedMixed,
      );
      await tester.tap(find.text('open the tool'));
      await _wait(tester);
      await tester.tapAt(const Offset(180, 40));
      await settle(tester);
      expect(find.byType(OcrScreen), findsNothing);
      expect(rig.sources.opened, isEmpty);
    });

    for (final (code, title, empty) in [
      ('tr', 'Okunacak belgeyi seçin', 'Henüz okunacak belge yok'),
      ('ar', 'اختر مستنداً لقراءة نصه', 'لا توجد مستندات لقراءة نصها بعد'),
    ]) {
      screenTest('the list reads right in $code', (tester) async {
        await _pump(
          tester,
          locale: Locale(code),
          engine: _Engine([_english]),
          sources: _Sources(1),
          seed: _seedMixed,
        );
        await tester.tap(find.text('open the tool'));
        await _wait(tester);
        expect(find.text(title), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(empty.isNotEmpty, isTrue);
      });
    }
  });

  group('reading the document that was chosen', () {
    screenTest(
      'a PDF of three pages in three languages: each page and paragraph keeps its own direction',
      (tester) async {
        final rig = await _pump(
          tester,
          engine: _Engine(['$_arabic\n\n$_english', _turkish, _english]),
          sources: _Sources(3),
          seed: _seedMixed,
        );
        await tester.tap(find.text('open the tool'));
        await _wait(tester);
        await tester.tap(find.text('Lease'));
        await _wait(tester);
        expect(find.byType(OcrScreen), findsOneWidget);
        expect(find.text('Read text'), findsOneWidget);

        await tester.tap(find.text('Read text'));
        await _until(tester, () => rig.engine.calls == 3);
        await _until(
          tester,
          () => find.text('Page 1 of 3').evaluate().isNotEmpty,
        );
        expect(_directionOf(tester, _arabic), TextDirection.rtl);
        expect(_directionOf(tester, _english), TextDirection.ltr);

        await tester.tap(find.byTooltip('Next page'));
        await settle(tester);
        expect(find.text('Page 2 of 3'), findsOneWidget);
        expect(_directionOf(tester, _turkish), TextDirection.ltr);
        expect(rig.sources.opened, ['Lease']);
      },
    );

    screenTest(
      'a picture is read the same way, and copying puts all the text on the clipboard',
      (tester) async {
        String? copied;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData') {
              copied = (call.arguments as Map)['text'] as String;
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
        final rig = await _pump(
          tester,
          engine: _Engine(['$_arabic\n\n$_turkish']),
          sources: _Sources(1),
          seed: _seedMixed,
        );
        await tester.tap(find.text('open the tool'));
        await _wait(tester);
        await tester.tap(find.text('Photo'));
        await _wait(tester);
        await tester.tap(find.text('Read text'));
        await _until(
          tester,
          () => find.text('Page 1 of 1').evaluate().isNotEmpty,
        );

        await tester.tap(find.byTooltip('More options'));
        await settle(tester);
        expect(find.text('Share as a text file'), findsOneWidget);
        await tester.tap(find.text('Copy all text'));
        await settle(tester);
        expect(copied, '$_arabic\n\n$_turkish');
        expect(find.text('Text copied'), findsOneWidget);
        expect(rig.sources.opened, ['Photo']);
      },
    );

    screenTest('reading never changes the document or its file', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        engine: _Engine([_english]),
        sources: _Sources(1),
        seed: (kit) async {
          await kit.add(title: 'Lease', bytes: List.generate(64, (i) => i));
        },
      );
      final before = (await tester.runAsync(
        () => rig.kit.storage.documents.list(),
      ))!.single;
      final bytes = await tester.runAsync(
        () =>
            File(rig.kit.storage.storage.resolve(before.relativePath).path)
                .readAsBytes(),
      );
      await tester.tap(find.text('open the tool'));
      await _wait(tester);
      await tester.tap(find.text('Lease'));
      await _wait(tester);
      await tester.tap(find.text('Read text'));
      await _until(
        tester,
        () => find.text('Page 1 of 1').evaluate().isNotEmpty,
      );
      await _wait(tester, 400);

      final after = (await tester.runAsync(
        () => rig.kit.storage.documents.list(),
      ))!.single;
      expect(after.relativePath, before.relativePath);
      expect(after.sizeBytes, before.sizeBytes);
      expect(after.kind, before.kind);
      expect(
        await tester.runAsync(
          () =>
              File(rig.kit.storage.storage.resolve(after.relativePath).path)
                  .readAsBytes(),
        ),
        bytes,
      );
    });

    screenTest('a failure says so and the person can try again', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        engine: _Engine([_english], failFirst: true),
        sources: _Sources(1),
        seed: _seedMixed,
      );
      await tester.tap(find.text('open the tool'));
      await _wait(tester);
      await tester.tap(find.text('Lease'));
      await _wait(tester);
      await tester.tap(find.text('Read text'));
      await _until(
        tester,
        () => find
            .text('The text could not be read. Try again.')
            .evaluate()
            .isNotEmpty,
      );
      await tester.tap(find.text('Try again'));
      await _until(
        tester,
        () => find.text('Page 1 of 1').evaluate().isNotEmpty,
      );
      expect(rig.engine.calls, 2);
    });

    screenTest(
      'a protected PDF is explained, not shown as an error of the engine',
      (tester) async {
        await _pump(
          tester,
          engine: _Engine([_english]),
          sources: _Sources(1, error: OcrSourceError.passwordProtected),
          seed: _seedMixed,
        );
        await tester.tap(find.text('open the tool'));
        await _wait(tester);
        await tester.tap(find.text('Lease'));
        await _wait(tester);
        await tester.tap(find.text('Read text'));
        await _until(
          tester,
          () => find
              .textContaining('protected by a password')
              .evaluate()
              .isNotEmpty,
        );
      },
    );

    screenTest('cancel stops the read at once and keeps nothing', (
      tester,
    ) async {
      final rig = await _pump(
        tester,
        engine: _Engine([_english], hold: true),
        sources: _Sources(3),
        seed: _seedMixed,
      );
      await tester.tap(find.text('open the tool'));
      await _wait(tester);
      await tester.tap(find.text('Lease'));
      await _wait(tester);
      await tester.tap(find.text('Read text'));
      await _until(tester, () => rig.engine.calls == 1);
      expect(find.text('Cancel'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await _until(tester, () => find.text('Read text').evaluate().isNotEmpty);
      expect(rig.engine.cancels, 1);
      expect(rig.engine.calls, 1, reason: 'no further page was started');
      // Nothing was saved.
      final lease = (await tester.runAsync(
        () => rig.kit.storage.documents.list(),
      ))!.firstWhere((d) => d.title == 'Lease');
      final saved = await tester.runAsync(
        () => rig.kit.storage.ocrText.pagesOf(lease.id),
      );
      expect(saved, isEmpty);
    });
  });
}
