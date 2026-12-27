// Where the assistant gets the text of a document: what the OCR tool already
// read, else the pages read now. The files and the database are real (in a
// temporary folder); the engine, the pages and the PDF opener are fakes.
import 'dart:typed_data';

import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/ocr/ocr_layout.dart';
import 'package:document_app/features/assistant/data/storage_document_text_provider.dart';
import 'package:document_app/features/assistant/domain/assistant_models.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/ocr/domain/ocr_page_source.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/document_test_kit.dart';

class _Engine implements OcrEngine {
  _Engine(this.pages, {this.layout});

  final List<String> pages;
  final OcrLayout? layout;
  int calls = 0;
  int closes = 0;

  @override
  Future<OcrPageResult> recognize(
    OcrImage image,
    Set<OcrLanguage> languages,
  ) async {
    final text = pages[calls % pages.length];
    calls++;
    return OcrPageResult(text: text, confidence: 90, layout: layout);
  }

  @override
  Future<void> cancel() async {}

  @override
  Future<void> close() async => closes++;

  @override
  Future<void> keepAwake(bool on) async {}
}

class _Sources implements OcrPageSourceFactory {
  _Sources(this.count, {this.error});

  final int count;
  final OcrSourceError? error;
  int opened = 0;
  int disposed = 0;

  @override
  Future<OcrPageSource> open(Document document) async {
    opened++;
    if (error != null) throw OcrSourceException(error!);
    return _Source(count, () => disposed++);
  }
}

class _Source implements OcrPageSource {
  _Source(this.pageCount, this.onDispose);

  @override
  final int pageCount;
  final void Function() onDispose;

  @override
  Future<OcrImage> imageOf(int index) async =>
      OcrImage(gray: Uint8List(4), width: 2, height: 2);

  @override
  Future<void> dispose() async => onDispose();
}

class _Opener implements PdfOpener {
  _Opener(this.code);

  final PdfOpenErrorCode code;

  @override
  Future<OpenedPdf> open(String path, {String? password}) async =>
      throw PdfOpenException(code);
}

/// Ten rows of two columns of text; the engine gives them row by row.
OcrLayout _twoColumns() {
  OcrParagraphLayout row(String side, int i, int left) {
    final top = 300 + i * 50;
    final words = [
      for (final (k, t) in [side, '$i', 'some', 'words', 'of', 'text'].indexed)
        OcrWord(
          t,
          OcrBox(left + k * 90, top, left + k * 90 + 80, top + 30),
          92,
        ),
    ];
    final box = OcrBox(left, top, left + 530, top + 30);
    return OcrParagraphLayout(
      lines: [OcrLine(words: words, box: box, size: 28)],
      box: box,
    );
  }

  return OcrLayout(
    width: 1400,
    height: 2000,
    blocks: [
      for (var i = 0; i < 10; i++)
        for (final (side, left) in [('left', 100), ('right', 760)])
          () {
            final p = row(side, i, left);
            return OcrBlockLayout(paragraphs: [p], box: p.box);
          }(),
    ],
  );
}

