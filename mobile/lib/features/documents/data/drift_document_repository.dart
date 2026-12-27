import 'package:document_app/core/storage/app_database.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:drift/drift.dart';

/// The [DocumentRepository] kept in the Drift database.
///
/// Times are stored as whole milliseconds, so a time with microseconds comes
/// back truncated; every method returns the document as it was stored. [clock]
/// is for tests.
class DriftDocumentRepository implements DocumentRepository {
  DriftDocumentRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  $DocumentsTable get _table => _db.documents;

  int _now() => _clock().toUtc().millisecondsSinceEpoch;

  @override
  Future<void> create(Document document) => _db.transaction(() async {
    final existing = await _row(document.id);
    if (existing != null) throw DocumentAlreadyExistsException(document.id);
    await _db.into(_table).insert(_toCompanion(document));
  });

  @override
  Future<Document?> get(String id, {bool includeDeleted = false}) async {
    final row = await _row(id);
    if (row == null || (row.deletedAtMs != null && !includeDeleted)) {
      return null;
    }
    return _toDocument(row);
  }

  @override
  Future<List<Document>> list({
    DocumentSort sort = DocumentSort.newest,
    Set<DocumentKind>? kinds,
  }) async {
    if (kinds != null && kinds.isEmpty) return const [];
    final rows = await _listQuery(sort, kinds).get();
    return _ordered(rows, sort).map(_toDocument).toList();
  }

  @override
  Stream<List<Document>> watch({
    DocumentSort sort = DocumentSort.newest,
    Set<DocumentKind>? kinds,
  }) {
    if (kinds != null && kinds.isEmpty) return Stream.value(const []);
    return _listQuery(
      sort,
      kinds,
    ).watch().map((rows) => _ordered(rows, sort).map(_toDocument).toList());
  }

  /// The documents that are not in the trash, of [kinds] if given, in the
  /// order of [sort] (except by title, see [_ordered]).
  Selectable<DocumentRow> _listQuery(
    DocumentSort sort,
    Set<DocumentKind>? kinds,
  ) {
    final query = _db.select(_table)
      ..where((t) {
        final alive = t.deletedAtMs.isNull();
        return kinds == null
            ? alive
            : alive & t.kind.isIn(kinds.map((k) => k.name));
      });
    final terms = switch (sort) {
      DocumentSort.newest => <OrderClauseGenerator<$DocumentsTable>>[
        (t) => OrderingTerm.desc(t.updatedAtMs),
        (t) => OrderingTerm.desc(t.createdAtMs),
        (t) => OrderingTerm.asc(t.id),
      ],
      DocumentSort.oldest => <OrderClauseGenerator<$DocumentsTable>>[
        (t) => OrderingTerm.asc(t.updatedAtMs),
        (t) => OrderingTerm.asc(t.createdAtMs),
        (t) => OrderingTerm.asc(t.id),
      ],
      DocumentSort.largest => <OrderClauseGenerator<$DocumentsTable>>[
        (t) => OrderingTerm.desc(t.sizeBytes),
        (t) => OrderingTerm.desc(t.updatedAtMs),
        (t) => OrderingTerm.asc(t.id),
      ],
      DocumentSort.title => <OrderClauseGenerator<$DocumentsTable>>[
        (t) => OrderingTerm.asc(t.id),
      ],
    };
    return query..orderBy(terms);
  }

  /// SQLite folds the case of ASCII letters only, so the title order is made
  /// here, by the lower-cased title; ties go by id. The other orders are the
  /// query's own.
  List<DocumentRow> _ordered(List<DocumentRow> rows, DocumentSort sort) {
    if (sort != DocumentSort.title) return rows;
    return List.of(rows)..sort((a, b) {
      final byTitle = a.title.toLowerCase().compareTo(b.title.toLowerCase());
      return byTitle != 0 ? byTitle : a.id.compareTo(b.id);
    });
  }

