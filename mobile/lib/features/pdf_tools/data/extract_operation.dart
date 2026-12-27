import 'dart:io';

import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/tool_open.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/page_assembler.dart';
import 'package:document_app/features/pdf_tools/domain/pdf_signature_detector.dart';
import 'package:document_app/features/pdf_tools/domain/rotate_limits.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';

/// Extract or delete pages: some pages of a PDF in one new PDF.
///
/// Extract keeps the pages the person chose, Delete keeps the others; either
/// way the tool is given the pages to [keep] (1-based, in the order of the
/// source). It follows [PdfReorderOperation] step for step, because it saves the
/// same way and for the same reason (the engine cannot move or remove pages
/// inside one document, and the pages it would keep are the wrong ones):
///
/// 1. **Resources first** ([RotateResourceCheck]) on the size of the source.
/// 2. **A protected file is refused** before anything is made: the new file is a
///    new document that cannot carry the protection, and it is never made
///    without it silently (the screen says so before this is reached).
/// 3. **A signed file** ([PdfSignatureDetector]) must be agreed to: the result
///    is not the signed document and no signature of it counts as valid; the
///    original keeps its signature. No is a cancel.
/// 4. **The source** is the document the screen already has open (handed over)
///    or, if there is none (a retry), the file opened again.
/// 5. **Save** with [PdfPageAssembler.savePages]: the chosen pages are imported
///    into a new document, unchanged and not drawn again. What the new document
///    does not carry over is the bookmarks, page labels, forms, title and
///    author, and the destination of links to pages.
/// 6. **Check** by opening the result again: it has exactly the pages asked for
///    and each place holds the page it should: the same rotation and size and
///    the same text as that page of the source. Anything else is refused and
///    nothing is kept.
///
/// The file of the source is only read; the runner keeps the result or nothing.
class PdfExtractOperation implements PdfToolOperation {
  PdfExtractOperation({
    required this.title,
    required this.keep,
    required this.sourcePages,
    required this.opener,
    required this.assembler,
    required this.resources,
    required this.resourcePath,
    required this.signatures,
    this.signed,
    OpenedPdf? source,
    // A private field cannot be a named parameter of its own.
    // ignore: prefer_initializing_formals
  }) : _source = source;

  /// What the new document is called.
  final String title;

  /// The pages of the source that the new document gets (1-based, ascending):
  /// at least one, and fewer than all.
  final List<int> keep;

  /// How many pages the source had when the person chose.
  final int sourcePages;

  final PdfOpener opener;
  final PdfPageAssembler assembler;
  final DeviceResources resources;

  /// A path on the volume the work folder and the library are on.
  final String resourcePath;

  final PdfSignatureDetector signatures;

  /// Whether the source is signed, if the screen already knows; null means the
  /// tool looks for itself.
  final bool? signed;

  OpenedPdf? _source;

  /// The bar: the encoding has no progress, the writing has bytes.
  static const int totalUnits = 1000;

  @override
  String get id => 'extract';

  @override
  int get minInputs => 1;

  @override
  int? get maxInputs => 1;

  @override
  Set<DocumentKind> get inputKinds => const {DocumentKind.pdf};

  /// The open document the screen handed over, if the run never took it (a
  /// refusal or a cancel before the save): it is untouched and the screen can
  /// keep using it. Null once the run has used (and let go of) it.
  OpenedPdf? reclaim() {
    final source = _source;
    _source = null;
    return source;
  }

