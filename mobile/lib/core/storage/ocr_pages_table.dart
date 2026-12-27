import 'package:document_app/core/storage/documents_table.dart';
import 'package:drift/drift.dart';

/// The `ocr_pages` table: the text read from each page of a document (roadmap
/// P9-T6).
///
/// One row per document page, written together for a whole document (a read
/// that is cancelled leaves nothing). [normalizedText] is the same text folded
/// for the search (case, Turkish and Arabic letter variants, marks), which is
/// what a query is looked up in. The text is never a copy of the file: the
/// document and its pages are not changed by reading them.
///
/// Three things are kept apart, so that none is lost to another: [content] is
/// what the engine wrote and is never changed after the read; [layout] is where
/// the words stand, from which the organised text (headings, lists, tables) is
/// worked out again whenever it is shown; [editedText] is what the person typed
/// over the page, and is null until they do.
@DataClassName('OcrPageRow')
class OcrPages extends Table {
  TextColumn get documentId =>
      text().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// The page, from 1, as the person counts it.
  IntColumn get pageNumber => integer()();

  /// The languages it was read in, as Tesseract names them (`ara+eng`).
  TextColumn get language => text()();

  /// The text as the engine read it. Never changed after the read.
  TextColumn get content => text()();

  /// [content] folded for the search; the edited text folded instead, when the
  /// person corrected the page.
  TextColumn get normalizedText => text()();

  /// The mean confidence of the engine, 0 to 100.
  RealColumn get confidence => real()();

  IntColumn get createdAtMs => integer()();

  /// Where the words of the page stand (`OcrLayout.toJsonString`), or null for a
  /// page read before this was kept.
  TextColumn get layout => text().nullable()();

  /// The page as the person corrected it, or null when they did not.
  TextColumn get editedText => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {documentId, pageNumber};
}
