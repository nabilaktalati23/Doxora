import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';

/// The limits of a split (decision D-44, record 0012), from the spike on the
/// TECNO CM5: the open source costs about its own size in memory and nothing
/// builds up over the outputs; the outputs of scans add up to the size of the
/// source, but pages that share a picture or a font each carry a copy, so the
/// sum can be much larger and is watched while the outputs are made.
abstract final class SplitLimits {
  /// The most outputs one run makes (what was measured).
  static const int maxOutputs = 200;

  /// Memory needed: the size of the source plus this much.
  static const int memoryMarginBytes = 150 * 1024 * 1024;

  /// Free space needed: 1.1 x the size of the source plus this much.
  static const int diskMarginBytes = 50 * 1024 * 1024;

  /// The space guard looks after this many outputs, then after every
  /// [guardEvery], and after any output larger than [bigOutputBytes].
  static const int guardFirst = 3;
  static const int guardEvery = 5;
  static const int bigOutputBytes = 20 * 1024 * 1024;

  /// The person is asked before going on if the outputs would be more than
  /// [growthFactor] x the source and more than [growthMinBytes].
  static const int growthFactor = 5;
  static const int growthMinBytes = 100 * 1024 * 1024;

  /// The free space a split of a source of [sourceBytes] needs to begin.
  static int diskNeeded(int sourceBytes) =>
      sourceBytes * 11 ~/ 10 + diskMarginBytes;

  /// The available memory it needs.
  static int memoryNeeded(int sourceBytes) => sourceBytes + memoryMarginBytes;
}

/// The check made before a split starts: the same one by the screen (to say why
/// Split is off) and by the tool (which decides). It answers with the types of
/// the merge check.
abstract final class SplitResourceCheck {
  static MergeResourceVerdict evaluate(
    int sourceBytes,
    ResourceSnapshot snapshot,
  ) {
    final disk = SplitLimits.diskNeeded(sourceBytes);
    if (snapshot.freeBytes < disk) {
      return MergeResourceVerdict(
        MergeResourceVerdictKind.notEnoughSpace,
        needed: disk,
        available: snapshot.freeBytes,
      );
    }
    final memory = SplitLimits.memoryNeeded(sourceBytes);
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

/// What the guard says after an output.
enum SpaceGuardKind { ok, notEnoughSpace, growth }

class SpaceGuardDecision {
  const SpaceGuardDecision(
    this.kind, {
    this.projectedTotalBytes = 0,
    this.neededBytes = 0,
    this.availableBytes = 0,
  });

  final SpaceGuardKind kind;

  /// The projected sum of all the outputs.
  final int projectedTotalBytes;

  /// For [SpaceGuardKind.notEnoughSpace]: the free space still needed and the
  /// free space there is.
  final int neededBytes;
  final int availableBytes;
}

/// Watches the space while the outputs of a split are made: from what the
/// first outputs weigh it projects the sum of all of them, and stops the run
/// before the disk is full, or asks once if the outputs will be far larger
/// than the source.
class SplitSpaceGuard {
  SplitSpaceGuard({required this.sourceBytes, required this.totalOutputs});

  final int sourceBytes;
  final int totalOutputs;

  bool _asked = false;

  /// Whether to read the free space after output number [done] (1-based) that
  /// weighed [lastOutputBytes].
  bool shouldCheck(int done, int lastOutputBytes) {
    if (done >= totalOutputs) return false;
    if (lastOutputBytes > SplitLimits.bigOutputBytes) return true;
    if (done < SplitLimits.guardFirst) return false;
    return (done - SplitLimits.guardFirst) % SplitLimits.guardEvery == 0;
  }

  /// The decision once [done] outputs weigh [bytesSoFar] together and the free
  /// space is [freeBytes]. The question about growth is asked once.
  SpaceGuardDecision judge({
    required int done,
    required int bytesSoFar,
    required int freeBytes,
  }) {
    if (done <= 0) return const SpaceGuardDecision(SpaceGuardKind.ok);
    final projected = bytesSoFar * totalOutputs ~/ done;
    final remaining = projected - bytesSoFar;
    final needed = remaining * 11 ~/ 10 + SplitLimits.diskMarginBytes;
    if (freeBytes < needed) {
      return SpaceGuardDecision(
        SpaceGuardKind.notEnoughSpace,
        projectedTotalBytes: projected,
        neededBytes: needed,
        availableBytes: freeBytes,
      );
    }
    if (!_asked &&
        projected > sourceBytes * SplitLimits.growthFactor &&
        projected > SplitLimits.growthMinBytes) {
      _asked = true;
      return SpaceGuardDecision(
        SpaceGuardKind.growth,
        projectedTotalBytes: projected,
      );
    }
    return SpaceGuardDecision(
      SpaceGuardKind.ok,
      projectedTotalBytes: projected,
    );
  }
}
