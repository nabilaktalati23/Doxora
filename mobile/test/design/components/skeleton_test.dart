// DoxoraSkeleton (P2-T8d): the quiet shapes, the three slow pulses and then
// stillness, no animation with reduced motion or when the screen is not
// showing, light and dark, three languages, a screen reader. It is light by
// design: one fade, no sweep of light, no gradient.
import 'dart:io';

import 'package:document_app/core/design/components/doxora_skeleton.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

Widget _row() => const Align(
  alignment: Alignment.topLeft,
  child: SizedBox(
    width: 360,
    child: DoxoraSkeleton(semanticLabel: 'Loading', child: DoxoraSkeletonRow()),
  ),
);

Finder get _fade => find.descendant(
  of: find.byType(DoxoraSkeleton),
  matching: find.byType(FadeTransition),
);

double _opacity(WidgetTester tester) =>
    tester.widget<FadeTransition>(_fade).opacity.value;

/// Pumps the clock by [ms] milliseconds in steps, so every frame is drawn.
Future<void> _run(WidgetTester tester, int ms) async {
  for (var spent = 0; spent < ms; spent += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  for (final mode in Brightness.values) {
    final colors = colorsOf(mode);
    group('the shapes (${mode.name})', () {
      testWidgets('are on the strong surface colour, the row 80 dp tall', (
        tester,
      ) async {
        final shot = await shoot(
          tester,
          const Align(alignment: Alignment.topLeft, child: DoxoraSkeletonRow()),
          mode: mode,
          reduced: true,
        );
        final shapes = shot.boundsOf(colors.bgSurfaceStrong, tolerance: 2)!;
        // The thumbnail is the tallest shape: 48 by 64, 8 dp from the top of
        // an 80 dp row.
        expect(shapes.height, closeTo(DoxoraSizes.docThumbH, 0.6));
        expect(shapes.left, closeTo(DoxoraSpacing.s4, 0.6));
      });
    });
  }

  group('the row', () {
    testWidgets('is 80 dp tall, like a document row', (tester) async {
      await pumpThemed(tester, _row(), reduced: true);
      expect(
        tester.getSize(find.byType(DoxoraSkeletonRow)).height,
        DoxoraSizes.listRow,
      );
    });

    testWidgets(
      'thumbnail, a title line and a line of facts, as a document row',
      (tester) async {
        await pumpThemed(tester, _row(), reduced: true);
        final boxes = tester
            .widgetList<DoxoraSkeletonBox>(find.byType(DoxoraSkeletonBox))
            .toList();
        expect(boxes, hasLength(3));
        final rects = [
          for (final e in find.byType(DoxoraSkeletonBox).evaluate())
            tester.getRect(find.byWidget(e.widget)),
        ];
        // The thumbnail.
        expect(
          rects[0].size,
          const Size(DoxoraSizes.docThumbW, DoxoraSizes.docThumbH),
        );
        expect(rects[0].left, DoxoraSpacing.s4);
        // Then the lines, after the 14 dp gap, one under the other.
        expect(
          rects[1].left,
          closeTo(rects[0].right + DoxoraSizes.listGap, 0.5),
        );
        expect(rects[2].left, rects[1].left);
        expect(rects[1].height, DoxoraSpacing.s3);
        expect(rects[2].height, DoxoraSpacing.s2);
        expect(rects[2].top, greaterThan(rects[1].bottom));
        // The title line is the longer.
        expect(rects[1].width, greaterThan(rects[2].width));
        final column = 360 - rects[1].left - DoxoraSpacing.s4;
        expect(
          rects[1].width,
          closeTo(column * DoxoraSizes.skeletonTitleShare, 0.6),
        );
        expect(
          rects[2].width,
          closeTo(column * DoxoraSizes.skeletonMetaShare, 0.6),
        );
      },
    );

    testWidgets('in right to left the thumbnail is at the right', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        _row(),
        locale: const Locale('ar'),
        reduced: true,
      );
      final thumb = tester.getRect(find.byType(DoxoraSkeletonBox).first);
      expect(thumb.right, 360 - DoxoraSpacing.s4);
      final line = tester.getRect(find.byType(DoxoraSkeletonBox).at(1));
      expect(line.right, lessThan(thumb.left));
    });

    testWidgets(
      'a box has the width and height it is given, and 6 dp corners',
      (tester) async {
        final colors = colorsOf(Brightness.light);
        final shot = await shoot(
          tester,
          const Align(
            alignment: Alignment.topLeft,
            child: DoxoraSkeletonBox(width: 100, height: 40),
          ),
          width: 120,
          reduced: true,
        );
        final box = shot.boundsOf(colors.bgSurfaceStrong, tolerance: 2)!;
        expect(box.size, const Size(100, 40));
        expect(
          shot.colorAt(box.left + 0.4, box.top + 0.4),
          isNot(colors.bgSurfaceStrong),
        );
        expect(
          shot.colorAt(box.left + DoxoraRadius.xs, box.top + 0.4),
          colors.bgSurfaceStrong,
        );
      },
    );
  });

  group('the pulse', () {
    testWidgets(
      'starts at 55%, rises to full in 1.2 s, falls, three times, and ends full',
      (tester) async {
        await tester.pumpWidget(themed(_row()));
        expect(
          _opacity(tester),
          closeTo(DoxoraStateLayer.skeletonPulseMin, 0.001),
        );
        final seen = <int, double>{};
        var at = 0;
        for (final mark in [600, 1200, 1800, 2400, 3600, 4800, 6000]) {
          await tester.pump(Duration(milliseconds: mark - at));
          at = mark;
          seen[mark] = _opacity(tester);
        }
        const min = 0.55;
        expect(seen[600], closeTo(min + (1 - min) * 0.5, 0.01));
        expect(seen[1200], closeTo(1.0, 0.005));
        expect(seen[1800], closeTo(min + (1 - min) * 0.5, 0.01));
        expect(seen[2400], closeTo(min, 0.005));
        expect(seen[3600], closeTo(1.0, 0.005));
        expect(seen[4800], closeTo(min, 0.005));
        expect(seen[6000], closeTo(1.0, 0.005));
      },
    );

    testWidgets('then it stands still: nothing is left running', (
      tester,
    ) async {
      await tester.pumpWidget(themed(_row()));
      await _run(tester, 6200);
      expect(_opacity(tester), 1.0);
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pump(const Duration(seconds: 30));
      expect(_opacity(tester), 1.0);
    });

    testWidgets('it never goes under 55% or over 100%', (tester) async {
      await tester.pumpWidget(themed(_row()));
      var low = 1.0, high = 0.0;
      for (var i = 0; i < 62; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        final o = _opacity(tester);
        if (o < low) low = o;
        if (o > high) high = o;
      }
      expect(
        low,
        greaterThanOrEqualTo(DoxoraStateLayer.skeletonPulseMin - 0.001),
      );
      expect(high, lessThanOrEqualTo(1.0));
    });

    testWidgets('with reduced motion nothing moves and no animation runs', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(themed(_row()));
      expect(_fade, findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('when the screen is not showing the animation stops', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(TickerMode(enabled: false, child: _row())),
      );
      await tester.pump(const Duration(seconds: 3));
      expect(
        _opacity(tester),
        closeTo(DoxoraStateLayer.skeletonPulseMin, 0.001),
      );
    });

    testWidgets('it is one fade: a single animation drives the whole list', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(
          const Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 360,
              child: DoxoraSkeletonList(semanticLabel: 'Loading', count: 6),
            ),
          ),
        ),
      );
      expect(_fade, findsOneWidget);
      expect(find.byType(DoxoraSkeletonRow), findsNWidgets(6));
      await tester.pump(const Duration(seconds: 7));
    });
  });

  group('the list', () {
    testWidgets('has the rows asked for, five by default, none for zero', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        const DoxoraSkeletonList(semanticLabel: 'Loading'),
        reduced: true,
      );
      expect(find.byType(DoxoraSkeletonRow), findsNWidgets(5));
      await pumpThemed(
        tester,
        const DoxoraSkeletonList(semanticLabel: 'Loading', count: 0),
        reduced: true,
      );
      expect(find.byType(DoxoraSkeletonRow), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('right to left, in three languages', () {
    for (final code in ['en', 'tr', 'ar']) {
      testWidgets('$code: lays out and pulses', (tester) async {
        await tester.pumpWidget(themed(_row(), locale: Locale(code)));
        await _run(tester, 6200);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('for a screen reader', () {
    testWidgets('hears one word, "Loading", and not the shapes', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(tester, _row(), reduced: true);
      expect(find.bySemanticsLabel(RegExp('.+')), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Loading')),
        isSemantics(label: 'Loading', isLiveRegion: true),
      );
      handle.dispose();
    });
  });

  test('it is light: no shimmer, no gradient, no shader, no extra package', () {
    final source = File('lib/core/design/components/doxora_skeleton.dart')
        .readAsStringSync();
    for (final heavy in [
      'Shimmer',
      'shimmer',
      'Gradient',
      'ShaderMask',
      'CustomPainter',
      'repeat(',
      'package:shimmer',
    ]) {
      expect(source.contains(heavy), isFalse, reason: heavy);
    }
    // One controller, made once.
    expect('AnimationController('.allMatches(source).length, 1);
  });
}
