import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:material_ui/material_ui.dart';

/// Draws one page of an [OpenedPdf] small, to fill the box it is given. The
/// real one is PDFium through `pdfrx`; tests use a fake that paints a box with
/// the page number. The page is drawn as it is in the file: a turn the person
/// asks for is shown by the screen, which turns what this draws.
abstract interface class PdfPageThumbnails {
  Widget build(BuildContext context, OpenedPdf pdf, int pageNumber);
}
