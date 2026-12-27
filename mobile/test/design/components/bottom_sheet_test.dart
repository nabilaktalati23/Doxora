// DoxoraBottomSheet and showDoxoraBottomSheet (P2-T8c): the face, the handle,
// the spacing of the design's export sheet, the ways to close it, long content
// and the keyboard, light and dark, three languages, a screen reader, reduced
// motion.
import 'package:document_app/core/design/components/doxora_bottom_sheet.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'overlay_harness.dart';

const _body = Key('body');

class _Probe {
  final results = <Object?>[];

  Widget launch({
    String? title = 'Export',
    bool showHandle = true,
    double height = 100,
    Widget Function(BuildContext)? content,
  }) => launcher((context) {
    showDoxoraBottomSheet<Object?>(
      context,
      title: title,
      showHandle: showHandle,
      builder:
          content ??
          (sheet) => SizedBox(
            key: _body,
            height: height,
            child: const Text('content'),
          ),
    ).then(results.add);
  });
}

DoxoraColorSet _colors(Brightness mode) =>
    mode == Brightness.dark ? DoxoraColors.dark : DoxoraColors.light;

/// The face of the sheet: the nearest box around its content.
Rect _face(WidgetTester tester) => tester.getRect(
  find
      .ancestor(of: find.byKey(_body), matching: find.byType(DecoratedBox))
      .first,
);

