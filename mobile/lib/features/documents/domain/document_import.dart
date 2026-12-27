import 'package:document_app/features/documents/domain/document.dart';

/// A file offered for import: a name and a way to read its bytes, not a path.
///
/// On Android the system picker hands over a `content://` address that has no
/// path at all, so the importer only ever reads through [openRead]. A source
/// can be read again: every call to [openRead] starts from the beginning.
abstract interface class ImportSource {
  /// The name the file has, with its extension. This is what is kept as the
  /// original file name.
  String get name;

  /// The type the system reports, or null when it does not say.
  String? get mimeType;

  /// The size in bytes, or null when it is not known before reading.
  Future<int?> length();

  /// The bytes of the file, from the start.
  Stream<List<int>> openRead();
}

/// What the person chooses files with. The picker of the system is one
/// implementation; a test gives files of its own.
abstract interface class DocumentPicker {
  /// Opens the system picker for PDF and image files and returns what was
  /// chosen, or an empty list when it was closed without a choice.
  Future<List<ImportSource>> pickDocuments();

  /// Lets the picker delete any temporary copy it made. Call it when the
  /// import is over.
  Future<void> releaseTemporaryFiles();
}

/// Why a file was not imported.
enum ImportFailure {
  /// The name does not end in a supported extension (see `ImportFormat`).
  unsupportedType,

  /// The type the system reports does not fit the extension.
  typeMismatch,

  /// There is no such file any more.
  notFound,

  /// The file exists but cannot be read.
  unreadable,

  /// The file has no bytes.
  empty,

  /// The bytes are not what the name says (a text file named `a.pdf`, a ZIP
  /// that is not a Word document named `a.docx`).
  corrupt,

  /// Copying into the private storage failed: no room, the file changed while
  /// it was read, or a read error half way. Nothing was kept.
  copyFailed,

  /// The file was copied but its record could not be saved. The copy was
  /// removed.
  saveFailed,
}

/// The result for one file. Importing never throws for a file that cannot be
/// imported: it says why here.
sealed class ImportOutcome {
  const ImportOutcome(this.name);

  /// The name of the file that was offered.
  final String name;
}

/// The file is now a document of the library.
final class ImportSucceeded extends ImportOutcome {
  const ImportSucceeded(super.name, this.document);

  final Document document;
}

/// A document with exactly the same bytes is already in the library (or in its
/// trash, see [Document.isDeleted]). Nothing was imported and nothing was
/// changed.
final class ImportDuplicate extends ImportOutcome {
  const ImportDuplicate(super.name, this.existing);

  final Document existing;
}

/// The file was not imported, and nothing of it was kept.
final class ImportFailed extends ImportOutcome {
  const ImportFailed(super.name, this.reason, [this.detail]);

  final ImportFailure reason;

  /// A technical note for the log, never for the person.
  final String? detail;
}

/// Where an import is, for a progress bar.
enum ImportStage {
  /// Looking at the name, the type and the first bytes.
  checking,

  /// Copying the bytes into the private storage.
  copying,

  /// Looking for a document that is the same.
  comparing,

  /// Saving the record.
  saving,
}

class ImportProgress {
  const ImportProgress({
    required this.fileIndex,
    required this.fileCount,
    required this.name,
    required this.stage,
    this.bytesCopied = 0,
    this.totalBytes,
  });

  /// Which file, counting from 1.
  final int fileIndex;
  final int fileCount;
  final String name;
  final ImportStage stage;
  final int bytesCopied;

  /// The size of the file when it is known.
  final int? totalBytes;

  /// How much of this file is done, 0 to 1, or null when the size is unknown.
  double? get fraction {
    final total = totalBytes;
    if (total == null || total <= 0) return null;
    return (bytesCopied / total).clamp(0.0, 1.0);
  }
}

/// The results of importing several files, in the order they were offered.
class ImportReport {
  const ImportReport(this.outcomes);

  final List<ImportOutcome> outcomes;

  List<Document> get imported =>
      outcomes.whereType<ImportSucceeded>().map((o) => o.document).toList();

  List<ImportDuplicate> get duplicates =>
      outcomes.whereType<ImportDuplicate>().toList();

  List<ImportFailed> get failures =>
      outcomes.whereType<ImportFailed>().toList();

  bool get allImported =>
      outcomes.isNotEmpty && outcomes.every((o) => o is ImportSucceeded);
}
