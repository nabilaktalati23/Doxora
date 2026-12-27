import 'dart:math';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';

/// A document in the trash and the time it will be deleted for good.
class TrashedDocument {
  const TrashedDocument(this.document, this.deletesAt);

  final Document document;
  final DateTime deletesAt;

  /// Whole days left at [now], never below 0.
  int daysLeft(DateTime now) {
    final left = deletesAt.difference(now);
    if (left.isNegative) return 0;
    return (left.inHours / 24).ceil();
  }
}

/// What an attempt to delete several documents for good did.
class TrashEmptyResult {
  const TrashEmptyResult({required this.deleted, required this.failed});

  final int deleted;
  final int failed;
}

/// A document could not be deleted for good; nothing was lost. [reason] is for
/// the log, not the person.
class TrashException implements Exception {
  const TrashException(this.reason);

  final String reason;

  @override
  String toString() => 'TrashException: $reason';
}

/// The trash of the library (roadmap P10-T4): what is in it, bringing a document
/// back, deleting it for good by hand, emptying it, and deleting what has been
/// there for [retention] (30 days) when the app starts.
///
/// **A file is never deleted before the record is.** Deleting for good goes in
/// three steps, and the first two can be undone:
/// 1. the document's folder (`pages/<id>/`) is *moved* to `trash/<id>.<n>/` in
///    one rename, so nothing is lost and the document cannot be opened;
/// 2. the record is removed from the database in one transaction; if that
///    fails, the folder is moved back and the document is as it was;
/// 3. only then is the moved folder deleted. If that fails, or the app stops
///    in between, [recoverInterrupted] finishes the job at the next start: a
///    folder whose record is still there goes back, one without a record is
///    deleted.
class TrashService {
  TrashService({
    required this.documents,
    required this.storage,
    DateTime Function()? clock,
    this.retention = defaultRetention,
  }) : _clock = clock ?? DateTime.now;

  /// How long a document waits in the trash.
  static const Duration defaultRetention = Duration(days: 30);

  final DocumentRepository documents;
  final AppStorage storage;
  final Duration retention;
  final DateTime Function() _clock;

  static final Random _random = Random.secure();
  static final RegExp _heldName = RegExp(
    r'^([0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12})\.[0-9a-f]{8}$',
  );

  /// The documents in the trash, the one deleted last first.
  Future<List<TrashedDocument>> list() async => [
    for (final document in await documents.listDeleted())
      TrashedDocument(document, document.deletedAt!.add(retention)),
  ];

  /// Takes a document out of the trash. Its files were never touched.
  Future<Document> restore(String id) => documents.restore(id);

  /// Deletes a document of the trash for good: its record, its pages, its
  /// recognised text and its files, in the safe order described above. Throws
  /// [DocumentNotFoundException], [DocumentNotInTrashException] or
  /// [TrashException]; in each case nothing was deleted.
  Future<void> deleteForever(String id) async {
    final document = await documents.get(id, includeDeleted: true);
    if (document == null) throw DocumentNotFoundException(id);
    if (!document.isDeleted) throw DocumentNotInTrashException(id);

    // Only a folder that is the document's own is ever moved or deleted.
    final folder = '${AppStorage.pagesName}/$id';
    final inside = [
      document.relativePath,
      ?document.thumbnailPath,
    ].every((path) => path.startsWith('$folder/'));
    if (!inside) {
      throw const TrashException('the files are not in the document\'s folder');
    }

    final held = '${AppStorage.trashName}/$id.${_suffix()}';
    final moved = await storage.moveDirectory(folder, held);
    try {
      await documents.deleteForever(id);
    } catch (_) {
      // The record is still there: put the files back where they were.
      if (moved) {
        try {
          await storage.moveDirectory(held, folder);
        } catch (_) {
          // [recoverInterrupted] puts them back at the next start.
        }
      }
      rethrow;
    }
    if (moved) {
      try {
        await storage.deleteDirectory(held);
      } catch (_) {
        // The record is gone, so [recoverInterrupted] deletes it next time.
      }
    }
  }

  /// Deletes every document of the trash for good, one after the other. A
  /// document that cannot be deleted stays in the trash and is counted.
  Future<TrashEmptyResult> emptyTrash() async =>
      _deleteAll([for (final d in await documents.listDeleted()) d.id]);

  /// Deletes the documents that have been in the trash for [retention] or more.
  /// Meant for the start of the app; one that cannot be deleted waits for the
  /// next start.
  Future<TrashEmptyResult> purgeExpired() async {
    final now = _clock().toUtc();
    return _deleteAll([
      for (final d in await documents.listDeleted())
        if (now.difference(d.deletedAt!) >= retention) d.id,
    ]);
  }

  /// Finishes a deletion that was cut short: a folder in `trash/` whose record
  /// still exists goes back to `pages/` (if its place is free), and one whose
  /// record is gone is deleted. Anything in `trash/` that is not a folder this
  /// service made is left alone.
  Future<void> recoverInterrupted() async {
    for (final name in await storage.trashEntries()) {
      final match = _heldName.firstMatch(name);
      if (match == null) continue;
      final id = match.group(1)!;
      final held = '${AppStorage.trashName}/$name';
      try {
        final record = await documents.get(id, includeDeleted: true);
        if (record == null) {
          await storage.deleteDirectory(held);
        } else if (!storage.exists('${AppStorage.pagesName}/$id')) {
          await storage.moveDirectory(held, '${AppStorage.pagesName}/$id');
        }
      } catch (_) {
        // Tried again at the next start.
      }
    }
  }

  /// What the app does when it opens the library: finish what was cut short,
  /// then delete what has waited long enough. It never throws.
  Future<void> maintain() async {
    try {
      await recoverInterrupted();
      await purgeExpired();
    } catch (_) {
      // The trash is not needed to use the app.
    }
  }

  Future<TrashEmptyResult> _deleteAll(List<String> ids) async {
    var deleted = 0;
    var failed = 0;
    for (final id in ids) {
      try {
        await deleteForever(id);
        deleted++;
      } catch (_) {
        failed++;
      }
    }
    return TrashEmptyResult(deleted: deleted, failed: failed);
  }

  static String _suffix() =>
      _random.nextInt(1 << 32).toRadixString(16).padLeft(8, '0');
}
