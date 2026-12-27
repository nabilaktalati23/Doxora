import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/data/share_plus_document_sharer.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:document_app/features/pdf_tools/data/channel_device_resources.dart';
import 'package:document_app/features/pdf_tools/data/merge_operation.dart';
import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/data/pdfrx_page_assembler.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/page_assembler.dart';
import 'package:document_app/features/pdf_tools/presentation/merge_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/merge_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/features/pdf_viewer/data/pdfrx_opener.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:document_app/features/pdf_viewer/presentation/open_pdf_viewer.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the merge screen with [initial] already in the list (from Files, in
/// the order they were selected) or empty with the list of PDFs open at once
/// ([pickAtStart], from Tools). The PDFs are only read; the result is a new
/// document of the library.
///
/// The seams ([opener], [assembler], [resources], [view], [sharer]) are for
/// tests; the app uses PDFium through `pdfrx` and Android's own readings of the
/// free space and memory.
Future<void> openMerge(
  BuildContext context, {
  required DocumentLibrary library,
  List<Document> initial = const [],
  bool pickAtStart = false,
  PdfOpener opener = const PdfrxOpener(),
  PdfPageAssembler assembler = const PdfrxPageAssembler(),
  DeviceResources resources = const ChannelDeviceResources(),
  PdfReadingView view = const PdfrxReadingView(),
  DocumentSharer? sharer,
}) async {
  final storage = library.storage;
  if (storage == null) return;
  final path = storage.storage.exportsDirectory.path;
  final run = ToolRunController(runner: PdfToolRunner(storage: storage));
  final merge = MergeController(
    resources: resources,
    resourcePath: path,
    loadLibrary: () => storage.documents.list(kinds: {DocumentKind.pdf}),
    initial: initial,
  );
  final share = sharer ?? SharePlusDocumentSharer(storage: storage.storage);
  try {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (screenContext) => MergeScreen(
          merge: merge,
          run: run,
          pickAtStart: pickAtStart,
          createOperation: (title) => PdfMergeOperation(
            title: title,
            opener: opener,
            assembler: assembler,
            resources: resources,
            resourcePath: path,
          ),
          onOpenResult: (document) => openPdfViewer(
            screenContext,
            library: library,
            document: document,
            opener: opener,
            view: view,
            sharer: sharer,
          ),
          onShareResult: (document) async {
            try {
              await share.share([document]);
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
    merge.dispose();
    run.dispose();
  }
}
