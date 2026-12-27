import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/data/share_plus_document_sharer.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:document_app/features/pdf_tools/data/byte_range_signature_detector.dart';
import 'package:document_app/features/pdf_tools/data/channel_device_resources.dart';
import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/data/pdfrx_page_assembler.dart';
import 'package:document_app/features/pdf_tools/data/pdfrx_page_thumbnails.dart';
import 'package:document_app/features/pdf_tools/data/extract_operation.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/page_assembler.dart';
import 'package:document_app/features/pdf_tools/domain/pdf_page_thumbnails.dart';
import 'package:document_app/features/pdf_tools/domain/pdf_signature_detector.dart';
import 'package:document_app/features/pdf_tools/presentation/pdf_picker_sheet.dart';
import 'package:document_app/features/pdf_tools/presentation/extract_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/extract_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/features/pdf_viewer/data/pdfrx_opener.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:document_app/features/pdf_viewer/presentation/open_pdf_viewer.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the extract or delete screen for [initial] (from Files) or, from Tools, after the
/// person picks one of the PDFs of the library from a list ([initial] null; if
/// the list is closed nothing opens). The PDF is only read; the result is a new
/// document of the library.
///
/// The seams ([opener], [assembler], [resources], [signatures], [thumbnails],
/// [view], [sharer]) are for tests; the app uses PDFium through `pdfrx`,
/// Android's own readings of the free space and memory, and a read of the file
/// for a signature.
Future<void> openExtract(
  BuildContext context, {
  required DocumentLibrary library,
  Document? initial,
  PdfOpener opener = const PdfrxOpener(),
  PdfPageAssembler assembler = const PdfrxPageAssembler(),
  DeviceResources resources = const ChannelDeviceResources(),
  PdfSignatureDetector signatures = const ByteRangeSignatureDetector(),
  PdfPageThumbnails thumbnails = const PdfrxPageThumbnails(),
  PdfReadingView view = const PdfrxReadingView(),
  DocumentSharer? sharer,
}) async {
  final storage = library.storage;
  if (storage == null) return;
  var document = initial;
  if (document == null) {
    final all = await storage.documents.list(kinds: {DocumentKind.pdf});
    final candidates = [
      for (final d in all)
        if (!d.isScanWithoutPdf) d,
    ];
    if (!context.mounted) return;
    final chosen = await showPdfPickerSheet(
      context,
      candidates: candidates,
      room: 1,
      single: true,
      title: AppLocalizations.of(context).extractPickerTitle,
    );
    if (chosen == null || chosen.isEmpty || !context.mounted) return;
    document = chosen.first;
  }
  final path = storage.storage.exportsDirectory.path;
  final run = ToolRunController(runner: PdfToolRunner(storage: storage));
  final file = storage.storage.resolve(document.relativePath);
  final extract = ExtractController(
    document: document,
    file: file,
    opener: opener,
    resources: resources,
    resourcePath: path,
    signatures: signatures,
  );
  final share = sharer ?? SharePlusDocumentSharer(storage: storage.storage);
  try {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (screenContext) => ExtractScreen(
          extract: extract,
          run: run,
          thumbnails: thumbnails,
          createOperation: (title, keep, sourcePages, source, signed) =>
              PdfExtractOperation(
                title: title,
                keep: keep,
                sourcePages: sourcePages,
                opener: opener,
                assembler: assembler,
                resources: resources,
                resourcePath: path,
                signatures: signatures,
                signed: signed,
                source: source,
              ),
          onOpenResult: (made) => openPdfViewer(
            screenContext,
            library: library,
            document: made,
            opener: opener,
            view: view,
            sharer: sharer,
          ),
          onShareResult: (made) async {
            try {
              await share.share([made]);
            } catch (_) {
              if (screenContext.mounted) {
                showDoxoraSnackbar(
                  screenContext,
                  message: AppLocalizations.of(screenContext).filesActionFailed,
                );
              }
            }
          },
        ),
      ),
    );
  } finally {
    extract.dispose();
    run.dispose();
  }
}
