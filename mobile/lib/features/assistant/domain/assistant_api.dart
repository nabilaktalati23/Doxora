import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/features/assistant/domain/assistant_models.dart';
import 'package:document_app/features/documents/domain/document.dart';

/// The document assistant service: Gemini behind the service of the project.
/// Each call sends the text of the document it is about; nothing is kept there.
abstract interface class AssistantApi {
  /// Whether the service answers, and whether it has its key. Throws an
  /// [AssistantException] if it cannot be reached.
  Future<AssistantServerStatus> status();

  /// A summary of the document, in [language] (`ar`, `tr` or `en`).
  Future<String> summarize({
    required String text,
    required String language,
    String? title,
  });

  /// The answer to [question], kept to the document. [history] is what was said
  /// before, without [question].
  Future<String> ask({
    required String text,
    required String question,
    required List<AssistantMessage> history,
    required String language,
    String? title,
  });
}

/// Gets the text of a document of the library.
abstract interface class DocumentTextProvider {
  /// The text of [document]: the text already read by the OCR tool, else the
  /// text of the PDF itself, else the pages read now ([languages]).
  ///
  /// Throws a [DocumentTextException], or [DocumentTextCancelled] when
  /// [isCancelled] turns true. [onProgress] gets the pages done and the total.
  Future<DocumentText> load(
    Document document, {
    required Set<OcrLanguage> languages,
    void Function(int done, int total)? onProgress,
    bool Function()? isCancelled,
  });
}
