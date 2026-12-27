import 'package:document_app/core/image/geometry.dart';

/// Turns the jittery corners the page finder gives, ten times a second, into a
/// frame that moves calmly: it eases toward each new answer, ignores changes too
/// small to see, and jumps at once when the page is really somewhere else.
///
/// Corners are fractions of the frame (0 to 1), so the thresholds do not depend
/// on the screen: [deadZone] is about 2 dp on a phone's width.
class CornerSmoother {
  CornerSmoother({this.factor = 0.45, this.deadZone = 0.005, this.jump = 0.12})
    : assert(factor > 0 && factor <= 1),
      assert(deadZone >= 0),
      assert(jump > deadZone);

  /// How much of the way to the new answer is taken at each update.
  final double factor;

  /// A change in every corner smaller than this leaves the frame where it is.
  final double deadZone;

  /// A change in any corner larger than this snaps to the new answer.
  final double jump;

  Quad? _current;

  Quad? get current => _current;

  /// The frame after taking [target] into account.
  Quad update(Quad target) {
    final now = _current;
    if (now == null) return _current = target;
    final delta = _largestShift(now, target);
    if (delta >= jump) return _current = target;
    if (delta < deadZone) return now;
    return _current = _ease(now, target);
  }

  /// Forgets the frame (the page was lost): the next answer appears at once.
  void reset() => _current = null;

  Quad _ease(Quad a, Quad b) {
    Pt mix(Pt p, Pt q) =>
        (p.$1 + (q.$1 - p.$1) * factor, p.$2 + (q.$2 - p.$2) * factor);
    return Quad(
      mix(a.topLeft, b.topLeft),
      mix(a.topRight, b.topRight),
      mix(a.bottomRight, b.bottomRight),
      mix(a.bottomLeft, b.bottomLeft),
    );
  }

  double _largestShift(Quad a, Quad b) {
    var worst = 0.0;
    final pa = a.points, pb = b.points;
    for (var i = 0; i < 4; i++) {
      final d = distance(pa[i], pb[i]);
      if (d > worst) worst = d;
    }
    return worst;
  }
}
