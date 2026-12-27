import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_frame.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/core/image/page_detector.dart';
import 'package:image/image.dart' as img;

/// An [ImageProcessor] for the editor's tests: photos of 400 x 300 whatever the
/// path, previews of a few pixels, and a scripted answer to the page finder. It
/// keeps what it was asked, so a test can see what the editor drew.
class FakeEditorProcessor implements ImageProcessor {
  FakeEditorProcessor({this.detection});

  /// What the finder answers for any photo; null means it finds nothing.
  PageDetection? detection;

  /// Answers per path, over [detection].
  final Map<String, PageDetection?> detections = {};

  bool failOpen = false;
  bool failRender = false;

  /// Makes the final render (an export) fail.
  bool failFinalRender = false;

  /// The output paths of the final renders, in order.
  final List<String> finalRenders = [];

  int opens = 0;
  int detects = 0;
  final List<RenderParameters> renders = [];
  final List<int> renderSides = [];

  @override
  Future<PhotoProxy> openProxy(String path, {int longSide = 1600}) async {
    if (failOpen) throw StateError('cannot open $path');
    opens++;
    return PhotoProxy(
      path: path,
      sourceWidth: 400,
      sourceHeight: 300,
      frame: ImageFrame(4, 3, Uint8List(4 * 3 * 4)),
    );
  }

  @override
  Future<PreviewImage> renderPreview(
    PhotoProxy proxy,
    RenderParameters parameters, {
    int longSide = 1300,
  }) async {
    if (failRender) throw StateError('cannot render');
    renders.add(parameters);
    renderSides.add(longSide);
    return PreviewImage(width: 3, height: 4, rgba: Uint8List(3 * 4 * 4));
  }

  /// Every look asked for, in order (the pictures the editor drew while trying a
  /// filter or a slider).
  final List<RenderParameters> looks = [];
  final List<int> warpSides = [];
  bool failLook = false;

  @override
  Future<WarpedPage> warpPreview(
    PhotoProxy proxy,
    RenderParameters parameters, {
    int longSide = 1200,
  }) async {
    if (failRender) throw StateError('cannot warp');
    warpSides.add(longSide);
    // The width says which warp it is (12 for 1,200, 8 for 800, 2 for 240), so a
    // test can tell which one a look was made from.
    final width = (longSide ~/ 100).clamp(1, 40);
    return WarpedPage(width: width, height: 4, rgb: Uint8List(width * 4 * 3));
  }

  @override
  Future<PreviewImage> lookPreview(
    WarpedPage page,
    RenderParameters parameters,
  ) async {
    if (failLook) throw StateError('cannot make the look');
    looks.add(parameters);
    return PreviewImage(
      width: page.width,
      height: page.height,
      rgba: Uint8List(page.width * page.height * 4),
    );
  }

  @override
  Future<RenderedPage> renderPage({
    required String sourcePath,
    required RenderParameters parameters,
    required String outputPath,
    int longSide = 2339,
    int quality = 85,
  }) async {
    finalRenders.add(outputPath);
    if (failFinalRender) throw StateError('the disk is full');
    // A real, small JPEG at the path asked for, so a PDF can be made of it.
    final image = img.Image(width: 60, height: 80);
    img.fill(image, color: img.ColorRgb8(200, 190, 180));
    final bytes = img.encodeJpg(image);
    final file = File(outputPath);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes);
    return RenderedPage(
      path: outputPath,
      width: 60,
      height: 80,
      bytes: bytes.length,
      decode: Duration.zero,
      warp: Duration.zero,
      filter: Duration.zero,
      encode: Duration.zero,
    );
  }

  @override
  Future<PageDetection?> detectInPhoto(String path) async {
    detects++;
    return detections.containsKey(path) ? detections[path] : detection;
  }
}

/// A finder answer: a page with these corners.
PageDetection pageAt(Quad corners, {bool confident = true}) => PageDetection(
  corners: corners,
  confidence: confident ? 0.95 : 0.3,
  isConfident: confident,
  method: DetectionMethod.lines,
  elapsed: const Duration(milliseconds: 20),
);
