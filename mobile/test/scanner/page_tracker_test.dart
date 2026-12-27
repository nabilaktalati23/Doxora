// The frame logic of the live scanner (features/scanner/domain/page_tracker.dart
// and one_euro_filter.dart): what is believed, when a page appears, how jumps
// are refused, how the frame is steadied without lagging, how long it is held,
// and when the page counts as still.
import 'dart:math' as math;

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/page_detector.dart';
import 'package:document_app/features/scanner/domain/one_euro_filter.dart';
import 'package:document_app/features/scanner/domain/page_tracker.dart';
import 'package:flutter_test/flutter_test.dart';

Quad _page([double dx = 0, double dy = 0]) => Quad(
  (0.15 + dx, 0.10 + dy),
  (0.85 + dx, 0.12 + dy),
  (0.83 + dx, 0.90 + dy),
  (0.17 + dx, 0.88 + dy),
);

PageDetection _found(
  Quad q, {
  double confidence = 0.95,
  bool confident = true,
  DetectionMethod method = DetectionMethod.lines,
}) => PageDetection(
  corners: q,
  confidence: confidence,
  isConfident: confident,
  method: method,
  elapsed: Duration.zero,
);

Duration _ms(int ms) => Duration(milliseconds: ms);

/// Feeds [detection] every [every] ms from [from] for [count] answers.
TrackedPage? _feed(
  PageTracker t,
  PageDetection? detection, {
  required int from,
  required int count,
  int every = 70,
}) {
  TrackedPage? out;
  for (var i = 0; i < count; i++) {
    out = t.update(detection, _ms(from + i * every));
  }
  return out;
}

