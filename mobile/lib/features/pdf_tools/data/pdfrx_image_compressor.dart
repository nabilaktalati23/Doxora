// `pdfium_dart` and `ffi` are the packages `pdfrx` ships with and builds on: they
// are in the app already (pubspec.lock) and no version is added; this file
// reaches the one PDFium call that `pdfrx` does not wrap (put a new JPEG into an
// existing image object).
// ignore_for_file: depend_on_referenced_packages
import 'dart:ffi';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:document_app/features/pdf_tools/data/image_reencoder.dart';
import 'package:document_app/features/pdf_tools/domain/compress_level.dart';
import 'package:document_app/features/pdf_tools/domain/image_compressor.dart';
import 'package:document_app/features/pdf_tools/domain/tool_models.dart';
import 'package:document_app/features/pdf_viewer/data/pdfrx_opener.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:ffi/ffi.dart';
import 'package:pdfium_dart/pdfium_dart.dart' as pdfium_bindings;
import 'package:pdfrx/pdfrx.dart';

/// [PdfImageCompressor] on PDFium through `pdfrx`.
///
/// For every image object drawn on a page (images inside forms and patterns are
/// not visited) PDFium decodes it to a bitmap; the bitmap is brought down and
/// written as a JPEG in another isolate (so the screen keeps moving and Cancel
/// is heard between images); and the JPEG is put back **into the same image
/// object** (`FPDFImageObj_LoadJpegFileInline`), which keeps the image's place
/// and size on the page. The page content is then generated again; text and
/// vector drawings are not touched. An image is left alone if it is small, of a
/// kind JPEG makes worse, transparent, or would not get at least 10 % smaller.
///
/// The PDFium calls are made on the main isolate while nothing else uses the
/// document (the screen hands it over and draws nothing from it). Each image is
/// guarded: any failure leaves that image as it was.
class PdfrxImageCompressor implements PdfImageCompressor {
  const PdfrxImageCompressor();

  @override
  Future<CompressReport> compress(
    OpenedPdf source,
    CompressLevel level, {
    required CancelToken cancel,
    void Function(int pagesDone, int pages)? onPage,
  }) async {
    final document = (source as PdfrxOpenedPdf).document;
    final pdfium_bindings.PDFium pdfium;
    final pdfium_bindings.FPDF_DOCUMENT handle;
    try {
      pdfium = pdfium_bindings.getPdfium(modulePath: Pdfrx.pdfiumModulePath);
      // The native handle is in the engine's own (private) document class.
      handle = (document as dynamic).document as pdfium_bindings.FPDF_DOCUMENT;
    } catch (e) {
      throw ToolException(
        ToolErrorCode.unknown,
        'the PDFium handle could not be reached: ${e.runtimeType}',
      );
    }
    final pages = document.pages.length;
    final meta = calloc<pdfium_bindings.FPDF_IMAGEOBJ_METADATA>();
    final pagesPtr = calloc<pdfium_bindings.FPDF_PAGE>(1);
    final access = calloc<pdfium_bindings.FPDF_FILEACCESS>();
    final nameBuffer = calloc<Uint8>(64);
    final callable =
        NativeCallable<
          Int Function(
            Pointer<Void>,
            UnsignedLong,
            Pointer<UnsignedChar>,
            UnsignedLong,
          )
        >.isolateLocal(_readBlock, exceptionalReturn: 0);
    access.ref.m_GetBlock = callable.nativeFunction;
    access.ref.m_Param = nullptr;
    var images = 0, replaced = 0, skipped = 0, failed = 0;
    var before = 0, after = 0;
    try {
      for (var pageIndex = 0; pageIndex < pages; pageIndex++) {
        if (cancel.isCancelled) throw const ToolCancelled();
        final page = pdfium.FPDF_LoadPage(handle, pageIndex);
        if (page == nullptr) {
          failed++;
          continue;
        }
        var changed = false;
        try {
          final count = pdfium.FPDFPage_CountObjects(page);
          for (var i = 0; i < count; i++) {
            if (cancel.isCancelled) throw const ToolCancelled();
            final object = pdfium.FPDFPage_GetObject(page, i);
            if (pdfium.FPDFPageObj_GetType(object) != 3) continue; // image
            images++;
            final outcome = await _one(
              pdfium,
              page,
              object,
              level,
              meta,
              pagesPtr,
              access,
              nameBuffer,
            );
            before += outcome.before;
            after += outcome.after;
            switch (outcome.kind) {
              case _Outcome.replaced:
                replaced++;
                changed = true;
              case _Outcome.skipped:
                skipped++;
              case _Outcome.failed:
                failed++;
            }
          }
          if (changed) pdfium.FPDFPage_GenerateContent(page);
        } finally {
          pdfium.FPDF_ClosePage(page);
        }
        onPage?.call(pageIndex + 1, pages);
        // Let the screen draw between pages.
        await Future<void>.delayed(Duration.zero);
      }
    } finally {
      callable.close();
      _jpeg = null;
      calloc.free(meta);
      calloc.free(pagesPtr);
      calloc.free(access);
      calloc.free(nameBuffer);
    }
    return CompressReport(
      images: images,
      replaced: replaced,
      skipped: skipped,
      failed: failed,
      bytesBefore: before,
      bytesAfter: after,
    );
  }

