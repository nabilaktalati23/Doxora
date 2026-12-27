import 'dart:async';
import 'dart:io';

import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/import_format.dart';
import 'package:document_app/features/documents/data/import_validation.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/documents/domain/document_import.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';

/// An [ImportSource] that is a file on the disk (a test, a tool).
class FileImportSource implements ImportSource {
  FileImportSource(this.file, {String? name, this.mimeType})
    : name = name ?? file.uri.pathSegments.last;

  final File file;

  @override
  final String name;

  @override
  final String? mimeType;

  @override
  Future<int?> length() => file.length();

  @override
  Stream<List<int>> openRead() => file.openRead();
}

/// Brings files from outside into the library: checks them, copies their bytes
/// into the app-private storage, and only then saves their record.
///
/// For each file, in this order:
///
/// 1. **Check** the extension, the type the system reports (when it says one),
///    and the first bytes, which must be what the extension promises. The
///    formats are those of [ImportFormat]: PDF, pictures, Word, spreadsheet,
///    presentation and text files. They are only stored: the bytes are kept as
///    they came, and nothing is converted, opened or shown.
/// 2. **Copy** the bytes to `pages/<documentId>/original/<fileId>.<ext>`
///    through a temporary file and a rename, so a half-copied file never has
///    its final name. Both ids are new random UUIDs: nothing already stored is
///    ever overwritten.
///    Once copied, a ZIP-based or old Office file is also looked into (its list
///    of parts, its main stream), on the copy.
/// 3. **Compare** with the documents that have the same size. A file whose
///    bytes are identical to one already in the library is not imported again
///    (unless `allowDuplicate`): the copy is removed and the existing document
///    is reported. A different file with the same name is not a duplicate.
/// 4. **Save** the record. If that fails the copy is removed.
///
/// So the database never lists a file that is not on the disk. The reverse (a
/// copy on the disk that no record names) can only come from the app being
/// killed between steps 2 and 4; the start-up clean-up of orphans (roadmap
/// P5-T2) removes those.
///
/// A file that cannot be imported is reported as [ImportFailed], never thrown,
/// and never stops the files after it.
class DocumentImporter {
  DocumentImporter({
    required this.storage,
    required this.documents,
    DateTime Function()? clock,
    String Function()? newId,
  }) : _clock = clock ?? DateTime.now,
       _newId = newId ?? DocumentId.generate;

  /// Where the bytes go.
  final AppStorage storage;

  /// Where the records go.
  final DocumentRepository documents;
  final DateTime Function() _clock;
  final String Function() _newId;

  /// The bytes of a file reported to [onProgress] at most this often.
  static const int progressStep = 256 * 1024;

  /// Imports [sources] one after the other.
  Future<ImportReport> importAll(
    List<ImportSource> sources, {
    bool allowDuplicates = false,
    void Function(ImportProgress progress)? onProgress,
  }) async {
    final outcomes = <ImportOutcome>[];
    for (var i = 0; i < sources.length; i++) {
      outcomes.add(
        await _importOne(
          sources[i],
          index: i + 1,
          count: sources.length,
          allowDuplicate: allowDuplicates,
          onProgress: onProgress,
        ),
      );
    }
    return ImportReport(outcomes);
  }

  /// Imports one file.
  Future<ImportOutcome> importOne(
    ImportSource source, {
    bool allowDuplicate = false,
    void Function(ImportProgress progress)? onProgress,
  }) => _importOne(
    source,
    index: 1,
    count: 1,
    allowDuplicate: allowDuplicate,
    onProgress: onProgress,
  );

