import 'dart:async';
import 'dart:io';

import 'package:document_app/features/pdf_tools/domain/page_assembler.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_viewer/data/pdfrx_opener.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:pdfrx/pdfrx.dart';

/// [PdfPageAssembler] on PDFium through `pdfrx`: the pages of the open sources
/// are set on a new document, which is saved with `saveTo`. PDFium encodes into
/// a temporary file and hands the bytes over in chunks of 64 KB, so the memory
/// does not grow with the result as it does with `encodePdf`.
class PdfrxPageAssembler implements PdfPageAssembler {
  const PdfrxPageAssembler();

  @override
  Future<void> save(
    List<OpenedPdf> sources,
    File output, {
    required CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  }) => _write(
    [
      for (final source in sources)
        ...(source as PdfrxOpenedPdf).document.pages,
    ],
    output,
    cancel,
    onWritten,
  );

  @override
  Future<void> savePages(
    OpenedPdf source,
    List<int> pages,
    File output, {
    required CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  }) {
    final all = (source as PdfrxOpenedPdf).document.pages;
    for (final number in pages) {
      if (number < 1 || number > all.length) {
        throw ArgumentError.value(number, 'pages', 'not a page of the source');
      }
    }
    return _write(
      [for (final number in pages) all[number - 1]],
      output,
      cancel,
      onWritten,
    );
  }

  @override
  Future<void> saveRotated(
    OpenedPdf source,
    List<int> quarterTurns,
    File output, {
    required CancelToken cancel,
    bool incremental = false,
    void Function(int bytesWritten)? onWritten,
  }) {
    final document = (source as PdfrxOpenedPdf).document;
    final pages = document.pages;
    if (quarterTurns.length != pages.length) {
      throw ArgumentError.value(
        quarterTurns.length,
        'quarterTurns',
        'one entry for each of the ${pages.length} pages',
      );
    }
    return _save(
      document,
      output,
      cancel,
      onWritten,
      pages: [
        for (var i = 0; i < pages.length; i++)
          quarterTurns[i] & 3 == 0
              ? pages[i]
              : pages[i].rotatedBy(PdfPageRotation.values[quarterTurns[i] & 3]),
      ],
      incremental: incremental,
    );
  }

  @override
  Future<void> saveDocument(
    OpenedPdf source,
    File output, {
    required CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  }) => _save((source as PdfrxOpenedPdf).document, output, cancel, onWritten);

  @override
  Future<PdfFacts> factsOf(OpenedPdf pdf) async {
    final document = (pdf as PdfrxOpenedPdf).document;
    int nodes(List<PdfOutlineNode> list) =>
        list.fold(0, (sum, node) => sum + 1 + nodes(node.children));
    return PdfFacts(
      quarterTurns: [for (final page in document.pages) page.rotation.index],
      outlineNodes: nodes(await document.loadOutline()),
      pageShapes: [
        for (final page in document.pages) '${page.width}x${page.height}',
      ],
    );
  }

  @override
  Future<List<String>> pageTexts(OpenedPdf pdf) async {
    final document = (pdf as PdfrxOpenedPdf).document;
    final texts = <String>[];
    for (final page in document.pages) {
      final text = await page.loadText();
      texts.add(text?.fullText ?? '');
    }
    return texts;
  }

  /// Makes a new document of [pages] and saves it with `saveTo`.
  Future<void> _write(
    List<PdfPage> pages,
    File output,
    CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  ) async {
    await PdfrxOpener.ensureInitialized();
    final merged = await PdfDocument.createNew(sourceName: 'merged.pdf');
    try {
      await _save(merged, output, cancel, onWritten, pages: pages);
    } finally {
      merged.dispose();
    }
  }

  /// Saves [document] (after setting [pages] on it, if given) with `saveTo`.
  Future<void> _save(
    PdfDocument document,
    File output,
    CancelToken cancel,
    void Function(int bytesWritten)? onWritten, {
    List<PdfPage>? pages,
    bool incremental = false,
  }) async {
    final token = PdfDocumentSaveCancellationToken();
    Timer? watch;
    RandomAccessFile? handle;
    try {
      if (pages != null) document.pages = pages;
      handle = await output.open(mode: FileMode.write);
      // `pdfrx` has its own token; ours is copied into it while the save runs.
      watch = Timer.periodic(const Duration(milliseconds: 50), (_) {
        if (cancel.isCancelled) token.cancel();
      });
      var written = 0;
      final file = handle;
      await document.saveTo(
        (chunk, position) async {
          await file.writeFrom(chunk);
          written += chunk.length;
          onWritten?.call(written);
          return chunk.length;
        },
        incremental: incremental,
        cancellationToken: token,
      );
      await file.flush();
    } on PdfDocumentSaveCancelledException {
      throw const ToolCancelled();
    } on FileSystemException {
      rethrow;
    } on PdfException catch (e) {
      throw ToolException(ToolErrorCode.writeFailed, 'pdfrx: ${e.runtimeType}');
    } finally {
      watch?.cancel();
      await handle?.close();
    }
    if (cancel.isCancelled) throw const ToolCancelled();
  }

  @override
  Future<int> countPages(File file) async {
    await PdfrxOpener.ensureInitialized();
    final document = await PdfDocument.openFile(file.path);
    try {
      return document.pages.length;
    } finally {
      document.dispose();
    }
  }
}
