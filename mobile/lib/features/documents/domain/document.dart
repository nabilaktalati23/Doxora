import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/domain/document_id.dart';

/// The category of a document: what kind of thing it is, which is what the
/// library groups and filters by. The exact file type is the extension of the
/// stored file ([Document.extension]).
///
/// A category says what a file *is*, not what the app can do with it: nothing
/// but PDFs and pictures can be shown yet, and no category can be edited.
/// Stored by name, so new categories are only ever added.
enum DocumentKind {
  /// One PDF file.
  pdf,

  /// One picture.
  image,

  /// A text document: doc, docx, odt, rtf.
  word,

  /// A spreadsheet: xls, xlsx, ods, csv.
  spreadsheet,

  /// A presentation: ppt, pptx, odp.
  presentation,

  /// Plain text: txt, md.
  text,
}

/// Where a document came from.
enum DocumentSource {
  /// Made by the scanner.
  scan,

  /// Brought in from the phone with the system picker.
  import,

  /// Made by a tool of the app (a merge, a conversion).
  generated,
}

/// Whether the text of a document was read (OCR, Phase 9).
enum OcrStatus { none, pending, done, failed }

/// A document of the library: the facts about it, not its bytes.
///
/// The bytes live in a file of the app-private storage, named by
/// [relativePath]; this record says what the file is. Two names are kept
/// apart on purpose: [title] is what the person sees and may rename, and
/// [originalFileName] is what the file was called when it came in, and never
/// changes. Times are UTC. A record with a [deletedAt] is in the trash: the
/// repository hides it from lists but keeps it until it is purged.
///
/// It is a plain immutable value: [copyWith] makes a changed copy, and two
/// records with the same fields are equal.
class Document {
  Document({
    required this.id,
    required this.title,
    required this.originalFileName,
    required this.kind,
    required this.mimeType,
    required this.source,
    required this.sizeBytes,
    required this.relativePath,
    required this.createdAt,
    required this.updatedAt,
    this.pageCount,
    this.thumbnailPath,
    this.ocrStatus = OcrStatus.none,
    this.lastOpenedAt,
    this.deletedAt,
  }) {
    if (!DocumentId.isValid(id)) {
      throw ArgumentError.value(id, 'id', 'must be a version 4 UUID');
    }
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'must not be blank');
    }
    if (sizeBytes < 0) {
      throw ArgumentError.value(sizeBytes, 'sizeBytes', 'must not be negative');
    }
    if (pageCount != null && pageCount! < 1) {
      throw ArgumentError.value(pageCount, 'pageCount', 'must be 1 or more');
    }
    if (!AppStorage.isSafeRelativePath(relativePath)) {
      throw ArgumentError.value(
        relativePath,
        'relativePath',
        'must be a relative path inside the app storage',
      );
    }
    if (thumbnailPath != null &&
        !AppStorage.isSafeRelativePath(thumbnailPath!)) {
      throw ArgumentError.value(
        thumbnailPath,
        'thumbnailPath',
        'must be a relative path inside the app storage',
      );
    }
    if (!createdAt.isUtc || !updatedAt.isUtc) {
      throw ArgumentError('createdAt and updatedAt must be UTC');
    }
    for (final time in [lastOpenedAt, deletedAt]) {
      if (time != null && !time.isUtc) {
        throw ArgumentError.value(time, 'time', 'must be UTC');
      }
    }
  }

  /// A version 4 UUID; see [DocumentId].
  final String id;

  /// The name the person sees. Never blank.
  final String title;

  /// The name the file had when it came in. Not changed by a rename.
  final String originalFileName;

  final DocumentKind kind;

  /// For example `application/pdf` or `image/jpeg`.
  final String mimeType;

  final DocumentSource source;

  final int sizeBytes;

  /// Null until it is known (a PDF's count needs the PDF engine, Phase 4
  /// spike S3 and Phase 8).
  final int? pageCount;

  /// Where the file is, relative to the app-private storage.
  final String relativePath;

  /// The small preview, relative to the app-private storage; null before it
  /// is made.
  final String? thumbnailPath;

  final OcrStatus ocrStatus;

  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastOpenedAt;

  /// When the document went to the trash, or null.
  final DateTime? deletedAt;

  bool get isDeleted => deletedAt != null;

  /// Whether this is a scan whose PDF has not been built yet: its pictures are
  /// in the `pages` table, and the file the record names does not exist (it is
  /// 0 bytes until the PDF engine writes it, roadmap P8-T1). Such a document is
  /// opened to look at its pages, and cannot be shared as a file.
  bool get isScanWithoutPdf => source == DocumentSource.scan && sizeBytes == 0;

  /// The extension of the stored file, in lower case without the dot (`pdf`,
  /// `jpg`, `docx`). It is the canonical extension of the file's format; the
  /// extension the file came with is in [originalFileName].
  String get extension {
    final name = relativePath.substring(relativePath.lastIndexOf('/') + 1);
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  }

  /// A copy with the given fields changed. A nullable field can be set to
  /// null with the matching `clear` flag.
  Document copyWith({
    String? title,
    int? sizeBytes,
    int? pageCount,
    String? thumbnailPath,
    bool clearThumbnailPath = false,
    OcrStatus? ocrStatus,
    DateTime? updatedAt,
    DateTime? lastOpenedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) => Document(
    id: id,
    title: title ?? this.title,
    originalFileName: originalFileName,
    kind: kind,
    mimeType: mimeType,
    source: source,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    pageCount: pageCount ?? this.pageCount,
    relativePath: relativePath,
    thumbnailPath: clearThumbnailPath
        ? null
        : thumbnailPath ?? this.thumbnailPath,
    ocrStatus: ocrStatus ?? this.ocrStatus,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
    deletedAt: clearDeletedAt ? null : deletedAt ?? this.deletedAt,
  );

  @override
  bool operator ==(Object other) =>
      other is Document &&
      other.id == id &&
      other.title == title &&
      other.originalFileName == originalFileName &&
      other.kind == kind &&
      other.mimeType == mimeType &&
      other.source == source &&
      other.sizeBytes == sizeBytes &&
      other.pageCount == pageCount &&
      other.relativePath == relativePath &&
      other.thumbnailPath == thumbnailPath &&
      other.ocrStatus == ocrStatus &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.lastOpenedAt == lastOpenedAt &&
      other.deletedAt == deletedAt;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    originalFileName,
    kind,
    mimeType,
    source,
    sizeBytes,
    pageCount,
    relativePath,
    thumbnailPath,
    ocrStatus,
    createdAt,
    updatedAt,
    lastOpenedAt,
    deletedAt,
  );

  @override
  String toString() => 'Document($id, "$title", ${kind.name})';
}
