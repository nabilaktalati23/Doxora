import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/channel_device_resources.dart';
import 'package:document_app/features/pdf_tools/data/pdf_tool_runner.dart';
import 'package:document_app/features/pdf_tools/data/pdfrx_page_assembler.dart';
import 'package:document_app/features/pdf_tools/data/split_operation.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/page_assembler.dart';
import 'package:document_app/features/pdf_tools/presentation/split_controller.dart';
import 'package:document_app/features/pdf_tools/presentation/split_screen.dart';
import 'package:document_app/features/pdf_tools/presentation/tool_run_controller.dart';
import 'package:document_app/features/pdf_viewer/data/pdfrx_opener.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the split screen with [initial] already chosen (from Files) or empty
/// with the list of PDFs open at once ([pickAtStart], from Tools). The PDF is
/// only read; the result is new documents of the library.
///
/// The seams ([opener], [assembler], [resources]) are for tests; the app uses
/// PDFium through `pdfrx` and Android's own readings of the free space and
/// memory.
Future<void> openSplit(
  BuildContext context, {
  required DocumentLibrary library,
  Document? initial,
  bool pickAtStart = false,
  PdfOpener opener = const PdfrxOpener(),
  PdfPageAssembler assembler = const PdfrxPageAssembler(),
  DeviceResources resources = const ChannelDeviceResources(),
}) async {
  final storage = library.storage;
  if (storage == null) return;
  final path = storage.storage.exportsDirectory.path;
  final run = ToolRunController(runner: PdfToolRunner(storage: storage));
  final split = SplitController(
    opener: opener,
    resources: resources,
    resourcePath: path,
    resolvePath: (document) =>
        storage.storage.resolve(document.relativePath).path,
    loadLibrary: () => storage.documents.list(kinds: {DocumentKind.pdf}),
    initial: initial,
  );
  try {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SplitScreen(
          split: split,
          run: run,
          pickAtStart: pickAtStart,
          createOperation: (s) => PdfSplitOperation(
            mode: s.mode,
            baseName: s.title,
            ranges: s.ranges,
            opener: opener,
            assembler: assembler,
            resources: resources,
            resourcePath: path,
          ),
        ),
      ),
    );
  } finally {
    split.dispose();
    run.dispose();
  }
}
