import 'package:document_app/core/ocr/layout_analyzer.dart';
import 'package:document_app/core/ocr/ocr_layout.dart';

/// The text read from one page of a document.
class OcrPage {
  const OcrPage({
    required this.documentId,
    required this.pageNumber,
    required this.language,
    required this.text,
    required this.confidence,
    this.layout,
    this.editedText,
  });

  final String documentId;

  /// The page, from 1.
  final int pageNumber;

  /// The languages it was read in, as Tesseract names them (`ara+eng`).
  final String language;

  /// The text as the engine wrote it. Never changed after the read.
  final String text;

  /// The mean confidence of the engine, 0 to 100.
  final double confidence;

  /// Where the words of the page stand, from which the organised text is worked
  /// out; null for a page read before this was kept.
  final OcrLayout? layout;

  /// The page as the person corrected it; null when they did not.
  final String? editedText;

  bool get isEdited => editedText != null;

  /// The text that stands for the page everywhere (the screen, the search, the
  /// assistant): the person's correction when there is one, else the words in reading
  /// order ([organisedText]).
  String get currentText => editedText ?? organisedText(text, layout);

  /// What a search looks through. A page nobody corrected is also found by the words
  /// of the engine's own text, which holds what the organised text leaves out (the
  /// header, the footer) and what the person sees under "original".
  List<String> get searchableTexts =>
      isEdited ? [editedText!] : [currentText, text];

  OcrPage withEditedText(String? edited) => OcrPage(
    documentId: documentId,
    pageNumber: pageNumber,
    language: language,
    text: text,
    confidence: confidence,
    layout: layout,
    editedText: edited,
  );
}

/// The words of a page in reading order, worked out from [layout], or [text] (as the
/// engine wrote it) when there is no layout to work from. [furniture] keeps the
/// header, the footer and the number of the page.
String organisedText(String text, OcrLayout? layout, {bool furniture = false}) {
  if (layout == null || layout.isEmpty) return text;
  final organised = const LayoutAnalyzer()
      .analyze(layout)
      .toPlainText(furniture: furniture);
  return organised.trim().isEmpty ? text : organised;
}

/// The recognised text of the library. Screens use this, never the database.
abstract interface class OcrTextRepository {
  /// Makes [pages] the whole text of the document, in one step: what was there
  /// before is gone and nothing of the new text is visible until all of it is.
  Future<void> replaceDocument(String documentId, List<OcrPage> pages);

  /// The text of the document, by page; empty if it was never read.
  Future<List<OcrPage>> pagesOf(String documentId);

  /// Keeps [text] as the person's correction of a page (the text as read stays
  /// as it was), or, with null, goes back to the text as read. The search follows
  /// the correction.
  Future<void> saveEditedText(String documentId, int pageNumber, String? text);

  /// Forgets the text of the document.
  Future<void> deleteDocument(String documentId);

  /// The pages whose text has every one of [terms] (already normalised by
  /// `normalizeForSearch`), by document and page number, at most [limit].
  Future<List<OcrPage>> search(List<String> terms, {int limit = 500});
}
