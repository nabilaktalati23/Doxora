import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/editor/presentation/document_editor_screen.dart';
import 'package:document_app/features/pdf_viewer/presentation/open_pdf_viewer.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Opens a document of the library the way a press on it in Files does: a scan
/// in the editor, a PDF in the viewer; any other kind says honestly that it
/// cannot be opened yet.
void openLibraryDocument(
  BuildContext context, {
  required DocumentLibrary library,
  required Document document,
}) {
  if (document.source == DocumentSource.scan) {
    openDocumentEditor(
      context,
      library: library,
      documentId: document.id,
      processor: const DartImageProcessor(),
    );
  } else if (document.kind == DocumentKind.pdf) {
    openPdfViewer(context, library: library, document: document);
  } else {
    showDoxoraSnackbar(
      context,
      message: AppLocalizations.of(context).filesPreviewNotAvailable,
    );
  }
}
