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

/// Rotate: some pages of a PDF turned by quarter turns, in one new PDF.
///
/// 1. **Resources first** ([RotateResourceCheck]): not enough free space or
///    memory stops it before anything is opened or written.
/// 2. **A signed file** ([PdfSignatureDetector]) must be agreed to: the result
///    is not the signed document, no signature of it counts as valid, and the
///    original keeps its signature. No is a cancel. The save is incremental so
///    that the signed bytes stay exactly as they were.
/// 3. **The source** is the document the screen already has open (handed over,
///    so that it is not opened twice and the memory stays near its size) or, if
///    there is none (a retry), the file opened again, asking for its password
///    if it has one.
/// 4. **Save** with [PdfPageAssembler.saveRotated]: the pages are turned in the
///    document itself, so bookmarks, page labels, forms, title, links and the
///    protection are kept; only each page's `/Rotate` changes. The pictures and
///    the content are not drawn or compressed again.
/// 5. **Check** by opening the result again (a protected one asks for its
///    password again): it has the same pages, every page has exactly the
///    rotation that was asked for, its bookmarks are as many as the source's,
///    and it is protected if the source was. Anything else is refused and
///    nothing is kept.
///
/// The file of the source is only read; the runner keeps the result or nothing.
class PdfRotateOperation implements PdfToolOperation {
  PdfRotateOperation({
    required this.title,
    required this.quarterTurns,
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

  /// For each page of the source, how many quarter turns clockwise to add to
  /// it (0 to 3); at least one page must be turned.
  final List<int> quarterTurns;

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
  String get id => 'rotate';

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
    if (quarterTurns.every((turns) => turns & 3 == 0)) {
      throw const ToolException(ToolErrorCode.unknown, 'no page is turned');
    }
    final input = context.inputs.single.file;
    final sourceBytes = await input.length();
    final isSigned = signed ?? await _detect(input);
    await _checkResources(sourceBytes, isSigned);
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
    final bool wasProtected;
    final PdfFacts before;
    try {
      pages = source.pageCount;
      wasProtected = source.wasProtected;
      if (pages != quarterTurns.length) {
        throw ToolException(
          ToolErrorCode.inputChanged,
          'the source has $pages pages, ${quarterTurns.length} were planned',
          0,
        );
      }
      before = await assembler.factsOf(source);
      context.throwIfCancelled();

      file = context.newFile('rotated.pdf');
      context.report(0, totalUnits, indeterminate: true);
      // The output is about the size of the source; an incremental one up to
      // twice that. Only the bar is estimated, never a limit.
      final expected = sourceBytes * (isSigned ? 2 : 1);
      var lastStep = -1;
      await assembler.saveRotated(
        source,
        quarterTurns,
        file,
        cancel: context.cancel,
        incremental: isSigned,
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
      // The pages of this document were turned in memory: it is never used
      // again, and its memory is given back before the result is opened.
      source.dispose();
    }

    await _verify(context, file, pages, wasProtected, before);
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

  /// Opens the result again and compares it with what was asked for.
  Future<void> _verify(
    ToolContext context,
    File file,
    int pages,
    bool wasProtected,
    PdfFacts before,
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
      if (wasProtected && !out.wasProtected) {
        invalid('the result is not protected, the source is');
      }
      final after = await assembler.factsOf(out);
      for (var i = 0; i < pages; i++) {
        final want = (before.quarterTurns[i] + quarterTurns[i]) & 3;
        if (after.quarterTurns[i] != want) {
          invalid(
            'page ${i + 1} has rotation ${after.quarterTurns[i]}, '
            'it should have $want',
          );
        }
      }
      if (after.outlineNodes != before.outlineNodes) {
        invalid(
          'the result has ${after.outlineNodes} bookmarks, '
          'the source ${before.outlineNodes}',
        );
      }
    } finally {
      out.dispose();
    }
  }

  Future<void> _checkResources(int sourceBytes, bool isSigned) async {
    final ResourceSnapshot snapshot;
    try {
      snapshot = await resources.read(resourcePath);
    } catch (e) {
      throw ToolException(
        ToolErrorCode.resourcesUnknown,
        'the resources could not be read: ${e.runtimeType}',
      );
    }
    final verdict = RotateResourceCheck.evaluate(
      sourceBytes,
      snapshot,
      signed: isSigned,
    );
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
