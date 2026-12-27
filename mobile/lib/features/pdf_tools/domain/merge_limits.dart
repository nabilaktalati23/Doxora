import 'package:document_app/features/pdf_tools/domain/device_resources.dart';

/// The limits of a merge (decision D-42, record 0011).
///
/// The result of a merge is about the sum S of the sizes of its inputs. PDFium
/// writes it into a temporary file first and the tool writes it again into its
/// work folder, so the disk has to hold about twice S for a moment; the memory
/// peak measured on the TECNO CM5 was about 2 x S plus the process itself. The
/// numbers below are the initial limits of the record: they are changed only by
/// a new record.
abstract final class MergeLimits {
  /// The most documents one merge takes. It is never raised.
  static const int maxFiles = 20;

  /// Free space needed: 2 x S, plus 5 % of it, plus this much.
  static const int diskMarginBytes = 50 * 1024 * 1024;

  /// Available memory needed: 2 x S plus this much.
  static const int memoryMarginBytes = 150 * 1024 * 1024;

  /// The free space a merge of inputs that add up to [sumBytes] needs.
  static int diskNeeded(int sumBytes) =>
      sumBytes * 2 + (sumBytes * 2 * 5 + 99) ~/ 100 + diskMarginBytes;

  /// The available memory such a merge needs.
  static int memoryNeeded(int sumBytes) => sumBytes * 2 + memoryMarginBytes;
}

/// Whether a merge may start.
enum MergeResourceVerdictKind { ok, notEnoughSpace, notEnoughMemory }

/// The answer of [MergeResourceCheck.evaluate].
class MergeResourceVerdict {
  const MergeResourceVerdict(this.kind, {this.needed = 0, this.available = 0});

  final MergeResourceVerdictKind kind;

  /// For a refusal: the bytes needed and the bytes there are.
  final int needed;
  final int available;

  bool get ok => kind == MergeResourceVerdictKind.ok;
}

/// The check made before a merge, the same one by the screen (to say why Merge
/// is off) and by the tool (which is the one that decides).
abstract final class MergeResourceCheck {
  static MergeResourceVerdict evaluate(
    int sumBytes,
    ResourceSnapshot snapshot,
  ) {
    final disk = MergeLimits.diskNeeded(sumBytes);
    if (snapshot.freeBytes < disk) {
      return MergeResourceVerdict(
        MergeResourceVerdictKind.notEnoughSpace,
        needed: disk,
        available: snapshot.freeBytes,
      );
    }
    final memory = MergeLimits.memoryNeeded(sumBytes);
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
