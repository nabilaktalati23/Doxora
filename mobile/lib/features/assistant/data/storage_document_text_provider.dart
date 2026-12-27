import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/ocr/tesseract_engine.dart';
import 'package:document_app/features/assistant/domain/assistant_api.dart';
import 'package:document_app/features/assistant/domain/assistant_models.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/ocr/data/file_ocr_page_sources.dart';
import 'package:document_app/features/ocr/domain/ocr_page_source.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:document_app/features/pdf_viewer/data/pdfrx_opener.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:pdfrx/pdfrx.dart';

/// The text of a document of the library, the cheapest way first:
///
/// 1. the text of the PDF itself, when it has a text layer (exact and instant);
/// 2. the text already read by the Extract text tool (nothing is read again);
/// 3. the pages read now with the OCR engine of the app (a scan, a picture, or
///    a PDF made of pictures), at most [maxOcrPages] of them.
///
/// The document and its files are only read. Nothing is saved from here.
class StorageDocumentTextProvider implements DocumentTextProvider {
  StorageDocumentTextProvider({
    required this.storage,
    this.engine = const TesseractEngine(),
    OcrPageSourceFactory? sources,
    this.opener = const PdfrxOpener(),
    this.maxChars = 250000,
    this.maxOcrPages = 30,
  }) : sources = sources ?? StorageOcrPageSources(storage);

  final DocumentStorage storage;
  final OcrEngine engine;
  final OcrPageSourceFactory sources;
  final PdfOpener opener;

  /// The most text that is sent; the rest of the document is left out.
  final int maxChars;

  /// The most pages that are read with OCR for one question session.
  final int maxOcrPages;

  /// A page of a real PDF text layer has many characters; a scan has none.
  static const int _minCharsPerPage = 30;

  @override
  Future<DocumentText> load(
    Document document, {
    required Set<OcrLanguage> languages,
    void Function(int done, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    bool cancelled() => isCancelled?.call() ?? false;

    // 1. The text layer of a PDF: exact, and instant. It comes before any text
    // read by OCR, which can have mistakes the PDF itself does not have.
    if (document.kind == DocumentKind.pdf &&
        document.source != DocumentSource.scan) {
      final layer = await _textLayer(document, onProgress, cancelled);
      if (layer != null) return layer;
    }

    // 2. Text the OCR tool already read.
    final stored = await storage.ocrText.pagesOf(document.id);
    if (stored.any((p) => p.text.trim().isNotEmpty)) {
      // As the person corrected it, else in reading order (columns one after the
      // other) with the header and the footer, which can hold a name or a date.
      final pages = [
        for (final p in stored)
          p.editedText ?? organisedText(p.text, p.layout, furniture: true),
      ];
      return _compose(pages, fromOcr: true, complete: true);
    }

    // 3. Reading the pages.
    return _read(document, languages, onProgress, cancelled);
  }

  Future<DocumentText?> _textLayer(
    Document document,
    void Function(int, int)? onProgress,
    bool Function() cancelled,
  ) async {
    OpenedPdf? opened;
    try {
      opened = await opener.open(
        storage.storage.resolve(document.relativePath).path,
      );
      final pdf = opened as PdfrxOpenedPdf;
      final count = pdf.pageCount;
      final pages = <String>[];
      var chars = 0;
      var complete = true;
      for (var i = 0; i < count; i++) {
        if (cancelled()) throw const DocumentTextCancelled();
        final text = await pdf.document.pages[i].loadSearchText(
          ensureLoaded: true,
        );
        final clean = (text ?? '').trim();
        pages.add(clean);
        chars += clean.length;
        onProgress?.call(i + 1, count);
        if (chars >= maxChars) {
          complete = i + 1 == count;
          break;
        }
      }
      if (chars < _minCharsPerPage * pages.length) return null; // a scan
      return _compose(
        pages,
        fromOcr: false,
        complete: complete && pages.length == count,
      );
    } on PdfOpenException catch (e) {
      if (e.code == PdfOpenErrorCode.passwordRequired ||
          e.code == PdfOpenErrorCode.wrongPassword) {
        throw const DocumentTextException(AssistantProblem.passwordProtected);
      }
      // A file the text layer cannot be had from: try to read its pages.
      return null;
    } on DocumentTextCancelled {
      rethrow;
    } catch (_) {
      return null;
    } finally {
      opened?.dispose();
    }
  }

  Future<DocumentText> _read(
    Document document,
    Set<OcrLanguage> languages,
    void Function(int, int)? onProgress,
    bool Function() cancelled,
  ) async {
    OcrPageSource source;
    try {
      source = await sources.open(document);
    } on OcrSourceException catch (e) {
      throw DocumentTextException(switch (e.error) {
        OcrSourceError.passwordProtected => AssistantProblem.passwordProtected,
        OcrSourceError.unsupported => AssistantProblem.unreadable,
        OcrSourceError.unreadable => AssistantProblem.unreadable,
      });
    }
    try {
      final total = source.pageCount < maxOcrPages
          ? source.pageCount
          : maxOcrPages;
      final pages = <String>[];
      for (var i = 0; i < total; i++) {
        if (cancelled()) throw const DocumentTextCancelled();
        final image = await source.imageOf(i);
        if (cancelled()) throw const DocumentTextCancelled();
        final result = await engine.recognize(image, languages);
        pages.add(
          organisedText(result.text, result.layout, furniture: true).trim(),
        );
        onProgress?.call(i + 1, total);
      }
      return _compose(
        pages,
        fromOcr: true,
        complete: total == source.pageCount,
      );
    } on OcrSourceException {
      throw const DocumentTextException(AssistantProblem.unreadable);
    } on OcrException catch (e) {
      if (e.code == OcrErrorCode.cancelled) {
        throw const DocumentTextCancelled();
      }
      throw const DocumentTextException(AssistantProblem.readingFailed);
    } finally {
      await source.dispose();
      await engine.close();
    }
  }

  /// The pages as one text, each after a `[Page n]` line, cut at [maxChars].
  DocumentText _compose(
    List<String> pages, {
    required bool fromOcr,
    required bool complete,
  }) {
    final out = StringBuffer();
    var used = 0;
    var truncated = !complete;
    for (var i = 0; i < pages.length; i++) {
      final text = pages[i].trim();
      if (text.isEmpty) continue;
      final block = '[Page ${i + 1}]\n$text\n\n';
      if (out.length + block.length > maxChars) {
        truncated = true;
        break;
      }
      out.write(block);
      used = i + 1;
    }
    final text = out.toString().trim();
    if (text.isEmpty) {
      throw const DocumentTextException(AssistantProblem.noText);
    }
    return DocumentText(
      text: text,
      pages: used,
      truncated: truncated,
      fromOcr: fromOcr,
    );
  }
}
