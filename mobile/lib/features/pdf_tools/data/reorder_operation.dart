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

/// Reorder: the pages of a PDF in a new order, in one new PDF.
///
/// 1. **Resources first** ([RotateResourceCheck]): not enough free space or
///    memory stops it before anything is opened or written.
/// 2. **A protected file is refused** before anything is made: the new file is
///    a new document that cannot carry the protection, and it is never made
///    without it silently (the screen says so before this is reached).
/// 3. **A signed file** ([PdfSignatureDetector]) must be agreed to: the result
///    is not the signed document and no signature of it counts as valid; the
///    original keeps its signature. No is a cancel.
/// 4. **The source** is the document the screen already has open (handed over,
///    so that it is not opened twice) or, if there is none (a retry), the file
///    opened again.
/// 5. **Save** with [PdfPageAssembler.savePages]: the pages are imported into a
///    new document in the order asked for, unchanged and not drawn again (the
///    pictures and content keep their bytes and each page its rotation). The
///    pages of a document cannot be moved inside it with this engine (the
///    order stays as it was), which is why the result is a new document; what
///    it does not carry over is the bookmarks, page labels, forms and title.
/// 6. **Check** by opening the result again: it has the same pages, and every
///    place holds the page it should: the same rotation and size and the same
///    text as that page of the source. Anything else is refused and nothing is
///    kept. (A scanned page has no text and one of its size cannot be told from
///    another's by this check.)
///
/// The file of the source is only read; the runner keeps the result or nothing.
class PdfReorderOperation implements PdfToolOperation {
  PdfReorderOperation({
    required this.title,
    required this.order,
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

  /// For each place of the result, the number (1-based) of the page of the
  /// source that goes there; at least one page must change place.
  final List<int> order;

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
  String get id => 'reorder';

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
    var moved = false;
    for (var i = 0; i < order.length; i++) {
      if (order[i] != i + 1) moved = true;
    }
    if (!moved) {
      throw const ToolException(ToolErrorCode.unknown, 'no page is moved');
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
    final int pages;
    final PdfFacts before;
    final List<String> beforeTexts;
    try {
      pages = source.pageCount;
      if (source.wasProtected) {
        throw const ToolException(
          ToolErrorCode.unknown,
          'a protected file cannot be reordered: the new file would not be '
          'protected',
        );
      }
      if (pages != order.length) {
        throw ToolException(
          ToolErrorCode.inputChanged,
          'the source has $pages pages, ${order.length} were planned',
          0,
        );
      }
      before = await assembler.factsOf(source);
      beforeTexts = await assembler.pageTexts(source);
      context.throwIfCancelled();

      file = context.newFile('reordered.pdf');
      context.report(0, totalUnits, indeterminate: true);
      // The output is about the size of the source. Only the bar is estimated,
      // never a limit.
      final expected = sourceBytes;
      var lastStep = -1;
      await assembler.savePages(
        source,
        order,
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

    await _verify(context, file, pages, before, beforeTexts);
    return [ToolOutputFile(file: file, title: title, pageCount: pages)];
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

  /// Opens the result again and follows every page of the source to its place.
  Future<void> _verify(
    ToolContext context,
    File file,
    int pages,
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
      if (out.pageCount != pages) {
        invalid('the result has ${out.pageCount} pages, the source $pages');
      }
      final after = await assembler.factsOf(out);
      final texts = await assembler.pageTexts(out);
      for (var i = 0; i < pages; i++) {
        final from = order[i] - 1;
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
