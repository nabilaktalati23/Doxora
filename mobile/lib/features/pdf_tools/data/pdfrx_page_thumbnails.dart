import 'package:document_app/features/pdf_tools/domain/pdf_page_thumbnails.dart';
import 'package:document_app/features/pdf_viewer/data/pdfrx_opener.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

/// [PdfPageThumbnails] with the `pdfrx` page widget: a page is drawn when it
/// comes into view and let go of when it leaves (the 200 pages of a 218 MB file
/// took 1.0 s and about 10 MB on the TECNO CM5), on a plain white sheet.
class PdfrxPageThumbnails implements PdfPageThumbnails {
  const PdfrxPageThumbnails({this.maximumDpi = 110});

  /// The most the page is drawn with; a thumbnail needs far less.
  final double maximumDpi;

  @override
  Widget build(BuildContext context, OpenedPdf pdf, int pageNumber) {
    final opened = pdf as PdfrxOpenedPdf;
    return PdfPageView(
      document: opened.document,
      pageNumber: pageNumber,
      maximumDpi: maximumDpi,
      decoration: const BoxDecoration(color: Color(0xFFFFFFFF)),
    );
  }
}
