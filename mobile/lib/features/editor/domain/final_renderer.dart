import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/core/utils/cancel_token.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';

export 'package:document_app/core/utils/cancel_token.dart';

/// The recipe of the preview and of the final page for the saved settings of a
/// page. **One function** makes it for both, so that the page that is exported is
/// the page that was shown: the same crop, turn, filter and adjustments.
RenderParameters renderParametersOf(PageParameters p) => RenderParameters(
  corners: p.corners == null ? null : Quad.fromList(p.corners!),
  quarterTurns: p.quarterTurns,
  filter:
      RenderFilter.values.asNameMap()[p.filter.name] ?? RenderFilter.original,
  brightness: p.brightness,
  contrast: p.contrast,
  sharpness: p.sharpness,
  shadowRemoval: p.shadowRemoval,
);

/// How large and how compressed the pages of an export are.
class FinalQuality {
  const FinalQuality({
    required this.longSide,
    required this.jpegQuality,
    this.keepOriginals = false,
  });

  /// The longest side of a page, in pixels (2,339 is an A4 sheet at 200 dpi).
  final int longSide;

  /// 1 to 100.
  final int jpegQuality;

  /// Whether a page that needs no work (the whole photo, the Original look) keeps
  /// its original JPEG however large it is. When false, such a page is used as it
  /// is only if it is no larger than [longSide]; a larger one is rendered down,
  /// so that a smaller export is smaller for every page.
  final bool keepOriginals;

  /// A4 at 200 dpi, JPEG 85: the default, what a scan is kept at.
  static const FinalQuality high = FinalQuality(
    longSide: 2339,
    jpegQuality: 85,
    keepOriginals: true,
  );

  /// A4 at 150 dpi, JPEG 80: a smaller file, and about half the memory and time
  /// for a page. An untouched original larger than this is rendered down.
  static const FinalQuality standard = FinalQuality(
    longSide: 1754,
    jpegQuality: 80,
  );

  @override
  bool operator ==(Object other) =>
      other is FinalQuality &&
      other.longSide == longSide &&
      other.jpegQuality == jpegQuality &&
      other.keepOriginals == keepOriginals;

  @override
  int get hashCode => Object.hash(longSide, jpegQuality, keepOriginals);
}

/// Changes to the way pages are made that make the pictures made before out of
/// date. Raise it when a filter, the straightening or the encoder changes.
const int finalRenderVersion = 1;

/// A short name for a page's final picture: 16 hex digits made from everything
/// that decides what the picture looks like, and nothing else.
///
/// Two settings that give the same picture give the same name (no corners is the
/// whole photo; the shadow switch does not matter to Original and to Magic Color,
/// which handle it themselves), and any change that gives another picture gives
/// another name, so a picture on disk is **valid exactly when its name is the one
/// asked for**.
String finalFingerprint(PageParameters p, FinalQuality quality) {
  final corners = p.corners ?? Quad.full().toList();
  final usesShadows =
      p.filter != PageFilter.original && p.filter != PageFilter.magicColor;
  final text = [
    'v$finalRenderVersion',
    corners.map((v) => v.toStringAsFixed(5)).join(','),
    p.quarterTurns,
    p.filter.name,
    p.brightness.toStringAsFixed(4),
    p.contrast.toStringAsFixed(4),
    p.sharpness.toStringAsFixed(4),
    usesShadows && p.shadowRemoval,
    quality.longSide,
    quality.jpegQuality,
  ].join('|');
  return _hash64(text);
}

String _hash64(String text) {
  var a = 0x811c9dc5, b = 0x01000193 ^ 0x5bd1e995;
  for (final unit in text.codeUnits) {
    a = ((a ^ unit) * 0x01000193) & 0xffffffff;
    b = ((b + unit) * 0x85ebca6b ^ (b >> 13)) & 0xffffffff;
  }
  return a.toRadixString(16).padLeft(8, '0') +
      b.toRadixString(16).padLeft(8, '0');
}

/// How a page was got ready.
enum FinalPageKind {
  /// The original JPEG file as it is (not re-encoded); a viewer is told how to
  /// turn it.
  passthrough,

  /// Made now: straightened, filtered and written as a new JPEG.
  rendered,

  /// Made before, with the same settings, and found on the disk.
  reused,
}

/// One page of an export: the file to put in it and how it is to be shown.
class FinalPage {
  const FinalPage({
    required this.page,
    required this.path,
    required this.imageWidth,
    required this.imageHeight,
    required this.rotation,
    required this.bytes,
    required this.kind,
  });

  /// The page of the scan this is.
  final ScanPage page;

  /// The JPEG, relative to the app's storage: the original itself for a
  /// passthrough, else the picture in `processed/`.
  final String path;

  /// The size of the picture as it is stored.
  final int imageWidth;
  final int imageHeight;

  /// How many degrees clockwise a viewer must turn the stored picture to show
  /// the page upright: 0 for a made picture, and for a passthrough what the
  /// phone's orientation and the turn the person gave the page add up to.
  final int rotation;

  /// The size of the file.
  final int bytes;

  final FinalPageKind kind;

  /// The size of the page as it is shown, after [rotation].
  int get displayWidth => rotation % 180 == 0 ? imageWidth : imageHeight;
  int get displayHeight => rotation % 180 == 0 ? imageHeight : imageWidth;
}

/// Where a render is, for a progress bar.
class RenderProgress {
  const RenderProgress({required this.done, required this.total, this.last});

  /// Pages ready.
  final int done;

  /// Pages in the scan.
  final int total;

  /// The page that was just made ready, or null at the start.
  final FinalPage? last;

  double get fraction => total == 0 ? 1 : done / total;
}

/// A render that was stopped by its [CancelToken].
class RenderCancelled implements Exception {
  const RenderCancelled();

  @override
  String toString() => 'RenderCancelled';
}

/// The settings of a page changed while its picture was being made, so the
/// picture is not kept.
class PageChangedWhileRendering implements Exception {
  const PageChangedWhileRendering(this.pageId);

  final String pageId;

  @override
  String toString() => 'PageChangedWhileRendering: $pageId';
}

/// Makes the final picture of each page of a scan, in order, one at a time.
///
/// It reads the originals and writes only new files in `processed/` (it never
/// changes or removes an original). A page with the whole photo as its crop and
/// the Original look is **not re-encoded**: its JPEG is used as it is, and the
/// turn is given as a rotation. Any other page is rendered at [FinalQuality] and
/// kept under a name made from its settings, so an export made twice renders
/// nothing the second time, and after an edit renders only the pages that
/// changed.
abstract interface class FinalRenderer {
  /// The pages of the scan [documentId] that are not deleted, ready for an
  /// export, in their order. Calls [onProgress] before the first page and after
  /// each one. Throws [RenderCancelled] if [cancel] was used, or the error that
  /// stopped a page (nothing is kept of that page).
  ///
  /// [pageIds] limits the render to those pages (still in the scan's order);
  /// null is every page. With [bakeTurns], a page the person turned is rendered
  /// with the turn in its pixels instead of being given a rotation, for a file
  /// that is shown without a PDF (an image).
  Future<List<FinalPage>> renderDocument(
    String documentId, {
    FinalQuality quality = FinalQuality.high,
    Set<String>? pageIds,
    bool bakeTurns = false,
    void Function(RenderProgress progress)? onProgress,
    CancelToken? cancel,
  });
}
