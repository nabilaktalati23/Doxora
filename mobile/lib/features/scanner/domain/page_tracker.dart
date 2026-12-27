import 'dart:math' as math;

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/page_detector.dart';
import 'package:document_app/features/scanner/domain/one_euro_filter.dart';

/// Where the tracker is with the page.
enum TrackPhase {
  /// No page is held.
  searching,

  /// A page is held and the latest answer confirmed it.
  tracking,

  /// A page is held, the latest answers did not confirm it, and it is kept for
  /// a moment in case they come back.
  holding,
}

/// What the tracker says to show.
class TrackedPage {
  const TrackedPage({
    required this.corners,
    required this.phase,
    required this.steadyFor,
    required this.steady,
  });

  /// The page, as fractions of the frame, steadied.
  final Quad corners;
  final TrackPhase phase;

  /// How long the page has not moved (beyond the jitter of the finder).
  final Duration steadyFor;

  /// Whether the page has been still long enough to be captured: the signal
  /// the automatic shutter waits for.
  final bool steady;
}

/// Whether four corners look like a sheet of paper in a photograph: convex,
/// neither tiny nor the whole frame, no sharp or flat corner, no sliver. The
/// finder can answer with a quadrilateral that fits the picture but is not a
/// page (the desk, a corner of two sheets); this is the cheap check that such an
/// answer is not believed.
bool isPlausiblePage(Quad q) {
  if (!q.isConvex) return false;
  final area = q.area;
  if (area < 0.10 || area > 0.99) return false;
  final p = q.points;
  final sides = <double>[];
  for (var i = 0; i < 4; i++) {
    final a = p[i], b = p[(i + 1) % 4], c = p[(i + 2) % 4];
    final v1 = (a.$1 - b.$1, a.$2 - b.$2), v2 = (c.$1 - b.$1, c.$2 - b.$2);
    final l1 = math.sqrt(v1.$1 * v1.$1 + v1.$2 * v1.$2);
    final l2 = math.sqrt(v2.$1 * v2.$1 + v2.$2 * v2.$2);
    if (l1 == 0 || l2 == 0) return false;
    sides.add(l1);
    final cos = (v1.$1 * v2.$1 + v1.$2 * v2.$2) / (l1 * l2);
    final angle = math.acos(cos.clamp(-1.0, 1.0)) * 180 / math.pi;
    // A page seen at an angle is not a rectangle, but its corners stay far from
    // a straight line and from a needle.
    if (angle < 45 || angle > 135) return false;
  }
  final longest = sides.reduce(math.max), shortest = sides.reduce(math.min);
  return longest / shortest <= 6;
}

/// How far apart two quads are: the largest distance between matching corners.
double quadDistance(Quad a, Quad b) {
  var worst = 0.0;
  final pa = a.points, pb = b.points;
  for (var i = 0; i < 4; i++) {
    final d = distance(pa[i], pb[i]);
    if (d > worst) worst = d;
  }
  return worst;
}

Quad _mean(List<Quad> quads) {
  final n = quads.length;
  Pt avg(Pt Function(Quad) pick) => (
    quads.map((q) => pick(q).$1).reduce((a, b) => a + b) / n,
    quads.map((q) => pick(q).$2).reduce((a, b) => a + b) / n,
  );
  return Quad(
    avg((q) => q.topLeft),
    avg((q) => q.topRight),
    avg((q) => q.bottomRight),
    avg((q) => q.bottomLeft),
  );
}

class _Seen {
  _Seen(this.corners, this.at);
  final Quad corners;
  final Duration at;
}

/// Turns the answers of the page finder, which arrive about ten times a second
/// and are sometimes wrong, into the one frame the person sees.
///
/// What it does, in the order that an answer meets it:
///
/// 1. **Believes only what is plausible and confident.** An answer that the
///    finder does not trust, or whose shape is not a sheet, counts as no answer.
/// 2. **Needs agreement to start.** A page is first shown only after
///    [admitFrames] confident answers in a row (within [admitWindow]) agree with
///    one another to within [agreement]; the desk, which the finder outlines
///    differently each time, never gets there.
/// 3. **Refuses sudden jumps.** Once a page is held, an answer farther than
///    [follow] from it is not followed. If [admitFrames] answers in a row agree
///    on that other place, it is a different page and the frame moves there;
///    otherwise the answer is dropped.
/// 4. **Steadies what it follows.** The corners of the accepted answers go
///    through a 1 euro filter: heavy while the page is still (the finder's
///    jitter vanishes), light while it moves (no lag behind a moving page), and
///    changes under [deadZone] are not shown at all.
/// 5. **Holds for a moment.** When answers stop confirming the page the last
///    steady frame stays for [holdFor], then goes.
/// 6. **Says when the page is still.** [TrackedPage.steady] turns true after the
///    page has stayed within [steadyMotion] for [steadyAfter]: the moment an
///    automatic shutter may fire.
///
/// Times come with each answer, so the tracker is deterministic and has no
/// clock.
class PageTracker {
  PageTracker({
    this.admitConfidence = 0.65,
    this.admitRegionConfidence = 0.9,
    this.trackConfidence = 0.5,
    this.admitFrames = 3,
    this.agreement = 0.06,
    this.follow = 0.10,
    this.admitWindow = const Duration(milliseconds: 800),
    this.holdFor = const Duration(milliseconds: 900),
    this.minCutoff = 0.5,
    this.beta = 15,
    this.deadZone = 0.004,
    this.steadyMotion = 0.015,
    this.steadyAfter = const Duration(milliseconds: 500),
  }) : _filters = List.generate(
         8,
         (_) => OneEuroFilter(minCutoff: minCutoff, beta: beta),
       );

