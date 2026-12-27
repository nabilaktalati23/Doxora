// The ranges of a split (P8-T5, features/pdf_tools/domain/page_ranges.dart and
// split_limits.dart): how they are read, what is refused and why, the plan of
// the parts, the names of the outputs, and the limits and the space guard.
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/page_ranges.dart';
import 'package:document_app/features/pdf_tools/domain/split_limits.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PageRangeProblemKind? problem(String text, {int? pages}) =>
      PageRanges.parse(text, pageCount: pages).problem?.kind;

  List<String> ranges(String text, {int? pages}) => [
    for (final r in PageRanges.parse(text, pageCount: pages).ranges)
      r.toString(),
  ];

  group('what is accepted', () {
    test('pages and ranges, in the order they were typed', () {
      expect(ranges('1-3,5,8-12'), ['1-3', '5', '8-12']);
      expect(ranges('8-12, 1-3'), ['8-12', '1-3']);
      expect(ranges('7'), ['7']);
      expect(ranges('4-4'), ['4']);
    });

    test('spaces around the pieces and the dash', () {
      expect(ranges('  1 - 3 ,  5 ,8- 12 '), ['1-3', '5', '8-12']);
    });

    test(
      'Arabic-Indic and Persian digits, the Arabic comma and other dashes',
      () {
        expect(ranges('١-٣،٥،٨-١٢'), ['1-3', '5', '8-12']);
        expect(ranges('۱-۳,۵'), ['1-3', '5']);
        expect(ranges('1–3; 5'), ['1-3', '5']);
        expect(ranges('1−3,5—7'), ['1-3', '5-7']);
        expect(ranges('1-3\n5'), ['1-3', '5']);
      },
    );

    test('pages that no range names are left out', () {
      final parse = PageRanges.parse('1-2,9', pageCount: 12);
      expect(parse.ok, isTrue);
      expect(parse.ranges.map((r) => r.length), [2, 1]);
    });

    test('a range knows its pages', () {
      expect(const PageRange(3, 6).pages, [3, 4, 5, 6]);
      expect(const PageRange(3, 6).length, 4);
    });

    test('the last page of the document is allowed', () {
      expect(ranges('10-12', pages: 12), ['10-12']);
    });
  });

  group('what is refused, and why', () {
    test('nothing', () {
      expect(problem(''), PageRangeProblemKind.empty);
      expect(problem('   '), PageRangeProblemKind.empty);
    });

    test('an empty piece', () {
      expect(problem('1-3,,5'), PageRangeProblemKind.emptyItem);
      expect(problem('1-3,'), PageRangeProblemKind.emptyItem);
      expect(problem(',1-3'), PageRangeProblemKind.emptyItem);
    });

    test('a piece that is not a page or a range', () {
      for (final bad in [
        'a',
        '1-',
        '-3',
        '1-2-3',
        '1.5',
        '2,x',
        '1 2',
        '3-b',
      ]) {
        final p = PageRanges.parse(bad).problem;
        expect(p, isNotNull, reason: bad);
        expect(
          {PageRangeProblemKind.invalidItem, PageRangeProblemKind.emptyItem},
          contains(p!.kind),
          reason: bad,
        );
      }
      final p = PageRanges.parse('1,abc,3').problem!;
      expect(p.kind, PageRangeProblemKind.invalidItem);
      expect(p.text, 'abc');
    });

    test('page zero', () {
      expect(problem('0'), PageRangeProblemKind.zero);
      expect(problem('0-3'), PageRangeProblemKind.zero);
      expect(problem('٠'), PageRangeProblemKind.zero);
    });

    test('a range written backwards', () {
      final p = PageRanges.parse('2,5-3').problem!;
      expect(p.kind, PageRangeProblemKind.reversed);
      expect(p.text, '5-3');
    });

    test('a page after the last, with the page count', () {
      final p = PageRanges.parse('1-3,11-13', pageCount: 12).problem!;
      expect(p.kind, PageRangeProblemKind.outOfRange);
      expect(p.text, '11-13');
      expect(p.pageCount, 12);
      expect(problem('13', pages: 12), PageRangeProblemKind.outOfRange);
      expect(
        problem('13'),
        isNull,
        reason: 'without a page count it is not known',
      );
    });

    test('the same range twice', () {
      final p = PageRanges.parse('2-4,7,2-4').problem!;
      expect(p.kind, PageRangeProblemKind.duplicate);
      expect(p.first, const PageRange(2, 4));
      expect(problem('3,3'), PageRangeProblemKind.duplicate);
    });

    test('ranges that have a page in common, naming the pair', () {
      final p = PageRanges.parse('1-5,5-8').problem!;
      expect(p.kind, PageRangeProblemKind.overlap);
      expect(p.first, const PageRange(1, 5));
      expect(p.second, const PageRange(5, 8));
      expect(problem('1-10,4'), PageRangeProblemKind.overlap);
      expect(problem('4,1-10'), PageRangeProblemKind.overlap);
    });

    test('ranges next to each other are not overlapping', () {
      expect(problem('1-5,6-8'), isNull);
    });

    test('numbers too long to be pages are refused, not read', () {
      expect(problem('99999999'), PageRangeProblemKind.invalidItem);
      expect(problem('1-99999999'), PageRangeProblemKind.invalidItem);
    });

    test('a refused text gives no ranges', () {
      final parse = PageRanges.parse('1-3,3-5');
      expect(parse.ok, isFalse);
      expect(parse.ranges, isEmpty);
    });
  });

  group('the plan and the names', () {
    test('one part per range, in the order typed', () {
      final plan = PagePlan.ofRanges(PageRanges.parse('4-5,1-2,9').ranges);
      expect(plan.length, 3);
      expect(
        [for (final p in plan.parts) p.pages],
        [
          [4, 5],
          [1, 2],
          [9],
        ],
      );
    });

    test('every page is one part per page', () {
      final plan = PagePlan.everyPage(4);
      expect(
        [for (final p in plan.parts) p.pages],
        [
          [1],
          [2],
          [3],
          [4],
        ],
      );
    });

    test(
      'ranges are called _part_001, _part_002 in the order of the ranges',
      () {
        final plan = PagePlan.ofRanges(PageRanges.parse('8-9,1-3').ranges);
        expect(SplitNaming.titles('Report', plan), [
          'Report_part_001',
          'Report_part_002',
        ]);
      },
    );

    test('every page keeps the number of the page of the original', () {
      expect(SplitNaming.titles('Report', PagePlan.everyPage(3)), [
        'Report_page_001',
        'Report_page_002',
        'Report_page_003',
      ]);
      final names = SplitNaming.titles('R', PagePlan.everyPage(1200));
      expect(names.first, 'R_page_0001');
      expect(names[6], 'R_page_0007');
      expect(names.last, 'R_page_1200');
    });

    test('the width follows the count and is never less than three', () {
      final many = PagePlan.ofRanges([
        for (var i = 0; i < 120; i++) PageRange(i * 2 + 1, i * 2 + 1),
      ]);
      expect(SplitNaming.titles('x', many).last, 'x_part_120');
      expect(SplitNaming.titles('x', many).first, 'x_part_001');
    });
  });

  group('the limits', () {
    const mb = 1024 * 1024;

    test('the numbers of the record', () {
      expect(SplitLimits.maxOutputs, 200);
      expect(SplitLimits.diskNeeded(100 * mb), 110 * mb + 50 * mb);
      expect(SplitLimits.memoryNeeded(100 * mb), 250 * mb);
      expect(SplitLimits.diskNeeded(0), 50 * mb);
    });

    ResourceSnapshot snapshot({
      int free = 1 << 40,
      int mem = 1 << 40,
      int threshold = 0,
      bool low = false,
    }) => ResourceSnapshot(
      freeBytes: free,
      availableMemoryBytes: mem,
      memoryThresholdBytes: threshold,
      lowMemory: low,
    );

    test('exactly what is needed is enough; one byte less is not', () {
      final s = 200 * mb;
      expect(
        SplitResourceCheck.evaluate(
          s,
          snapshot(
            free: SplitLimits.diskNeeded(s),
            mem: SplitLimits.memoryNeeded(s),
          ),
        ).ok,
        isTrue,
      );
      final space = SplitResourceCheck.evaluate(
        s,
        snapshot(free: SplitLimits.diskNeeded(s) - 1),
      );
      expect(space.kind, MergeResourceVerdictKind.notEnoughSpace);
      expect(space.needed, SplitLimits.diskNeeded(s));
      final memory = SplitResourceCheck.evaluate(
        s,
        snapshot(mem: SplitLimits.memoryNeeded(s) + 100, threshold: 101),
      );
      expect(memory.kind, MergeResourceVerdictKind.notEnoughMemory);
      expect(memory.available, SplitLimits.memoryNeeded(s) - 1);
    });

    test('memory the system calls low is no headroom', () {
      expect(
        SplitResourceCheck.evaluate(1, snapshot(low: true)).kind,
        MergeResourceVerdictKind.notEnoughMemory,
      );
    });
  });

  group('the space guard', () {
    const mb = 1024 * 1024;

    test(
      'it looks after the third output, then every fifth, and after a big one',
      () {
        final g = SplitSpaceGuard(sourceBytes: 100 * mb, totalOutputs: 200);
        expect(
          [
            for (var d = 1; d <= 30; d++)
              if (g.shouldCheck(d, mb)) d,
          ],
          [3, 8, 13, 18, 23, 28],
        );
        expect(g.shouldCheck(1, 21 * mb), isTrue);
        expect(g.shouldCheck(2, 20 * mb), isFalse);
        expect(
          g.shouldCheck(200, 21 * mb),
          isFalse,
          reason: 'nothing is left to make',
        );
      },
    );

    test('plenty of space and outputs like the source: nothing to say', () {
      final g = SplitSpaceGuard(sourceBytes: 200 * mb, totalOutputs: 200);
      final d = g.judge(done: 3, bytesSoFar: 3 * mb, freeBytes: 100000 * mb);
      expect(d.kind, SpaceGuardKind.ok);
      expect(d.projectedTotalBytes, 200 * mb);
    });

    test('the space runs out on the projection, with the numbers', () {
      final g = SplitSpaceGuard(sourceBytes: 3 * mb, totalOutputs: 200);
      // 3 outputs of 3 MB: 600 MB projected, 591 MB still to come.
      final d = g.judge(done: 3, bytesSoFar: 9 * mb, freeBytes: 500 * mb);
      expect(d.kind, SpaceGuardKind.notEnoughSpace);
      expect(d.projectedTotalBytes, 600 * mb);
      expect(d.neededBytes, (591 * mb) * 11 ~/ 10 + 50 * mb);
      expect(d.availableBytes, 500 * mb);
    });

    test('enough space for the projection is enough', () {
      final g = SplitSpaceGuard(sourceBytes: 3 * mb, totalOutputs: 200);
      final need = (591 * mb) * 11 ~/ 10 + 50 * mb;
      expect(
        g.judge(done: 3, bytesSoFar: 9 * mb, freeBytes: need).kind,
        isNot(SpaceGuardKind.notEnoughSpace),
      );
    });

    test('far larger than the source asks once, never twice', () {
      final g = SplitSpaceGuard(sourceBytes: 3 * mb, totalOutputs: 200);
      final first = g.judge(done: 3, bytesSoFar: 9 * mb, freeBytes: 1 << 40);
      expect(first.kind, SpaceGuardKind.growth);
      expect(first.projectedTotalBytes, 600 * mb);
      final second = g.judge(done: 8, bytesSoFar: 24 * mb, freeBytes: 1 << 40);
      expect(second.kind, SpaceGuardKind.ok);
    });

    test(
      'five times the source but under 100 MB is not worth asking about',
      () {
        final g = SplitSpaceGuard(sourceBytes: 1 * mb, totalOutputs: 50);
        final d = g.judge(done: 3, bytesSoFar: 3 * mb, freeBytes: 1 << 40);
        expect(d.projectedTotalBytes, 50 * mb);
        expect(d.kind, SpaceGuardKind.ok);
      },
    );

    test(
      'more than 100 MB but not five times the source is not asked either',
      () {
        final g = SplitSpaceGuard(sourceBytes: 100 * mb, totalOutputs: 200);
        final d = g.judge(done: 3, bytesSoFar: 3 * mb, freeBytes: 1 << 40);
        expect(d.projectedTotalBytes, 200 * mb);
        expect(d.kind, SpaceGuardKind.ok);
      },
    );
  });
}
