import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/features/documents/domain/document.dart';

/// The pages of one document, one picture at a time, ready for the engine.
/// Only the page being read is in memory.
abstract interface class OcrPageSource {
  int get pageCount;

  /// The picture of the page at [index], from 0.
  Future<OcrImage> imageOf(int index);

  Future<void> dispose();
}

/// Opens the pages of a document for reading.
abstract interface class OcrPageSourceFactory {
  /// Throws [OcrSourceException] if the document cannot be read.
  Future<OcrPageSource> open(Document document);
}

enum OcrSourceError {
  /// The kind of document has no pictures to read (a Word file, say).
  unsupported,

  /// A PDF that asks for a password.
  passwordProtected,

  /// The file is missing or damaged.
  unreadable,
}

class OcrSourceException implements Exception {
  const OcrSourceException(this.error);

  final OcrSourceError error;

  @override
  String toString() => 'OcrSourceException(${error.name})';
}
