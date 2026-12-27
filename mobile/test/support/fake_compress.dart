import 'dart:async';

import 'package:document_app/features/pdf_tools/domain/compress_level.dart';
import 'package:document_app/features/pdf_tools/domain/image_compressor.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';

/// A [PdfImageCompressor] for tests: it changes nothing and reports what it is
/// told to, so that the tool around it can be tested alone.
class FakeCompressor implements PdfImageCompressor {
  FakeCompressor({
    this.report = const CompressReport(
      images: 12,
      replaced: 12,
      skipped: 0,
      failed: 0,
      bytesBefore: 1000000,
      bytesAfter: 400000,
    ),
  });

  /// What the compression says it did.
  CompressReport report;

  /// Every call: the level asked for.
  final List<CompressLevel> calls = [];

  /// If set, the compression waits for this.
  Completer<void>? gate;

  /// Called when a compression starts.
  void Function()? onStart;

  /// If set, the compression throws this.
  Object? failure;

  @override
  Future<CompressReport> compress(
    OpenedPdf source,
    CompressLevel level, {
    required CancelToken cancel,
    void Function(int pagesDone, int pages)? onPage,
  }) async {
    calls.add(level);
    onStart?.call();
    final wait = gate;
    if (wait != null) await wait.future;
    if (cancel.isCancelled) throw const ToolCancelled();
    final error = failure;
    if (error != null) throw error;
    for (var i = 1; i <= source.pageCount; i++) {
      onPage?.call(i, source.pageCount);
    }
    return report;
  }
}
