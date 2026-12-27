import 'dart:typed_data';

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_frame.dart';
import 'package:document_app/core/image/page_detector.dart';

/// How a straightened page is made to look. Matches the names of the page
/// filters of decision D-36 (the editor maps its stored filter to this by name).
enum RenderFilter {
  /// The page as photographed, only straightened.
  original,

  /// Colours kept, brightness stretched so the page looks crisp.
  color,

  /// One channel, brightness only.
  grayscale,

  /// Ink and paper only, with a local threshold that survives shadows.
  blackWhite,

  /// The light falling on the page divided out: white paper, no shadows, colour
  /// kept. Optional; never chosen for the person.
  magicColor,
}

/// The whole recipe for turning a photo into a page: the original photo and this
/// record are enough to make the page again.
class RenderParameters {
  RenderParameters({
    Quad? corners,
    this.quarterTurns = 0,
    this.filter = RenderFilter.original,
    this.brightness = 0,
    this.contrast = 0,
    this.sharpness = 0,
    this.shadowRemoval = false,
  }) : corners = corners ?? Quad.full() {
    if (quarterTurns < 0 || quarterTurns > 3) {
      throw ArgumentError.value(quarterTurns, 'quarterTurns', 'must be 0 to 3');
    }
    if (!brightness.isFinite || brightness < -1 || brightness > 1) {
      throw ArgumentError.value(brightness, 'brightness', 'must be -1 to 1');
    }
    if (!contrast.isFinite || contrast < -1 || contrast > 1) {
      throw ArgumentError.value(contrast, 'contrast', 'must be -1 to 1');
    }
    if (!sharpness.isFinite || sharpness < 0 || sharpness > 1) {
      throw ArgumentError.value(sharpness, 'sharpness', 'must be 0 to 1');
    }
  }

  /// The page in the photo as fractions of its width and height (the whole photo
  /// by default).
  final Quad corners;

  /// The page turned this many quarter turns clockwise.
  final int quarterTurns;

  final RenderFilter filter;

  /// -1 to 1; 0 changes nothing.
  final double brightness;
  final double contrast;

  /// 0 to 1; 0 changes nothing.
  final double sharpness;

  /// Divides the light falling on the page out before the filter, so shadows go
  /// and the paper comes out even. It applies to Color, Grayscale and Black and
  /// white; Original is left as photographed, and Magic Color always does it.
  final bool shadowRemoval;
}

/// A page straightened and turned, in colour and with no look applied: the part
/// of a preview that does not change when a filter or a slider does. Keeping it
/// lets the editor redo only the look while a slider moves.
class WarpedPage {
  const WarpedPage({
    required this.width,
    required this.height,
    required this.rgb,
  });

  final int width;
  final int height;

  /// Three bytes a pixel.
  final Uint8List rgb;
}

/// A photo opened for interactive editing: decoded once at a modest size, so
/// every preview after it costs a straightening and a filter, not a decode.
class PhotoProxy {
  const PhotoProxy({
    required this.path,
    required this.sourceWidth,
    required this.sourceHeight,
    required this.frame,
  });

  final String path;

  /// The photo's size as it should be seen (orientation applied).
  final int sourceWidth;
  final int sourceHeight;

  /// The photo shrunk to at most the size it was opened at.
  final ImageFrame frame;
}

/// A page ready for the screen: raw pixels, no compression step.
class PreviewImage {
  const PreviewImage({
    required this.width,
    required this.height,
    required this.rgba,
  });

  final int width;
  final int height;

  /// Four bytes a pixel, opaque.
  final Uint8List rgba;
}

/// A page written to a file.
class RenderedPage {
  const RenderedPage({
    required this.path,
    required this.width,
    required this.height,
    required this.bytes,
    required this.decode,
    required this.warp,
    required this.filter,
    required this.encode,
  });

  final String path;
  final int width;
  final int height;

  /// Size of the file.
  final int bytes;

  /// Where the time went.
  final Duration decode;
  final Duration warp;
  final Duration filter;
  final Duration encode;

  Duration get total => decode + warp + filter + encode;
}

/// Turns photos into pages. It reads originals and writes new files; it never
/// changes an original and keeps nothing between calls.
abstract interface class ImageProcessor {
  /// Opens [path] for interactive editing, decoded to at most [longSide] pixels
  /// on its long side.
  Future<PhotoProxy> openProxy(String path, {int longSide = 1600});

  /// The straightened, filtered page as raw pixels, about [longSide] pixels on
  /// its long side. For the editor's live preview: no JPEG is made.
  Future<PreviewImage> renderPreview(
    PhotoProxy proxy,
    RenderParameters parameters, {
    int longSide = 1300,
  });

  /// The page straightened and turned, about [longSide] pixels on its long
  /// side, with no filter or adjustment. Only the corners and the turn of
  /// [parameters] are used. Give it to [lookPreview] for each look.
  Future<WarpedPage> warpPreview(
    PhotoProxy proxy,
    RenderParameters parameters, {
    int longSide = 1200,
  });

  /// [page] with the filter, the shadow removal, the sharpness and the
  /// brightness and contrast of [parameters]: raw pixels, no JPEG. Costs only the
  /// look, not the straightening.
  Future<PreviewImage> lookPreview(
    WarpedPage page,
    RenderParameters parameters,
  );

  /// Makes the page from the photo at [sourcePath] and writes it as a JPEG to
  /// [outputPath] (through a temporary file, then a rename, so a failure leaves
  /// no half-written page). Only the filter chosen is computed. The photo is
  /// decoded at the size the page needs, never at its full size unless the page
  /// needs it.
  Future<RenderedPage> renderPage({
    required String sourcePath,
    required RenderParameters parameters,
    required String outputPath,
    int longSide = 2339,
    int quality = 85,
  });

  /// Finds the page in the photo at [path], with corners as fractions of the
  /// photo, or null if nothing page-like is in it.
  Future<PageDetection?> detectInPhoto(String path);
}
