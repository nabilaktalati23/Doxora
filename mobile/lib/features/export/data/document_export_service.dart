import 'dart:io';

import 'package:document_app/core/image/image_exception.dart';
import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/core/storage/app_storage.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_id.dart';
import 'package:document_app/features/editor/domain/final_pages_pdf.dart';
import 'package:document_app/features/editor/domain/final_renderer.dart';
import 'package:document_app/features/export/domain/export_models.dart';
import 'package:document_app/features/export/domain/export_name.dart';

/// The [ExportService] on the app's storage: the final render of P7-T4 (one page
/// at a time, kept under a fingerprint) and the PDF engine of P8-T1.
///
/// - **Save as PDF** writes the document's own PDF file (replacing the last one
///   only when the new one is complete), records its size and page count in
///   Files, and gives the document the name.
/// - **Share PDF** makes the PDF in `exports/` for the share sheet and deletes it
///   afterwards; nothing is added to Files.
/// - **Images** shares the chosen pages as JPEG files from `exports/`.
///
/// The scan, its pages, their order, their settings and the original photos are
/// only read. The document gets the name after an export has succeeded, never
/// before.
class DocumentExportService implements ExportService {
  DocumentExportService({
    required this.storage,
    required this.renderer,
    required this.shareSheet,
    this.pdf = const FilePdfEngine(),
    String Function()? newId,
  }) : _newId = newId ?? DocumentId.generate;

  final DocumentStorage storage;
  final FinalRenderer renderer;
  final ShareSheet shareSheet;
  final PdfEngine pdf;
  final String Function() _newId;

  /// How much of the bar the preparation of the pages takes; the rest is the
  /// writing.
  static const double _preparingShare = 0.85;

  @override
  Future<ExportResult> export(
    ExportRequest request, {
    void Function(ExportProgress progress)? onProgress,
    CancelToken? cancel,
  }) async {
    final name = ExportName.clean(request.name);
    if (ExportName.problemOf(name) != null) {
      throw ArgumentError.value(request.name, 'name', 'not a usable name');
    }
    try {
      final document = await storage.documents.get(request.documentId);
      if (document == null) {
        throw const ExportException(ExportErrorCode.noPages, 'no such scan');
      }
      final result = switch (request.kind) {
        ExportKind.savePdf => await _savePdf(
          request,
          document,
          name,
          onProgress,
          cancel,
        ),
        ExportKind.sharePdf => await _sharePdf(
          request,
          document,
          name,
          onProgress,
          cancel,
        ),
        ExportKind.images => await _images(
          request,
          document,
          name,
          onProgress,
          cancel,
        ),
      };
      // Only now, with the export done, does the document take the name.
      if (document.title != name) {
        await storage.documents.rename(document.id, name);
      }
      return result;
    } on ExportException {
      rethrow;
    } on ExportCancelled {
      rethrow;
    } on RenderCancelled {
      throw const ExportCancelled();
    } on PdfCancelled {
      throw const ExportCancelled();
    } on PdfException catch (e) {
      throw ExportException(switch (e.code) {
        PdfErrorCode.noSpace => ExportErrorCode.noSpace,
        PdfErrorCode.noPages => ExportErrorCode.noPages,
        PdfErrorCode.unreadableImage ||
        PdfErrorCode.unsupportedImage => ExportErrorCode.pageFailed,
        _ => ExportErrorCode.writeFailed,
      }, '$e');
    } on ImageProcessingException catch (e) {
      throw ExportException(
        e.code == ImageErrorCode.outputFailed
            ? ExportErrorCode.writeFailed
            : ExportErrorCode.pageFailed,
        '$e',
      );
    } on PageChangedWhileRendering catch (e) {
      throw ExportException(ExportErrorCode.pageFailed, '$e');
    } on FileSystemException catch (e) {
      throw ExportException(
        _storageFull(e) ? ExportErrorCode.noSpace : ExportErrorCode.writeFailed,
        '$e',
      );
    } catch (e) {
      throw ExportException(ExportErrorCode.unknown, '$e');
    }
  }

  static bool _storageFull(FileSystemException e) =>
      const {28, 122, 39, 112}.contains(e.osError?.errorCode);

  // The three kinds.

  Future<ExportResult> _savePdf(
    ExportRequest request,
    Document document,
    String name,
    void Function(ExportProgress)? onProgress,
    CancelToken? cancel,
  ) async {
    final pages = await _prepare(request, onProgress, cancel, images: false);
    final output = storage.storage.resolve(document.relativePath);
    final made = await _writePdf(
      request,
      pages,
      output.path,
      name,
      onProgress,
      cancel,
    );
    await storage.documents.update(
      document.copyWith(sizeBytes: made.bytes, pageCount: made.pageCount),
    );
    return ExportResult(
      kind: ExportKind.savePdf,
      name: name,
      pageCount: made.pageCount,
      sizeBytes: made.bytes,
    );
  }

