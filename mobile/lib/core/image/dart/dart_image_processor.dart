import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/core/image/dart/dart_page_detector.dart';
import 'package:document_app/core/image/dart/filters.dart';
import 'package:document_app/core/image/dart/perspective.dart';
import 'package:document_app/core/image/dart/warp.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_decoder.dart';
import 'package:document_app/core/image/image_exception.dart';
import 'package:document_app/core/image/image_frame.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/core/image/isolate_runner.dart';
import 'package:document_app/core/image/jpeg_writer.dart';
import 'package:document_app/core/image/page_detector.dart';

/// The most pixels on the long side of a page this engine will make.
const int maxPageLongSide = 4096;

/// The least.
const int minPageLongSide = 64;

/// What crosses to the worker isolate for one page.
class _RenderJob {
  _RenderJob({
    required this.pixels,
    required this.width,
    required this.height,
    required this.quad,
    required this.outWidth,
    required this.outHeight,
    required this.filter,
    required this.brightness,
    required this.contrast,
    this.sharpness = 0,
    this.shadowRemoval = false,
    required this.outputPath,
    required this.quality,
  });

  final TransferableTypedData pixels;
  final int width;
  final int height;

  /// The page in the pixels of the frame: eight numbers.
  final List<double> quad;
  final int outWidth;
  final int outHeight;
  final int filter;
  final double brightness;
  final double contrast;
  final double sharpness;
  final bool shadowRemoval;

  /// Null for a preview (raw pixels come back), a path for a saved page.
  final String? outputPath;
  final int quality;
}

class _RenderResult {
  _RenderResult({
    this.rgba,
    required this.bytes,
    required this.warpMicros,
    required this.filterMicros,
    required this.encodeMicros,
  });

  final Uint8List? rgba;
  final int bytes;
  final int warpMicros;
  final int filterMicros;
  final int encodeMicros;
}

List<Pt> _points(List<double> eight) => [
  for (var i = 0; i < 8; i += 2) (eight[i], eight[i + 1]),
];

/// The straightened page and whether it has one channel. The decoded photo
/// lives only inside this function: when it returns, the photo (the largest
/// buffer of the whole job) is no longer referenced, so it can be released
/// before the filter and the encoder need their own memory.
(Uint8List, bool, int) _straighten(_RenderJob job, RenderFilter filter) {
  final frame = ImageFrame(
    job.width,
    job.height,
    job.pixels.materialize().asUint8List(),
  );
  final quad = _points(job.quad);
  final sw = Stopwatch()..start();
  // A grey result is warped as one channel, unless the shadows are to be taken
  // out first, which needs the colour.
  final oneChannel =
      (filter == RenderFilter.grayscale || filter == RenderFilter.blackWhite) &&
      !job.shadowRemoval;
  final Uint8List pixels;
  if (oneChannel) {
    pixels = warpGray(
      luminance(frame),
      job.width,
      job.height,
      quad,
      job.outWidth,
      job.outHeight,
    );
  } else {
    pixels = warpRgb(frame, quad, job.outWidth, job.outHeight);
  }
  return (pixels, oneChannel, sw.elapsedMicroseconds);
}

