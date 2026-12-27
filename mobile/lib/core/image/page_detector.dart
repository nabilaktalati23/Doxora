import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_frame.dart';

/// Which of the finder's two cues produced the corners.
enum DetectionMethod {
  /// Straight edges: lines found in the picture and the best four of them.
  lines,

  /// Brightness: the largest light or dark region and its best four corners,
  /// for pages whose edges are too soft for lines.
  region,
}

/// A page the finder found in a frame.
class PageDetection {
  const PageDetection({
    required this.corners,
    required this.confidence,
    required this.isConfident,
    required this.method,
    required this.elapsed,
  });

  /// Where the page is, as fractions of the frame (0 to 1), clockwise from the
  /// top left.
  final Quad corners;

  /// 0 to 1: how well the outline fits what is in the frame.
  final double confidence;

  /// Whether the finder believes its answer. An answer that is not confident is
  /// still the best guess, useful as a starting place for hand adjustment.
  final bool isConfident;

  final DetectionMethod method;

  /// How long the search took.
  final Duration elapsed;
}

/// Finds the page in a picture. It works on a small picture (about 640 px on its
/// long side; larger ones are shrunk first) and never touches the camera or
/// storage.
abstract interface class PageDetector {
  /// The page in [frame], or null if nothing page-like is in it. Runs off the
  /// calling isolate.
  Future<PageDetection?> detect(ImageFrame frame);
}
