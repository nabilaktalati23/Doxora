import 'package:document_app/features/scanner/domain/scan_page.dart';

/// A page about to be added to a scanned document: its capture, written already.
class NewPage {
  NewPage({
    required this.documentId,
    required this.originalPath,
    required this.originalSizeBytes,
    this.id,
    this.originalWidth,
    this.originalHeight,
    this.thumbnailPath,
    this.parameters,
  });

  final String documentId;

  /// The capture, relative to the storage, inside
  /// `pages/<documentId>/original/`. It must already be on the disk.
  final String originalPath;
  final int originalSizeBytes;

  /// The id of the page; a new one is made if it is null. The capture's file
  /// is named after it, so a caller that writes the file first passes the id.
  final String? id;
  final int? originalWidth;
  final int? originalHeight;
  final String? thumbnailPath;

  /// The corners found in the capture, and so on; the defaults if null.
  final PageParameters? parameters;
}

/// The pages of the scanned documents. Screens and the scanner use this and
/// never the database.
///
/// **No method here deletes, replaces or overwrites an original.** The
/// repository does not touch files at all: it keeps the records, and refuses a
/// path that would put the capture where the processed picture goes. Deleting a
/// page is soft, like a document: the record and its files stay, and
/// [restore] brings it back.
///
/// The page count of the document is kept in step in the same step as every
/// change of its pages.
abstract interface class PageRepository {
  /// Adds [page] at the end of the document's pages. Throws
  /// [PageDocumentNotFoundException] if the document does not exist or is in
  /// the trash, and [InvalidPageException] for paths that are not where this
  /// document's files go.
  Future<ScanPage> add(NewPage page);

  /// The pages of a document that are not deleted, in order.
  Future<List<ScanPage>> pagesOf(String documentId);

  /// The same list, again whenever it changes.
  Stream<List<ScanPage>> watchPagesOf(String documentId);

  /// The pages of a document that are deleted, the last one deleted first.
  Future<List<ScanPage>> deletedPagesOf(String documentId);

  /// A page by its id, or null. A deleted page only with [includeDeleted].
  Future<ScanPage?> get(String pageId, {bool includeDeleted = false});

  /// Puts the pages in the order of [orderedPageIds], which must name exactly
  /// the pages of the document that are not deleted, each once. Throws
  /// [InvalidPageException] otherwise, and changes nothing.
  Future<List<ScanPage>> reorder(
    String documentId,
    List<String> orderedPageIds,
  );

  /// Saves what the person chose for the page. It changes no file and does not
  /// make the processed picture: it only records the choice.
  Future<ScanPage> updateParameters(String pageId, PageParameters parameters);

  /// Records that [processedPath] is the picture made from the original with
  /// [parameters], and a new [thumbnailPath] if one was made. The path must be
  /// inside `pages/<documentId>/processed/` and so can never be the original.
  Future<ScanPage> setProcessed(
    String pageId, {
    required String processedPath,
    required PageParameters parameters,
    String? thumbnailPath,
  });

  /// Records the small preview of the page (inside `pages/<documentId>/thumb/`).
  Future<ScanPage> setThumbnail(String pageId, String thumbnailPath);

  /// Takes the page back to its capture: no processed picture, no thumbnail
  /// (it showed the processed one) and the default parameters. The original is
  /// untouched; the old processed file is left for the caller to clean up, so
  /// read [get] first if its path is needed.
  Future<ScanPage> resetToOriginal(String pageId);

  /// Replaces a page by a new capture at the same position. The old page is
  /// deleted (softly), so the change can be undone, and its files stay. Returns
  /// the new page.
  Future<ScanPage> replace(String pageId, NewPage replacement);

  /// Deletes a page softly; the pages after it move up by one.
  Future<ScanPage> softDelete(String pageId);

  /// Brings a deleted page back to the position it had, or to the end if there
  /// are now fewer pages.
  Future<ScanPage> restore(String pageId);
}

class PageNotFoundException implements Exception {
  const PageNotFoundException(this.pageId);

  final String pageId;

  @override
  String toString() => 'PageNotFoundException: no page $pageId';
}

class PageDocumentNotFoundException implements Exception {
  const PageDocumentNotFoundException(this.documentId);

  final String documentId;

  @override
  String toString() =>
      'PageDocumentNotFoundException: no scanned document $documentId';
}

/// A request that would break a rule of the pages: a path outside the
/// document's folders, an order that is not the pages that exist, an original
/// handed over as a processed picture.
class InvalidPageException implements Exception {
  const InvalidPageException(this.reason);

  final String reason;

  @override
  String toString() => 'InvalidPageException: $reason';
}
