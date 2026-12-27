import 'dart:isolate';
import 'dart:math' as math;

import 'package:document_app/core/image/dart/canny.dart';
import 'package:document_app/core/image/dart/gray_ops.dart';
import 'package:document_app/core/image/dart/hough_lines.dart';
import 'package:document_app/core/image/dart/quad_search.dart';
import 'package:document_app/core/image/dart/region_cue.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_frame.dart';
import 'package:document_app/core/image/isolate_runner.dart';
import 'package:document_app/core/image/page_detector.dart';

/// Frames below this size hold too little to find a page in.
const int minDetectionSide = 32;

/// The longest side the finder works at. Larger frames are shrunk by a whole
/// factor first.
const int detectionLongSide = 640;

/// Finds the page in [frame], synchronously: for use inside a worker isolate
/// (the live preview keeps one) or in tests. Most callers want
/// [DartPageDetector].
///
/// Two cues, both scored the same way, and the better outline wins: straight
/// lines (a Hough transform on Canny edges, then the best four lines) and the
/// largest light or dark region.
PageDetection? findPage(ImageFrame frame) {
  _checkSize(frame.width, frame.height);
  return findPageInGray(toGray(frame));
}

/// The same search on brightness alone: what a camera's luminance plane gives
/// without any colour conversion. Frames larger than the working size are
/// shrunk by a whole factor first.
PageDetection? findPageInGray(GrayFrame input) {
  _checkSize(input.width, input.height);
  final sw = Stopwatch()..start();
  var gray = input;
  final longSide = math.max(gray.width, gray.height);
  if (longSide > detectionLongSide * 1.25) {
    gray = shrinkGray(gray, (longSide / detectionLongSide).round());
  }
  // Smooth, then take out the thin dark marks (text): what is left is the page,
  // the table and their outlines.
  final blurred = closeGray(gaussian5(gray), 3);
  final edges = cannyEdges(blurred);
  final lines = houghLines(edges);
  final fromLines = bestQuadFromLines(edges, blurred, lines);
  final fromRegion = regionQuad(blurred, edges);

  QuadCandidate? best = fromLines;
  var method = DetectionMethod.lines;
  if (fromRegion != null && (best == null || fromRegion.value > best.value)) {
    best = fromRegion;
    method = DetectionMethod.region;
  }
  if (best == null) return null;

  final w = gray.width.toDouble(), h = gray.height.toDouble();
  final c = best.corners;
  return PageDetection(
    corners: Quad(
      (c[0].$1 / w, c[0].$2 / h),
      (c[1].$1 / w, c[1].$2 / h),
      (c[2].$1 / w, c[2].$2 / h),
      (c[3].$1 / w, c[3].$2 / h),
    ),
    confidence: best.score.composite.clamp(0.0, 1.0),
    isConfident: best.score.isConfident,
    method: method,
    elapsed: sw.elapsed,
  );
}

void _checkSize(int width, int height) {
  if (width < minDetectionSide || height < minDetectionSide) {
    throw ArgumentError(
      'a frame to search must be at least $minDetectionSide px on each side, '
      'got $width x $height',
    );
  }
}

/// What crosses to the worker isolate: pixels moved, not copied twice.
class _DetectJob {
  _DetectJob(this.pixels, this.width, this.height);

  final TransferableTypedData pixels;
  final int width;
  final int height;
}

/// What comes back: plain numbers.
class _DetectResult {
  _DetectResult(
    this.corners,
    this.confidence,
    this.confident,
    this.method,
    this.micros,
  );

  final List<double>? corners;
  final double confidence;
  final bool confident;
  final int method;
  final int micros;
}

_DetectResult _detectInWorker(_DetectJob job) {
  final frame = ImageFrame(
    job.width,
    job.height,
    job.pixels.materialize().asUint8List(),
  );
  final found = findPage(frame);
  if (found == null) return _DetectResult(null, 0, false, 0, 0);
  return _DetectResult(
    found.corners.toList(),
    found.confidence,
    found.isConfident,
    found.method.index,
    found.elapsed.inMicroseconds,
  );
}

/// The pure-Dart [PageDetector]: runs [findPage] in a background isolate.
class DartPageDetector implements PageDetector {
  const DartPageDetector();

  @override
  Future<PageDetection?> detect(ImageFrame frame) async {
    _checkSize(frame.width, frame.height);
    final job = _DetectJob(
      TransferableTypedData.fromList([frame.rgba]),
      frame.width,
      frame.height,
    );
    final result = await runInBackground(_detectInWorker, job);
    final corners = result.corners;
    if (corners == null) return null;
    return PageDetection(
      corners: Quad.fromList(corners),
      confidence: result.confidence,
      isConfident: result.confident,
      method: DetectionMethod.values[result.method],
      elapsed: Duration(microseconds: result.micros),
    );
  }
}
