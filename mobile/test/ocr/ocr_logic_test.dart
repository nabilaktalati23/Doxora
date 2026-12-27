// Phase 9, the parts that need no phone: the paragraph direction, the folding
// that lets a search find Arabic and Turkish text, the stored text, and the
// controller's read (progress, cancel, failure) with an engine that is faked.
import 'dart:async';
import 'dart:typed_data';

import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/ocr/ocr_layout.dart';
import 'package:document_app/core/ocr/text_layout.dart';
import 'package:document_app/core/search/text_matcher.dart';
import 'package:document_app/core/storage/app_database.dart';
import 'package:document_app/features/documents/data/drift_document_repository.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/documents/presentation/document_search.dart';
import 'package:document_app/features/ocr/data/drift_ocr_text_repository.dart';
import 'package:document_app/features/ocr/data/ocr_language_store.dart';
import 'package:document_app/features/ocr/data/page_pixels.dart';
import 'package:document_app/features/ocr/domain/ocr_page_source.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:document_app/features/ocr/presentation/ocr_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter/painting.dart' show TextDirection;
import 'package:flutter_test/flutter_test.dart';

const _arabic = 'يقرأ النص الموجود في صفحات هذا المستند';
const _turkish = 'KİRA SÖZLEŞMESİ ışık ğüşiöç';