void main() {
  late TestLibrary kit;

  setUp(() async {
    kit = await TestLibrary.open();
    addTearDown(kit.dispose);
  });

  StorageDocumentTextProvider provider({
    _Engine? engine,
    _Sources? sources,
    PdfOpenErrorCode opener = PdfOpenErrorCode.damaged,
    int maxChars = 250000,
    int maxOcrPages = 30,
  }) => StorageDocumentTextProvider(
    storage: kit.storage,
    engine: engine ?? _Engine(['unused']),
    sources: sources ?? _Sources(1),
    opener: _Opener(opener),
    maxChars: maxChars,
    maxOcrPages: maxOcrPages,
  );

  final english = {OcrLanguage.english};

  Future<Document> picture() => kit.add(
    title: 'Photo',
    kind: DocumentKind.image,
    extension: 'jpg',
    bytes: [1],
  );

  test('the correction a person made is what the assistant reads', () async {
    final doc = await picture();
    await kit.storage.ocrText.replaceDocument(doc.id, [
      OcrPage(
        documentId: doc.id,
        pageNumber: 1,
        language: 'eng',
        text: 'Rent l5,OOO',
        confidence: 60,
      ),
    ]);
    await kit.storage.ocrText.saveEditedText(doc.id, 1, 'Rent 15,000');
    final text = await provider().load(doc, languages: english);
    expect(text.text, contains('Rent 15,000'));
    expect(text.text, isNot(contains('l5,OOO')));
  });

  test('two columns are read one after the other, not line by line', () async {
    final layout = _twoColumns();
    final doc = await picture();
    final engine = _Engine(['mixed up'], layout: layout);
    final fresh = await provider(engine: engine).load(doc, languages: english);
    expect(fresh.text, isNot(contains('mixed up')));
    expect(
      fresh.text.indexOf('left 9'),
      lessThan(fresh.text.indexOf('right 0')),
    );

    await kit.storage.ocrText.replaceDocument(doc.id, [
      OcrPage(
        documentId: doc.id,
        pageNumber: 1,
        language: 'eng',
        text: 'mixed up',
        confidence: 90,
        layout: layout,
      ),
    ]);
    final stored = await provider().load(doc, languages: english);
    expect(stored.text, fresh.text);
  });

  test(
    'text the OCR tool already read is used, nothing is read again',
    () async {
      final doc = await kit.add(title: 'Lease', bytes: [1, 2]);
      await kit.storage.ocrText.replaceDocument(doc.id, [
        OcrPage(
          documentId: doc.id,
          pageNumber: 1,
          language: 'eng',
          text: 'Rent 15,000',
          confidence: 90,
        ),
        OcrPage(
          documentId: doc.id,
          pageNumber: 2,
          language: 'eng',
          text: '  ',
          confidence: 0,
        ),
        OcrPage(
          documentId: doc.id,
          pageNumber: 3,
          language: 'eng',
          text: 'Deposit 30,000',
          confidence: 90,
        ),
      ]);
      final engine = _Engine(['x']);
      final sources = _Sources(3);
      final text = await provider(
        engine: engine,
        sources: sources,
      ).load(doc, languages: english);
      expect(text.text, '[Page 1]\nRent 15,000\n\n[Page 3]\nDeposit 30,000');
      expect(text.fromOcr, isTrue);
      expect(text.truncated, isFalse);
      expect(engine.calls, 0);
      expect(sources.opened, 0);
    },
  );

  test(
    'a picture is read with the OCR engine, page by page, with progress',
    () async {
      final doc = await picture();
      final engine = _Engine(['Hello world']);
      final progress = <(int, int)>[];
      final text = await provider(engine: engine, sources: _Sources(2)).load(
        doc,
        languages: english,
        onProgress: (done, total) => progress.add((done, total)),
      );
      expect(text.text, '[Page 1]\nHello world\n\n[Page 2]\nHello world');
      expect(text.pages, 2);
      expect(progress, [(1, 2), (2, 2)]);
      expect(engine.closes, 1);
    },
  );

  test('a PDF whose text layer cannot be had is read as pictures', () async {
    final doc = await kit.add(title: 'Scan', bytes: [1, 2]);
    final engine = _Engine(['Scanned text']);
    final text = await provider(engine: engine).load(doc, languages: english);
    expect(text.text, '[Page 1]\nScanned text');
    expect(engine.calls, 1);
  });

  test('a protected PDF is reported, nothing is read', () async {
    final doc = await kit.add(title: 'Secret', bytes: [1, 2]);
    final engine = _Engine(['x']);
    await expectLater(
      provider(
        engine: engine,
        opener: PdfOpenErrorCode.passwordRequired,
      ).load(doc, languages: english),
      throwsA(
        isA<DocumentTextException>().having(
          (e) => e.problem,
          'problem',
          AssistantProblem.passwordProtected,
        ),
      ),
    );
    expect(engine.calls, 0);
  });

  test(
    'only the first pages are read when there are many, and the text says so',
    () async {
      final doc = await picture();
      final engine = _Engine(['page']);
      final text = await provider(
        engine: engine,
        sources: _Sources(5),
        maxOcrPages: 2,
      ).load(doc, languages: english);
      expect(text.pages, 2);
      expect(text.truncated, isTrue);
      expect(engine.calls, 2);
    },
  );

  test('a long text is cut at the limit and marked as cut', () async {
    final doc = await kit.add(title: 'Long', bytes: [1]);
    await kit.storage.ocrText.replaceDocument(doc.id, [
      for (var i = 1; i <= 4; i++)
        OcrPage(
          documentId: doc.id,
          pageNumber: i,
          language: 'eng',
          text: 'x' * 60,
          confidence: 90,
        ),
    ]);
    final text = await provider(maxChars: 150).load(doc, languages: english);
    expect(text.pages, 2);
    expect(text.truncated, isTrue);
    expect(text.text.length, lessThanOrEqualTo(150));
  });

  test('nothing recognized is "no text"', () async {
    final doc = await picture();
    await expectLater(
      provider(
        engine: _Engine(['  ']),
        sources: _Sources(2),
      ).load(doc, languages: english),
      throwsA(
        isA<DocumentTextException>().having(
          (e) => e.problem,
          'problem',
          AssistantProblem.noText,
        ),
      ),
    );
  });

  test('a document that cannot be opened is reported', () async {
    final doc = await picture();
    await expectLater(
      provider(sources: _Sources(1, error: OcrSourceError.unreadable))
          .load(doc, languages: english),
      throwsA(
        isA<DocumentTextException>().having(
          (e) => e.problem,
          'problem',
          AssistantProblem.unreadable,
        ),
      ),
    );
  });

  test('the person can stop the reading, and the pages are let go', () async {
    final doc = await picture();
    final sources = _Sources(5);
    var calls = 0;
    await expectLater(
      provider(
        engine: _Engine(['p']),
        sources: sources,
      ).load(doc, languages: english, isCancelled: () => ++calls > 2),
      throwsA(isA<DocumentTextCancelled>()),
    );
    expect(sources.disposed, 1);
  });
}
