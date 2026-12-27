// The arithmetic of the motion benchmark (tool/motion_bench.dart): percentiles
// of frame times, and how many frames missed their time. Plain Dart, so it can
// be tested without a phone. A developer tool, not part of the app.
//
// Frame times are in milliseconds. The budget is the one of the Roadmap
// (section 12.2): a frame of an animation takes at most 16.6 ms at the 95th
// percentile. The second line, 33.3 ms (two frames at 60 Hz), is the proposed
// limit for the 99th percentile; both are proposals until they are calibrated.

/// One drawn frame: how long the UI thread took to build it, how long the
/// raster thread took to draw it, and the time from the start of the frame to
/// the end of drawing.
class FrameSample {
  const FrameSample({
    required this.buildMs,
    required this.rasterMs,
    required this.totalMs,
  });

  final double buildMs;
  final double rasterMs;
  final double totalMs;
}

/// The proposed budget of one frame at 60 Hz, in milliseconds.
const double frameBudgetMs = 16.6;

/// The proposed limit of the 99th percentile: two frames at 60 Hz.
const double frameLimitMs = 33.3;

/// The 100th percentile that is not allowed: a frame of this length or more is
/// a visible stall.
const double frameStallMs = 100;

/// The [p]th percentile (0 to 100) of [values] by the nearest-rank method: the
/// smallest value that at least p% of the values are not above. Nothing is
/// interpolated, so a percentile is always a time that was really measured. An
/// empty list gives 0.
double percentile(List<double> values, double p) {
  if (values.isEmpty) return 0;
  final sorted = [...values]..sort();
  final rank = (p / 100 * sorted.length).ceil();
  final index = rank < 1
      ? 0
      : (rank > sorted.length ? sorted.length - 1 : rank - 1);
  return sorted[index];
}

/// The usual summary of a list of times.
class Series {
  const Series({
    required this.count,
    required this.mean,
    required this.p50,
    required this.p90,
    required this.p95,
    required this.p99,
    required this.max,
  });

  factory Series.of(List<double> values) {
    if (values.isEmpty) {
      return const Series(
        count: 0,
        mean: 0,
        p50: 0,
        p90: 0,
        p95: 0,
        p99: 0,
        max: 0,
      );
    }
    return Series(
      count: values.length,
      mean: values.reduce((a, b) => a + b) / values.length,
      p50: percentile(values, 50),
      p90: percentile(values, 90),
      p95: percentile(values, 95),
      p99: percentile(values, 99),
      max: values.reduce((a, b) => a > b ? a : b),
    );
  }

  final int count;
  final double mean;
  final double p50;
  final double p90;
  final double p95;
  final double p99;
  final double max;

  Map<String, Object> toJson() => {
    'n': count,
    'mean': _round(mean),
    'p50': _round(p50),
    'p90': _round(p90),
    'p95': _round(p95),
    'p99': _round(p99),
    'max': _round(max),
  };
}

double _round(double v) => (v * 100).round() / 100;

/// The three series of a set of frames, and how many missed their time.
class FrameStats {
  FrameStats(List<FrameSample> frames)
    : frames = frames.length,
      build = Series.of([for (final f in frames) f.buildMs]),
      raster = Series.of([for (final f in frames) f.rasterMs]),
      total = Series.of([for (final f in frames) f.totalMs]),
      late = frames.where((f) => f.totalMs > frameBudgetMs).length,
      veryLate = frames.where((f) => f.totalMs > frameLimitMs).length,
      stalls = frames.where((f) => f.totalMs >= frameStallMs).length;

  final int frames;
  final Series build;
  final Series raster;
  final Series total;

  /// Frames over 16.6 ms, over 33.3 ms, and of 100 ms or more.
  final int late;
  final int veryLate;
  final int stalls;

  /// Whether the percentiles can be trusted: the 99th of fewer than 100 frames
  /// is just the slowest one. Below 300 frames the report says "max" instead of
  /// a 99th percentile it cannot support.
  bool get enoughForP99 => frames >= 300;

  /// Whether the frames are within the proposed budgets.
  bool get withinBudget =>
      total.p95 <= frameBudgetMs && total.p99 <= frameLimitMs && stalls == 0;

  Map<String, Object> toJson() => {
    'frames': frames,
    'build': build.toJson(),
    'raster': raster.toJson(),
    'total': total.toJson(),
    'late': late,
    'veryLate': veryLate,
    'stalls': stalls,
    'p99Supported': enoughForP99,
  };
}

/// What one case of the benchmark measured: its first run on its own (the cold
/// one, where a shader or a cache might cost), the other runs together (the
/// warm ones), and the frames drawn while nothing was animating.
class CaseResult {
  const CaseResult({
    required this.name,
    required this.cold,
    required this.warm,
    required this.runs,
    required this.idleFrames,
    this.interrupted = 0,
  });

  final String name;
  final FrameStats cold;
  final FrameStats warm;

  /// How many times the animation was run, the cold one included.
  final int runs;

  /// Frames drawn in the quiet seconds after the last run: 0 when nothing keeps
  /// animating.
  final int idleFrames;

  /// How many times the app left the foreground while the case ran (the screen
  /// went off, another app came up). A frame is not drawn then, so the numbers
  /// of such a case say nothing.
  final int interrupted;

  /// Whether the numbers can be trusted: the app stayed in front and frames were
  /// drawn.
  bool get valid => interrupted == 0 && warm.frames > 0 && cold.frames > 0;

  Map<String, Object> toJson() => {
    'case': name,
    'valid': valid,
    'interrupted': interrupted,
    'runs': runs,
    'cold': cold.toJson(),
    'warm': warm.toJson(),
    'idleFrames': idleFrames,
  };
}
