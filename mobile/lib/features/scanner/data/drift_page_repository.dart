import 'package:document_app/core/storage/app_database.dart';
import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/scanner/domain/page_repository.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:drift/drift.dart';

/// The [PageRepository] kept in the Drift database.
///
/// Every change runs in one transaction together with the update of the page
/// count of the document, so the two never disagree. Positions of the pages that
/// are not deleted are always 0, 1, 2… with no gap. The repository never reads or
/// writes a file; [clock] and [newId] are for tests.
class DriftPageRepository implements PageRepository {
  DriftPageRepository(
    this._db, {
    DateTime Function()? clock,
    String Function()? newId,
  }) : _clock = clock ?? DateTime.now,
       _newId = newId ?? DocumentId.generate;

  final AppDatabase _db;
  final DateTime Function() _clock;
  final String Function() _newId;

  $PagesTable get _pages => _db.pages;

  int _now() => _clock().toUtc().millisecondsSinceEpoch;

  // Reading.

  @override
  Future<List<ScanPage>> pagesOf(String documentId) async =>
      (await _aliveQuery(documentId).get()).map(_toPage).toList();

  @override
  Stream<List<ScanPage>> watchPagesOf(String documentId) =>
      _aliveQuery(documentId).watch().map((rows) => rows.map(_toPage).toList());

  SimpleSelectStatement<$PagesTable, PageRow> _aliveQuery(String documentId) =>
      _db.select(_pages)
        ..where((t) => t.documentId.equals(documentId) & t.deletedAtMs.isNull())
        ..orderBy([
          (t) => OrderingTerm.asc(t.position),
          (t) => OrderingTerm.asc(t.id),
        ]);

