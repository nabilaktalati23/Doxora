import 'package:document_app/core/storage/app_database.dart';
import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/core/storage/path_provider_directories.dart';
import 'package:document_app/features/documents/data/document_importer.dart';
import 'package:document_app/features/documents/data/drift_document_repository.dart';
import 'package:document_app/features/documents/data/orphan_sweeper.dart';
import 'package:document_app/features/documents/data/trash_service.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:document_app/features/ocr/data/drift_ocr_text_repository.dart';
import 'package:document_app/features/ocr/domain/ocr_text_repository.dart';
import 'package:document_app/features/scanner/data/drift_page_repository.dart';
import 'package:document_app/features/scanner/domain/page_repository.dart';
import 'package:drift/drift.dart' show QueryExecutor;

/// The whole local data foundation, opened: the app-private [storage] with its
/// folders made, the [database] in it, and the [documents] repository on top.
///
/// Bytes go through [storage] and facts through [documents]; keeping them in
/// step (write the file, then the row) is the job of the code that imports or
/// scans, with the clean-up of orphans on start-up (roadmap P5-T2).
class DocumentStorage {
  DocumentStorage._(
    this.storage,
    this.database,
    this.documents,
    this.pages,
    this.ocrText,
    this.trash,
    this.importer,
  );

  final AppStorage storage;
  final AppDatabase database;
  final DocumentRepository documents;

  /// The pages of scanned documents (roadmap P6-T0).
  final PageRepository pages;

  /// The text read from the pages (roadmap P9-T6).
  final OcrTextRepository ocrText;

  /// The trash: restore, delete for good, and the 30-day clean-up (roadmap
  /// P10-T4).
  final TrashService trash;

  /// Brings files in from outside (the picker, a shared file).
  final DocumentImporter importer;

  /// Makes the folders, then opens (and, the first time, creates) the
  /// database. [directories] is the phone's private storage unless a test
  /// gives it another place; [clock] is for tests.
  static Future<DocumentStorage> open({
    AppDirectories directories = const PathProviderAppDirectories(),
    DateTime Function()? clock,
  }) async {
    final storage = AppStorage(directories);
    await storage.ensureLayout();
    await storage.clearExports();
    final opened = _assemble(storage, AppDatabase.open(storage), clock);
    // Finish a deletion that was cut short, delete what has waited 30 days, and
    // clear what an interrupted write left; it never stops the library from
    // opening.
    await opened.maintain();
    return opened;
  }

  /// The same, on a database of the caller's (in memory, for tests).
  static Future<DocumentStorage> withExecutor({
    required AppDirectories directories,
    required QueryExecutor executor,
    DateTime Function()? clock,
  }) async {
    final storage = AppStorage(directories);
    await storage.ensureLayout();
    return _assemble(storage, AppDatabase.forExecutor(executor), clock);
  }

  static DocumentStorage _assemble(
    AppStorage storage,
    AppDatabase database,
    DateTime Function()? clock,
  ) {
    final documents = DriftDocumentRepository(database, clock: clock);
    return DocumentStorage._(
      storage,
      database,
      documents,
      DriftPageRepository(database, clock: clock),
      DriftOcrTextRepository(database, clock: clock),
      TrashService(documents: documents, storage: storage, clock: clock),
      DocumentImporter(storage: storage, documents: documents, clock: clock),
    );
  }

  /// What the app does when it opens the library, before any screen writes:
  /// the trash (finish a cut deletion, delete what has waited 30 days), then the
  /// sweep of the leftovers of interrupted writes (roadmap P5-T2). It never
  /// throws.
  Future<void> maintain({DateTime Function()? clock}) async {
    await trash.maintain();
    try {
      await OrphanSweeper(
        documents: documents,
        storage: storage,
        clock: clock,
      ).sweep();
    } catch (_) {
      // The storage is cleaned at the next start.
    }
  }

  /// Closes the database. Call it once, when the app is done with it.
  Future<void> close() => database.close();
}