  Future<ExportResult> _sharePdf(
    ExportRequest request,
    Document document,
    String name,
    void Function(ExportProgress)? onProgress,
    CancelToken? cancel,
  ) async {
    final pages = await _prepare(request, onProgress, cancel, images: false);
    final directory = '${AppStorage.exportsName}/${_newId()}';
    try {
      final fileName = ExportName.pdfFileName(name);
      final output = storage.storage.resolve('$directory/$fileName');
      final made = await _writePdf(
        request,
        pages,
        output.path,
        name,
        onProgress,
        cancel,
      );
      await _share([
        ShareFile(
          path: output.path,
          name: fileName,
          mimeType: 'application/pdf',
        ),
      ]);
      return ExportResult(
        kind: ExportKind.sharePdf,
        name: name,
        pageCount: made.pageCount,
        sizeBytes: made.bytes,
      );
    } finally {
      await _removeDirectory(directory);
    }
  }

  Future<ExportResult> _images(
    ExportRequest request,
    Document document,
    String name,
    void Function(ExportProgress)? onProgress,
    CancelToken? cancel,
  ) async {
    final pages = await _prepare(request, onProgress, cancel, images: true);
    final all = await storage.pages.pagesOf(request.documentId);
    final directory = '${AppStorage.exportsName}/${_newId()}';
    try {
      final files = <ShareFile>[];
      for (var i = 0; i < pages.length; i++) {
        if (cancel?.isCancelled ?? false) throw const ExportCancelled();
        final page = pages[i];
        final number = all.indexWhere((p) => p.id == page.page.id) + 1;
        final fileName = ExportName.imageFileName(name, number, all.length);
        final relative = '$directory/$fileName';
        await storage.storage.writeAtomicFromStream(
          relative,
          storage.storage.openRead(page.path),
        );
        files.add(
          ShareFile(
            path: storage.storage.resolve(relative).path,
            name: fileName,
            mimeType: 'image/jpeg',
          ),
        );
        onProgress?.call(
          ExportProgress(
            stage: ExportStage.writing,
            done: i + 1,
            total: pages.length,
            fraction:
                _preparingShare +
                (1 - _preparingShare) * (i + 1) / pages.length,
          ),
        );
      }
      if (cancel?.isCancelled ?? false) throw const ExportCancelled();
      await _share(files);
      return ExportResult(
        kind: ExportKind.images,
        name: name,
        pageCount: pages.length,
      );
    } finally {
      await _removeDirectory(directory);
    }
  }

  // The parts.

  Future<List<FinalPage>> _prepare(
    ExportRequest request,
    void Function(ExportProgress)? onProgress,
    CancelToken? cancel, {
    required bool images,
  }) async {
    final chosen = images ? request.pageIds : null;
    if (chosen != null && chosen.isEmpty) {
      throw const ExportException(ExportErrorCode.noPages, 'no page chosen');
    }
    final pages = await renderer.renderDocument(
      request.documentId,
      quality: request.quality.size,
      pageIds: chosen,
      bakeTurns: images,
      cancel: cancel,
      onProgress: (p) => onProgress?.call(
        ExportProgress(
          stage: ExportStage.preparing,
          done: p.done,
          total: p.total,
          fraction: _preparingShare * p.fraction,
        ),
      ),
    );
    if (pages.isEmpty) {
      throw const ExportException(ExportErrorCode.noPages, 'no pages');
    }
    return pages;
  }

  Future<PdfResult> _writePdf(
    ExportRequest request,
    List<FinalPage> pages,
    String outputPath,
    String name,
    void Function(ExportProgress)? onProgress,
    CancelToken? cancel,
  ) {
    return pdf.imagesToPdf(
      PdfJob(
        pages: pdfPagesOf(pages, storage.storage.resolve),
        outputPath: outputPath,
        title: name,
        layout: request.layout,
      ),
      cancel: cancel,
      onProgress: (p) => onProgress?.call(
        ExportProgress(
          stage: ExportStage.writing,
          done: p.done,
          total: p.total,
          fraction: _preparingShare + (1 - _preparingShare) * p.fraction,
        ),
      ),
    );
  }

  Future<void> _share(List<ShareFile> files) async {
    try {
      await shareSheet.shareFiles(files);
    } on ExportException {
      rethrow;
    } catch (e) {
      throw ExportException(ExportErrorCode.shareFailed, '$e');
    }
  }

  Future<void> _removeDirectory(String directory) async {
    try {
      await storage.storage.deleteDirectory(directory);
    } catch (_) {
      // A copy left in exports/ is cleared at the next start.
    }
  }
}
