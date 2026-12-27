import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/core/storage/documents_table.dart';
import 'package:document_app/core/storage/ocr_pages_table.dart';
import 'package:document_app/core/storage/pages_table.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// The SQLite database of the app (`doxora.db`), made with Drift.
///
/// Version 1 had one table, `documents`. Version 2 adds `pages` (roadmap
/// P6-T0), the first real migration: `documents` and everything in it are left
/// as they were. Version 3 adds `ocr_pages`, the text read from the pages
/// (roadmap P9-T6). Version 4 adds two nullable columns to `ocr_pages`: the
/// layout of the words and the text as the person corrected it (roadmap P9B);
/// the pages already read keep their text and simply have neither. The `settings` table of the roadmap comes with the work that
/// needs it, as a migration of its own (see [migration]); `drift_schemas/` keeps
/// a snapshot of every released version so that a migration can be tested
/// against the real old schema.
///
/// Screens never use this class: they use a `DocumentRepository` and a
/// `PageRepository`.
@DriftDatabase(tables: [Documents, Pages, OcrPages])
class AppDatabase extends _$AppDatabase {
  /// Opens the database file of [storage], in a background isolate. The
  /// storage layout must exist ([AppStorage.ensureLayout]).
  AppDatabase.open(AppStorage storage)
    : super(
        driftDatabase(
          name: AppStorage.databaseName,
          native: DriftNativeOptions(
            databasePath: () async => storage.databaseFile.path,
          ),
        ),
      );

  /// A database on any executor, for tests (in memory, or a temporary file).
  AppDatabase.forExecutor(super.executor);

  /// The version of the schema. Raise it with every change of a table, add the
  /// step to [migration], and dump the new snapshot:
  /// `dart run drift_dev schema dump lib/core/storage/app_database.dart drift_schemas/`.
  static const int version = 4;

  @override
  int get schemaVersion => version;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from > to) {
        // The data was written by a newer app. Opening it with this one could
        // lose or misread it, so refuse instead of guessing.
        throw DatabaseDowngradeException(from, to);
      }
      // Each released schema change adds its step here, in order. A step only
      // adds: it never rewrites a table that holds the person's data.
      if (from < 2) {
        await m.createTable(pages);
        await m.createIndex(pagesDocumentPosition);
      }
      if (from < 3) {
        await m.createTable(ocrPages);
      }
      if (from == 3) {
        // Only adds: the rows keep their text, and both columns are null. (From
        // an older version the table was just created, with the columns.)
        await m.addColumn(ocrPages, ocrPages.layout);
        await m.addColumn(ocrPages, ocrPages.editedText);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

/// The database file was written by a newer version of the app.
class DatabaseDowngradeException implements Exception {
  const DatabaseDowngradeException(this.found, this.supported);

  final int found;
  final int supported;

  @override
  String toString() =>
      'DatabaseDowngradeException: the database is version $found and this '
      'app supports up to $supported';
}
