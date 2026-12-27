import 'package:document_app/core/utils/cancel_token.dart';
import 'package:document_app/features/pdf_tools/domain/compress_level.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';

/// What a compression did to the images of a document.
class CompressReport {
  const CompressReport({
    required this.images,
    required this.replaced,
    required this.skipped,
    required this.failed,
    required this.bytesBefore,
    required this.bytesAfter,
  });

  /// The images drawn on the pages that were looked at.
  final int images;

  /// The ones that were written again.
  final int replaced;

  /// The ones left alone (small, not worth it, or of a kind that JPEG would
  /// make worse).
  final int skipped;

  /// The ones that could not be read or written (left as they were).
  final int failed;

  /// The data of the images that were looked at, before and after.
  final int bytesBefore;
  final int bytesAfter;
}

/// Writes the images drawn on the pages of an open PDF again, smaller. The real
/// one is PDFium through `pdfrx`; tests use a fake.
abstract interface class PdfImageCompressor {
  /// Brings the images of the open [source] down to [level], **in the document
  /// itself** (in memory; the file it was opened from is never written), so
  /// everything else it holds (text, vector drawings, bookmarks, links, page
  /// labels, forms, metadata) is as it was. The document must be saved with
  /// `PdfPageAssembler.saveDocument` and let go of afterwards.
  ///
  /// [cancel] is looked at between images; a stop throws `ToolCancelled`.
  /// [onPage] says how many pages are done.
  Future<CompressReport> compress(
    OpenedPdf source,
    CompressLevel level, {
    required CancelToken cancel,
    void Function(int pagesDone, int pages)? onPage,
  });
}