void main() {
  group('paragraph direction', () {
    test('each paragraph takes its direction from its own letters', () {
      expect(directionOf(_arabic), TextDirection.rtl);
      expect(directionOf(_turkish), TextDirection.ltr);
      expect(directionOf('Invoice 2026'), TextDirection.ltr);
    });

    test('numbers and punctuation count for neither side', () {
      expect(directionOf('15,000 - 2026/12'), TextDirection.ltr);
      expect(directionOf('١٢٣ $_arabic 456'), TextDirection.rtl);
    });

    test('a Latin word or a code inside Arabic text does not flip it', () {
      expect(
        directionOf('يحتاج الجهاز إلى Windows 11 قبل التثبيت 7A4K-92QX'),
        TextDirection.rtl,
      );
    });

    test('a page of Turkish, Arabic and Turkish gives three paragraphs', () {
      final text = '$_turkish\n\n$_arabic\n\n  \n$_turkish line two';
      final paragraphs = splitParagraphs(text);
      expect(paragraphs.map((p) => p.direction), [
        TextDirection.ltr,
        TextDirection.rtl,
        TextDirection.ltr,
      ]);
      // The offsets point into the page text.
      for (final p in paragraphs) {
        expect(text.substring(p.start, p.end), p.text);
      }
    });
  });

  group('folding for the search', () {
    test('finds Arabic with or without marks and with another alef', () {
      final text = FoldedText.of('عقد الإيجار السَّنوي');
      expect(text.find(searchTerms('الايجار')), hasLength(1));
      expect(text.find(searchTerms('السنوي')), hasLength(1));
    });

    test('finds Turkish İ ı ğ ş ç ö ü by their plain letters', () {
      final text = FoldedText.of('KİRA SÖZLEŞMESİ\nışık');
      expect(text.find(searchTerms('kira')), hasLength(1));
      expect(text.find(searchTerms('sozlesmesi')), hasLength(1));
      expect(text.find(searchTerms('ISIK')), hasLength(1));
    });

    test('a match is placed in the text the person reads', () {
      const text = 'First line\nعقد الإيجار السَّنوي here';
      final found = FoldedText.of(text).find(searchTerms('السنوي')).single;
      expect(text.substring(found.start, found.end), 'السَّنوي');
      // Each word of a query is looked up on its own, across a line break too.
      final words = FoldedText.of(text).find(searchTerms('line عقد'));
      expect(words.map((r) => text.substring(r.start, r.end)), ['line', 'عقد']);
    });

    test('the snippet is short, on one line, and keeps the marks', () {
      final text = '${'x ' * 80}needle\nand more ${'y ' * 80}';
      final ranges = FoldedText.of(text).find(['needle']);
      final snippet = snippetAround(text, ranges);
      expect(snippet.text.length, lessThan(160));
      expect(snippet.text.contains('\n'), isFalse);
      final h = snippet.highlights.single;
      expect(snippet.text.substring(h.start, h.end), 'needle');
    });
  });

  group('page pixels', () {
    test('grey from BGRA and RGBA agree on white, black and a colour', () {
      final bgra = Uint8List.fromList([255, 255, 255, 255, 0, 0, 0, 255]);
      final image = grayFromPixels(bgra, 2, 1, redFirst: false);
      expect(image.gray, [255, 0]);
      final red = Uint8List.fromList([255, 0, 0, 255]);
      final blue = Uint8List.fromList([0, 0, 255, 255]);
      expect(grayFromPixels(red, 1, 1, redFirst: true).gray.single, 76);
      expect(grayFromPixels(blue, 1, 1, redFirst: false).gray.single, 76);
    });

    test('language codes are joined in a fixed order', () {
      expect(
        ocrLanguageCode({OcrLanguage.english, OcrLanguage.arabic}),
        'ara+eng',
      );
      expect(() => ocrLanguageCode({}), throwsArgumentError);
    });
  });

  group('stored text', () {
    late AppDatabase db;
    late DriftOcrTextRepository repository;
    late String idA;
    late String idB;

    Document document(String id) => Document(
      id: id,
      title: 'doc',
      originalFileName: 'doc.pdf',
      kind: DocumentKind.pdf,
      mimeType: 'application/pdf',
      source: DocumentSource.import,
      sizeBytes: 10,
      relativePath: 'pages/$id/original/p.pdf',
      createdAt: DateTime.utc(2026, 12, 14),
      updatedAt: DateTime.utc(2026, 12, 14),
    );

    OcrPage page(String id, int n, String text) => OcrPage(
      documentId: id,
      pageNumber: n,
      language: 'ara+eng',
      text: text,
      confidence: 80,
    );

    setUp(() async {
      db = AppDatabase.forExecutor(NativeDatabase.memory());
      repository = DriftOcrTextRepository(db);
      idA = DocumentId.generate();
      idB = DocumentId.generate();
      final documents = DriftDocumentRepository(db);
      await documents.create(document(idA));
      await documents.create(document(idB));
    });

    tearDown(() => db.close());

    test('replacing a document swaps the whole text in one step', () async {
      await repository.replaceDocument(idA, [page(idA, 1, 'one')]);
      await repository.replaceDocument(idA, [
        page(idA, 1, 'two'),
        page(idA, 2, 'three'),
      ]);
      final pages = await repository.pagesOf(idA);
      expect(pages.map((p) => p.text), ['two', 'three']);
      expect(await repository.pagesOf(idB), isEmpty);
    });

    test(
      'search needs every word, folds, and names document and page',
      () async {
        await repository.replaceDocument(idA, [
          page(idA, 1, 'Nothing here'),
          page(idA, 2, 'عقد الإيجار السَّنوي - KİRA SÖZLEŞMESİ'),
        ]);
        await repository.replaceDocument(idB, [page(idB, 1, 'kira only')]);

        final both = await repository.search(searchTerms('الايجار kira'));
        expect(both.map((p) => (p.documentId, p.pageNumber)), [(idA, 2)]);
        final kira = await repository.search(searchTerms('KIRA'));
        expect(kira.map((p) => p.documentId).toSet(), {idA, idB});
        expect(await repository.search(searchTerms('absent')), isEmpty);
        expect(await repository.search(const []), isEmpty);
      },
    );

    group('the words the screen shows are the words that are found', () {
      // The engine wrote `Ips` for `شهرا`; the second reading corrected it in the
      // layout. The stored text of the engine never changes.
      OcrWord word(String text, int left, int top) =>
          OcrWord(text, OcrBox(left, top, left + 120, top + 36), 90);
      final corrected = OcrLayout(
        width: 1000,
        height: 1400,
        blocks: [
          OcrBlockLayout(
            box: const OcrBox(100, 400, 900, 436),
            paragraphs: [
              OcrParagraphLayout(
                box: const OcrBox(100, 400, 900, 436),
                rtl: true,
                lines: [
                  OcrLine(
                    words: [
                      word('الإيجار', 700, 400),
                      word('شهرا', 500, 400),
                      word('كاملا', 300, 400),
                    ],
                    box: const OcrBox(300, 400, 820, 436),
                    size: 30,
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      OcrPage read() => OcrPage(
        documentId: idA,
        pageNumber: 1,
        language: 'ara+eng',
        text: 'الإيجار Ips كاملا رأس',
        confidence: 80,
        layout: corrected,
      );
      Future<int> found(String query) async =>
          (await repository.search(searchTerms(query))).length;

      test('a word the second reading corrected', () async {
        await repository.replaceDocument(idA, [read()]);
        expect(await found('شهرا'), 1);
      });

      test('a word only the engine text has is still found', () async {
        await repository.replaceDocument(idA, [read()]);
        expect(await found('رأس'), 1);
        expect((await repository.pagesOf(idA)).single.text, read().text);
      });

      test('a correction taken back brings the same index back', () async {
        await repository.replaceDocument(idA, [read()]);
        await repository.saveEditedText(idA, 1, 'نص كتبه الشخص');
        expect(await found('كتبه'), 1);
        expect(await found('شهرا'), 0);
        await repository.saveEditedText(idA, 1, null);
        expect(await found('كتبه'), 0);
        expect(await found('شهرا'), 1);
      });
    });

    test('a percent or underscore in the query is just a character', () async {
      await repository.replaceDocument(idA, [page(idA, 1, 'rate 5% a_b')]);
      expect(await repository.search(['5%']), hasLength(1));
      expect(await repository.search(['a_b']), hasLength(1));
      expect(await repository.search(['%']), hasLength(1));
      expect(await repository.search(['x_z']), isEmpty);
    });
  });

  group('the read', () {
    late AppDatabase db;
    late DriftOcrTextRepository texts;
    late DriftDocumentRepository documents;
    late Document doc;

    setUp(() async {
      db = AppDatabase.forExecutor(NativeDatabase.memory());
      texts = DriftOcrTextRepository(db);
      documents = DriftDocumentRepository(db);
      doc = Document(
        id: DocumentId.generate(),
        title: 'Lease',
        originalFileName: 'lease.pdf',
        kind: DocumentKind.pdf,
        mimeType: 'application/pdf',
        source: DocumentSource.import,
        sizeBytes: 10,
        relativePath: 'pages/x/original/p.pdf',
        createdAt: DateTime.utc(2026, 12, 14),
        updatedAt: DateTime.utc(2026, 12, 14),
      );
      await documents.create(doc);
    });

    tearDown(() => db.close());

    OcrController controller(_FakeEngine engine, _FakeSources sources) =>
        OcrController(
          document: doc,
          engine: engine,
          sources: sources,
          texts: texts,
          documents: documents,
          languageStore: _MemoryStore(),
          defaultLanguages: {OcrLanguage.english},
        );

    test(
      'reads every page, saves them together and marks the document',
      () async {
        final engine = _FakeEngine(['page one', _arabic, 'page three']);
        final c = controller(engine, _FakeSources(3));
        await c.load();
        expect(c.state, OcrScreenState.setup);
        await c.start();
        expect(c.state, OcrScreenState.done);
        expect(c.pages.map((p) => p.text), ['page one', _arabic, 'page three']);
        expect(c.pages.map((p) => p.pageNumber), [1, 2, 3]);
        expect((await texts.pagesOf(doc.id)), hasLength(3));
        expect((await documents.get(doc.id))!.ocrStatus, OcrStatus.done);
        expect(engine.closed, isTrue);
        expect(engine.awakeLog, [true, false]);
      },
    );

    test(
      'the languages are the person\'s, at least one, and remembered',
      () async {
        final c = controller(_FakeEngine(['a']), _FakeSources(1));
        await c.load();
        c.toggleLanguage(OcrLanguage.english, false);
        expect(c.languages, {OcrLanguage.english}, reason: 'one must stay');
        c.toggleLanguage(OcrLanguage.arabic, true);
        c.toggleLanguage(OcrLanguage.english, false);
        expect(c.languages, {OcrLanguage.arabic});
        await c.start();
        expect(c.pages.single.language, 'ara');
      },
    );

    test('a cancel keeps nothing, and the old text stays', () async {
      await texts.replaceDocument(doc.id, [
        OcrPage(
          documentId: doc.id,
          pageNumber: 1,
          language: 'eng',
          text: 'old text',
          confidence: 90,
        ),
      ]);
      final engine = _FakeEngine(['new 1', 'new 2', 'new 3'], holdOn: 2);
      final c = controller(engine, _FakeSources(3));
      await c.load();
      c.readAgain();
      final run = c.start();
      await engine.reachedHold.future;
      expect(c.donePages, 1);
      final cancelled = c.cancel();
      expect(c.cancelling, isTrue);
      await cancelled;
      await run;
      expect(c.state, OcrScreenState.done);
      expect(c.pages.single.text, 'old text');
      expect((await texts.pagesOf(doc.id)).single.text, 'old text');
      expect(engine.cancelCalls, 1);
      expect(engine.closed, isTrue);
      expect(engine.awakeLog.last, isFalse);
    });

    test('a cancel with no text before leaves nothing at all', () async {
      final engine = _FakeEngine(['x', 'y'], holdOn: 1);
      final c = controller(engine, _FakeSources(2));
      await c.load();
      final run = c.start();
      await engine.reachedHold.future;
      await c.cancel();
      await run;
      expect(c.state, OcrScreenState.setup);
      expect(await texts.pagesOf(doc.id), isEmpty);
      expect((await documents.get(doc.id))!.ocrStatus, OcrStatus.none);
    });

    test(
      'a cancel frees the screen at once, even if the engine is slow to stop',
      () async {
        await texts.replaceDocument(doc.id, [
          OcrPage(
            documentId: doc.id,
            pageNumber: 1,
            language: 'eng',
            text: 'old text',
            confidence: 90,
          ),
        ]);
        final engine = _FakeEngine(
          ['a', 'b', 'c', 'd'],
          holdOn: 2,
          stuck: true,
        );
        final c = controller(engine, _FakeSources(3));
        await c.load();
        c.readAgain();
        final run = c.start();
        await engine.reachedHold.future;
        // The engine never answers, yet the cancel and the read both end.
        await c.cancel().timeout(const Duration(seconds: 1));
        await run.timeout(const Duration(seconds: 1));
        expect(c.state, OcrScreenState.done);
        expect(c.cancelling, isFalse);
        expect(c.pages.single.text, 'old text');
        expect(engine.closed, isTrue);
        expect(engine.awakeLog.last, isFalse);

        // The page the engine was still reading ends late: nothing changes.
        engine.releaseHold();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect((await texts.pagesOf(doc.id)).single.text, 'old text');
        expect(c.pages.single.text, 'old text');
      },
    );

    test(
      'a new read can start right after a cancel, with nothing carried over',
      () async {
        final engine = _FakeEngine(
          ['a', 'b', 'c', 'd', 'e'],
          holdOn: 2,
          stuck: true,
        );
        final c = controller(engine, _FakeSources(2));
        await c.load();
        final first = c.start();
        await engine.reachedHold.future;
        await c.cancel();
        await first;
        expect(c.state, OcrScreenState.setup);
        expect(await texts.pagesOf(doc.id), isEmpty);

        // Read again straight away: the pages come from the new read only.
        await c.start();
        expect(c.state, OcrScreenState.done);
        expect(c.pages.map((p) => p.text), ['c', 'd']);
        expect((await texts.pagesOf(doc.id)).map((p) => p.text), ['c', 'd']);

        // The cancelled page ending late does not touch the saved text.
        engine.releaseHold();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect((await texts.pagesOf(doc.id)).map((p) => p.text), ['c', 'd']);
        expect(c.state, OcrScreenState.done);
      },
    );

    test('a failure on a page saves nothing and says why', () async {
      final engine = _FakeEngine(['one', 'two'], failOn: 2);
      final c = controller(engine, _FakeSources(2));
      await c.load();
      await c.start();
      expect(c.state, OcrScreenState.failed);
      expect(c.failure, OcrFailure.engine);
      expect(await texts.pagesOf(doc.id), isEmpty);
      expect(engine.closed, isTrue);
    });

    test('a protected or unreadable document fails before any page', () async {
      final engine = _FakeEngine(['x']);
      final protected = controller(
        engine,
        _FakeSources(1, error: OcrSourceError.passwordProtected),
      );
      await protected.load();
      await protected.start();
      expect(protected.failure, OcrFailure.passwordProtected);
      expect(engine.recognized, 0);
    });

    test('find marks every place, steps through pages, and wraps', () async {
      final c = controller(
        _FakeEngine(['alpha beta', 'nothing', 'Beta again, BETA']),
        _FakeSources(3),
      );
      await c.load();
      await c.start();
      c.setQuery('beta');
      expect(c.finds, hasLength(3));
      expect(c.pageIndex, 0);
      expect(c.pageHighlights, hasLength(1));
      c.nextFind();
      expect(c.pageIndex, 2);
      c.nextFind();
      c.nextFind();
      expect(c.pageIndex, 0, reason: 'wraps around');
      c.previousFind();
      expect(c.findIndex, 2);
      c.setQuery('');
      expect(c.finds, isEmpty);
    });

    test(
      'opening at a page of a search result marks the words there',
      () async {
        await texts.replaceDocument(doc.id, [
          OcrPage(
            documentId: doc.id,
            pageNumber: 1,
            language: 'eng',
            text: 'kira first',
            confidence: 90,
          ),
          OcrPage(
            documentId: doc.id,
            pageNumber: 2,
            language: 'eng',
            text: 'KİRA second',
            confidence: 90,
          ),
        ]);
        final c = OcrController(
          document: doc,
          engine: _FakeEngine(const []),
          sources: _FakeSources(1),
          texts: texts,
          documents: documents,
          languageStore: _MemoryStore(),
          defaultLanguages: {OcrLanguage.english},
          initialPage: 2,
          initialQuery: 'kira',
        );
        await c.load();
        expect(c.state, OcrScreenState.done);
        expect(c.pageIndex, 1);
        expect(c.pageHighlights, hasLength(1));
      },
    );
  });
}

class _MemoryStore implements OcrLanguageStore {
  Set<OcrLanguage>? saved;

  @override
  Future<Set<OcrLanguage>?> load() async => saved;

  @override
  Future<void> save(Set<OcrLanguage> languages) async => saved = languages;
}

class _FakeSources implements OcrPageSourceFactory {
  _FakeSources(this.count, {this.error});

  final int count;
  final OcrSourceError? error;

  @override
  Future<OcrPageSource> open(Document document) async {
    if (error != null) throw OcrSourceException(error!);
    return _FakeSource(count);
  }
}

class _FakeSource implements OcrPageSource {
  _FakeSource(this.pageCount);

  @override
  final int pageCount;

  @override
  Future<OcrImage> imageOf(int index) async =>
      OcrImage(gray: Uint8List(4), width: 2, height: 2);

  @override
  Future<void> dispose() async {}
}

/// Answers with [texts] in turn. [holdOn] (1-based) makes that page wait until
/// it is cancelled; [failOn] makes that page fail.
class _FakeEngine implements OcrEngine {
  _FakeEngine(this.texts, {this.holdOn, this.failOn, this.stuck = false});

  final List<String> texts;
  final int? holdOn;
  final int? failOn;

  /// An engine that is slow to stop a page: it ignores a cancel until
  /// [releaseHold] is called (as Tesseract does, which ends a page only when
  /// the page is done).
  final bool stuck;
  final reachedHold = Completer<void>();
  Completer<void>? _hold;
  int recognized = 0;
  int cancelCalls = 0;
  bool closed = false;
  final awakeLog = <bool>[];

  @override
  Future<OcrPageResult> recognize(
    OcrImage image,
    Set<OcrLanguage> languages,
  ) async {
    recognized++;
    if (recognized == failOn) throw const OcrException(OcrErrorCode.failed);
    if (recognized == holdOn) {
      _hold = Completer<void>();
      reachedHold.complete();
      await _hold!.future;
      throw const OcrException(OcrErrorCode.cancelled);
    }
    return OcrPageResult(text: texts[recognized - 1], confidence: 88);
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
    if (!stuck) _hold?.complete();
  }

  void releaseHold() => _hold?.complete();

  @override
  Future<void> close() async => closed = true;

  @override
  Future<void> keepAwake(bool on) async => awakeLog.add(on);
}