/// The look of a page, in this order: the shadows taken out (Color, Grayscale and
/// Black and white, when asked), the filter, the sharpening, and then the
/// brightness and contrast. [pixels] are the straightened page (one channel when
/// [isGray], else three); returns the result and whether it is one channel.
///
/// **The pixels are changed where they stand** (no second buffer for the page at
/// each step): they must be the worker's own, as they are in a render and in a
/// preview, where each job has its own copy.
///
/// Magic Color is the light taken out and the colour kept, so it needs no extra
/// step; Original is left as photographed, whatever the other settings say about
/// shadows.
(Uint8List, bool) _applyLook(
  Uint8List pixels,
  int width,
  int height, {
  required bool isGray,
  required RenderFilter filter,
  required bool shadowRemoval,
  required double sharpness,
  required double brightness,
  required double contrast,
}) {
  var px = pixels;
  var gray = isGray;
  final greyFilter =
      filter == RenderFilter.grayscale || filter == RenderFilter.blackWhite;
  if (!gray) {
    // Magic Color divides the light out as its filter below; Original is left
    // as photographed.
    if (shadowRemoval &&
        filter != RenderFilter.original &&
        filter != RenderFilter.magicColor) {
      evenLightInPlace(px, width, height);
    }
    switch (filter) {
      case RenderFilter.color:
        stretchLevelsInPlace(px, width, height);
      case RenderFilter.magicColor:
        evenLightInPlace(px, width, height);
      case RenderFilter.grayscale || RenderFilter.blackWhite:
        px = rgbToGray(px);
        gray = true;
      case RenderFilter.original:
        break;
    }
  }
  assert(gray == greyFilter);
  if (sharpness > 0) {
    sharpen(px, width, height, amount: sharpness, channels: gray ? 1 : 3);
  }
  if (filter == RenderFilter.blackWhite) {
    px = blackAndWhite(px, width, height);
  }
  if (brightness != 0 || contrast != 0) {
    adjustBrightnessContrast(px, brightness: brightness, contrast: contrast);
  }
  return (px, gray);
}

/// Straightens, filters and then either keeps raw pixels (preview) or writes a
/// JPEG (saved page). Only the chosen filter is computed, one channel is used
/// wherever the result is one channel, and each buffer is dropped as soon as the
/// next step has what it needs.
_RenderResult _renderInWorker(_RenderJob job) {
  final filter = RenderFilter.values[job.filter];
  final (straight, wasOneChannel, warp) = _straighten(job, filter);
  final sw = Stopwatch()..start();
  final (pixels, oneChannel) = _applyLook(
    straight,
    job.outWidth,
    job.outHeight,
    isGray: wasOneChannel,
    filter: filter,
    shadowRemoval: job.shadowRemoval,
    sharpness: job.sharpness,
    brightness: job.brightness,
    contrast: job.contrast,
  );
  final filtered = sw.elapsedMicroseconds;
  sw.reset();

  final path = job.outputPath;
  if (path == null) {
    final rgba = oneChannel ? grayToRgba(pixels) : rgbToRgba(pixels);
    return _RenderResult(
      rgba: rgba,
      bytes: rgba.length,
      warpMicros: warp,
      filterMicros: filtered,
      encodeMicros: 0,
    );
  }
  final jpeg = oneChannel
      ? encodeJpegGray(pixels, job.outWidth, job.outHeight, job.quality)
      : encodeJpegRgb(pixels, job.outWidth, job.outHeight, job.quality);
  final encode = sw.elapsedMicroseconds;
  try {
    final file = File(path);
    file.parent.createSync(recursive: true);
    final temporary = File('$path.tmp');
    temporary.writeAsBytesSync(jpeg, flush: true);
    temporary.renameSync(path);
  } on FileSystemException catch (e) {
    throw ImageProcessingException(
      ImageErrorCode.outputFailed,
      'cannot write $path: ${e.message}',
    );
  }
  return _RenderResult(
    bytes: jpeg.length,
    warpMicros: warp,
    filterMicros: filtered,
    encodeMicros: encode,
  );
}

/// What crosses to the worker to apply a look to a page already straightened.
class _LookJob {
  _LookJob({
    required this.pixels,
    required this.width,
    required this.height,
    required this.filter,
    required this.shadowRemoval,
    required this.sharpness,
    required this.brightness,
    required this.contrast,
  });

  final TransferableTypedData pixels;
  final int width;
  final int height;
  final int filter;
  final bool shadowRemoval;
  final double sharpness;
  final double brightness;
  final double contrast;
}

Uint8List _warpInWorker(_RenderJob job) {
  final (pixels, _, _) = _straighten(job, RenderFilter.original);
  return pixels;
}

Uint8List _lookInWorker(_LookJob job) {
  final rgb = job.pixels.materialize().asUint8List();
  final (pixels, gray) = _applyLook(
    rgb,
    job.width,
    job.height,
    isGray: false,
    filter: RenderFilter.values[job.filter],
    shadowRemoval: job.shadowRemoval,
    sharpness: job.sharpness,
    brightness: job.brightness,
    contrast: job.contrast,
  );
  return gray ? grayToRgba(pixels) : rgbToRgba(pixels);
}