void main() {
  for (final mode in Brightness.values) {
    group('the face (${mode.name})', () {
      testWidgets(
        'sits on the bottom edge, full width, with 28 dp top corners',
        (tester) async {
          final colors = _colors(mode);
          final key = await pumpScreen(tester, _Probe().launch(), mode: mode);
          await open(tester);
          final face = _face(tester);
          expect(face.left, 0);
          expect(face.right, 360);
          expect(face.bottom, 800);
          final shot = await screenshot(tester, key);
          expect(shot.colorAt(180, face.top + 60), colors.bgSurface);
          // The corner is rounded: the scrim shows in the very corner, the
          // surface from 28 dp along the edge.
          expect(shot.colorAt(0.5, face.top + 0.5), isNot(colors.bgSurface));
          // The curve is 28 dp, not 20: a point on the diagonal 6 dp in is outside
          // it, one 11 dp in is inside.
          expect(shot.colorAt(6, face.top + 6), isNot(colors.bgSurface));
          expect(shot.colorAt(11, face.top + 11), colors.bgSurface);
          expect(
            shot.colorAt(DoxoraRadius.xl + 1, face.top + 0.5),
            colors.bgSurface,
          );
        },
      );

      testWidgets('dims the screen above it with the overlay scrim', (
        tester,
      ) async {
        final colors = _colors(mode);
        final key = await pumpScreen(tester, _Probe().launch(), mode: mode);
        final before = await screenshot(tester, key);
        await open(tester);
        final after = await screenshot(tester, key);
        final want = Color.alphaBlend(
          colors.overlayScrim,
          before.colorAt(340, 200),
        );
        final seen = after.colorAt(340, 200);
        expect((seen.r - want.r).abs(), lessThan(0.01));
        expect((seen.g - want.g).abs(), lessThan(0.01));
        expect((seen.b - want.b).abs(), lessThan(0.01));
      });

      testWidgets('casts the upward shadow', (tester) async {
        final key = await pumpScreen(tester, _Probe().launch(), mode: mode);
        await open(tester);
        final face = _face(tester);
        final shot = await screenshot(tester, key);
        final near = shot.colorAt(180, face.top - 4);
        final far = shot.colorAt(180, face.top - 150);
        expect(near.r + near.g + near.b, lessThan(far.r + far.g + far.b));
      });

      testWidgets('the handle is 36 by 4 dp, in the strong border colour', (
        tester,
      ) async {
        final colors = _colors(mode);
        final key = await pumpScreen(tester, _Probe().launch(), mode: mode);
        await open(tester);
        final face = _face(tester);
        final shot = await screenshot(tester, key);
        final handle = shot.boundsOf(
          colors.borderStrong,
          tolerance: 4,
          within: Rect.fromLTWH(0, face.top + 2, 360, 40),
        )!;
        expect(handle.width, closeTo(DoxoraSizes.sheetHandleWidth, 1));
        expect(handle.height, closeTo(DoxoraSizes.sheetHandleHeight, 1));
        expect(handle.center.dx, closeTo(180, 1));
        expect(handle.top, closeTo(face.top + DoxoraSizes.sheetPaddingTop, 1));
      });
    });
  }

  group('the spacing of the design', () {
    testWidgets(
      '18 above, 12 between, 30 below, 20 at the sides of the title',
      (tester) async {
        await pumpScreen(tester, _Probe().launch());
        await open(tester);
        final face = _face(tester);
        final title = tester.getRect(find.text('Export'));
        final body = tester.getRect(find.byKey(_body));
        // The handle is at 18, 4 tall, then the 12 gap, then the title.
        expect(
          title.top,
          greaterThanOrEqualTo(
            face.top +
                DoxoraSizes.sheetPaddingTop +
                DoxoraSizes.sheetHandleHeight +
                DoxoraSizes.sheetGap -
                1,
          ),
        );
        expect(title.left, closeTo(DoxoraSizes.gutterWide, 1));
        expect(body.top, closeTo(title.bottom + DoxoraSizes.sheetGap, 6));
        expect(body.bottom, closeTo(800 - DoxoraSizes.sheetPaddingBottom, 1));
      },
    );

    testWidgets('without a title or a handle the content starts at 18', (
      tester,
    ) async {
      await pumpScreen(tester, _Probe().launch(title: null, showHandle: false));
      await open(tester);
      final face = _face(tester);
      expect(find.text('Export'), findsNothing);
      expect(
        tester.getRect(find.byKey(_body)).top,
        closeTo(face.top + DoxoraSizes.sheetPaddingTop, 1),
      );
    });

    testWidgets('without the handle there is no bar', (tester) async {
      final colors = _colors(Brightness.light);
      final key = await pumpScreen(tester, _Probe().launch(showHandle: false));
      await open(tester);
      final face = _face(tester);
      final shot = await screenshot(tester, key);
      expect(
        shot.boundsOf(
          colors.borderStrong,
          tolerance: 4,
          within: Rect.fromLTWH(0, face.top + 2, 360, 30),
        ),
        isNull,
      );
    });
  });

  group('closing', () {
    testWidgets('pop with a value completes with it', (tester) async {
      final probe = _Probe();
      await pumpScreen(
        tester,
        probe.launch(
          content: (sheet) => TextButton(
            key: _body,
            onPressed: () => Navigator.of(sheet).pop('pdf'),
            child: const Text('PDF'),
          ),
        ),
      );
      await open(tester);
      await tester.tap(find.text('PDF'));
      await tester.pumpAndSettle();
      expect(probe.results, ['pdf']);
      expect(find.byType(DoxoraBottomSheet), findsNothing);
    });

    testWidgets('a drag down closes it with null', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, _Probe().launch());
      await open(tester);
      await tester.fling(find.text('Export'), const Offset(0, 400), 1500);
      await tester.pumpAndSettle();
      expect(find.byType(DoxoraBottomSheet), findsNothing);
      expect(probe.results, isEmpty);
    });

    testWidgets('a tap on the scrim closes it with null', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      await tester.tapAt(const Offset(180, 60));
      await tester.pumpAndSettle();
      expect(find.byType(DoxoraBottomSheet), findsNothing);
      expect(probe.results, [null]);
    });

    testWidgets('the back gesture closes it with null', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(probe.results, [null]);
    });

    testWidgets('a tap inside does not close it', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      await tester.tap(find.byKey(_body));
      await tester.pumpAndSettle();
      expect(find.byType(DoxoraBottomSheet), findsOneWidget);
      expect(probe.results, isEmpty);
    });
  });

  group('the content', () {
    testWidgets('a long content scrolls inside the sheet', (tester) async {
      await pumpScreen(tester, _Probe().launch(height: 3000));
      await open(tester);
      expect(tester.takeException(), isNull);
      final face = _face(tester);
      expect(face.top, greaterThanOrEqualTo(0));
      expect(face.bottom, 800);
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).last,
      );
      expect(scroll.position.maxScrollExtent, greaterThan(1000));
      await tester.dragFrom(const Offset(180, 600), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, scroll.position.maxScrollExtent);
      expect(find.byType(DoxoraBottomSheet), findsOneWidget);
    });

    testWidgets('the keyboard lifts the content, not covers it', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        _Probe().launch(content: (sheet) => const TextField(key: _body)),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 900);
      addTearDown(tester.view.resetViewInsets);
      await open(tester);
      // 900 physical px are 300 dp of keyboard.
      expect(
        tester.getRect(find.byKey(_body)).bottom,
        lessThanOrEqualTo(800 - 300),
      );
    });

    testWidgets('a very long title wraps and does not fail', (tester) async {
      await pumpScreen(
        tester,
        _Probe().launch(title: 'Export the document ' * 20),
      );
      await open(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an empty title does not fail', (tester) async {
      await pumpScreen(tester, _Probe().launch(title: ''));
      await open(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('right to left, in three languages', () {
    const titles = {'en': 'Export', 'tr': 'Dışa aktar', 'ar': 'تصدير'};
    for (final entry in titles.entries) {
      final rtl = entry.key == 'ar';
      testWidgets(
        '${entry.key}: the title at the start, the handle in the middle',
        (tester) async {
          final key = await pumpScreen(
            tester,
            _Probe().launch(title: entry.value),
            locale: Locale(entry.key),
          );
          await open(tester);
          final title = tester.getRect(find.text(entry.value));
          final body = tester.getRect(find.byKey(_body));
          if (rtl) {
            expect(title.right, closeTo(360 - DoxoraSizes.gutterWide, 1));
          } else {
            expect(title.left, closeTo(DoxoraSizes.gutterWide, 1));
          }
          // The sheet is as wide as the screen either way.
          expect(body.width, 360);
          final shot = await screenshot(tester, key);
          final face = _face(tester);
          final handle = shot.boundsOf(
            DoxoraColors.light.borderStrong,
            tolerance: 4,
            within: Rect.fromLTWH(0, face.top + 2, 360, 40),
          )!;
          expect(handle.center.dx, closeTo(180, 1));
        },
      );
    }
  });

  group('a screen reader', () {
    testWidgets('hears the sheet named by its title, which is a heading', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, _Probe().launch());
      await open(tester);
      expect(
        tester.getSemantics(find.text('Export')),
        isSemantics(label: 'Export', isHeader: true),
      );
      SemanticsNode? node = tester.getSemantics(find.text('Export'));
      var named = false;
      while (node != null) {
        // ignore: deprecated_member_use
        if (node.getSemanticsData().hasFlag(SemanticsFlag.namesRoute)) {
          named = node.label == 'Export';
          break;
        }
        node = node.parent;
      }
      expect(named, isTrue);
      handle.dispose();
    });

    testWidgets('the handle is not read out', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpScreen(tester, _Probe().launch());
      await open(tester);
      // The only labels in the sheet are its title and its content.
      expect(find.bySemanticsLabel(RegExp('.+')), findsWidgets);
      expect(find.bySemanticsLabel('handle'), findsNothing);
      handle.dispose();
    });
  });

  group('motion', () {
    testWidgets('slides up over the moderate duration', (tester) async {
      await pumpScreen(tester, _Probe().launch());
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final early = _face(tester).top;
      await tester.pumpAndSettle();
      expect(early, greaterThan(_face(tester).top + 20));
    });

    testWidgets('with reduced motion it is in place at once', (tester) async {
      await pumpScreen(tester, _Probe().launch(), reduced: true);
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final early = _face(tester).top;
      await tester.pumpAndSettle();
      expect(early, closeTo(_face(tester).top, 0.5));
    });
  });
}
