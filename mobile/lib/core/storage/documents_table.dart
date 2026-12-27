import 'package:drift/drift.dart';

/// The `documents` table: one row of facts about each document (roadmap P5-T1).
///
/// A row never holds file bytes: [relativePath] and [thumbnailPath] name files
/// of the app-private storage. Enums are stored by name, times as milliseconds
/// since the epoch (UTC), so a row reads the same on every phone.
@DataClassName('DocumentRow')
@TableIndex(name: 'documents_updated_at', columns: {#updatedAtMs})
@TableIndex(name: 'documents_deleted_at', columns: {#deletedAtMs})
class Documents extends Table {
  /// A version 4 UUID in text form.
  TextColumn get id => text().withLength(min: 36, max: 36)();

  /// What the person sees; may be renamed.
  TextColumn get title => text().withLength(min: 1, max: 200)();

  /// What the file was called when it came in; never changes.
  TextColumn get originalFileName => text()();

  /// A `DocumentKind` name: `pdf` or `image`.
  TextColumn get kind => text()();

  TextColumn get mimeType => text()();

  /// A `DocumentSource` name: `scan`, `import` or `generated`.
  TextColumn get source => text()();

  // The check names its own column, which is how Drift writes a constraint.
  IntColumn get sizeBytes =>
      // ignore: recursive_getters
      integer().check(sizeBytes.isBiggerOrEqualValue(0))();

  /// Null until the page count is known.
  IntColumn get pageCount =>
      // ignore: recursive_getters
      integer().nullable().check(pageCount.isBiggerOrEqualValue(1))();

  /// The file, relative to the app-private storage.
  TextColumn get relativePath => text()();

  /// The small preview, relative to the app-private storage.
  TextColumn get thumbnailPath => text().nullable()();

  /// An `OcrStatus` name.
  TextColumn get ocrStatus => text().withDefault(const Constant('none'))();

  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();
  IntColumn get lastOpenedAtMs => integer().nullable()();

  /// Set while the document is in the trash.
  IntColumn get deletedAtMs => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
