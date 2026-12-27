import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_exception.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/core/image/jpeg_info.dart';
import 'package:document_app/features/documents/data/document_storage.dart';
import 'package:document_app/features/editor/domain/final_renderer.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';

/// The [FinalRenderer] on the app's storage and an [ImageProcessor].
///
/// For each page, in order and one at a time: a page that can be used as it is
/// becomes a passthrough; a picture made before for the same settings is reused;
/// anything else is rendered (the processor writes it through a temporary file
/// and a rename), recorded on the page, and the picture it replaces is removed.
/// Memory is therefore that of one page at a time, however long the scan.
class StorageFinalRenderer implements FinalRenderer {
  StorageFinalRenderer({required this.storage, required this.processor});

  final DocumentStorage storage;
  final ImageProcessor processor;

  /// How far from the corners of the photo a crop may be and still be the whole
  /// photo (a fraction of the photo).
  static const double _wholePhoto = 0.002;

  @override
  Future<List<FinalPage>> renderDocument(
    String documentId, {
    FinalQuality quality = FinalQuality.high,
    Set<String>? pageIds,
    bool bakeTurns = false,
    void Function(RenderProgress progress)? onProgress,
    CancelToken? cancel,
  }) async {
    final all = await storage.pages.pagesOf(documentId);
    final pages = pageIds == null
        ? all
        : [
            for (final page in all)
              if (pageIds.contains(page.id)) page,
          ];
    final made = <FinalPage>[];
    onProgress?.call(RenderProgress(done: 0, total: pages.length));
    for (final page in pages) {
      if (cancel?.isCancelled ?? false) throw const RenderCancelled();
      final ready = await _ready(page, quality, bakeTurns);
      made.add(ready);
      onProgress?.call(
        RenderProgress(done: made.length, total: pages.length, last: ready),
      );
    }
    return made;
  }

  // One page.

  Future<FinalPage> _ready(
    ScanPage page,
    FinalQuality quality,
    bool bakeTurns,
  ) async {
    final original = storage.storage.resolve(page.originalPath);
    final pass = await _passthrough(page, original, quality, bakeTurns);
    if (pass != null) return pass;

    final name = finalFingerprint(page.parameters, quality);
    final relative = 'pages/${page.documentId}/processed/${page.id}_$name.jpg';
    final file = storage.storage.resolve(relative);
    if (page.processedPath == relative && file.existsSync()) {
      final reused = await _fromFile(
        page,
        relative,
        file,
        FinalPageKind.reused,
      );
      if (reused != null) return reused;
    }
    return _render(page, relative, quality);
  }

  /// The page as it is if it can be: a JPEG that a viewer can show upright with
  /// a rotation, the whole photo, nothing done to its look.
  Future<FinalPage?> _passthrough(
    ScanPage page,
    File original,
    FinalQuality quality,
    bool bakeTurns,
  ) async {
    final p = page.parameters;
    if ((bakeTurns && p.quarterTurns != 0) ||
        p.filter != PageFilter.original ||
        p.brightness != 0 ||
        p.contrast != 0 ||
        p.sharpness != 0 ||
        !_isWholePhoto(p.corners)) {
      return null;
    }
    final JpegInfo info;
    try {
      info = JpegInfo.parse(await _head(original));
    } on ImageProcessingException {
      return null; // not a JPEG: it is made into one
    }
    // A PDF can carry only a baseline or progressive 8-bit JPEG of one or three
    // components that ends where it should; any other file is rendered into a
    // compatible one.
    if (!info.isPdfEmbeddable || !await _endsProperly(original)) return null;
    // A smaller export is smaller for every page: an original larger than the
    // size asked for is rendered down unless the quality keeps originals.
    if (!quality.keepOriginals &&
        (info.width > quality.longSide || info.height > quality.longSide)) {
      return null;
    }
    final exif = switch (info.orientation) {
      1 => 0,
      3 => 180,
      6 => 90,
      8 => 270,
      _ => null, // mirrored: only a render can undo it
    };
    if (exif == null) return null;
    return FinalPage(
      page: page,
      path: page.originalPath,
      imageWidth: info.width,
      imageHeight: info.height,
      rotation: (exif + 90 * p.quarterTurns) % 360,
      bytes: await original.length(),
      kind: FinalPageKind.passthrough,
    );
  }

  static bool _isWholePhoto(List<double>? corners) {
    if (corners == null) return true;
    final whole = Quad.full().toList();
    for (var i = 0; i < 8; i++) {
      if ((corners[i] - whole[i]).abs() > _wholePhoto) return false;
    }
    return true;
  }

  Future<FinalPage?> _fromFile(
    ScanPage page,
    String relative,
    File file,
    FinalPageKind kind,
  ) async {
    final bytes = await file.length();
    if (bytes == 0) return null;
    try {
      final info = JpegInfo.parse(await _head(file));
      return FinalPage(
        page: page,
        path: relative,
        imageWidth: info.width,
        imageHeight: info.height,
        rotation: 0,
        bytes: bytes,
        kind: kind,
      );
    } on ImageProcessingException {
      return null; // damaged: made again
    }
  }

  Future<FinalPage> _render(
    ScanPage page,
    String relative,
    FinalQuality quality,
  ) async {
    final rendered = await processor.renderPage(
      sourcePath: storage.storage.resolve(page.originalPath).path,
      parameters: renderParametersOf(page.parameters),
      outputPath: storage.storage.resolve(relative).path,
      longSide: quality.longSide,
      quality: quality.jpegQuality,
    );
    // Keep it only if the page is still as it was rendered: the settings saved
    // now are the ones the picture was made from.
    final now = await storage.pages.get(page.id);
    if (now == null || now.parameters != page.parameters) {
      await storage.storage.deleteFile(relative);
      throw PageChangedWhileRendering(page.id);
    }
    final old = page.processedPath;
    await storage.pages.setProcessed(
      page.id,
      processedPath: relative,
      parameters: page.parameters,
    );
    if (old != null && old != relative) {
      try {
        await storage.storage.deleteFile(old);
      } catch (_) {
        // A picture of an older look left behind is only wasted space.
      }
    }
    return FinalPage(
      page: page,
      path: relative,
      imageWidth: rendered.width,
      imageHeight: rendered.height,
      rotation: 0,
      bytes: rendered.bytes,
      kind: FinalPageKind.rendered,
    );
  }

  static Future<bool> _endsProperly(File file) async {
    final handle = await file.open();
    try {
      final length = await handle.length();
      final tail = length < 4096 ? length : 4096;
      await handle.setPosition(length - tail);
      return JpegInfo.endsWithEndMarker(
        Uint8List.fromList(await handle.read(tail)),
      );
    } finally {
      await handle.close();
    }
  }

  /// The first bytes of a file, enough for the header of a JPEG.
  static Future<Uint8List> _head(File file) async {
    final handle = await file.open();
    try {
      return Uint8List.fromList(await handle.read(256 * 1024));
    } finally {
      await handle.close();
    }
  }
}