  /// Confidence a page found from its straight edges needs to be shown for the
  /// first time, or to be replaced.
  final double admitConfidence;

  /// The same for a page found from the largest light region, a looser cue that
  /// also outlines a whole desk, so it has to be surer.
  final double admitRegionConfidence;

  /// Confidence an answer needs to keep a held page moving.
  final double trackConfidence;

  /// Answers in a row that must agree before a page appears or moves far.
  final int admitFrames;

  /// How close agreeing answers must be (largest corner distance, as a fraction
  /// of the frame).
  final double agreement;

  /// The largest move between answers that is followed as the same page.
  final double follow;

  final Duration admitWindow;
  final Duration holdFor;
  final double minCutoff;
  final double beta;
  final double deadZone;
  final double steadyMotion;
  final Duration steadyAfter;

  final List<OneEuroFilter> _filters;
  Quad? _shown;
  final List<_Seen> _candidates = [];
  final List<_Seen> _challengers = [];
  Duration _lastConfirmed = Duration.zero;
  bool _confirmedNow = false;
  Quad? _still;
  Duration _stillSince = Duration.zero;

  /// What is shown now, or null.
  Quad? get shown => _shown;

  /// Forgets the page: the next one has to be admitted again.
  void reset() {
    _shown = null;
    _candidates.clear();
    _challengers.clear();
    _still = null;
    _confirmedNow = false;
  }

  /// Takes the finder's answer at time [at] (null: it found nothing) and
  /// returns what to show, or null for no frame.
  TrackedPage? update(PageDetection? detection, Duration at) {
    final believed =
        detection != null &&
        detection.isConfident &&
        isPlausiblePage(detection.corners);
    _confirmedNow = false;
    if (_shown == null) {
      _search(detection, believed, at);
    } else {
      _follow(detection, believed, at);
    }
    final shown = _shown;
    if (shown == null) return null;
    final steadyFor = _still == null ? Duration.zero : at - _stillSince;
    return TrackedPage(
      corners: shown,
      phase: _confirmedNow ? TrackPhase.tracking : TrackPhase.holding,
      steadyFor: steadyFor,
      steady: _confirmedNow && steadyFor >= steadyAfter,
    );
  }

  void _search(PageDetection? d, bool believed, Duration at) {
    _prune(_candidates, at);
    if (!believed || d!.confidence < _admission(d)) return;
    _gather(_candidates, d.corners, at);
    if (_candidates.length >= admitFrames) {
      _lock(_mean([for (final c in _candidates) c.corners]), at);
    }
  }

  void _follow(PageDetection? d, bool believed, Duration at) {
    if (believed && d!.confidence >= trackConfidence) {
      final away = quadDistance(d.corners, _shown!);
      if (away <= follow) {
        _challengers.clear();
        _accept(d.corners, at);
      } else if (d.confidence >= _admission(d)) {
        // Not where the page was: another page, or a wrong answer. It must be
        // seen in the same place several times before the frame goes there.
        _prune(_challengers, at);
        _gather(_challengers, d.corners, at);
        if (_challengers.length >= admitFrames) {
          _lock(_mean([for (final c in _challengers) c.corners]), at);
        }
      }
    }
    if (at - _lastConfirmed > holdFor) reset();
  }

  double _admission(PageDetection d) => d.method == DetectionMethod.region
      ? admitRegionConfidence
      : admitConfidence;

  /// Adds [q] to the run of agreeing answers, dropping those that disagree.
  void _gather(List<_Seen> run, Quad q, Duration at) {
    run.removeWhere((s) => quadDistance(s.corners, q) > agreement);
    run.add(_Seen(q, at));
  }

  void _prune(List<_Seen> run, Duration at) =>
      run.removeWhere((s) => at - s.at > admitWindow);

  /// Starts holding the page [q] with the filters set on it.
  void _lock(Quad q, Duration at) {
    _candidates.clear();
    _challengers.clear();
    _setFilters(q, at);
    _shown = q;
    _lastConfirmed = at;
    _confirmedNow = true;
    _still = q;
    _stillSince = at;
  }

  void _setFilters(Quad q, Duration at) {
    final v = _flat(q);
    for (var i = 0; i < 8; i++) {
      _filters[i].reset(v[i], at);
    }
  }

  /// An answer that confirms the held page: steady it and show it.
  void _accept(Quad q, Duration at) {
    final v = _flat(q);
    final filtered = Quad.fromList([
      for (var i = 0; i < 8; i++) _filters[i].filter(v[i], at),
    ]);
    if (quadDistance(filtered, _shown!) >= deadZone) _shown = filtered;
    _lastConfirmed = at;
    _confirmedNow = true;
    // Still means: not leaving the place it was first seen at, jitter aside.
    if (quadDistance(q, _still!) > steadyMotion) {
      _still = q;
      _stillSince = at;
    }
  }

  static List<double> _flat(Quad q) => q.toList();
}