  @override
  Future<List<Document>> listDeleted() async {
    final rows =
        await (_db.select(_table)
              ..where((t) => t.deletedAtMs.isNotNull())
              ..orderBy([
                (t) => OrderingTerm.desc(t.deletedAtMs),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();
    return rows.map(_toDocument).toList();
  }

  @override
  Future<List<Document>> findBySize(
    int sizeBytes, {
    bool includeDeleted = true,
  }) async {
    final rows =
        await (_db.select(_table)
              ..where(
                (t) =>
                    t.sizeBytes.equals(sizeBytes) &
                    (includeDeleted
                        ? const Constant(true)
                        : t.deletedAtMs.isNull()),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.updatedAtMs),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();
    final documents = rows.map(_toDocument).toList();
    // Documents that are not in the trash come first, keeping their order.
    return [
      ...documents.where((d) => !d.isDeleted),
      ...documents.where((d) => d.isDeleted),
    ];
  }

  @override
  Future<List<Document>> recent({int limit = 10}) async {
    if (limit < 1) return const [];
    const seen = CustomExpression<int>(
      'COALESCE(last_opened_at_ms, created_at_ms)',
    );
    final rows =
        await (_db.select(_table)
              ..where((t) => t.deletedAtMs.isNull())
              ..orderBy([
                (t) => OrderingTerm.desc(seen),
                (t) => OrderingTerm.desc(t.createdAtMs),
                (t) => OrderingTerm.asc(t.id),
              ])
              ..limit(limit))
            .get();
    return rows.map(_toDocument).toList();
  }

  @override
  Future<Document> update(Document document) => _db.transaction(() async {
    final stored = _toDocument(await _alive(document.id));
    final unchanged = <String, bool>{
      'originalFileName': stored.originalFileName == document.originalFileName,
      'kind': stored.kind == document.kind,
      'mimeType': stored.mimeType == document.mimeType,
      'source': stored.source == document.source,
      'relativePath': stored.relativePath == document.relativePath,
      'createdAt':
          stored.createdAt.millisecondsSinceEpoch ==
          document.createdAt.millisecondsSinceEpoch,
    };
    for (final entry in unchanged.entries) {
      if (!entry.value) throw InvalidDocumentUpdateException(entry.key);
    }
    final title = _validTitle(document.title);
    await (_db.update(_table)..where((t) => t.id.equals(document.id))).write(
      DocumentsCompanion(
        title: Value(title),
        sizeBytes: Value(document.sizeBytes),
        pageCount: Value(document.pageCount),
        thumbnailPath: Value(document.thumbnailPath),
        ocrStatus: Value(document.ocrStatus.name),
        lastOpenedAtMs: Value(
          document.lastOpenedAt?.toUtc().millisecondsSinceEpoch,
        ),
        updatedAtMs: Value(_now()),
      ),
    );
    return _toDocument((await _row(document.id))!);
  });

  @override
  Future<Document> rename(String id, String title) => _db.transaction(() async {
    await _alive(id);
    final valid = _validTitle(title);
    await (_db.update(_table)..where((t) => t.id.equals(id))).write(
      DocumentsCompanion(title: Value(valid), updatedAtMs: Value(_now())),
    );
    return _toDocument((await _row(id))!);
  });

  @override
  Future<Document> softDelete(String id) => _db.transaction(() async {
    final row = await _row(id);
    if (row == null) throw DocumentNotFoundException(id);
    if (row.deletedAtMs == null) {
      await (_db.update(_table)..where((t) => t.id.equals(id))).write(
        DocumentsCompanion(deletedAtMs: Value(_now())),
      );
    }
    return _toDocument((await _row(id))!);
  });

  @override
  Future<Document> restore(String id) => _db.transaction(() async {
    final row = await _row(id);
    if (row == null) throw DocumentNotFoundException(id);
    if (row.deletedAtMs != null) {
      await (_db.update(_table)..where((t) => t.id.equals(id))).write(
        const DocumentsCompanion(deletedAtMs: Value(null)),
      );
    }
    return _toDocument((await _row(id))!);
  });

  @override
  Future<void> deleteForever(String id) => _db.transaction(() async {
    final row = await _row(id);
    if (row == null) throw DocumentNotFoundException(id);
    if (row.deletedAtMs == null) throw DocumentNotInTrashException(id);
    // The pages and the recognised text go with the record (foreign keys).
    await (_db.delete(_table)..where((t) => t.id.equals(id))).go();
  });

  @override
  Future<Document> markOpened(String id) => _db.transaction(() async {
    await _alive(id);
    await (_db.update(_table)..where((t) => t.id.equals(id))).write(
      DocumentsCompanion(lastOpenedAtMs: Value(_now())),
    );
    return _toDocument((await _row(id))!);
  });

  Future<DocumentRow?> _row(String id) =>
      (_db.select(_table)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// The row of a document that exists and is not in the trash.
  Future<DocumentRow> _alive(String id) async {
    final row = await _row(id);
    if (row == null || row.deletedAtMs != null) {
      throw DocumentNotFoundException(id);
    }
    return row;
  }

  static String _validTitle(String title) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw const InvalidDocumentTitleException('the title is blank');
    }
    if (trimmed.runes.length > maxDocumentTitleLength) {
      throw const InvalidDocumentTitleException(
        'the title is longer than $maxDocumentTitleLength characters',
      );
    }
    return trimmed;
  }

  static DateTime _time(int ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

  static DateTime? _timeOrNull(int? ms) => ms == null ? null : _time(ms);

  static Document _toDocument(DocumentRow row) => Document(
    id: row.id,
    title: row.title,
    originalFileName: row.originalFileName,
    kind: DocumentKind.values.byName(row.kind),
    mimeType: row.mimeType,
    source: DocumentSource.values.byName(row.source),
    sizeBytes: row.sizeBytes,
    pageCount: row.pageCount,
    relativePath: row.relativePath,
    thumbnailPath: row.thumbnailPath,
    ocrStatus: OcrStatus.values.byName(row.ocrStatus),
    createdAt: _time(row.createdAtMs),
    updatedAt: _time(row.updatedAtMs),
    lastOpenedAt: _timeOrNull(row.lastOpenedAtMs),
    deletedAt: _timeOrNull(row.deletedAtMs),
  );

  static DocumentsCompanion _toCompanion(Document d) =>
      DocumentsCompanion.insert(
        id: d.id,
        title: _validTitle(d.title),
        originalFileName: d.originalFileName,
        kind: d.kind.name,
        mimeType: d.mimeType,
        source: d.source.name,
        sizeBytes: d.sizeBytes,
        pageCount: Value(d.pageCount),
        relativePath: d.relativePath,
        thumbnailPath: Value(d.thumbnailPath),
        ocrStatus: Value(d.ocrStatus.name),
        createdAtMs: d.createdAt.millisecondsSinceEpoch,
        updatedAtMs: d.updatedAt.millisecondsSinceEpoch,
        lastOpenedAtMs: Value(d.lastOpenedAt?.millisecondsSinceEpoch),
        deletedAtMs: Value(d.deletedAt?.millisecondsSinceEpoch),
      );
}
