import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/tool_open.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/page_assembler.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';

/// Merge: the pages of two or more PDFs, in the order given, in one new PDF.
///
/// 1. **Resources first.** The free space and the available memory are read and
///    compared with what the inputs need ([MergeResourceCheck]); if either is
///    not enough the tool stops before it opens or writes anything.
/// 2. **Open every input.** A protected one asks for its password through the
///    context (asked again if it was wrong; never kept here). When all are open
///    and one was protected, the person must agree that the result is not
///    protected; no is a cancel.
/// 3. **Save** with [PdfPageAssembler.save] (`saveTo`, never `encodePdf`), into
///    the run's work folder; the encoding step has no progress and says so.
/// 4. **Check** that the file has the pages of all the inputs together.
///
/// The inputs are only read; the runner keeps the result or nothing.
class PdfMergeOperation implements PdfToolOperation {
  PdfMergeOperation({
    required this.title,
    required this.opener,
    required this.assembler,
    required this.resources,
    required this.resourcePath,
  });

  /// What the new document is called.
  final String title;
  final PdfOpener opener;
  final PdfPageAssembler assembler;
  final DeviceResources resources;

  /// A path on the volume the work folder and the library are on.
  final String resourcePath;

  // The bar: opening takes the first tenth, saving the rest.
  /// The bar has [totalUnits] steps: the first [openUnits] are the opening of
  /// the inputs, the rest the writing of the result.
  static const int totalUnits = 1000;
  static const int openUnits = 100;

  @override
  String get id => 'merge';

  @override
  int get minInputs => 2;

  @override
  int? get maxInputs => MergeLimits.maxFiles;

  @override
  Set<DocumentKind> get inputKinds => const {DocumentKind.pdf};

  @override
  Future<List<ToolOutputFile>> run(ToolContext context) async {
    var sum = 0;
    for (final input in context.inputs) {
      sum += await input.file.length();
    }
    await _checkResources(sum);
    context.throwIfCancelled();

    final opened = <OpenedPdf>[];
    try {
      for (var i = 0; i < context.inputs.length; i++) {
        context.throwIfCancelled();
        context.report(openUnits * i ~/ context.inputs.length, totalUnits);
        opened.add(await openToolInput(opener, context, i));
      }
      context.report(openUnits, totalUnits);
      if (opened.any((pdf) => pdf.wasProtected)) {
        await context.confirmUnprotectedResult();
      }
      context.throwIfCancelled();

      var pages = 0;
      for (final pdf in opened) {
        pages += pdf.pageCount;
      }
      final file = context.newFile('merged.pdf');
      // The encoding has no progress to show: the bar waits and says so.
      context.report(openUnits, totalUnits, indeterminate: true);
      var lastStep = -1;
      await assembler.save(
        opened,
        file,
        cancel: context.cancel,
        onWritten: (written) {
          // At most about two hundred reports: the screen need not redraw for
          // every chunk of 64 KB.
          final step = sum <= 0 ? 0 : written * 200 ~/ sum;
          if (step == lastStep) return;
          lastStep = step;
          final share = sum <= 0 ? 1.0 : (written / sum).clamp(0.0, 1.0);
          context.report(
            openUnits + ((totalUnits - openUnits) * share).round(),
            totalUnits,
          );
        },
      );
      context.throwIfCancelled();

      // The sources are let go before the result is opened to check it.
      for (final pdf in opened) {
        pdf.dispose();
      }
      opened.clear();
      final found = await assembler.countPages(file);
      if (found != pages) {
        throw ToolException(
          ToolErrorCode.outputInvalid,
          'the result has $found pages, the inputs have $pages',
        );
      }
      return [ToolOutputFile(file: file, title: title, pageCount: pages)];
    } finally {
      for (final pdf in opened) {
        pdf.dispose();
      }
    }
  }

  Future<void> _checkResources(int sum) async {
    final ResourceSnapshot snapshot;
    try {
      snapshot = await resources.read(resourcePath);
    } catch (e) {
      throw ToolException(
        ToolErrorCode.resourcesUnknown,
        'the resources could not be read: ${e.runtimeType}',
      );
    }
    final verdict = MergeResourceCheck.evaluate(sum, snapshot);
    switch (verdict.kind) {
      case MergeResourceVerdictKind.ok:
        return;
      case MergeResourceVerdictKind.notEnoughSpace:
        throw ToolException(
          ToolErrorCode.notEnoughSpace,
          'space',
          null,
          verdict.needed,
          verdict.available,
        );
      case MergeResourceVerdictKind.notEnoughMemory:
        throw ToolException(
          ToolErrorCode.notEnoughMemory,
          'memory',
          null,
          verdict.needed,
          verdict.available,
        );
    }
  }
}