void main() {
  group('one euro filter', () {
    test('takes the first measurement as it is', () {
      final f = OneEuroFilter();
      expect(f.filter(0.4, _ms(0)), 0.4);
    });

    test('flattens a jitter around a still value', () {
      final f = OneEuroFilter(minCutoff: 0.5, beta: 25);
      final rng = math.Random(3);
      final out = <double>[];
      for (var i = 0; i < 60; i++) {
        out.add(f.filter(0.5 + (rng.nextDouble() - 0.5) * 0.01, _ms(i * 70)));
      }
      double spread(List<double> v) => v.reduce(math.max) - v.reduce(math.min);
      expect(spread(out.skip(10).toList()), lessThan(0.005));
    });

    test('follows a steady movement without falling behind', () {
      final f = OneEuroFilter(minCutoff: 0.5, beta: 25);
      var last = 0.0;
      for (var i = 0; i < 40; i++) {
        last = f.filter(i * 0.01, _ms(i * 70));
      }
      expect(39 * 0.01 - last, lessThan(0.03));
    });

    test('is exact however unevenly the answers arrive', () {
      final f = OneEuroFilter();
      f.filter(1, _ms(0));
      expect(
        f.filter(1, _ms(0)),
        1,
        reason: 'a repeated moment changes nothing',
      );
      expect(f.filter(1, _ms(500)), closeTo(1, 1e-12));
    });

    test('starts again on reset', () {
      final f = OneEuroFilter();
      f.filter(0, _ms(0));
      f.reset();
      expect(f.value, isNull);
      expect(f.filter(0.9, _ms(100)), 0.9);
    });
  });

  group('what is believed', () {
    test('a page shape is plausible, the whole frame and slivers are not', () {
      expect(isPlausiblePage(_page()), isTrue);
      expect(
        isPlausiblePage(Quad((0, 0), (1, 0), (1, 1), (0, 1))),
        isFalse,
        reason: 'the whole frame is the finder giving up',
      );
      expect(
        isPlausiblePage(Quad((0.4, 0.1), (0.45, 0.1), (0.45, 0.9), (0.4, 0.9))),
        isFalse,
        reason: 'a sliver',
      );
      expect(
        isPlausiblePage(Quad((0.4, 0.4), (0.5, 0.4), (0.5, 0.5), (0.4, 0.5))),
        isFalse,
        reason: 'too small to be the page',
      );
      expect(
        isPlausiblePage(Quad((0.1, 0.1), (0.9, 0.1), (0.3, 0.5), (0.1, 0.9))),
        isFalse,
        reason: 'a flat corner',
      );
    });

    test('a answer the finder does not trust draws nothing', () {
      final t = PageTracker();
      expect(
        _feed(
          t,
          _found(_page(), confident: false, confidence: 0.4),
          from: 0,
          count: 10,
        ),
        isNull,
      );
    });

    test(
      'a shape that is not a page draws nothing however sure the finder is',
      () {
        final t = PageTracker();
        final frame = Quad((0, 0), (1, 0), (1, 1), (0, 1));
        expect(
          _feed(t, _found(frame, confidence: 1), from: 0, count: 10),
          isNull,
        );
      },
    );

    test('the looser region cue has to be surer than the straight edges', () {
      final t = PageTracker();
      final region = _found(
        _page(),
        confidence: 0.8,
        method: DetectionMethod.region,
      );
      expect(_feed(t, region, from: 0, count: 6), isNull);
      final lines = _found(_page(), confidence: 0.8);
      expect(_feed(PageTracker(), lines, from: 0, count: 3), isNotNull);
    });
  });

  group('when a page appears', () {
    test('only after three answers that agree', () {
      final t = PageTracker();
      expect(t.update(_found(_page()), _ms(0)), isNull);
      expect(t.update(_found(_page()), _ms(70)), isNull);
      final third = t.update(_found(_page()), _ms(140));
      expect(third, isNotNull);
      expect(quadDistance(third!.corners, _page()), lessThan(1e-9));
      expect(third.phase, TrackPhase.tracking);
    });

    test(
      'answers that disagree never get there (the desk outlined each time)',
      () {
        final t = PageTracker();
        final answers = [
          _page(),
          _page(0.2, 0.05),
          _page(-0.1, 0.1),
          _page(0.25, -0.05),
        ];
        TrackedPage? out;
        for (var i = 0; i < 12; i++) {
          out = t.update(_found(answers[i % 4]), _ms(i * 70));
        }
        expect(out, isNull);
      },
    );

    test('answers too far apart in time do not add up', () {
      final t = PageTracker();
      expect(t.update(_found(_page()), _ms(0)), isNull);
      expect(t.update(_found(_page()), _ms(1000)), isNull);
      expect(t.update(_found(_page()), _ms(2000)), isNull);
    });
  });

  group('sudden jumps', () {
    PageTracker held() {
      final t = PageTracker();
      _feed(t, _found(_page()), from: 0, count: 6);
      return t;
    }

    test('one answer far away is dropped and the frame stays', () {
      final t = held();
      final before = t.shown!;
      final out = t.update(_found(_page(0.3, 0.05)), _ms(500));
      expect(quadDistance(out!.corners, before), lessThan(0.01));
      expect(out.phase, TrackPhase.holding);
      // The page is where it was: the next answer carries on from there.
      final next = t.update(_found(_page()), _ms(570));
      expect(next!.phase, TrackPhase.tracking);
    });

    test('a different page seen three times in the same place takes over', () {
      final t = held();
      final other = _page(0.3, 0.05);
      TrackedPage? out;
      for (var i = 0; i < 3; i++) {
        out = t.update(_found(other), _ms(500 + i * 70));
      }
      expect(quadDistance(out!.corners, other), lessThan(0.01));
    });

    test('far answers that do not agree with one another never take over', () {
      final t = held();
      final before = t.shown!;
      final spots = [_page(0.3, 0.05), _page(-0.3, 0.05), _page(0.0, -0.3)];
      for (var i = 0; i < 9; i++) {
        t.update(_found(spots[i % 3]), _ms(500 + i * 70));
      }
      expect(quadDistance(t.shown!, before), lessThan(0.02));
    });

    test('a far answer the finder is unsure about is not even counted', () {
      final t = held();
      final before = t.shown!;
      for (var i = 0; i < 6; i++) {
        t.update(_found(_page(0.3, 0.05), confidence: 0.6), _ms(500 + i * 70));
      }
      expect(quadDistance(t.shown!, before), lessThan(0.02));
    });
  });

  group('steadying', () {
    test('the finder\'s jitter on a still page does not reach the frame', () {
      final t = PageTracker();
      final rng = math.Random(11);
      Quad noisy() {
        double n() => (rng.nextDouble() - 0.5) * 0.008;
        final q = _page();
        return Quad(
          (q.topLeft.$1 + n(), q.topLeft.$2 + n()),
          (q.topRight.$1 + n(), q.topRight.$2 + n()),
          (q.bottomRight.$1 + n(), q.bottomRight.$2 + n()),
          (q.bottomLeft.$1 + n(), q.bottomLeft.$2 + n()),
        );
      }

      final shown = <Quad>[];
      final raw = <Quad>[];
      for (var i = 0; i < 80; i++) {
        final q = noisy();
        final out = t.update(_found(q), _ms(i * 70));
        if (i >= 20) {
          raw.add(q);
          shown.add(out!.corners);
        }
      }
      double stepSum(List<Quad> v) {
        var s = 0.0;
        for (var i = 1; i < v.length; i++) {
          s += quadDistance(v[i], v[i - 1]);
        }
        return s / (v.length - 1);
      }

      expect(stepSum(shown), lessThan(stepSum(raw) / 3));
    });

    test('a page being moved is followed within a few answers', () {
      final t = PageTracker();
      _feed(t, _found(_page()), from: 0, count: 5);
      TrackedPage? out;
      // The page slides sideways, 0.01 of the frame at each answer.
      for (var i = 1; i <= 25; i++) {
        out = t.update(_found(_page(i * 0.01)), _ms(350 + i * 70));
      }
      final lag = quadDistance(out!.corners, _page(0.25));
      expect(lag, lessThan(0.04), reason: 'under 4% of the frame behind');
    });

    test('a small answer change does not move the frame at all', () {
      final t = PageTracker();
      _feed(t, _found(_page()), from: 0, count: 5);
      final a = t.shown!;
      t.update(_found(_page(0.0004)), _ms(700));
      expect(t.shown, a);
    });
  });

  group('holding', () {
    test('keeps the last frame when the answers stop, then lets it go', () {
      final t = PageTracker();
      _feed(t, _found(_page()), from: 0, count: 6);
      final at = 5 * 70;
      final soon = t.update(null, _ms(at + 400));
      expect(soon, isNotNull);
      expect(soon!.phase, TrackPhase.holding);
      expect(soon.steady, isFalse, reason: 'not ready to shoot while unsure');
      expect(t.update(null, _ms(at + 1200)), isNull);
    });

    test('a weak answer holds the frame but does not move it', () {
      final t = PageTracker();
      _feed(t, _found(_page()), from: 0, count: 6);
      final before = t.shown!;
      final out = t.update(
        _found(_page(0.05), confidence: 0.3, confident: false),
        _ms(500),
      );
      expect(out!.phase, TrackPhase.holding);
      expect(out.corners, before);
    });

    test(
      'the answers coming back within the hold carry on without a new start',
      () {
        final t = PageTracker();
        _feed(t, _found(_page()), from: 0, count: 6);
        t.update(null, _ms(600));
        final back = t.update(_found(_page()), _ms(700));
        expect(back!.phase, TrackPhase.tracking);
      },
    );

    test('forgets the page on reset', () {
      final t = PageTracker();
      _feed(t, _found(_page()), from: 0, count: 6);
      t.reset();
      expect(t.shown, isNull);
      expect(t.update(_found(_page()), _ms(800)), isNull);
    });
  });

  group('ready to capture', () {
    test('turns on after the page has stayed still, not before', () {
      final t = PageTracker();
      TrackedPage? out;
      var firstSteady = -1;
      for (var i = 0; i < 30; i++) {
        out = t.update(_found(_page()), _ms(i * 70));
        if (out != null && out.steady && firstSteady < 0) firstSteady = i * 70;
      }
      expect(out!.steady, isTrue);
      expect(firstSteady, inInclusiveRange(500, 800));
    });

    test('is off while the page moves and starts counting again after', () {
      final t = PageTracker();
      _feed(t, _found(_page()), from: 0, count: 15);
      expect(t.update(_found(_page()), _ms(1050))!.steady, isTrue);
      // The page is moved away by 6% of the frame.
      final moved = t.update(_found(_page(0.06)), _ms(1120))!;
      expect(moved.steady, isFalse);
      expect(moved.steadyFor, Duration.zero);
      var out = moved;
      for (var i = 1; i <= 4; i++) {
        out = t.update(_found(_page(0.06)), _ms(1120 + i * 70))!;
      }
      expect(out.steady, isFalse, reason: 'less than half a second still');
      for (var i = 5; i <= 12; i++) {
        out = t.update(_found(_page(0.06)), _ms(1120 + i * 70))!;
      }
      expect(out.steady, isTrue);
    });

    test('jitter within the finder\'s own noise does not reset the wait', () {
      final t = PageTracker();
      TrackedPage? out;
      for (var i = 0; i < 20; i++) {
        out = t.update(_found(_page(i.isEven ? 0.003 : -0.003)), _ms(i * 70));
      }
      expect(out!.steady, isTrue);
    });
  });
}
