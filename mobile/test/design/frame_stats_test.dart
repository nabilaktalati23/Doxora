// The arithmetic of the motion benchmark (tool/frame_stats.dart): the
// percentiles, the frames that missed their time, and the table of results.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/frame_stats.dart';
import '../../tool/motion_bench.dart';

FrameSample _frame(double total, {double build = 1, double raster = 1}) =>
    FrameSample(buildMs: build, rasterMs: raster, totalMs: total);

void main() {
  group('percentile (nearest rank)', () {
    final hundred = [for (var i = 100; i >= 1; i--) i.toDouble()];

    test('of 1 to 100 it is the number itself', () {
      expect(percentile(hundred, 50), 50);
      expect(percentile(hundred, 90), 90);
      expect(percentile(hundred, 95), 95);
      expect(percentile(hundred, 99), 99);
      expect(percentile(hundred, 100), 100);
    });

    test('of ten values the 95th is the tenth, the 50th the fifth', () {
      final ten = [for (var i = 1; i <= 10; i++) i.toDouble()];
      expect(percentile(ten, 95), 10);
      expect(percentile(ten, 90), 9);
      expect(percentile(ten, 50), 5);
    });

    test('is always a value that was measured, never an average of two', () {
      final values = [3.0, 40.0];
      for (final p in [1.0, 25.0, 50.0, 51.0, 99.0, 100.0]) {
        expect(values, contains(percentile(values, p)));
      }
    });

    test('of one value, of none, and of equal values', () {
      expect(percentile([7], 99), 7);
      expect(percentile([], 95), 0);
      expect(percentile([4, 4, 4], 95), 4);
      expect(percentile([5, 1], 0), 1);
    });

    test('does not reorder the list it is given', () {
      final values = [9.0, 1.0, 5.0];
      percentile(values, 50);
      expect(values, [9, 1, 5]);
    });
  });

  group('Series', () {
    test('mean, percentiles and maximum', () {
      final series = Series.of([for (var i = 1; i <= 100; i++) i.toDouble()]);
      expect(series.count, 100);
      expect(series.mean, 50.5);
      expect(series.p50, 50);
      expect(series.p95, 95);
      expect(series.p99, 99);
      expect(series.max, 100);
    });

    test('of nothing is all zero and does not fail', () {
      final series = Series.of([]);
      expect(series.count, 0);
      expect(series.p99, 0);
      expect(series.max, 0);
    });
  });

  group('FrameStats', () {
    test(
      'counts the frames over 16.6 ms, over 33.3 ms and of 100 ms or more',
      () {
        final stats = FrameStats([
          for (final t in [10.0, 16.6, 16.7, 33.3, 33.4, 100.0]) _frame(t),
        ]);
        expect(stats.frames, 6);
        expect(stats.late, 4);
        expect(stats.veryLate, 2);
        expect(stats.stalls, 1);
      },
    );

    test('keeps build, raster and the whole frame apart', () {
      final stats = FrameStats([
        _frame(10, build: 2, raster: 5),
        _frame(12, build: 3, raster: 6),
      ]);
      expect(stats.build.max, 3);
      expect(stats.raster.max, 6);
      expect(stats.total.max, 12);
    });

    test('trusts a 99th percentile from 300 frames, not from 299', () {
      expect(
        FrameStats([for (var i = 0; i < 299; i++) _frame(8)]).enoughForP99,
        isFalse,
      );
      expect(
        FrameStats([for (var i = 0; i < 300; i++) _frame(8)]).enoughForP99,
        isTrue,
      );
    });

    test('is within the budget only when p95, p99 and the stalls are', () {
      final calm = FrameStats([for (var i = 0; i < 400; i++) _frame(9)]);
      expect(calm.withinBudget, isTrue);
      // 6% of frames at 20 ms: the 95th percentile is over 16.6.
      final slow95 = FrameStats([
        for (var i = 0; i < 400; i++) _frame(i < 24 ? 20 : 9),
      ]);
      expect(slow95.withinBudget, isFalse);
      // 2% of frames at 40 ms: the 95th is fine, the 99th is over 33.3.
      final slow99 = FrameStats([
        for (var i = 0; i < 400; i++) _frame(i < 8 ? 40 : 9),
      ]);
      expect(slow99.total.p95, lessThanOrEqualTo(16.6));
      expect(slow99.withinBudget, isFalse);
      // One stall.
      final stall = FrameStats([
        for (var i = 0; i < 400; i++) _frame(i == 0 ? 120 : 9),
      ]);
      expect(stall.withinBudget, isFalse);
    });

    test('of no frames is empty and does not fail', () {
      final stats = FrameStats([]);
      expect(stats.frames, 0);
      expect(stats.late, 0);
      expect(stats.withinBudget, isTrue);
    });
  });

  group('the result of a case', () {
    final result = CaseResult(
      name: 'dialog-open-close',
      cold: FrameStats([_frame(30)]),
      warm: FrameStats([for (var i = 0; i < 320; i++) _frame(9)]),
      runs: 20,
      idleFrames: 0,
    );

    test('is one line of JSON that can be read back', () {
      final back =
          jsonDecode(jsonEncode(result.toJson())) as Map<String, dynamic>;
      expect(back['case'], 'dialog-open-close');
      expect(back['runs'], 20);
      expect(back['idleFrames'], 0);
      expect((back['warm'] as Map)['frames'], 320);
      expect(((back['warm'] as Map)['total'] as Map)['p95'], 9);
      expect((back['warm'] as Map)['p99Supported'], isTrue);
      expect((back['cold'] as Map)['p99Supported'], isFalse);
    });

    test('is a row of the table, with n/a where p99 has too few frames', () {
      final few = CaseResult(
        name: 'skeleton-run',
        cold: FrameStats([_frame(9)]),
        warm: FrameStats([for (var i = 0; i < 50; i++) _frame(9)]),
        runs: 3,
        idleFrames: 2,
      );
      final table = benchTable([result, few]);
      expect(table, contains('dialog-open-close'));
      expect(table, contains('skeleton-run'));
      final rows = table.trim().split('\n');
      expect(rows, hasLength(3));
      expect(rows[2], contains('n/a'));
      expect(rows[1], isNot(contains('n/a')));
    });
  });
}
