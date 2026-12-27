// The static scan frame (P2-T8d): the colours of its three states, the brackets,
// the dashed edge while searching, any four corners, and the bracket decoration
// of the Home card, in light and dark, left to right and right to left. It is
// only a picture: nothing here opens a camera.
import 'dart:io';

import 'package:document_app/core/design/components/doxora_scan_frame.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

Widget _box(Widget child, {double width = 200, double height = 300}) => Align(
  alignment: Alignment.topLeft,
  child: SizedBox(width: width, height: height, child: child),
);

const _skewed = [
  Offset(30, 20),
  Offset(180, 45),
  Offset(165, 270),
  Offset(15, 245),
];

Offset _along(Offset from, Offset to, double distance) =>
    from + (to - from) / (to - from).distance * distance;

bool _near(Color a, Color b, [double tolerance = 0.03]) =>
    (a.r - b.r).abs() < tolerance &&
    (a.g - b.g).abs() < tolerance &&
    (a.b - b.b).abs() < tolerance;

void main() {
  for (final mode in Brightness.values) {
    final colors = colorsOf(mode);
    group('the states (${mode.name})', () {
      for (final entry in {
        DoxoraScanFrameState.searching: colors.scannerFrame,
        DoxoraScanFrameState.found: colors.scannerFrame,
        DoxoraScanFrameState.locked: colors.scannerFrameLocked,
      }.entries) {
        testWidgets('${entry.key.name} is drawn in its colour', (tester) async {
          final shot = await shoot(
            tester,
            _box(DoxoraScanFrame(state: entry.key)),
            mode: mode,
            width: 200,
          );
          expect(shot.has(entry.value, tolerance: 2), isTrue);
          // The other colour is not there.
          final other = entry.value == colors.scannerFrame
              ? colors.scannerFrameLocked
              : colors.scannerFrame;
          expect(shot.has(other, tolerance: 2), isFalse);
        });
      }

      testWidgets(
        'a locked page is green, a found one Amber (the two differ)',
        (tester) async {
          expect(
            _near(colors.scannerFrame, colors.scannerFrameLocked, 0.2),
            isFalse,
          );
        },
      );

      testWidgets('the fill is 14% when found and 6% when searching', (
        tester,
      ) async {
        for (final (state, alpha) in [
          (DoxoraScanFrameState.found, DoxoraStateLayer.scanFillFound),
          (DoxoraScanFrameState.searching, DoxoraStateLayer.scanFillSearching),
        ]) {
          final shot = await shoot(
            tester,
            _box(DoxoraScanFrame(state: state)),
            mode: mode,
            width: 200,
          );
          final want = Color.alphaBlend(
            colors.scannerFrame.withValues(alpha: alpha),
            colors.bgCanvas,
          );
          expect(
            _near(shot.colorAt(100, 150), want, 0.012),
            isTrue,
            reason: '$state',
          );
        }
      });
    });
  }

  group('the brackets and the edge', () {
    testWidgets('fill the box, with 24 dp arms of 5 dp', (tester) async {
      final colors = colorsOf(Brightness.light);
      final shot = await shoot(
        tester,
        _box(const DoxoraScanFrame()),
        width: 200,
      );
      final all = shot.boundsOf(colors.scannerFrame, tolerance: 2)!;
      expect(all.left, closeTo(0, 0.6));
      expect(all.top, closeTo(0, 0.6));
      expect(all.right, closeTo(200, 0.6));
      expect(all.bottom, closeTo(300, 0.6));
      // Along the top, above the edge, only the bracket is there: from the
      // corner (2.5) 24 dp, and a round end of 2.5.
      final arm = shot.boundsOf(
        colors.scannerFrame,
        tolerance: 2,
        within: const Rect.fromLTWH(0, 0, 100, 1),
      )!;
      expect(
        arm.right,
        closeTo(
          DoxoraSizes.scanBracketStroke / 2 +
              DoxoraSizes.scanBracketLength +
              DoxoraSizes.scanBracketStroke / 2,
          1.2,
        ),
      );
      // And down the side, the same.
      final down = shot.boundsOf(
        colors.scannerFrame,
        tolerance: 2,
        within: const Rect.fromLTWH(0, 0, 1, 150),
      )!;
      expect(down.bottom, closeTo(arm.right, 1.2));
    });

    testWidgets('the edge is solid when found and dashed while searching', (
      tester,
    ) async {
      final colors = colorsOf(Brightness.light);
      Future<List<bool>> top(DoxoraScanFrameState state) async {
        final shot = await shoot(
          tester,
          _box(DoxoraScanFrame(state: state)),
          width: 200,
        );
        // Along the top edge, between the two brackets (they end at 29 and
        // start again at 171), in the middle of the 2 dp edge.
        return [
          for (var x = 40.0; x < 160; x += 0.5)
            _near(shot.colorAt(x, 2.5), colors.scannerFrame, 0.08),
        ];
      }

      final solid = await top(DoxoraScanFrameState.found);
      expect(solid.every((c) => c), isTrue);
      final dashed = await top(DoxoraScanFrameState.searching);
      var segments = 0;
      for (var i = 0; i < dashed.length; i++) {
        if (dashed[i] && (i == 0 || !dashed[i - 1])) segments++;
      }
      // 120 dp at a period of 13 dp: about nine dashes, with gaps between.
      expect(segments, inInclusiveRange(8, 10));
      expect(dashed.where((c) => !c), isNotEmpty);
    });

    testWidgets('a small box does not fail and keeps its arms inside', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        _box(const DoxoraScanFrame(), width: 30, height: 20),
      );
      expect(tester.takeException(), isNull);
      await pumpThemed(
        tester,
        _box(const DoxoraScanFrame(), width: 0, height: 0),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('any four corners', () {
    testWidgets('each bracket follows the sides at its corner', (tester) async {
      final colors = colorsOf(Brightness.light);
      final shot = await shoot(
        tester,
        _box(const DoxoraScanFrame(corners: _skewed)),
        width: 200,
      );
      for (var i = 0; i < 4; i++) {
        final corner = _skewed[i];
        final next = _skewed[(i + 1) % 4];
        final back = _skewed[(i + 3) % 4];
        for (final target in [next, back]) {
          final on = _along(corner, target, 15);
          expect(
            _near(shot.colorAt(on.dx, on.dy), colors.scannerFrame, 0.08),
            isTrue,
            reason: 'corner $i toward $target',
          );
        }
        // Past the arm along the side there is only the 2 dp edge, and 40 dp
        // inside the page only the fill.
        final inside = Offset(
          corner.dx + (100 - corner.dx) * 0.3,
          corner.dy + (150 - corner.dy) * 0.3,
        );
        expect(
          _near(shot.colorAt(inside.dx, inside.dy), colors.scannerFrame, 0.08),
          isFalse,
          reason: 'inside corner $i',
        );
      }
    });

    testWidgets('the frame is not mirrored in a right-to-left language', (
      tester,
    ) async {
      final frame = _box(const DoxoraScanFrame(corners: _skewed));
      final en = await shoot(tester, frame, width: 200);
      final ar = await shoot(
        tester,
        frame,
        width: 200,
        locale: const Locale('ar'),
      );
      for (var x = 0.0; x < 200; x += 4.5) {
        for (var y = 0.0; y < 300; y += 4.5) {
          expect(ar.colorAt(x, y), en.colorAt(x, y), reason: '$x,$y');
        }
      }
    });

    testWidgets('a degenerate quad does not fail', (tester) async {
      const point = Offset(50, 50);
      await pumpThemed(
        tester,
        _box(const DoxoraScanFrame(corners: [point, point, point, point])),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a page has four corners', (tester) async {
      await pumpThemed(
        tester,
        _box(const DoxoraScanFrame(corners: [Offset.zero])),
      );
      expect(tester.takeException(), isA<AssertionError>());
    });
  });

  group('the corner brackets of the Home card', () {
    for (final mode in Brightness.values) {
      testWidgets(
        'are the text colour at 30%, 10 dp in, with rounded corners (${mode.name})',
        (tester) async {
          final colors = colorsOf(mode);
          final panel = Container(
            color: colors.brandHero,
            child: const DoxoraCornerBrackets(),
          );
          final shot = await shoot(
            tester,
            _box(panel, width: 300, height: 124),
            mode: mode,
            width: 300,
          );
          final tint = Color.alphaBlend(
            colors.brandOnHero.withValues(
              alpha: DoxoraStateLayer.heroBracketAlpha,
            ),
            colors.brandHero,
          );
          final all = shot.boundsOf(tint, tolerance: 6)!;
          expect(all.left, closeTo(DoxoraSizes.heroBracketInset, 0.8));
          expect(all.top, closeTo(DoxoraSizes.heroBracketInset, 0.8));
          expect(all.right, closeTo(300 - DoxoraSizes.heroBracketInset, 0.8));
          expect(all.bottom, closeTo(124 - DoxoraSizes.heroBracketInset, 0.8));
          // The middle of the card is the card.
          expect(_near(shot.colorAt(150, 62), colors.brandHero), isTrue);
          // The outer corner of a bracket is rounded: the very corner is the card.
          expect(
            _near(shot.colorAt(10.6, 10.6), colors.brandHero, 0.05),
            isTrue,
          );
          // The arm runs 22 dp from the corner of its box.
          expect(_near(shot.colorAt(10.6, 30), tint, 0.05), isTrue);
          expect(_near(shot.colorAt(30, 10.6), tint, 0.05), isTrue);
          // All four are the same: as far from the right and bottom edges.
          expect(_near(shot.colorAt(300 - 10.6, 124 - 30), tint, 0.05), isTrue);
          expect(_near(shot.colorAt(300 - 30, 124 - 10.6), tint, 0.05), isTrue);
        },
      );
    }

    testWidgets('look the same in every language, which they cannot flip', (
      tester,
    ) async {
      final colors = colorsOf(Brightness.light);
      final panel = _box(
        Container(color: colors.brandHero, child: const DoxoraCornerBrackets()),
        width: 300,
        height: 124,
      );
      final en = await shoot(tester, panel, width: 300);
      final ar = await shoot(
        tester,
        panel,
        width: 300,
        locale: const Locale('ar'),
      );
      for (var x = 0.0; x < 300; x += 5) {
        for (var y = 0.0; y < 124; y += 5) {
          expect(ar.colorAt(x, y), en.colorAt(x, y));
        }
      }
    });
  });

  group('for a screen reader', () {
    testWidgets('it is decorative unless it has a label', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(tester, _box(const DoxoraScanFrame()));
      expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
      await pumpThemed(
        tester,
        _box(const DoxoraScanFrame(semanticLabel: 'Page found')),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Page found')),
        isSemantics(label: 'Page found', isImage: true),
      );
      await pumpThemed(tester, _box(const DoxoraCornerBrackets()));
      expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
      handle.dispose();
    });
  });

  test('it is a picture only: nothing in it reaches for the camera', () {
    final source = File('lib/core/design/components/doxora_scan_frame.dart')
        .readAsStringSync();
    expect(source.contains('package:camera'), isFalse);
    expect(source.contains('permission'), isFalse);
    expect(source.contains('AnimationController'), isFalse);
  });

  testWidgets('the painter repaints only when something changed', (
    tester,
  ) async {
    const a = DoxoraScanFramePainter(
      corners: _skewed,
      color: Color(0xFF000000),
      fillAlpha: 0.1,
    );
    expect(
      a.shouldRepaint(
        const DoxoraScanFramePainter(
          corners: _skewed,
          color: Color(0xFF000000),
          fillAlpha: 0.1,
        ),
      ),
      isFalse,
    );
    expect(
      a.shouldRepaint(
        const DoxoraScanFramePainter(
          corners: [..._skewed],
          color: Color(0xFF000000),
          fillAlpha: 0.2,
        ),
      ),
      isTrue,
    );
    expect(
      a.shouldRepaint(
        const DoxoraScanFramePainter(
          corners: [Offset.zero, Offset.zero, Offset.zero, Offset.zero],
          color: Color(0xFF000000),
          fillAlpha: 0.1,
        ),
      ),
      isTrue,
    );
  });
}
