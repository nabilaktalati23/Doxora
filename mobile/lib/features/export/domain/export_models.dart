import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/editor/domain/final_renderer.dart';

/// What the person asked for.
enum ExportKind {
  /// Make the PDF and keep it as the document's file in Doxora (Files).
  savePdf,

  /// Make the PDF for the share sheet only; nothing is added to Files.
  sharePdf,

  /// Share the pages as image files.
  images,
}

/// How large the pages of an export are (decision D-41): High is the default,
/// Standard is the person's choice for a smaller file; it is never chosen for them.
enum ExportQuality {
  high(FinalQuality.high),
  standard(FinalQuality.standard);

  const ExportQuality(this.size);

  final FinalQuality size;
}

/// One export.
class ExportRequest {
  const ExportRequest({
    required this.documentId,
    required this.kind,
    required this.name,
    this.quality = ExportQuality.high,
    this.paper = PdfPaper.fit,
    this.pageIds,
  });

  final String documentId;
  final ExportKind kind;

  /// The one name of the document and its files (see `ExportName`).
  final String name;

  final ExportQuality quality;

  /// The page size of a PDF.
  final PdfPaper paper;

  /// The pages of an image export; null is every page. A PDF is always the whole
  /// document.
  final Set<String>? pageIds;

  PdfLayout get layout => switch (paper) {
    PdfPaper.fit => const PdfLayout.fit(),
    PdfPaper.a4 => const PdfLayout.a4(),
    PdfPaper.letter => const PdfLayout.letter(),
  };
}

/// What the export is doing.
enum ExportStage {
  /// Getting the pages ready: straightening and filtering each one.
  preparing,

  /// Writing the PDF, or copying the images.
  writing,
}

/// Where an export is, for a progress bar.
class ExportProgress {
  const ExportProgress({
    required this.stage,
    required this.done,
    required this.total,
    required this.fraction,
  });

  final ExportStage stage;

  /// Pages done in this stage.
  final int done;
  final int total;

  /// The whole export, 0 to 1.
  final double fraction;
}

/// A finished export.
class ExportResult {
  const ExportResult({
    required this.kind,
    required this.name,
    required this.pageCount,
    this.sizeBytes,
  });

  final ExportKind kind;

  /// The name that was used.
  final String name;
  final int pageCount;

  /// The size of the PDF, for a PDF.
  final int? sizeBytes;
}

/// Why an export failed.
enum ExportErrorCode {
  /// The scan is gone or has no pages (or none were chosen).
  noPages,

  /// The storage is full.
  noSpace,

  /// A page could not be made or read.
  pageFailed,

  /// A file could not be written.
  writeFailed,

  /// The share sheet could not be opened.
  shareFailed,

  /// Anything else.
  unknown,
}

/// A failure that the screen can say in words and offer Retry for.
class ExportException implements Exception {
  const ExportException(this.code, [this.detail = '']);

  final ExportErrorCode code;

  /// For the log, not the person.
  final String detail;

  @override
  String toString() => 'ExportException(${code.name}): $detail';
}

/// An export that the person stopped. Nothing of it is kept.
class ExportCancelled implements Exception {
  const ExportCancelled();

  @override
  String toString() => 'ExportCancelled';
}

/// Makes the files of an export from a scan, as its pages are now.
abstract interface class ExportService {
  /// Runs [request]. Calls [onProgress] as it goes. Throws [ExportCancelled] if
  /// [cancel] was used, or an [ExportException]. Whatever happens, the scan, its
  /// pages and its original photos are not changed, and an existing PDF is only
  /// replaced by a complete new one.
  Future<ExportResult> export(
    ExportRequest request, {
    void Function(ExportProgress progress)? onProgress,
    CancelToken? cancel,
  });
}

/// A file for the share sheet.
class ShareFile {
  const ShareFile({
    required this.path,
    required this.name,
    required this.mimeType,
  });

  final String path;
  final String name;
  final String mimeType;
}

/// The share sheet of the system.
abstract interface class ShareSheet {
  /// Offers [files]; completes when the sheet has taken them.
  Future<void> shareFiles(List<ShareFile> files);
}

/// Saves a copy of a file wherever the person chooses on the phone, through the
/// system's own file dialog (no permission is needed).
abstract interface class PhoneFileSaver {
  /// Asks where to put [data] as [fileName]; false if the person closed the
  /// dialog. [data] is streamed, so a large PDF is never held in memory.
  Future<bool> savePdf({
    required String fileName,
    required Stream<List<int>> data,
  });
}
