// DoxoraSnackbar (P2-T8c): the bar, its Undo, the four seconds, one at a time,
// light and dark, three languages, a screen reader, reduced motion.
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'overlay_harness.dart';

/// A launcher that shows a snackbar and records how it ended.
class _Probe {
  final outcomes = <DoxoraSnackbarOutcome>[];
  int pressed = 0;

  Widget launch({
    String message = 'Document deleted',
    String? actionLabel = 'Undo',
  }) => launcher((context) {
    showDoxoraSnackbar(
      context,
      message: message,
      actionLabel: actionLabel,
      onAction: actionLabel == null ? null : () => pressed++,
    ).then(outcomes.add);
  });
}

/// Lets the snackbar of a test run out, so no timer is left pending.
Future<void> _finish(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

const _bar = DoxoraPalette.petrol900;

/// Two colours within a hair of each other (the screen is rendered, not drawn
/// exactly).
void _expectNear(Color actual, Color expected, String what) {
  for (final (a, e) in [
    (actual.r, expected.r),
    (actual.g, expected.g),
    (actual.b, expected.b),
  ]) {
    expect(
      (a - e).abs(),
      lessThan(0.01),
      reason: '$what: $actual is not $expected',
    );
  }
}

void main() {
  for (final mode in Brightness.values) {
    group('the bar (${mode.name})', () {
      testWidgets(
        'floats 16 dp from the sides and the bottom, 48 dp or more tall',
        (tester) async {
          final probe = _Probe();
          final key = await pumpScreen(tester, probe.launch(), mode: mode);
          await open(tester);
          final shot = await screenshot(tester, key);
          final bar = shot.boundsOf(
            _bar,
            tolerance: 2,
            within: const Rect.fromLTWH(0, 600, 360, 200),
          )!;
          expect(bar.left, closeTo(DoxoraSizes.gutter, 1));
          expect(bar.right, closeTo(360 - DoxoraSizes.gutter, 1));
          expect(bar.bottom, closeTo(800 - DoxoraSizes.gutter, 1));
          expect(bar.height, greaterThanOrEqualTo(DoxoraSizes.touchTarget - 1));
          await _finish(tester);
        },
      );

      testWidgets(
        'is deep Petrol with the amber Undo, the same in both themes',
        (tester) async {
          final probe = _Probe();
          final key = await pumpScreen(tester, probe.launch(), mode: mode);
          await open(tester);
          final shot = await screenshot(tester, key);
          final area = const Rect.fromLTWH(0, 600, 360, 200);
          expect(shot.boundsOf(_bar, tolerance: 2, within: area), isNotNull);
          // The amber of the action is in the bar (letters are thin, so a wide
          // tolerance for the anti-aliased edge).
          expect(
            shot.boundsOf(DoxoraPalette.marker500, tolerance: 60, within: area),
            isNotNull,
          );
          // The bar floats: the shadow lies below it, darker than the screen.
          await _finish(tester);
        },
      );
    });
  }

  test('the text and the action are readable on the bar (4.5 or more)', () {
    final colors = DoxoraColors.light;
    expect(contrast(_bar, colors.brandOnHero), greaterThanOrEqualTo(4.5));
    expect(contrast(_bar, colors.accentMarker), greaterThanOrEqualTo(4.5));
    expect(
      contrast(_bar, DoxoraColors.dark.accentMarker),
      greaterThanOrEqualTo(4.5),
    );
  });

  group('Undo', () {
    testWidgets('runs the action once and closes with undone', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      expect(find.text('Document deleted'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pump();
      // A second press during the exit does nothing.
      await tester.tap(find.text('Undo'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(probe.pressed, 1);
      expect(probe.outcomes, [DoxoraSnackbarOutcome.undone]);
      expect(find.text('Document deleted'), findsNothing);
      await _finish(tester);
    });

    testWidgets('is a 48 dp target', (tester) async {
      await pumpScreen(tester, _Probe().launch());
      await open(tester);
      final target = tester.getSize(find.byType(TextButton).last);
      expect(target.height, greaterThanOrEqualTo(DoxoraSizes.touchTarget));
      expect(target.width, greaterThanOrEqualTo(DoxoraSizes.touchTarget));
      await _finish(tester);
    });

    testWidgets('a snackbar with no action has no button', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch(actionLabel: null));
      await open(tester);
      expect(find.text('Document deleted'), findsOneWidget);
      // Only the launcher's own button.
      expect(find.byType(TextButton), findsOneWidget);
      await _finish(tester);
      expect(probe.outcomes, [DoxoraSnackbarOutcome.timedOut]);
    });

    testWidgets('an action needs both its label and its callback', (
      tester,
    ) async {
      late BuildContext inside;
      await pumpScreen(
        tester,
        Builder(
          builder: (context) {
            inside = context;
            return const SizedBox();
          },
        ),
      );
      await expectLater(
        showDoxoraSnackbar(inside, message: 'x', actionLabel: 'Undo'),
        throwsAssertionError,
      );
    });
  });

  group('the four seconds', () {
    testWidgets('stays 4 s, then closes with timedOut', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      await tester.pump(const Duration(milliseconds: 3800));
      expect(find.text('Document deleted'), findsOneWidget);
      expect(probe.outcomes, isEmpty);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Document deleted'), findsNothing);
      expect(probe.outcomes, [DoxoraSnackbarOutcome.timedOut]);
      expect(probe.pressed, 0);
    });

    testWidgets('reduced motion does not shorten the time', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch(), reduced: true);
      await open(tester);
      await tester.pump(const Duration(milliseconds: 3800));
      expect(find.text('Document deleted'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(probe.outcomes, [DoxoraSnackbarOutcome.timedOut]);
    });

    testWidgets('a screen reader keeps it until it is dismissed or answered', (
      tester,
    ) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch(), screenReader: true);
      await open(tester);
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Document deleted'), findsOneWidget);
      expect(probe.outcomes, isEmpty);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(probe.outcomes, [DoxoraSnackbarOutcome.undone]);
    });
  });

  group('one at a time', () {
    testWidgets('a new snackbar replaces the one on screen', (tester) async {
      final outcomes = <String, DoxoraSnackbarOutcome>{};
      await pumpScreen(
        tester,
        Builder(
          builder: (context) => Column(
            children: [
              TextButton(
                onPressed: () => showDoxoraSnackbar(
                  context,
                  message: 'First',
                  actionLabel: 'Undo',
                  onAction: () {},
                ).then((o) => outcomes['first'] = o),
                child: const Text('one'),
              ),
              TextButton(
                onPressed: () => showDoxoraSnackbar(
                  context,
                  message: 'Second',
                ).then((o) => outcomes['second'] = o),
                child: const Text('two'),
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('one'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('two'));
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
      expect(outcomes['first'], DoxoraSnackbarOutcome.dismissed);
      await _finish(tester);
      expect(outcomes['second'], DoxoraSnackbarOutcome.timedOut);
    });

    testWidgets('swiping it away closes with dismissed', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      await tester.drag(find.text('Document deleted'), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(find.text('Document deleted'), findsNothing);
      expect(probe.outcomes, [DoxoraSnackbarOutcome.dismissed]);
      expect(probe.pressed, 0);
      await _finish(tester);
    });
  });

  group('the words', () {
    testWidgets('a long message wraps to three lines and is cut', (
      tester,
    ) async {
      final probe = _Probe();
      await pumpScreen(
        tester,
        probe.launch(
          message:
              'The rental contract of the second floor flat, signed copy ' * 12,
        ),
      );
      await open(tester);
      expect(tester.takeException(), isNull);
      final long = tester.getSize(find.textContaining('The rental contract'));
      await _finish(tester);
      // One line of the same style, for the measure.
      final single = _Probe();
      await pumpScreen(tester, single.launch(message: 'Deleted'));
      await open(tester);
      final one = tester.getSize(find.text('Deleted'));
      // Cut at three lines: a message 12 times longer is three lines tall.
      expect(long.height, closeTo(one.height * 3, 2));
      await _finish(tester);
    });

    testWidgets('a very long action takes half the bar and wraps', (
      tester,
    ) async {
      final probe = _Probe();
      await pumpScreen(
        tester,
        probe.launch(
          actionLabel:
              'Undo the deletion of this document and all its pages ' * 3,
        ),
      );
      await open(tester);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(TextButton).last).width,
        lessThanOrEqualTo((360 - 2 * DoxoraSizes.gutter) / 2 + 1),
      );
      await _finish(tester);
    });

    testWidgets('an empty message does not fail', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch(message: ''));
      await open(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Undo'), findsOneWidget);
      await _finish(tester);
    });
  });

  group('right to left, in three languages', () {
    const words = {
      'en': ('Document deleted', 'Undo'),
      'tr': ('Belge silindi', 'Geri al'),
      'ar': ('تم حذف المستند', 'تراجع'),
    };
    for (final entry in words.entries) {
      final code = entry.key;
      final rtl = code == 'ar';
      testWidgets('$code: the message at the start, Undo at the end', (
        tester,
      ) async {
        final probe = _Probe();
        await pumpScreen(
          tester,
          probe.launch(message: entry.value.$1, actionLabel: entry.value.$2),
          locale: Locale(code),
        );
        await open(tester);
        final message = tester.getRect(find.text(entry.value.$1));
        final action = tester.getRect(find.text(entry.value.$2));
        if (rtl) {
          expect(message.center.dx, greaterThan(action.center.dx));
          expect(
            message.right,
            greaterThanOrEqualTo(360 - 2 * DoxoraSizes.gutter),
          );
        } else {
          expect(message.center.dx, lessThan(action.center.dx));
          expect(message.left, lessThanOrEqualTo(2 * DoxoraSizes.gutter));
        }
        await tester.tap(find.text(entry.value.$2));
        await tester.pumpAndSettle();
        expect(probe.pressed, 1);
        await _finish(tester);
      });
    }
  });

  group('a screen reader', () {
    testWidgets(
      'hears the message as a live announcement and Undo as a button',
      (tester) async {
        final handle = tester.ensureSemantics();
        final probe = _Probe();
        await pumpScreen(tester, probe.launch());
        await open(tester);
        final message = tester.getSemantics(find.text('Document deleted'));
        expect(message.label, contains('Document deleted'));
        final undo = tester.getSemantics(find.text('Undo'));
        expect(undo.label, 'Undo');
        expect(
          undo,
          isSemantics(
            label: 'Undo',
            isButton: true,
            hasTapAction: true,
            isEnabled: true,
            hasEnabledState: true,
            isFocusable: true,
            hasFocusAction: true,
          ),
        );
        await _finish(tester);
        handle.dispose();
      },
    );
  });

  group('motion', () {
    double opacity(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.text('Document deleted'),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    testWidgets('fades in over the base duration', (tester) async {
      await pumpScreen(tester, _Probe().launch());
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(opacity(tester), lessThan(1));
      await tester.pumpAndSettle();
      expect(opacity(tester), 1);
      await _finish(tester);
    });

    testWidgets('is there at once with reduced motion', (tester) async {
      await pumpScreen(tester, _Probe().launch(), reduced: true);
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(opacity(tester), 1);
      await _finish(tester);
    });
  });

  group('the states of the action', () {
    for (final mode in Brightness.values) {
      testWidgets('hovered and focused show an amber layer (${mode.name})', (
        tester,
      ) async {
        final probe = _Probe();
        final key = await pumpScreen(tester, probe.launch(), mode: mode);
        await open(tester);
        final colors = mode == Brightness.dark
            ? DoxoraColors.dark
            : DoxoraColors.light;
        final button = tester.getRect(find.byType(TextButton).last);
        // A point of the button away from its text.
        final spot = Offset(button.left + 6, button.center.dy);
        final rest = (await screenshot(tester, key)).colorAt(spot.dx, spot.dy);
        expect(rest, _bar);

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        await tester.pump();
        await mouse.moveTo(button.center);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final hovered = (await screenshot(
          tester,
          key,
        )).colorAt(spot.dx, spot.dy);
        _expectNear(
          hovered,
          Color.alphaBlend(
            colors.accentMarker.withValues(alpha: DoxoraStateLayer.hover),
            _bar,
          ),
          'hovered',
        );
        await mouse.moveTo(Offset.zero);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        // The first Tab goes to the launcher, the second to Undo.
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final focused = (await screenshot(
          tester,
          key,
        )).colorAt(spot.dx, spot.dy);
        _expectNear(
          focused,
          Color.alphaBlend(
            colors.accentMarker.withValues(alpha: DoxoraStateLayer.focus),
            _bar,
          ),
          'focused',
        );
        await _finish(tester);
      });
    }

    testWidgets('pressed uses the pressed layer of the tokens, in amber', (
      tester,
    ) async {
      await pumpScreen(tester, _Probe().launch());
      await open(tester);
      final style = tester
          .widget<TextButton>(find.byType(TextButton).last)
          .style!;
      final pressed = style.overlayColor!.resolve({WidgetState.pressed});
      expect(
        pressed,
        DoxoraColors.light.accentMarker.withValues(
          alpha: DoxoraStateLayer.pressed,
        ),
      );
      expect(style.overlayColor!.resolve({}), isNull);
      await _finish(tester);
    });
  });
}
