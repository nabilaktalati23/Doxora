import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';

/// How far the images of a PDF are brought down (P8-T8, decision D-46): the
/// most dots per inch an image keeps on the page and the quality of the JPEG it
/// is written with. Balanced is the default.
enum CompressLevel {
  light(220, 85),
  balanced(150, 70),
  strong(110, 50);

  const CompressLevel(this.maxDpi, this.quality);

  /// An image with more dots per inch on the page than this is brought down to
  /// it.
  final int maxDpi;

  /// The JPEG quality (1 to 100) the image is written with.
  final int quality;
}

/// The limits of a compression, from the spike on the TECNO CM5 (record
/// `docs/measurements/p8-t8`): the images are re-encoded in the open document,
/// which PDFium then writes into a spool file first and the tool writes again
/// into its work folder, so the disk holds about twice the size S of the source
/// for a moment; the memory held the whole document and its images (200 pages
/// and 218.6 MB: peak PSS 338 MB, RSS 457 MB, about 1.5 times the file).
///
/// **The largest file measured is 218.6 MB.** A bigger one is refused above
/// [maxSourceBytes] and below that is only checked against the numbers here.
abstract final class CompressLimits {
  /// The largest source the tool takes: a little above the largest measured.
  static const int maxSourceBytes = 250 * 1024 * 1024;

  /// Free space needed: 2 x S, plus 5 % of it, plus this much.
  static const int diskMarginBytes = 50 * 1024 * 1024;

  /// Available memory needed: 2 x S plus this much.
  static const int memoryMarginBytes = 150 * 1024 * 1024;

  /// The result is kept only if it is at least this share smaller than the
  /// source (a file that gets 1 % smaller is not worth a new copy).
  static const double minSaving = 0.05;

  /// An image smaller than this (bytes of data, or pixels on a side) is left
  /// alone.
  static const int minImageBytes = 20 * 1024;
  static const int minImageSide = 100;

  /// An image of more pixels than this is left alone: decoded it would take
  /// more than 120 MB.
  static const int maxImagePixels = 30 * 1000 * 1000;

  /// An image is replaced only if the new data is smaller than this share of
  /// the old.
  static const double imageGain = 0.9;

  static int diskNeeded(int sourceBytes) {
    final base = sourceBytes * 2;
    return base + (base * 5 + 99) ~/ 100 + diskMarginBytes;
  }

  static int memoryNeeded(int sourceBytes) =>
      sourceBytes * 2 + memoryMarginBytes;
}

/// The check made before a compression starts: the same one by the screen (to
/// say why it is off) and by the tool (which decides). A source above
/// [CompressLimits.maxSourceBytes] is not judged here; see
/// [CompressResourceCheck.tooLarge].
abstract final class CompressResourceCheck {
  static bool tooLarge(int sourceBytes) =>
      sourceBytes > CompressLimits.maxSourceBytes;

  static MergeResourceVerdict evaluate(
    int sourceBytes,
    ResourceSnapshot snapshot,
  ) {
    final disk = CompressLimits.diskNeeded(sourceBytes);
    if (snapshot.freeBytes < disk) {
      return MergeResourceVerdict(
        MergeResourceVerdictKind.notEnoughSpace,
        needed: disk,
        available: snapshot.freeBytes,
      );
    }
    final memory = CompressLimits.memoryNeeded(sourceBytes);
    if (snapshot.memoryHeadroomBytes < memory) {
      return MergeResourceVerdict(
        MergeResourceVerdictKind.notEnoughMemory,
        needed: memory,
        available: snapshot.memoryHeadroomBytes,
      );
    }
    return const MergeResourceVerdict(MergeResourceVerdictKind.ok);
  }
}
