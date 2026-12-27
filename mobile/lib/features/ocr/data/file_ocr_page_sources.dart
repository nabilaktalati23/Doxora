import 'dart:io';
import 'dart:ui' as ui;

import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/ocr/data/page_pixels.dart';
import 'package:document_app/features/ocr/domain/ocr_page_source.dart';
import 'package:document_app/features/pdf_viewer/data/pdfrx_opener.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:pdfrx/pdfrx.dart';

/// Opens the pages of a document of the library: a scan from its pictures (the
/// edited ones when there are edits), a PDF with PDFium, a picture as it is.
/// The stored files are only read.
class StorageOcrPageSources implements OcrPageSourceFactory {
  const StorageOcrPageSources(this.storage);

  final DocumentStorage storage;

  @override
  Future<OcrPageSource> open(Document document) async {
    if (document.source == DocumentSource.scan) {
      final pages = await storage.pages.pagesOf(document.id);
      if (pages.isEmpty) {
        throw const OcrSourceException(OcrSourceError.unreadable);
      }
      return PictureOcrPageSource([
        for (final page in pages) storage.storage.resolve(page.currentPath),
      ]);
    }
    switch (document.kind) {
      case DocumentKind.image:
        return PictureOcrPageSource([
          storage.storage.resolve(document.relativePath),
        ]);
      case DocumentKind.pdf:
        return PdfOcrPageSource.open(
          storage.storage.resolve(document.relativePath).path,
        );
      default:
        throw const OcrSourceException(OcrSourceError.unsupported);
    }
  }
}

/// Pictures on disk, one page each. Each is decoded at the size it is read at.
class PictureOcrPageSource implements OcrPageSource {
  PictureOcrPageSource(this.files);

  final List<File> files;

  @override
  int get pageCount => files.length;

  @override
  Future<OcrImage> imageOf(int index) async {
    try {
      final bytes = await files[index].readAsBytes();
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        final longest = descriptor.width > descriptor.height
            ? descriptor.width
            : descriptor.height;
        final scale = longest > ocrLongSide ? ocrLongSide / longest : 1.0;
        final codec = await descriptor.instantiateCodec(
          targetWidth: (descriptor.width * scale).round(),
          targetHeight: (descriptor.height * scale).round(),
        );
        final frame = await codec.getNextFrame();
        final image = frame.image;
        try {
          final data = await image.toByteData();
          if (data == null) {
            throw const OcrSourceException(OcrSourceError.unreadable);
          }
          return grayFromPixels(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            image.width,
            image.height,
            redFirst: true,
          );
        } finally {
          image.dispose();
          codec.dispose();
        }
      } finally {
        descriptor.dispose();
        buffer.dispose();
      }
    } on OcrSourceException {
      rethrow;
    } catch (_) {
      throw const OcrSourceException(OcrSourceError.unreadable);
    }
  }

  @override
  Future<void> dispose() async {}
}

/// A PDF drawn page by page with PDFium at about 200 dpi, larger when the page is very
/// small and smaller when it is very large ([pdfPageSize]).
class PdfOcrPageSource implements OcrPageSource {
  PdfOcrPageSource._(this._pdf);

  final PdfrxOpenedPdf _pdf;

  static Future<PdfOcrPageSource> open(String path) async {
    try {
      final opened = await const PdfrxOpener().open(path);
      return PdfOcrPageSource._(opened as PdfrxOpenedPdf);
    } on PdfOpenException catch (e) {
      throw OcrSourceException(
        e.code == PdfOpenErrorCode.passwordRequired ||
                e.code == PdfOpenErrorCode.wrongPassword
            ? OcrSourceError.passwordProtected
            : OcrSourceError.unreadable,
      );
    }
  }

  @override
  int get pageCount => _pdf.pageCount;

  @override
  Future<OcrImage> imageOf(int index) async {
    final page = _pdf.document.pages[index];
    final size = pdfPageSize(page.width, page.height);
    PdfImage? rendered;
    try {
      rendered = await page.render(
        fullWidth: size.width.toDouble(),
        fullHeight: size.height.toDouble(),
        backgroundColor: 0xFFFFFFFF,
      );
      if (rendered == null) {
        throw const OcrSourceException(OcrSourceError.unreadable);
      }
      return grayFromPixels(
        rendered.pixels,
        rendered.width,
        rendered.height,
        redFirst: false,
        dpi: size.dpi,
      );
    } on OcrSourceException {
      rethrow;
    } catch (_) {
      throw const OcrSourceException(OcrSourceError.unreadable);
    } finally {
      rendered?.dispose();
    }
  }

  @override
  Future<void> dispose() async => _pdf.dispose();
}
