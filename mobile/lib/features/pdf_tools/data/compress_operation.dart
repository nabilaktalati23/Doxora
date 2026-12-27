import 'dart:io';

import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/tool_open.dart';
import 'package:document_app/features/pdf_tools/domain/compress_level.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/image_compressor.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/page_assembler.dart';
import 'package:document_app/features/pdf_tools/domain/pdf_signature_detector.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';

/// Compress: the images of a PDF written again, smaller, in one new PDF.
///
/// 1. **Limits first** ([CompressLimits]): a file above the largest the tool
///    takes, or not enough free space or memory, stops it before anything is
///    opened or written.
/// 2. **A protected file is refused** before anything is made (the screen says
///    so at once): this was not tried with a protected file, and the tool does
///    not take it.
/// 3. **A signed file** ([PdfSignatureDetector]) must be agreed to: the file is
///    saved whole, so the new one is not the signed document and no signature of
///    it counts as valid; the original keeps its signature. No is a cancel.
/// 4. **The source** is opened here (the screen keeps nothing open, so the
///    memory is the one document).
/// 5. **The images** are written again by [PdfImageCompressor] in the document
///    itself, one image at a time, so everything else it holds (text, vector
///    drawings, bookmarks, links, page labels, forms, metadata) is as it was;
///    nothing is drawn as a picture. If not one image could be made smaller the
///    tool says so and makes no file.
/// 6. **Save** with [PdfPageAssembler.saveDocument]; if the new file is not at
///    least [CompressLimits.minSaving] smaller than the source (an image used by
///    several pages can make it bigger) it is refused and nothing is kept.
/// 7. **Check** by opening the result again: the same pages, each with the same
///    rotation, size and text, and the same number of bookmarks. Anything else
///    is refused and nothing is kept.
///
/// The file of the source is only read; the runner keeps the result or nothing.
class PdfCompressOperation implements PdfToolOperation {
  PdfCompressOperation({
    required this.title,
    required this.level,
    required this.opener,
    required this.assembler,
    required this.compressor,
    required this.resources,
    required this.resourcePath,
    required this.signatures,
    this.signed,
  });

  /// What the new document is called.
  final String title;
  final CompressLevel level;

  final PdfOpener opener;
  final PdfPageAssembler assembler;
  final PdfImageCompressor compressor;
  final DeviceResources resources;

  /// A path on the volume the work folder and the library are on.
  final String resourcePath;

  final PdfSignatureDetector signatures;

  /// Whether the source is signed, if the screen already knows; null means the
  /// tool looks for itself.
  final bool? signed;

  /// The bar: the images take the first 800 units, the writing the rest.
  static const int totalUnits = 1000;
  static const int _imageUnits = 800;

  @override
  String get id => 'compress';

  @override
  int get minInputs => 1;

  @override
  int? get maxInputs => 1;

  @override
  Set<DocumentKind> get inputKinds => const {DocumentKind.pdf};

  @override
  Future<List<ToolOutputFile>> run(ToolContext context) async {
    final input = context.inputs.single.file;
    final sourceBytes = await input.length();
    if (CompressResourceCheck.tooLarge(sourceBytes)) {
      throw ToolException(
        ToolErrorCode.tooLarge,
        'the file is above the largest the tool takes',
        0,
        sourceBytes,
        CompressLimits.maxSourceBytes,
      );
    }
    final isSigned = signed ?? await _detect(input);
    await _checkResources(sourceBytes);
    context.throwIfCancelled();
    if (isSigned) await context.confirmSignedDocument();
    context.throwIfCancelled();

    final OpenedPdf source = await openToolInput(opener, context, 0);
    final File file;
    final int pages;
    final PdfFacts before;
    final List<String> beforeTexts;
    try {
      if (source.wasProtected) {
        throw const ToolException(
          ToolErrorCode.unknown,
          'a protected file cannot be compressed',
        );
      }
      pages = source.pageCount;
      before = await assembler.factsOf(source);
      beforeTexts = await assembler.pageTexts(source);
      context.throwIfCancelled();

      context.report(0, totalUnits);
      final report = await compressor.compress(
        source,
        level,
        cancel: context.cancel,
        onPage: (done, total) => context.report(
          total <= 0 ? 0 : _imageUnits * done ~/ total,
          totalUnits,
        ),
      );
      context.throwIfCancelled();
      if (report.replaced == 0) {
        throw ToolException(
          ToolErrorCode.nothingSmaller,
          'no image could be made smaller (${report.images} images, '
          '${report.skipped} left alone, ${report.failed} failed)',
        );
      }

      file = context.newFile('compressed.pdf');
      context.report(_imageUnits, totalUnits, indeterminate: true);
      // The output is about what the images come to; only the bar is
      // estimated, never a limit.
      final expected = (sourceBytes - report.bytesBefore + report.bytesAfter)
          .clamp(1, sourceBytes);
      var lastStep = -1;
      await assembler.saveDocument(
        source,
        file,
        cancel: context.cancel,
        onWritten: (written) {
          final step = written * 100 ~/ expected;
          if (step == lastStep) return;
          lastStep = step;
          final share = (written / expected).clamp(0.0, 1.0);
          context.report(
            _imageUnits + ((totalUnits - _imageUnits) * share).round(),
            totalUnits,
          );
        },
      );
      context.throwIfCancelled();
    } finally {
      // The images were changed in memory: it is never used again, and its
      // memory is given back before the result is opened.
      source.dispose();
    }

    final outBytes = await file.length();
    if (outBytes > sourceBytes * (1 - CompressLimits.minSaving)) {
      throw ToolException(
        ToolErrorCode.nothingSmaller,
        'the new file is $outBytes bytes, the source $sourceBytes',
      );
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

  /// Opens the result again and compares it with the source page by page.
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
        if (after.quarterTurns[i] != before.quarterTurns[i]) {
          invalid(
            'page ${i + 1} has rotation ${after.quarterTurns[i]}, '
            'the source ${before.quarterTurns[i]}',
          );
        }
        if (before.pageShapes.isNotEmpty &&
            after.pageShapes[i] != before.pageShapes[i]) {
          invalid('page ${i + 1} is not the size of the source page');
        }
        if (_same(texts[i]) != _same(beforeTexts[i])) {
          invalid('page ${i + 1} does not have the text of the source page');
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
    final verdict = CompressResourceCheck.evaluate(sourceBytes, snapshot);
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
