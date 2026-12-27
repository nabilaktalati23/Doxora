import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';

/// The limits of a rotation (decision D-45, record 0013), from the spike on the
/// TECNO CM5: the pages are turned in the open document, which PDFium then
/// writes into a spool file first and the tool writes again into its work
/// folder, so the disk holds about twice the size S of the source for a moment,
/// while the memory is about S plus the process itself (200 pages and 218.6 MB:
/// peak PSS 278 MB). A signed file is saved incrementally, which can double the
/// output (measured x 2.0 on 200 pages), so it needs twice that disk.
///
/// The range measured on the phone is stated in the record; a bigger file is
/// not claimed to be safe, only checked against these numbers.
abstract final class RotateLimits {
  /// Free space needed: 2 x S, plus 5 % of it, plus this much.
  static const int diskMarginBytes = 50 * 1024 * 1024;

  /// Available memory needed: S plus this much.
  static const int memoryMarginBytes = 150 * 1024 * 1024;

  /// The free space a rotation of a source of [sourceBytes] needs; a [signed]
  /// source needs the space of an output twice as large.
  static int diskNeeded(int sourceBytes, {bool signed = false}) {
    final factor = signed ? 4 : 2;
    final base = sourceBytes * factor;
    return base + (base * 5 + 99) ~/ 100 + diskMarginBytes;
  }

  /// The available memory such a rotation needs.
  static int memoryNeeded(int sourceBytes) => sourceBytes + memoryMarginBytes;
}

/// The check made before a rotation starts: the same one by the screen (to say
/// why Rotate is off) and by the tool (which decides). It answers with the types
/// of the merge check.
abstract final class RotateResourceCheck {
  static MergeResourceVerdict evaluate(
    int sourceBytes,
    ResourceSnapshot snapshot, {
    bool signed = false,
  }) {
    final disk = RotateLimits.diskNeeded(sourceBytes, signed: signed);
    if (snapshot.freeBytes < disk) {
      return MergeResourceVerdict(
        MergeResourceVerdictKind.notEnoughSpace,
        needed: disk,
        available: snapshot.freeBytes,
      );
    }
    final memory = RotateLimits.memoryNeeded(sourceBytes);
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
