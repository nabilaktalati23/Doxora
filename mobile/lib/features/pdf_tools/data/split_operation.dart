import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/pdf_tools/data/tool_open.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/page_assembler.dart';
import 'package:document_app/features/pdf_tools/domain/page_ranges.dart';
import 'package:document_app/features/pdf_tools/domain/split_limits.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';

/// Split: one PDF into several, either one per range of pages or one per page.
///
/// 1. **Resources first** ([SplitResourceCheck]): not enough free space or
///    memory stops it before anything is opened or written.
/// 2. **Open the source** once (a protected one asks for its password through
///    the context). Its page count turns the ranges, or Every page, into the
///    parts; a page after the last, or more than [SplitLimits.maxOutputs]
///    parts, is refused before anything is written. If the source was
///    protected the person must agree that the outputs are not.
/// 3. **One output per part**, in the work folder, each saved with `saveTo`
///    ([PdfPageAssembler.savePages]) and reopened to count its pages. After the
///    third output, then every fifth, the free space is read again and the sum
///    of the outputs projected ([SplitSpaceGuard]): the run stops before the
///    disk is full, and asks once if the outputs will be far larger than the
///    source.
///
/// The source is only read; the runner keeps all the outputs or none, so a
/// failure or a cancel in the middle leaves nothing.
class PdfSplitOperation implements PdfToolOperation {
  PdfSplitOperation({
    required this.mode,
    required this.baseName,
    required this.opener,
    required this.assembler,
    required this.resources,
    required this.resourcePath,
    this.ranges = const [],
  });

  final SplitMode mode;

  /// The name the outputs are called after; `_part_001` or `_page_007` follows.
  final String baseName;

  /// The ranges, for [SplitMode.ranges]; already read and free of overlaps.
  final List<PageRange> ranges;

  final PdfOpener opener;
  final PdfPageAssembler assembler;
  final DeviceResources resources;

  /// A path on the volume the work folder and the library are on.
  final String resourcePath;

  @override
  String get id => 'split';

  @override
  int get minInputs => 1;

  @override
  int? get maxInputs => 1;

  @override
  Set<DocumentKind> get inputKinds => const {DocumentKind.pdf};

  @override
  Future<List<ToolOutputFile>> run(ToolContext context) async {
    final sourceBytes = await context.inputs.single.file.length();
    final first = await _readResources();
    final verdict = SplitResourceCheck.evaluate(sourceBytes, first);
    switch (verdict.kind) {
      case MergeResourceVerdictKind.ok:
        break;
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
    context.throwIfCancelled();

    final source = await openToolInput(opener, context, 0);
    try {
      final plan = _plan(source.pageCount);
      if (source.wasProtected) await context.confirmUnprotectedResult();
      context.throwIfCancelled();

      final titles = SplitNaming.titles(baseName, plan);
      final guard = SplitSpaceGuard(
        sourceBytes: sourceBytes,
        totalOutputs: plan.length,
      );
      final outputs = <ToolOutputFile>[];
      var bytes = 0;
      context.report(0, plan.length);
      for (var i = 0; i < plan.length; i++) {
        context.throwIfCancelled();
        final part = plan.parts[i];
        final file = context.newFile('part_${i + 1}.pdf');
        await assembler.savePages(
          source,
          part.pages,
          file,
          cancel: context.cancel,
        );
        final found = await assembler.countPages(file);
        if (found != part.pages.length) {
          throw ToolException(
            ToolErrorCode.outputInvalid,
            'part ${i + 1} has $found pages, it should have '
            '${part.pages.length}',
          );
        }
        final size = await file.length();
        bytes += size;
        outputs.add(
          ToolOutputFile(
            file: file,
            title: titles[i],
            pageCount: part.pages.length,
          ),
        );
        context.report(i + 1, plan.length);

        if (guard.shouldCheck(i + 1, size)) {
          final now = await _readResources();
          final decision = guard.judge(
            done: i + 1,
            bytesSoFar: bytes,
            freeBytes: now.freeBytes,
          );
          switch (decision.kind) {
            case SpaceGuardKind.ok:
              break;
            case SpaceGuardKind.notEnoughSpace:
              throw ToolException(
                ToolErrorCode.notEnoughSpace,
                'space while splitting',
                null,
                decision.neededBytes,
                decision.availableBytes,
              );
            case SpaceGuardKind.growth:
              await context.confirmLargeResult(decision.projectedTotalBytes);
          }
        }
      }
      return outputs;
    } finally {
      source.dispose();
    }
  }

  /// The parts of the split for a source of [pageCount] pages.
  PagePlan _plan(int pageCount) {
    final PagePlan plan;
    switch (mode) {
      case SplitMode.everyPage:
        plan = PagePlan.everyPage(pageCount);
      case SplitMode.ranges:
        if (ranges.isEmpty) {
          throw const ToolException(ToolErrorCode.unknown, 'no ranges');
        }
        for (final range in ranges) {
          if (range.end > pageCount) {
            throw ToolException(
              ToolErrorCode.pagesOutOfRange,
              range.toString(),
              null,
              null,
              pageCount,
            );
          }
        }
        plan = PagePlan.ofRanges(ranges);
    }
    if (plan.length > SplitLimits.maxOutputs) {
      throw ToolException(
        ToolErrorCode.tooManyOutputs,
        '${plan.length} outputs',
        null,
        plan.length,
        SplitLimits.maxOutputs,
      );
    }
    return plan;
  }

  Future<ResourceSnapshot> _readResources() async {
    try {
      return await resources.read(resourcePath);
    } catch (e) {
      throw ToolException(
        ToolErrorCode.resourcesUnknown,
        'the resources could not be read: ${e.runtimeType}',
      );
    }
  }
}
