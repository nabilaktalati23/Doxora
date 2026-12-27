import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/data/share_plus_document_sharer.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:document_app/features/editor/data/storage_final_renderer.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/export/data/document_export_service.dart';
import 'package:document_app/features/export/data/file_picker_phone_file_saver.dart';
import 'package:document_app/features/export/data/share_plus_share_sheet.dart';
import 'package:document_app/features/export/domain/export_models.dart';
import 'package:document_app/features/export/domain/export_name.dart';
import 'package:document_app/features/export/presentation/completion_screen.dart';
import 'package:document_app/features/export/presentation/export_controller.dart';
import 'package:document_app/features/pdf_viewer/data/pdfrx_opener.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:document_app/features/pdf_viewer/presentation/open_pdf_viewer.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the completion screen for the scan the editor has open (Done).
///
/// Nothing is exported by opening it. The seams ([service], [saver], [sharer],
/// [sheet]) are for tests; the app uses the real ones.
Future<void> openCompletion(
  BuildContext context, {
  required DocumentLibrary library,
  required DocumentEditorController editor,
  ImageProcessor processor = const DartImageProcessor(),
  ExportService? service,
  PhoneFileSaver? saver,
  DocumentSharer? sharer,
  ShareSheet? sheet,
  PdfOpener pdfOpener = const PdfrxOpener(),
  PdfReadingView pdfView = const PdfrxReadingView(),
}) async {
  final storage = library.storage;
  if (storage == null) return;
  final document = await storage.documents.get(editor.documentId);
  if (!context.mounted) return;
  final controller = ExportController(
    documentId: editor.documentId,
    pageIds: [for (final page in editor.pages) page.id],
    initialName: ExportName.suggest(document?.title ?? ''),
    service:
        service ??
        DocumentExportService(
          storage: storage,
          renderer: StorageFinalRenderer(
            storage: storage,
            processor: processor,
          ),
          shareSheet: sheet ?? const SharePlusShareSheet(),
        ),
    documents: storage.documents,
    sharer: sharer ?? SharePlusDocumentSharer(storage: storage.storage),
    phoneSaver: saver ?? const FilePickerPhoneFileSaver(),
    openPdf: (saved) => storage.storage.openRead(saved.relativePath),
  );
  try {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (screenContext) => CompletionScreen(
          export: controller,
          editor: editor,
          // Open file: the PDF that was just saved, in the viewer.
          onOpenFile: (saved) => openPdfViewer(
            screenContext,
            library: library,
            document: saved,
            opener: pdfOpener,
            view: pdfView,
            sharer: sharer,
          ),
        ),
      ),
    );
  } finally {
    controller.dispose();
  }
}