/// The pure-Dart [ImageProcessor].
class DartImageProcessor implements ImageProcessor {
  const DartImageProcessor({
    this.decoder = const DartUiImageDecoder(),
    this.detector = const DartPageDetector(),
  });

  /// Reads photos into frames; replaceable by a fake in tests.
  final ImageDecoder decoder;

  /// Finds the page in a frame.
  final PageDetector detector;

  @override
  Future<PhotoProxy> openProxy(String path, {int longSide = 1600}) async {
    _checkLongSide(longSide, 'longSide', min: 64, max: 4096);
    final (w, h) = await decoder.sizeOf(path);
    final scale = math.min(1.0, longSide / math.max(w, h));
    final frame = await decoder.decode(
      path,
      width: math.max(1, (w * scale).round()),
      height: math.max(1, (h * scale).round()),
    );
    return PhotoProxy(
      path: path,
      sourceWidth: w,
      sourceHeight: h,
      frame: frame,
    );
  }

  @override
  Future<PreviewImage> renderPreview(
    PhotoProxy proxy,
    RenderParameters parameters, {
    int longSide = 1300,
  }) async {
    _checkLongSide(
      longSide,
      'longSide',
      min: minPageLongSide,
      max: maxPageLongSide,
    );
    final quad = _usableQuad(parameters);
    final frame = proxy.frame;
    final pixelQuad = quad.inPixels(frame.width, frame.height);
    final (ow, oh) = pageOutputSize(
      pixelQuad,
      frame.width,
      frame.height,
      longSide,
    );
    final result = await runInBackground(
      _renderInWorker,
      _RenderJob(
        pixels: TransferableTypedData.fromList([frame.rgba]),
        width: frame.width,
        height: frame.height,
        quad: [
          for (final p in pixelQuad) ...[p.$1, p.$2],
        ],
        outWidth: ow,
        outHeight: oh,
        filter: parameters.filter.index,
        brightness: parameters.brightness,
        contrast: parameters.contrast,
        sharpness: parameters.sharpness,
        shadowRemoval: parameters.shadowRemoval,
        outputPath: null,
        quality: 0,
      ),
    );
    return PreviewImage(width: ow, height: oh, rgba: result.rgba!);
  }

  @override
  Future<WarpedPage> warpPreview(
    PhotoProxy proxy,
    RenderParameters parameters, {
    int longSide = 1200,
  }) async {
    _checkLongSide(
      longSide,
      'longSide',
      min: minPageLongSide,
      max: maxPageLongSide,
    );
    final quad = _usableQuad(parameters);
    final frame = proxy.frame;
    final pixelQuad = quad.inPixels(frame.width, frame.height);
    final (ow, oh) = pageOutputSize(
      pixelQuad,
      frame.width,
      frame.height,
      longSide,
    );
    final rgb = await runInBackground(
      _warpInWorker,
      _RenderJob(
        pixels: TransferableTypedData.fromList([frame.rgba]),
        width: frame.width,
        height: frame.height,
        quad: [
          for (final p in pixelQuad) ...[p.$1, p.$2],
        ],
        outWidth: ow,
        outHeight: oh,
        filter: RenderFilter.original.index,
        brightness: 0,
        contrast: 0,
        outputPath: null,
        quality: 0,
      ),
    );
    return WarpedPage(width: ow, height: oh, rgb: rgb);
  }

  @override
  Future<PreviewImage> lookPreview(
    WarpedPage page,
    RenderParameters parameters,
  ) async {
    final rgba = await runInBackground(
      _lookInWorker,
      _LookJob(
        pixels: TransferableTypedData.fromList([page.rgb]),
        width: page.width,
        height: page.height,
        filter: parameters.filter.index,
        shadowRemoval: parameters.shadowRemoval,
        sharpness: parameters.sharpness,
        brightness: parameters.brightness,
        contrast: parameters.contrast,
      ),
    );
    return PreviewImage(width: page.width, height: page.height, rgba: rgba);
  }