  @override
  Future<List<ToolOutputFile>> run(ToolContext context) async {
    var ascending = keep.isNotEmpty;
    for (var i = 0; i < keep.length; i++) {
      if (keep[i] < 1 || keep[i] > sourcePages) ascending = false;
      if (i > 0 && keep[i] <= keep[i - 1]) ascending = false;
    }
    if (!ascending || keep.length >= sourcePages) {
      throw const ToolException(
        ToolErrorCode.unknown,
        'the pages to keep must be some of the pages, not none and not all',
      );
    }
    final input = context.inputs.single.file;
    final sourceBytes = await input.length();
    final isSigned = signed ?? await _detect(input);
    await _checkResources(sourceBytes);
    context.throwIfCancelled();
    if (isSigned) await context.confirmSignedDocument();
    context.throwIfCancelled();

    final OpenedPdf source;
    final handed = _source;
    if (handed != null) {
      _source = null;
      source = handed;
    } else {
      source = await openToolInput(opener, context, 0);
    }
    final File file;
    final PdfFacts before;
    final List<String> beforeTexts;
    try {
      if (source.wasProtected) {
        throw const ToolException(
          ToolErrorCode.unknown,
          'a protected file cannot be extracted from: the new file would not '
          'be protected',
        );
      }
      if (source.pageCount != sourcePages) {
        throw ToolException(
          ToolErrorCode.inputChanged,
          'the source has ${source.pageCount} pages, $sourcePages were shown',
          0,
        );
      }
      before = await assembler.factsOf(source);
      beforeTexts = await assembler.pageTexts(source);
      context.throwIfCancelled();

      file = context.newFile('extracted.pdf');
      context.report(0, totalUnits, indeterminate: true);
      // The output is about the share of the source that is kept. Only the bar
      // is estimated, never a limit.
      final expected = sourceBytes * keep.length ~/ sourcePages;
      var lastStep = -1;
      await assembler.savePages(
        source,
        keep,
        file,
        cancel: context.cancel,
        onWritten: (written) {
          final step = expected <= 0 ? 0 : written * 200 ~/ expected;
          if (step == lastStep) return;
          lastStep = step;
          final share = expected <= 0 ? 1.0 : (written / expected);
          context.report(
            (totalUnits * share.clamp(0.0, 1.0)).round(),
            totalUnits,
          );
        },
      );
      context.throwIfCancelled();
    } finally {
      // Its memory is given back before the result is opened (the screen
      // opens the file again if it is needed).
      source.dispose();
    }

    await _verify(context, file, before, beforeTexts);
    return [ToolOutputFile(file: file, title: title, pageCount: keep.length)];
  }

  Future<bool> _detect(File file) async {
    try {
      return await signatures.isSigned(file);
    } catch (e) {
      throw ToolException(
        ToolErrorCode.inputUnreadable,
        'the file could not be read for a signature: ${e.runtimeType}',
        0,
      );
    }
  }

  /// Opens the result again and follows every kept page of the source to its
  /// place.
  Future<void> _verify(
    ToolContext context,
    File file,
    PdfFacts before,
    List<String> beforeTexts,
  ) async {
    Never invalid(String why) =>
        throw ToolException(ToolErrorCode.outputInvalid, why);
    final OpenedPdf out;
    try {
      out = await openToolFile(opener, context, 0, file.path);
    } on ToolException catch (e) {
      if (e.code == ToolErrorCode.inputUnreadable) {
        invalid('the result cannot be opened again: ${e.detail}');
      }
      rethrow;
    }
    try {
      if (out.pageCount != keep.length) {
        invalid('the result has ${out.pageCount} pages, ${keep.length} wanted');
      }
      final after = await assembler.factsOf(out);
      final texts = await assembler.pageTexts(out);
      for (var i = 0; i < keep.length; i++) {
        final from = keep[i] - 1;
        if (after.quarterTurns[i] != before.quarterTurns[from]) {
          invalid(
            'place ${i + 1} has rotation ${after.quarterTurns[i]}, '
            'page ${from + 1} of the source has ${before.quarterTurns[from]}',
          );
        }
        if (before.pageShapes.isNotEmpty &&
            after.pageShapes[i] != before.pageShapes[from]) {
          invalid(
            'place ${i + 1} is not the size of page ${from + 1} of the source',
          );
        }
        if (_same(texts[i]) != _same(beforeTexts[from])) {
          invalid(
            'place ${i + 1} does not have the text of page ${from + 1} of '
            'the source',
          );
        }
      }
    } finally {
      out.dispose();
    }
  }

  /// The text without the differences that do not matter (the spaces).
  static String _same(String text) =>
      text.split(RegExp(r'\s+')).join(' ').trim();

  Future<void> _checkResources(int sourceBytes) async {
    final ResourceSnapshot snapshot;
    try {
      snapshot = await resources.read(resourcePath);
    } catch (e) {
      throw ToolException(
        ToolErrorCode.resourcesUnknown,
        'the resources could not be read: ${e.runtimeType}',
      );
    }
    // A new document is written whole, signed or not.
    final verdict = RotateResourceCheck.evaluate(sourceBytes, snapshot);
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