  /// The JPEG being handed to PDFium: its callback reads from here.
  static Uint8List? _jpeg;

  static int _readBlock(
    Pointer<Void> param,
    int position,
    Pointer<UnsignedChar> buffer,
    int size,
  ) {
    final data = _jpeg;
    if (data == null || position + size > data.length) return 0;
    buffer.cast<Uint8>().asTypedList(size).setRange(0, size, data, position);
    return 1;
  }

  Future<({_Outcome kind, int before, int after})> _one(
    pdfium_bindings.PDFium pdfium,
    pdfium_bindings.FPDF_PAGE page,
    pdfium_bindings.FPDF_PAGEOBJECT object,
    CompressLevel level,
    Pointer<pdfium_bindings.FPDF_IMAGEOBJ_METADATA> meta,
    Pointer<pdfium_bindings.FPDF_PAGE> pagesPtr,
    Pointer<pdfium_bindings.FPDF_FILEACCESS> access,
    Pointer<Uint8> nameBuffer,
  ) async {
    var data = 0;
    try {
      if (pdfium.FPDFImageObj_GetImageMetadata(object, page, meta) == 0) {
        return (kind: _Outcome.failed, before: 0, after: 0);
      }
      data = pdfium.FPDFImageObj_GetImageDataRaw(object, nullptr, 0);
      final info = CompressImageInfo(
        width: meta.ref.width,
        height: meta.ref.height,
        dpi: meta.ref.horizontal_dpi,
        dataBytes: data,
        bitsPerPixel: meta.ref.bits_per_pixel,
        colorspace: meta.ref.colorspace,
        filter: _lastFilter(pdfium, object, nameBuffer),
      );
      if (CompressPolicy.skipReason(info) != null) {
        return (kind: _Outcome.skipped, before: data, after: data);
      }
      final bitmap = pdfium.FPDFImageObj_GetBitmap(object);
      if (bitmap == nullptr) {
        return (kind: _Outcome.failed, before: data, after: data);
      }
      final ReencodeJob job;
      try {
        final height = pdfium.FPDFBitmap_GetHeight(bitmap);
        final stride = pdfium.FPDFBitmap_GetStride(bitmap);
        final format = pdfium.FPDFBitmap_GetFormat(bitmap);
        final channels = switch (format) {
          1 => 1, // FPDFBitmap_Gray
          2 => 3, // FPDFBitmap_BGR
          _ => 4, // BGRx, BGRA
        };
        final buffer = pdfium.FPDFBitmap_GetBuffer(bitmap).cast<Uint8>();
        job = ReencodeJob(
          // A copy: the bitmap is let go of before the other isolate is done.
          bytes: Uint8List.fromList(buffer.asTypedList(stride * height)),
          width: pdfium.FPDFBitmap_GetWidth(bitmap),
          height: height,
          stride: stride,
          channels: channels,
          targetWidth: CompressPolicy.targetWidth(info, level),
          quality: level.quality,
          // BGRA (4) has an alpha channel; BGRx (3) has a spare byte.
          checkAlpha: format == 4,
        );
      } finally {
        pdfium.FPDFBitmap_Destroy(bitmap);
      }
      final jpeg = await Isolate.run(() => reencodeImage(job));
      if (jpeg == null || jpeg.length >= data * CompressLimits.imageGain) {
        return (kind: _Outcome.skipped, before: data, after: data);
      }
      _jpeg = jpeg;
      access.ref.m_FileLen = jpeg.length;
      pagesPtr[0] = page;
      final ok = pdfium.FPDFImageObj_LoadJpegFileInline(
        pagesPtr,
        1,
        object,
        access,
      );
      _jpeg = null;
      if (ok == 0) return (kind: _Outcome.failed, before: data, after: data);
      return (kind: _Outcome.replaced, before: data, after: jpeg.length);
    } catch (e) {
      if (e is ToolCancelled) rethrow;
      _jpeg = null;
      return (kind: _Outcome.failed, before: data, after: data);
    }
  }

  /// The name of the last filter of the image's data, empty if it has none.
  String _lastFilter(
    pdfium_bindings.PDFium pdfium,
    pdfium_bindings.FPDF_PAGEOBJECT object,
    Pointer<Uint8> buffer,
  ) {
    final count = pdfium.FPDFImageObj_GetImageFilterCount(object);
    if (count <= 0) return '';
    final length = pdfium.FPDFImageObj_GetImageFilter(
      object,
      count - 1,
      buffer.cast<Void>(),
      64,
    );
    if (length <= 1 || length > 64) return 'unknown';
    return String.fromCharCodes(buffer.asTypedList(length - 1));
  }
}

enum _Outcome { replaced, skipped, failed }
