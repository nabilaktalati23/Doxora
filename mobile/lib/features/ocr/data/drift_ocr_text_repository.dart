import 'package:document_app/core/ocr/ocr_layout.dart';
import 'package:document_app/core/storage/app_database.dart';
import 'package:document_app/features/documents/presentation/document_search.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:drift/drift.dart';

/// [OcrTextRepository] on the `ocr_pages` table.
class DriftOcrTextRepository implements OcrTextRepository {
  DriftOcrTextRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  @override
  Future<void> replaceDocument(String documentId, List<OcrPage> pages) {
    final now = _clock().toUtc().millisecondsSinceEpoch;
    return _db.transaction(() async {
      await (_db.delete(
        _db.ocrPages,
      )..where((t) => t.documentId.equals(documentId))).go();
      await _db.batch((batch) {
        batch.insertAll(_db.ocrPages, [
          for (final page in pages)
            OcrPagesCompanion.insert(
              documentId: documentId,
              pageNumber: page.pageNumber,
              language: page.language,
              content: page.text,
              normalizedText: _indexOf(page),
              confidence: page.confidence,
              createdAtMs: now,
              layout: Value(page.layout?.toJsonString()),
              editedText: Value(page.editedText),
            ),
        ]);
      });
    });
  }

  static String _indexOf(OcrPage page) =>
      page.searchableTexts.map(normalizeForSearch).join('\n');

  @override
  Future<List<OcrPage>> pagesOf(String documentId) async {
    final rows =
        await (_db.select(_db.ocrPages)
              ..where((t) => t.documentId.equals(documentId))
              ..orderBy([(t) => OrderingTerm.asc(t.pageNumber)]))
            .get();
    return rows.map(_page).toList();
  }

  @override
  Future<void> saveEditedText(
    String documentId,
    int pageNumber,
    String? text,
  ) async {
    final where = _db.update(_db.ocrPages)
      ..where(
        (t) =>
            t.documentId.equals(documentId) & t.pageNumber.equals(pageNumber),
      );
    final row =
        await (_db.select(_db.ocrPages)..where(
              (t) =>
                  t.documentId.equals(documentId) &
                  t.pageNumber.equals(pageNumber),
            ))
            .getSingleOrNull();
    if (row == null) return;
    await where.write(
      OcrPagesCompanion(
        editedText: Value(text),
        // The search follows the correction, and goes back with it.
        normalizedText: Value(_indexOf(_page(row).withEditedText(text))),
      ),
    );
  }

  @override
  Future<void> deleteDocument(String documentId) => (_db.delete(
    _db.ocrPages,
  )..where((t) => t.documentId.equals(documentId))).go();

  @override
  Future<List<OcrPage>> search(List<String> terms, {int limit = 500}) async {
    if (terms.isEmpty) return const [];
    final query = _db.select(_db.ocrPages)
      ..where(
        (t) => terms
            .map<Expression<bool>>((term) => t.normalizedText.contains(term))
            .reduce((a, b) => a & b),
      )
      ..orderBy([
        (t) => OrderingTerm.asc(t.documentId),
        (t) => OrderingTerm.asc(t.pageNumber),
      ])
      ..limit(limit);
    return (await query.get()).map(_page).toList();
  }

  OcrPage _page(OcrPageRow row) => OcrPage(
    documentId: row.documentId,
    pageNumber: row.pageNumber,
    language: row.language,
    text: row.content,
    confidence: row.confidence,
    layout: row.layout == null ? null : OcrLayout.fromJsonString(row.layout!),
    editedText: row.editedText,
  );
}
