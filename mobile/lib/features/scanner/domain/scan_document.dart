import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';

/// How a scanned document is recorded in the Files system (decision D-35, form
/// (a)): an ordinary [Document] of source `scan`, with its pages in the `pages`
/// table. The document is made when the first page is captured, so a session is
/// on the disk and in the database from its first picture.
///
/// Its file is the PDF that [AppStorage.scanPdfPath] names. **That PDF does not
/// exist until the PDF engine builds it (roadmap P8-T1)**: until then the record
/// says `application/pdf`, 0 bytes and no page count, and the file is not
/// there. Nothing opens or shares a document whose file is missing.
abstract final class ScanDocument {
  /// A new, empty scanned document called [title].
  static Document create({
    required String id,
    required String title,
    required DateTime now,
  }) {
    final time = now.toUtc();
    return Document(
      id: id,
      title: title,
      originalFileName: '$title.pdf',
      kind: DocumentKind.pdf,
      mimeType: 'application/pdf',
      source: DocumentSource.scan,
      sizeBytes: 0,
      relativePath: AppStorage.scanPdfPath(id),
      createdAt: time,
      updatedAt: time,
    );
  }
}
