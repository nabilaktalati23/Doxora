import 'package:document_app/features/documents/domain/document.dart';

/// How a list of documents is ordered.
enum DocumentSort {
  /// Last changed first.
  newest,

  /// Last changed last.
  oldest,

  /// By title, A to Z, ignoring case. (Ordering by the rules of each language
  /// belongs to the search work, which settles how Turkish and Arabic fold.)
  title,

  /// Largest file first.
  largest,
}

/// The documents of the library. Screens use this and never the database: how
/// the records are stored is the business of the implementation.
///
/// Deleting is soft: [softDelete] puts a document in the trash and
/// [restore] brings it back (the 4-second undo of the Files screen). There is
/// no method that removes a record for good; purging the trash is a later
/// decision (roadmap D-19).
abstract interface class DocumentRepository {
  /// Adds [document]. Throws [DocumentAlreadyExistsException] if its id is
  /// taken.
  Future<void> create(Document document);

  /// The document with [id], or null. A document in the trash is returned
  /// only with [includeDeleted].
  Future<Document?> get(String id, {bool includeDeleted = false});

  /// The documents that are not in the trash, in [sort] order, optionally only
  /// of the given [kinds].
  Future<List<Document>> list({
    DocumentSort sort = DocumentSort.newest,
    Set<DocumentKind>? kinds,
  });

  /// The same list as [list], again whenever it changes.
  Stream<List<Document>> watch({
    DocumentSort sort = DocumentSort.newest,
    Set<DocumentKind>? kinds,
  });

  /// The documents in the trash, the one deleted last first.
  Future<List<Document>> listDeleted();

  /// The documents whose file is exactly [sizeBytes] long, the ones that are
  /// not in the trash first and the newest first within each. The trash is
  /// included unless [includeDeleted] is false. The import uses it to find a
  /// file it already has.
  Future<List<Document>> findBySize(
    int sizeBytes, {
    bool includeDeleted = true,
  });

  /// The documents opened or added most recently, at most [limit] of them.
  Future<List<Document>> recent({int limit = 10});

  /// Saves the fields of [document] that may change: the title, the size, the
  /// page count, the thumbnail, the text status and the time it was last
  /// opened. The modified time is set to now. The rest (the id, the original
  /// file name, the kind, the type, the source, the file, the created time and
  /// the deletion time) cannot be changed here: a different value throws
  /// [InvalidDocumentUpdateException], and moving to or from the trash is
  /// [softDelete] and [restore]. Throws [DocumentNotFoundException] if the
  /// document does not exist or is in the trash.
  Future<Document> update(Document document);

  /// Gives a document a new [title] (trimmed) and updates its modified time.
  /// Throws [InvalidDocumentTitleException] for a blank or too long title and
  /// [DocumentNotFoundException] if there is no such document, or it is in the
  /// trash.
  Future<Document> rename(String id, String title);

  /// Puts a document in the trash. Its modified time does not change. Doing it
  /// twice keeps the first time.
  Future<Document> softDelete(String id);

  /// Takes a document out of the trash. Doing it to one that is not in the
  /// trash changes nothing.
  Future<Document> restore(String id);

  /// Notes that a document was opened now (for the recent list). Its modified
  /// time does not change. Throws [DocumentNotFoundException] if the document
  /// does not exist or is in the trash.
  Future<Document> markOpened(String id);

  /// Removes the record of a document that is **in the trash**, with its pages
  /// and its recognised text. Files are not touched here: whoever calls this has
  /// put them out of the way first (`TrashService`). Throws
  /// [DocumentNotFoundException] if there is no such record and
  /// [DocumentNotInTrashException] if the document is not in the trash.
  Future<void> deleteForever(String id);
}

/// The longest title a document may have, in characters.
const int maxDocumentTitleLength = 200;

class DocumentNotFoundException implements Exception {
  const DocumentNotFoundException(this.id);

  final String id;

  @override
  String toString() => 'DocumentNotFoundException: no document with id $id';
}

class DocumentNotInTrashException implements Exception {
  const DocumentNotInTrashException(this.id);

  final String id;

  @override
  String toString() => 'DocumentNotInTrashException: $id is not in the trash';
}

class DocumentAlreadyExistsException implements Exception {
  const DocumentAlreadyExistsException(this.id);

  final String id;

  @override
  String toString() => 'DocumentAlreadyExistsException: id $id is taken';
}

class InvalidDocumentUpdateException implements Exception {
  const InvalidDocumentUpdateException(this.field);

  /// The field that cannot be changed.
  final String field;

  @override
  String toString() =>
      'InvalidDocumentUpdateException: $field cannot be changed';
}

class InvalidDocumentTitleException implements Exception {
  const InvalidDocumentTitleException(this.reason);

  final String reason;

  @override
  String toString() => 'InvalidDocumentTitleException: $reason';
}
