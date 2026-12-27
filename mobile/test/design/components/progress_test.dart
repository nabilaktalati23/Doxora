// DoxoraProgress (P2-T8c): the bar and its fill, every value, the step of the
// motion, Cancel, light and dark, three languages, a screen reader, reduced
// motion.
import 'package:document_app/core/design/components/doxora_progress.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

Widget _progress(
  double value, {
  String label = 'Processing page 3 of 12',
  VoidCallback? onCancel,
}) => DoxoraProgress(
  value: value,
  label: label,
  cancelLabel: onCancel == null ? null : 'Cancel',
  onCancel: onCancel,
);

/// A progress inside a 320 dp wide area, as a screen gives it.
Future<Shot> _shoot(
  WidgetTester tester,
  double value, {
  Brightness mode = Brightness.light,
  Locale locale = const Locale('en'),
  bool reduced = false,
  VoidCallback? onCancel,
}) => shoot(
  tester,
  _progress(value, onCancel: onCancel),
  mode: mode,
  locale: locale,
  width: 320,
  reduced: reduced,
);

DoxoraColorSet _colors(Brightness mode) =>
    mode == Brightness.dark ? DoxoraColors.dark : DoxoraColors.light;

/// The track of the bar: the strong surface, 320 dp wide.
Rect? _track(Shot shot, Brightness mode) =>
    shot.boundsOf(_colors(mode).bgSurfaceStrong, tolerance: 2);

Rect? _fill(Shot shot, Brightness mode) =>
    shot.boundsOf(_colors(mode).brandPrimary, tolerance: 2);