  @override
  Future<RenderedPage> renderPage({
    required String sourcePath,
    required RenderParameters parameters,
    required String outputPath,
    int longSide = 2339,
    int quality = 85,
  }) async {
    _checkLongSide(
      longSide,
      'longSide',
      min: minPageLongSide,
      max: maxPageLongSide,
    );
    if (quality < 1 || quality > 100) {
      throw ArgumentError.value(quality, 'quality', 'must be 1 to 100');
    }
    final quad = _usableQuad(parameters);
    final (fw, fh) = await decoder.sizeOf(sourcePath);
    final sourceQuad = quad.inPixels(fw, fh);
    final (ow, oh) = pageOutputSize(sourceQuad, fw, fh, longSide);

    // Decode the photo only as large as the page needs: the page's longest edge
    // in the decoded picture is the output's longest side.
    final held = [
      distance(sourceQuad[0], sourceQuad[1]),
      distance(sourceQuad[3], sourceQuad[2]),
      distance(sourceQuad[0], sourceQuad[3]),
      distance(sourceQuad[1], sourceQuad[2]),
    ].reduce(math.max);
    final scale = math.min(1.0, math.max(ow, oh) / math.max(1.0, held));
    final dw = math.max(1, (fw * scale).round());
    final dh = math.max(1, (fh * scale).round());

    final sw = Stopwatch()..start();
    final job = await _decodeIntoJob(
      sourcePath: sourcePath,
      quad: quad,
      decodeWidth: dw,
      decodeHeight: dh,
      outWidth: ow,
      outHeight: oh,
      parameters: parameters,
      outputPath: outputPath,
      quality: quality,
    );
    final decode = sw.elapsed;
    final result = await runInBackground(_renderInWorker, job);
    return RenderedPage(
      path: outputPath,
      width: ow,
      height: oh,
      bytes: result.bytes,
      decode: decode,
      warp: Duration(microseconds: result.warpMicros),
      filter: Duration(microseconds: result.filterMicros),
      encode: Duration(microseconds: result.encodeMicros),
    );
  }

  @override
  Future<PageDetection?> detectInPhoto(String path) async {
    final (w, h) = await decoder.sizeOf(path);
    final scale = math.min(1.0, detectionLongSide / math.max(w, h));
    final frame = await decoder.decode(
      path,
      width: math.max(1, (w * scale).round()),
      height: math.max(1, (h * scale).round()),
    );
    return detector.detect(frame);
  }

  /// Decodes the photo and moves its pixels into a job for the worker. The
  /// decoded frame is a local of this function, so once the job is made the main
  /// isolate holds no second copy of the photo while the worker runs.
  Future<_RenderJob> _decodeIntoJob({
    required String sourcePath,
    required Quad quad,
    required int decodeWidth,
    required int decodeHeight,
    required int outWidth,
    required int outHeight,
    required RenderParameters parameters,
    required String? outputPath,
    required int quality,
  }) async {
    final frame = await decoder.decode(
      sourcePath,
      width: decodeWidth,
      height: decodeHeight,
    );
    final pixelQuad = quad.inPixels(frame.width, frame.height);
    return _RenderJob(
      pixels: TransferableTypedData.fromList([frame.rgba]),
      width: frame.width,
      height: frame.height,
      quad: [
        for (final p in pixelQuad) ...[p.$1, p.$2],
      ],
      outWidth: outWidth,
      outHeight: outHeight,
      filter: parameters.filter.index,
      brightness: parameters.brightness,
      contrast: parameters.contrast,
      sharpness: parameters.sharpness,
      shadowRemoval: parameters.shadowRemoval,
      outputPath: outputPath,
      quality: quality,
    );
  }

  /// The corners of the page with the turn applied, checked.
  Quad _usableQuad(RenderParameters parameters) {
    final corners = parameters.corners;
    if (!corners.isUsable) {
      throw const ImageProcessingException(
        ImageErrorCode.invalidCorners,
        'the corners are not a page: they cross, are tiny, or lie outside the photo',
      );
    }
    return corners.rotated(parameters.quarterTurns);
  }

  void _checkLongSide(
    int value,
    String name, {
    required int min,
    required int max,
  }) {
    if (value < min || value > max) {
      throw ArgumentError.value(value, name, 'must be $min to $max');
    }
  }
}
