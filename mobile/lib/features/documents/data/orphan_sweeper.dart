import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';

/// What a sweep of the storage removed.
class SweepResult {
  const SweepResult({
    this.tempFiles = 0,
    this.folders = 0,
    this.skipped = false,
  });

  /// Files left by a write that was cut short.
  final int tempFiles;

  /// Folders of documents that have no record.
  final int folders;

  /// True if the folders were left alone because the storage looked wrong.
  final bool skipped;
}

/// Clears what an interrupted write leaves in the storage (roadmap P5-T2): the
/// `*.tmp` files, and the folders of `pages/` that no document owns (the file
/// was written and the record never made).
///
/// It is made to lose nothing that is wanted:
/// - a folder that has a record is never touched, in the trash or out of it, and
///   nothing inside such a folder is either (the originals of a deleted page stay);
/// - only a folder named like a document and **older than [minAge]** is deleted;
/// - if the database seems lost (no record at all, folders present) or most of
///   the folders have no record, the folders are **all left alone**;
/// - an error on one folder is skipped, never thrown.
///
/// Run it at start-up, when nothing is being written.
class OrphanSweeper {
  OrphanSweeper({
    required this.documents,
    required this.storage,
    DateTime Function()? clock,
    this.minAge = const Duration(hours: 24),
  }) : _clock = clock ?? DateTime.now;

  final DocumentRepository documents;
  final AppStorage storage;
  final Duration minAge;
  final DateTime Function() _clock;

  Future<SweepResult> sweep() async {
    final temp = await storage.deleteTempFiles();

    final owned = {
      for (final d in await documents.list()) d.id,
      for (final d in await documents.listDeleted()) d.id,
    };
    final folders = await storage.documentFolders();
    final orphans = [
      for (final f in folders)
        if (!owned.contains(f.name)) f,
    ];
    if (orphans.isEmpty) return SweepResult(tempFiles: temp);

    // A storage with folders and no record, or with mostly folders that nobody
    // owns, is more likely a lost database than a crowd of leftovers.
    if (owned.isEmpty ||
        (orphans.length > 3 && orphans.length * 2 > folders.length)) {
      return SweepResult(tempFiles: temp, skipped: true);
    }

    final now = _clock();
    var removed = 0;
    for (final f in orphans) {
      if (now.difference(f.modified.toLocal()) < minAge) continue;
      try {
        await storage.deleteDirectory('${AppStorage.pagesName}/${f.name}');
        removed++;
      } catch (_) {
        // Tried again at the next start.
      }
    }
    return SweepResult(tempFiles: temp, folders: removed);
  }
}