void main() {
  for (final mode in Brightness.values) {
    group('the bar (${mode.name})', () {
      testWidgets('is 6 dp tall and as wide as the area, on the strong track', (
        tester,
      ) async {
        final shot = await _shoot(tester, 0, mode: mode);
        final track = _track(shot, mode)!;
        expect(track.height, closeTo(DoxoraSizes.progressTrack, 0.5));
        expect(track.width, closeTo(320, 1));
      });

      for (final share in [0.0, 0.25, 0.58, 1.0]) {
        testWidgets(
          '${(share * 100).round()}% fills that share, from the start',
          (tester) async {
            final shot = await _shoot(tester, share, mode: mode);
            final fill = _fill(shot, mode);
            if (share == 0) {
              expect(fill, isNull);
            } else {
              expect(fill!.left, closeTo(0, 1));
              expect(fill.width, closeTo(320 * share, 1.5));
              expect(fill.height, closeTo(DoxoraSizes.progressTrack, 0.5));
            }
          },
        );
      }
    });
  }

  group('every value', () {
    for (final entry in {
      'below 0': (-0.5, 0.0),
      'above 1': (7.0, 1.0),
      'infinity': (double.infinity, 1.0),
      'not a number': (double.nan, 0.0),
    }.entries) {
      testWidgets('${entry.key} is clamped', (tester) async {
        final shot = await _shoot(tester, entry.value.$1);
        final fill = _fill(shot, Brightness.light);
        final want = entry.value.$2;
        if (want == 0) {
          expect(fill, isNull);
        } else {
          expect(fill!.width, closeTo(320, 1));
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('right to left', () {
    testWidgets(
      'the bar grows from the right in Arabic, from the left otherwise',
      (tester) async {
        for (final code in ['en', 'tr', 'ar']) {
          final shot = await _shoot(tester, 0.25, locale: Locale(code));
          final fill = _fill(shot, Brightness.light)!;
          if (code == 'ar') {
            expect(fill.right, closeTo(320, 1), reason: code);
            expect(fill.left, closeTo(320 * 0.75, 1.5), reason: code);
          } else {
            expect(fill.left, closeTo(0, 1), reason: code);
            expect(fill.right, closeTo(320 * 0.25, 1.5), reason: code);
          }
        }
      },
    );

    testWidgets('the label at the start, Cancel at the end', (tester) async {
      for (final code in ['en', 'tr', 'ar']) {
        await pumpThemed(
          tester,
          DoxoraProgress(
            value: 0.5,
            label: 'Label $code',
            cancelLabel: 'Cancel',
            onCancel: () {},
          ),
          locale: Locale(code),
          width: 320,
        );
        final label = tester.getRect(find.text('Label $code'));
        final cancel = tester.getRect(find.text('Cancel'));
        if (code == 'ar') {
          expect(label.center.dx, greaterThan(cancel.center.dx), reason: code);
        } else {
          expect(label.center.dx, lessThan(cancel.center.dx), reason: code);
        }
      }
    });
  });

  group('the step', () {
    testWidgets('moves to a new value over 200 ms, easing', (tester) async {
      final value = ValueNotifier<double>(0.25);
      await pumpThemed(
        tester,
        ValueListenableBuilder<double>(
          valueListenable: value,
          builder: (context, v, _) => _progress(v),
        ),
        width: 320,
      );
      await tester.pumpAndSettle();
      value.value = 0.75;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final mid = tester.getSize(_fillFinder()).width;
      expect(mid, greaterThan(320 * 0.25 + 1));
      expect(mid, lessThan(320 * 0.75 - 1));
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.getSize(_fillFinder()).width, closeTo(320 * 0.75, 0.5));
    });

    testWidgets('with reduced motion it jumps, and still shows every value', (
      tester,
    ) async {
      final value = ValueNotifier<double>(0.25);
      await pumpThemed(
        tester,
        ValueListenableBuilder<double>(
          valueListenable: value,
          builder: (context, v, _) => _progress(v),
        ),
        width: 320,
        reduced: true,
      );
      await tester.pump();
      for (final v in [0.4, 0.58, 1.0]) {
        value.value = v;
        await tester.pump();
        await tester.pump();
        expect(tester.getSize(_fillFinder()).width, closeTo(320 * v, 0.5));
      }
    });
  });

  group('Cancel', () {
    testWidgets('is there only when there is an action, and calls it', (
      tester,
    ) async {
      var cancelled = 0;
      await pumpThemed(tester, _progress(0.3), width: 320);
      expect(find.text('Cancel'), findsNothing);
      await pumpThemed(
        tester,
        _progress(0.3, onCancel: () => cancelled++),
        width: 320,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pump();
      expect(cancelled, 1);
    });

    testWidgets('is a button of 40 dp or more', (tester) async {
      await pumpThemed(tester, _progress(0.3, onCancel: () {}), width: 320);
      expect(
        tester.getSize(find.byType(TextButton)).height,
        greaterThanOrEqualTo(DoxoraSizes.buttonSmall),
      );
    });

    test('Cancel needs both its label and its action', () {
      expect(
        () => DoxoraProgress(value: 0, label: 'x', cancelLabel: 'Cancel'),
        throwsAssertionError,
      );
    });
  });

  group('the words', () {
    testWidgets('a long label wraps and does not overflow', (tester) async {
      await pumpThemed(
        tester,
        _progress(0.3, label: 'Processing page 3 of 12 ' * 12, onCancel: () {}),
        width: 320,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('an empty label and large text do not fail', (tester) async {
      await pumpThemed(tester, _progress(0.3, label: ''), width: 320);
      expect(tester.takeException(), isNull);
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpThemed(
        tester,
        _progress(0.3, label: 'Processing page 3 of 12', onCancel: () {}),
        width: 320,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('a screen reader', () {
    testWidgets(
      'hears the label and the percentage in the language of the app',
      (tester) async {
        final handle = tester.ensureSemantics();
        for (final code in ['en', 'tr', 'ar']) {
          await pumpThemed(
            tester,
            _progress(0.25, label: 'Label $code', onCancel: () {}),
            locale: Locale(code),
            width: 320,
          );
          final node = tester.getSemantics(find.text('Label $code'));
          expect(node.label, 'Label $code', reason: code);
          expect(
            node.value,
            NumberFormat.percentPattern(code).format(0.25),
            reason: code,
          );
          expect(
            tester.getSemantics(find.text('Cancel')),
            isSemantics(
              label: 'Cancel',
              isButton: true,
              hasTapAction: true,
              isEnabled: true,
              hasEnabledState: true,
              isFocusable: true,
              hasFocusAction: true,
            ),
            reason: code,
          );
        }
        handle.dispose();
      },
    );

    testWidgets('the bar itself is not a second node', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(tester, _progress(0.25), width: 320);
      expect(find.bySemanticsLabel(RegExp('.+')), findsOneWidget);
      handle.dispose();
    });
  });
}

/// The filled part of the bar.
Finder _fillFinder() => find.descendant(
  of: find.byType(DoxoraProgress),
  matching: find.byType(FractionallySizedBox),
);