  Future<ImportOutcome> _importOne(
    ImportSource source, {
    required int index,
    required int count,
    required bool allowDuplicate,
    required void Function(ImportProgress progress)? onProgress,
  }) async {
    final name = source.name;
    ImportProgress progress(ImportStage stage, [int copied = 0, int? total]) =>
        ImportProgress(
          fileIndex: index,
          fileCount: count,
          name: name,
          stage: stage,
          bytesCopied: copied,
          totalBytes: total,
        );

    onProgress?.call(progress(ImportStage.checking));

    // 1. Check.
    final format = ImportFormat.forName(name);
    if (format == null) {
      return ImportFailed(name, ImportFailure.unsupportedType);
    }
    if (!format.acceptsMimeType(source.mimeType)) {
      return ImportFailed(
        name,
        ImportFailure.typeMismatch,
        'the system reports ${source.mimeType}, the name says ${format.name}',
      );
    }
    final List<int> head;
    try {
      head = await _readHead(source);
    } on FileSystemException catch (error) {
      return ImportFailed(
        name,
        error is PathNotFoundException
            ? ImportFailure.notFound
            : ImportFailure.unreadable,
        error.message,
      );
    } catch (error) {
      return ImportFailed(name, ImportFailure.unreadable, '$error');
    }
    if (head.isEmpty) return ImportFailed(name, ImportFailure.empty);
    if (!format.matchesHead(head)) {
      return ImportFailed(
        name,
        ImportFailure.corrupt,
        'the first bytes are not those of a ${format.name} file',
      );
    }

    // 2. Copy.
    final documentId = await _freshDocumentId();
    final relativePath = AppStorage.originalPagePath(
      documentId,
      _newId(),
      format.storedExtension,
    );
    final directory = 'pages/$documentId';
    int? total;
    try {
      total = await source.length();
    } catch (_) {
      total = null;
    }
    var copied = 0;
    var reported = 0;
    try {
      onProgress?.call(progress(ImportStage.copying, 0, total));
      final written = await storage.writeAtomicFromStream(
        relativePath,
        source.openRead().map((chunk) {
          copied += chunk.length;
          if (copied - reported >= progressStep) {
            reported = copied;
            onProgress?.call(progress(ImportStage.copying, copied, total));
          }
          return chunk;
        }),
      );
      if (total != null && written != total) {
        throw FileSystemException(
          'the file changed while it was read: $written of $total bytes',
        );
      }
      copied = written;
      onProgress?.call(progress(ImportStage.copying, written, written));
    } catch (error) {
      await _discard(directory);
      return ImportFailed(name, ImportFailure.copyFailed, '$error');
    }

    try {
      // Look inside the copy: a ZIP's parts, an OLE2 file's main stream.
      final problem = await validateStoredFile(
        format,
        storage.resolve(relativePath),
      );
      if (problem != null) {
        await _discard(directory);
        return ImportFailed(name, ImportFailure.corrupt, problem);
      }

      // 3. Compare.
      onProgress?.call(progress(ImportStage.comparing, copied, copied));
      if (!allowDuplicate) {
        final same = await _identicalDocument(relativePath, copied);
        if (same != null) {
          await _discard(directory);
          return ImportDuplicate(name, same);
        }
      }

      // 4. Save.
      onProgress?.call(progress(ImportStage.saving, copied, copied));
      final now = _clock().toUtc();
      final document = Document(
        id: documentId,
        title: _titleOf(name, format),
        originalFileName: _cleanName(name, format),
        kind: format.kind,
        mimeType: format.mimeType,
        source: DocumentSource.import,
        sizeBytes: copied,
        // A picture is one page; the pages of a PDF are counted by the PDF
        // engine, later.
        pageCount: format.kind == DocumentKind.image ? 1 : null,
        relativePath: relativePath,
        createdAt: now,
        updatedAt: now,
      );
      await documents.create(document);
      return ImportSucceeded(name, (await documents.get(documentId))!);
    } catch (error) {
      await _discard(directory);
      return ImportFailed(name, ImportFailure.saveFailed, '$error');
    }
  }

  /// The first [ImportFormat.headLength] bytes (fewer for a short file).
  Future<List<int>> _readHead(ImportSource source) async {
    final head = <int>[];
    await for (final chunk in source.openRead()) {
      head.addAll(chunk);
      if (head.length >= ImportFormat.headLength) break;
    }
    return head.length > ImportFormat.headLength
        ? head.sublist(0, ImportFormat.headLength)
        : head;
  }

  /// An id that no document uses, trash included.
  Future<String> _freshDocumentId() async {
    for (var attempt = 0; attempt < 5; attempt++) {
      final id = _newId();
      if (await documents.get(id, includeDeleted: true) == null) return id;
    }
    throw StateError('Could not make a unique document id.');
  }

  /// The document whose file has exactly the bytes of the copy at
  /// [relativePath], or null. Only documents of the same size are looked at;
  /// one whose file is missing from the disk is skipped.
  Future<Document?> _identicalDocument(String relativePath, int size) async {
    final candidates = await documents.findBySize(size);
    for (final candidate in candidates) {
      if (candidate.relativePath == relativePath) continue;
      if (!storage.exists(candidate.relativePath)) continue;
      if (await _sameBytes(candidate.relativePath, relativePath)) {
        return candidate;
      }
    }
    return null;
  }

  Future<bool> _sameBytes(String a, String b) async {
    final first = await storage.resolve(a).open();
    final second = await storage.resolve(b).open();
    try {
      if (await first.length() != await second.length()) return false;
      const chunk = 64 * 1024;
      while (true) {
        final x = await first.read(chunk);
        final y = await second.read(chunk);
        if (x.length != y.length) return false;
        if (x.isEmpty) return true;
        for (var i = 0; i < x.length; i++) {
          if (x[i] != y[i]) return false;
        }
      }
    } finally {
      await first.close();
      await second.close();
    }
  }

  /// Removes what an import left on the disk. It must never hide the error
  /// that brought us here, so its own failures are ignored.
  Future<void> _discard(String directory) async {
    try {
      await storage.deleteDirectory(directory);
    } catch (_) {}
  }

  static const int _maxNameLength = 255;

  /// The name as kept: no folders in front, no control characters, and a
  /// fallback when nothing is left.
  static String _cleanName(String name, ImportFormat format) {
    var clean = name.split(RegExp(r'[\\/]')).last;
    clean = String.fromCharCodes(
      clean.runes.where((r) => r >= 0x20 && r != 0x7F),
    ).trim();
    if (clean.isEmpty) clean = 'document.${format.storedExtension}';
    final runes = clean.runes.toList();
    if (runes.length > _maxNameLength) {
      clean = String.fromCharCodes(runes.take(_maxNameLength));
    }
    return clean;
  }

  /// The title: the file name without its extension.
  static String _titleOf(String name, ImportFormat format) {
    final clean = _cleanName(name, format);
    final dot = clean.lastIndexOf('.');
    var title = dot > 0 ? clean.substring(0, dot).trim() : clean;
    if (title.isEmpty) title = clean;
    final runes = title.runes.toList();
    if (runes.length > maxDocumentTitleLength) {
      title = String.fromCharCodes(runes.take(maxDocumentTitleLength));
    }
    return title;
  }
}
