import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/data/share_plus_document_sharer.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:document_app/features/pdf_viewer/data/pdfrx_opener.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:document_app/features/pdf_viewer/presentation/pdf_viewer_controller.dart';
import 'package:document_app/features/pdf_viewer/presentation/pdf_viewer_screen.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the PDF of [document] in the viewer. The file is only read.
///
/// The seams ([opener], [view], [sharer]) are for tests; the app uses PDFium
/// through `pdfrx` and the share sheet of the system.
Future<void> openPdfViewer(
  BuildContext context, {
  required DocumentLibrary library,
  required Document document,
  PdfOpener opener = const PdfrxOpener(),
  PdfReadingView view = const PdfrxReadingView(),
  DocumentSharer? sharer,
}) async {
  final storage = library.storage;
  if (storage == null) return;
  final controller = PdfViewerController(
    document: document,
    file: storage.storage.resolve(document.relativePath),
    opener: opener,
    documents: storage.documents,
  );
  final share = sharer ?? SharePlusDocumentSharer(storage: storage.storage);
  try {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Builder(
          builder: (viewerContext) => PdfViewerScreen(
            controller: controller,
            view: view,
            onShare: () async {
              try {
                await share.share([document]);
              } catch (_) {
                if (viewerContext.mounted) {
                  showDoxoraSnackbar(
                    viewerContext,
                    message: AppLocalizations.of(viewerContext)
                        .filesActionFailed,
                  );
                }
              }
            },
          ),
        ),
      ),
    );
  } finally {
    controller.dispose();
  }
}
