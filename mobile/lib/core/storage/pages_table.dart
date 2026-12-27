import 'package:document_app/core/storage/documents_table.dart';
import 'package:drift/drift.dart';

/// The `pages` table: one row for each page of a scanned document (roadmap
/// P6-T0, decision D-35).
///
/// A page keeps **two pictures apart**. The original is the capture, written
/// once and never changed or replaced; the processed picture is a copy made
/// from it with the crop, the filter and the adjustments of [parameters], and
/// can be made again at any time. A row never holds picture bytes: the paths are
/// relative to the app-private storage. A page that is deleted keeps its row
/// and its files (it can be brought back) until a purge policy says otherwise.
@DataClassName('PageRow')
@TableIndex(name: 'pages_document_position', columns: {#documentId, #position})
class Pages extends Table {
  /// A version 4 UUID in text form.
  TextColumn get id => text().withLength(min: 36, max: 36)();

  /// The scanned document the page belongs to.
  TextColumn get documentId =>
      text().references(Documents, #id, onDelete: KeyAction.cascade)();

  /// Where the page is among the pages that are not deleted, from 0.
  IntColumn get position => integer()();

  /// The capture, relative to the app-private storage. Never changes.
  TextColumn get originalPath => text()();

  IntColumn get originalWidth => integer().nullable()();
  IntColumn get originalHeight => integer().nullable()();

  IntColumn get originalSizeBytes => integer()();

  /// The picture made from the original with [parameters], or null while the
  /// page is as captured.
  TextColumn get processedPath => text().nullable()();

  /// The small preview, relative to the app-private storage.
  TextColumn get thumbnailPath => text().nullable()();

  /// What the person has chosen for the page, as JSON (`PageParameters`): the
  /// four corners, the turn, the filter and the adjustments.
  TextColumn get parameters => text().withDefault(const Constant('{}'))();

  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();

  /// Set while the page is deleted.
  IntColumn get deletedAtMs => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
