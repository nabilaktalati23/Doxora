import 'dart:math' as math;

/// The "1 euro" filter: a low-pass filter whose cut-off rises with the speed of
/// the signal, so it is heavy where the signal is still (the jitter of a
/// measurement is removed) and light where it moves (a page being followed does
/// not lag). One instance filters one number.
///
/// * [minCutoff] (Hz): how heavy the smoothing is when nothing moves. Lower is
///   steadier and slower to start.
/// * [beta]: how fast the smoothing lightens with speed. Higher follows faster
///   motion with less lag, and lets more jitter through while moving.
/// * [dCutoff] (Hz): the smoothing of the speed estimate itself.
///
/// Times are given by the caller (the moment each measurement was made), so the
/// filter is exact however unevenly the measurements arrive and is testable
/// without a clock.
class OneEuroFilter {
  OneEuroFilter({this.minCutoff = 0.5, this.beta = 12, this.dCutoff = 1})
    : assert(minCutoff > 0),
      assert(beta >= 0),
      assert(dCutoff > 0);

  final double minCutoff;
  final double beta;
  final double dCutoff;

  double? _x;
  double _dx = 0;
  Duration? _at;

  /// The filtered value, or null before the first measurement.
  double? get value => _x;

  /// Starts again at [x]: the next measurement is taken as it is.
  void reset([double? x, Duration? at]) {
    _x = x;
    _dx = 0;
    _at = x == null ? null : at;
  }

  /// The filtered value after the measurement [x] made at [at].
  double filter(double x, Duration at) {
    final previous = _x;
    final before = _at;
    if (previous == null || before == null) {
      _x = x;
      _dx = 0;
      _at = at;
      return x;
    }
    final dt = (at - before).inMicroseconds / 1e6;
    if (dt <= 0) return previous;
    final speed = (x - previous) / dt;
    _dx += _alpha(dCutoff, dt) * (speed - _dx);
    final cutoff = minCutoff + beta * _dx.abs();
    _x = previous + _alpha(cutoff, dt) * (x - previous);
    _at = at;
    return _x!;
  }

  static double _alpha(double cutoff, double dt) {
    final tau = 1 / (2 * math.pi * cutoff);
    return 1 / (1 + tau / dt);
  }
}