  @override
  Future<List<ScanPage>> deletedPagesOf(String documentId) async {
    final rows =
        await (_db.select(_pages)
              ..where(
                (t) =>
                    t.documentId.equals(documentId) & t.deletedAtMs.isNotNull(),
              )
              ..orderBy([
                (t) => OrderingTerm.desc(t.deletedAtMs),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();
    return rows.map(_toPage).toList();
  }

  @override
  Future<ScanPage?> get(String pageId, {bool includeDeleted = false}) async {
    final row = await _row(pageId);
    if (row == null || (row.deletedAtMs != null && !includeDeleted)) {
      return null;
    }
    return _toPage(row);
  }

  // Adding and replacing.

  @override
  Future<ScanPage> add(NewPage page) => _db.transaction(() async {
    await _requireDocument(page.documentId);
    final count = await _aliveCount(page.documentId);
    final row = await _insert(page, position: count);
    await _syncDocument(page.documentId);
    return _toPage(row);
  });

  @override
  Future<ScanPage> replace(String pageId, NewPage replacement) =>
      _db.transaction(() async {
        final old = await _requirePage(pageId);
        if (replacement.documentId != old.documentId) {
          throw const InvalidPageException(
            'a page is replaced by a page of the same document',
          );
        }
        final now = _now();
        await (_db.update(_pages)..where((t) => t.id.equals(pageId))).write(
          PagesCompanion(deletedAtMs: Value(now), updatedAtMs: Value(now)),
        );
        final row = await _insert(replacement, position: old.position);
        await _syncDocument(old.documentId);
        return _toPage(row);
      });

  Future<PageRow> _insert(NewPage page, {required int position}) async {
    final id = page.id ?? _newId();
    if (!DocumentId.isValid(id)) {
      throw InvalidPageException('the page id "$id" is not a UUID');
    }
    if (await _row(id) != null) {
      throw InvalidPageException('a page with id $id exists');
    }
    _checkOriginal(page.documentId, page.originalPath);
    final thumb = page.thumbnailPath;
    if (thumb != null) _checkInFolder(page.documentId, thumb, 'thumb');
    final now = _now();
    final parameters = (page.parameters ?? PageParameters.defaults()).toJson();
    await _db
        .into(_pages)
        .insert(
          PagesCompanion.insert(
            id: id,
            documentId: page.documentId,
            position: position,
            originalPath: page.originalPath,
            originalWidth: Value(page.originalWidth),
            originalHeight: Value(page.originalHeight),
            originalSizeBytes: page.originalSizeBytes,
            thumbnailPath: Value(thumb),
            parameters: Value(parameters),
            createdAtMs: now,
            updatedAtMs: now,
          ),
        );
    return (await _row(id))!;
  }

  // Changing.

  @override
  Future<List<ScanPage>> reorder(
    String documentId,
    List<String> orderedPageIds,
  ) => _db.transaction(() async {
    await _requireDocument(documentId);
    final current = await (_aliveQuery(documentId)).get();
    final known = {for (final row in current) row.id};
    if (orderedPageIds.length != known.length ||
        orderedPageIds.toSet().length != orderedPageIds.length ||
        !known.containsAll(orderedPageIds)) {
      throw const InvalidPageException(
        'the order must name every page of the document once, and no other',
      );
    }
    final now = _now();
    for (var position = 0; position < orderedPageIds.length; position++) {
      final row = current.firstWhere((r) => r.id == orderedPageIds[position]);
      if (row.position == position) continue;
      await (_db.update(_pages)..where((t) => t.id.equals(row.id))).write(
        PagesCompanion(position: Value(position), updatedAtMs: Value(now)),
      );
    }
    await _syncDocument(documentId);
    return pagesOf(documentId);
  });

  @override
  Future<ScanPage> updateParameters(String pageId, PageParameters parameters) =>
      _db.transaction(() async {
        await _requirePage(pageId);
        await (_db.update(_pages)..where((t) => t.id.equals(pageId))).write(
          PagesCompanion(
            parameters: Value(parameters.toJson()),
            updatedAtMs: Value(_now()),
          ),
        );
        return _toPage((await _row(pageId))!);
      });

  @override
  Future<ScanPage> setProcessed(
    String pageId, {
    required String processedPath,
    required PageParameters parameters,
    String? thumbnailPath,
  }) => _db.transaction(() async {
    final row = await _requirePage(pageId);
    _checkInFolder(row.documentId, processedPath, 'processed');
    if (processedPath == row.originalPath) {
      throw const InvalidPageException(
        'the processed picture can never be the original',
      );
    }
    if (thumbnailPath != null) {
      _checkInFolder(row.documentId, thumbnailPath, 'thumb');
    }
    await (_db.update(_pages)..where((t) => t.id.equals(pageId))).write(
      PagesCompanion(
        processedPath: Value(processedPath),
        parameters: Value(parameters.toJson()),
        thumbnailPath: thumbnailPath == null
            ? const Value.absent()
            : Value(thumbnailPath),
        updatedAtMs: Value(_now()),
      ),
    );
    return _toPage((await _row(pageId))!);
  });

  @override
  Future<ScanPage> resetToOriginal(String pageId) => _db.transaction(() async {
    await _requirePage(pageId);
    await (_db.update(_pages)..where((t) => t.id.equals(pageId))).write(
      PagesCompanion(
        processedPath: const Value(null),
        // A preview of the processed picture would be stale.
        thumbnailPath: const Value(null),
        parameters: Value(PageParameters.defaults().toJson()),
        updatedAtMs: Value(_now()),
      ),
    );
    return _toPage((await _row(pageId))!);
  });

  @override
  Future<ScanPage> setThumbnail(String pageId, String thumbnailPath) =>
      _db.transaction(() async {
        final row = await _requirePage(pageId);
        _checkInFolder(row.documentId, thumbnailPath, 'thumb');
        await (_db.update(_pages)..where((t) => t.id.equals(pageId))).write(
          PagesCompanion(
            thumbnailPath: Value(thumbnailPath),
            updatedAtMs: Value(_now()),
          ),
        );
        return _toPage((await _row(pageId))!);
      });

  // Deleting and bringing back.

  @override
  Future<ScanPage> softDelete(String pageId) => _db.transaction(() async {
    final row = await _row(pageId);
    if (row == null) throw PageNotFoundException(pageId);
    if (row.deletedAtMs != null) return _toPage(row);
    final now = _now();
    await (_db.update(_pages)..where((t) => t.id.equals(pageId))).write(
      PagesCompanion(deletedAtMs: Value(now), updatedAtMs: Value(now)),
    );
    await _db.customUpdate(
      'UPDATE pages SET position = position - 1, updated_at_ms = ? '
      'WHERE document_id = ? AND deleted_at_ms IS NULL AND position > ?',
      variables: [
        Variable.withInt(now),
        Variable.withString(row.documentId),
        Variable.withInt(row.position),
      ],
      updates: {_pages},
      updateKind: UpdateKind.update,
    );
    await _syncDocument(row.documentId);
    return _toPage((await _row(pageId))!);
  });

  @override
  Future<ScanPage> restore(String pageId) => _db.transaction(() async {
    final row = await _row(pageId);
    if (row == null) throw PageNotFoundException(pageId);
    if (row.deletedAtMs == null) return _toPage(row);
    final now = _now();
    final alive = await _aliveCount(row.documentId);
    final target = row.position < alive ? row.position : alive;
    await _db.customUpdate(
      'UPDATE pages SET position = position + 1, updated_at_ms = ? '
      'WHERE document_id = ? AND deleted_at_ms IS NULL AND position >= ?',
      variables: [
        Variable.withInt(now),
        Variable.withString(row.documentId),
        Variable.withInt(target),
      ],
      updates: {_pages},
      updateKind: UpdateKind.update,
    );
    await (_db.update(_pages)..where((t) => t.id.equals(pageId))).write(
      PagesCompanion(
        position: Value(target),
        deletedAtMs: const Value(null),
        updatedAtMs: Value(now),
      ),
    );
    await _syncDocument(row.documentId);
    return _toPage((await _row(pageId))!);
  });

  // Helpers.

  Future<PageRow?> _row(String id) =>
      (_db.select(_pages)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// A page that exists and is not deleted.
  Future<PageRow> _requirePage(String id) async {
    final row = await _row(id);
    if (row == null || row.deletedAtMs != null) throw PageNotFoundException(id);
    return row;
  }

  /// A scanned document that exists and is not in the trash.
  Future<void> _requireDocument(String documentId) async {
    final document = await (_db.select(
      _db.documents,
    )..where((t) => t.id.equals(documentId))).getSingleOrNull();
    if (document == null || document.deletedAtMs != null) {
      throw PageDocumentNotFoundException(documentId);
    }
  }

  Future<int> _aliveCount(String documentId) async {
    final count = _pages.id.count();
    final query = _db.selectOnly(_pages)
      ..addColumns([count])
      ..where(
        _pages.documentId.equals(documentId) & _pages.deletedAtMs.isNull(),
      );
    return (await query.getSingle()).read(count) ?? 0;
  }

  /// Makes the page count and the modified time of the document say what its
  /// pages say. No page means no count.
  Future<void> _syncDocument(String documentId) async {
    final count = await _aliveCount(documentId);
    await (_db.update(
      _db.documents,
    )..where((t) => t.id.equals(documentId))).write(
      DocumentsCompanion(
        pageCount: Value(count == 0 ? null : count),
        updatedAtMs: Value(_now()),
      ),
    );
  }

  /// An original is a file directly inside `pages/<documentId>/original/`.
  static void _checkOriginal(String documentId, String path) =>
      _checkInFolder(documentId, path, 'original');

  static void _checkInFolder(String documentId, String path, String folder) {
    final prefix = '${AppStorage.pagesName}/$documentId/$folder/';
    if (!AppStorage.isSafeRelativePath(path) ||
        !path.startsWith(prefix) ||
        path.substring(prefix.length).contains('/')) {
      throw InvalidPageException(
        'the path "$path" is not a file directly in $prefix',
      );
    }
  }

  static DateTime _time(int ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

  static ScanPage _toPage(PageRow row) => ScanPage(
    id: row.id,
    documentId: row.documentId,
    position: row.position,
    originalPath: row.originalPath,
    originalWidth: row.originalWidth,
    originalHeight: row.originalHeight,
    originalSizeBytes: row.originalSizeBytes,
    processedPath: row.processedPath,
    thumbnailPath: row.thumbnailPath,
    parameters: PageParameters.fromJson(row.parameters),
    createdAt: _time(row.createdAtMs),
    updatedAt: _time(row.updatedAtMs),
    deletedAt: row.deletedAtMs == null ? null : _time(row.deletedAtMs!),
  );
}
